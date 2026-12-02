-- Fogbreaker - partage automatique entre joueurs
-- Un canal discret, commun à tous les utilisateurs de l'addon (même royaume, même faction).
-- On y diffuse ses propres relevés par petits paquets ; on écoute ceux des autres.
-- Une donnée reçue ne sert que si au moins 3 joueurs différents la confirment (médiane).
-- Les noms des joueurs ne sont jamais conservés : seulement une empreinte pour les compter.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage

local PREFIX = "Fogbrk1"
local CHANNEL = "FogbreakerData"
local SEND_EVERY = 20           -- s entre deux paquets
local MAX_LEN = 240             -- octets par message (limite du jeu : 255)
local QUORUM = 3                -- joueurs différents pour qu'une donnée soit retenue
local MAX_SENDERS = 12          -- empreintes gardées par donnée

local channelId, queue, cursor = nil, {}, 1
ns.net = { heard = {}, received = 0, sent = 0 }

---------------------------------------------------------------- utilitaires
local function Enabled() return FogbreakerDB and FogbreakerDB.share ~= false end

-- Empreinte courte et non réversible du nom (djb2)
local function Hash(s)
  local h = 5381
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
  return string.format("%08x", h)
end

local function Me()
  local n, r = UnitName and UnitName("player"), GetRealmName and GetRealmName()
  return (n or "?") .. "-" .. ((r or "?"):gsub("%s", ""))
end

local function Num(v, lo, hi)
  v = tonumber(v)
  if not v or v ~= v or v < lo or v > hi then return nil end
  return v
end

local function Median(t)
  table.sort(t)
  local n = #t
  if n == 0 then return nil end
  if n % 2 == 1 then return t[(n + 1) / 2] end
  return (t[n / 2] + t[n / 2 + 1]) / 2
end

local function Store()
  local db = FogbreakerDB
  db.net = db.net or {}
  db.net.E = nil
  for _, k in ipairs({ "P", "L", "R", "W", "S" }) do db.net[k] = db.net[k] or {} end
  return db.net
end

---------------------------------------------------------------- ce qu'on diffuse : ses propres relevés
local function OwnRecords()
  local db, out = FogbreakerDB, {}
  for k, p in pairs(db.pos or {}) do
    if (p.src == "auto" or p.src == "manual") and p.x then
      out[#out + 1] = string.format("P,%s,%.1f,%.1f", tostring(k), p.x, p.y)
    end
  end
  for k, s in pairs(db.legs or {}) do
    if not s.imported and s.n > 0 then out[#out + 1] = string.format("L,%s,%.2f", (k:gsub("|", "~")), s.sum / s.n) end
  end
  for z, s in pairs(db.rugged or {}) do
    if not s.imported and s.n > 0 then out[#out + 1] = string.format("R,%s,%.2f", z, s.sum / s.n) end
  end
  for k, s in pairs(db.shortcuts or {}) do
    if s.n and s.n > 0 and s.x then
      out[#out + 1] = string.format("S,%s,%.1f,%s,%d,%d", k, s.sum / s.n, tostring(s.m or 0), s.x, s.y)
    end
  end
  for k, w in pairs(db.passes or {}) do
    out[#out + 1] = string.format("W,%s,%s,%.1f,%.1f", k, tostring(w.m or 0), w.x, w.y)
  end
  -- chemins parcourus (Paths.lua)
  if ns.EntryOwnRecords then for _, r in ipairs(ns.EntryOwnRecords()) do out[#out + 1] = r end end
  if ns.DangerOwnRecords then for _, r in ipairs(ns.DangerOwnRecords()) do out[#out + 1] = r end end
  if ns.PathOwnRecords then for _, r in ipairs(ns.PathOwnRecords()) do out[#out + 1] = r end end
  return out
end

-- Relais : on renvoie aussi ce que le réseau a confirmé (3 joueurs, 2 pour les passages et
-- chemins). Les données circulent ainsi de proche en proche, même entre joueurs jamais
-- connectés en même temps. Liste reconstruite au plus une fois par minute.
local relay = { t = nil, list = {} }
local function RelayRecords()
  local now = GetTime and GetTime() or 0
  if relay.t and (now - relay.t < 60 or (relay.v == ns.netVersion and now - relay.t < 300)) then return relay.list end
  local out = {}
  if ns.NetConsensus then
    local net = ns.NetConsensus()
    for k, v in pairs(net.P) do out[#out + 1] = string.format("P,%s,%.1f,%.1f", tostring(k), v.x, v.y) end
    for k, v in pairs(net.W) do out[#out + 1] = string.format("W,%s,%s,%.1f,%.1f", k, tostring(v.m or 0), v.x, v.y) end
    for k, v in pairs(net.L) do out[#out + 1] = string.format("L,%s,%.2f", (tostring(k):gsub("|", "~")), v.r) end
    for k, v in pairs(net.R) do out[#out + 1] = string.format("R,%s,%.2f", k, v.r) end
  end
  if ns.NetShortcuts then
    for k, v in pairs(ns.NetShortcuts()) do
      if v.x then out[#out + 1] = string.format("S,%s,%.1f,%s,%d,%d", k, v.min, tostring(v.m or 0), v.x, v.y) end
    end
  end
  if ns.EntryRelayRecords then for _, r in ipairs(ns.EntryRelayRecords()) do out[#out + 1] = r end end
  if ns.DangerRelayRecords then for _, r in ipairs(ns.DangerRelayRecords()) do out[#out + 1] = r end end
  if ns.PathRelayRecords then for _, r in ipairs(ns.PathRelayRecords()) do out[#out + 1] = r end end
  relay.t, relay.list, relay.v = now, out, ns.netVersion
  return out
end

-- Une nouveauté (découverte) part au prochain envoi
function ns.ShareSoon(record) if record then table.insert(queue, 1, record) end end

local relayCursor, relayTurn = 1, false
local function Pack()
  local parts, len = {}, 0
  while #queue > 0 do
    local r = queue[1]
    if len + #r + 1 > MAX_LEN then break end
    parts[#parts + 1] = table.remove(queue, 1); len = len + #r + 1
  end
  -- un paquet sur deux commence par le relais, l'autre par tes propres relevés
  local function Fill(list, cur)
    local tries = 0
    while #list > 0 and tries < #list do
      if cur > #list then cur = 1 end
      local r = list[cur]
      if len + #r + 1 > MAX_LEN then break end
      parts[#parts + 1] = r; len = len + #r + 1
      cur, tries = cur + 1, tries + 1
    end
    return cur
  end
  relayTurn = not relayTurn
  if relayTurn then
    relayCursor = Fill(RelayRecords(), relayCursor)
    cursor = Fill(OwnRecords(), cursor)
  else
    cursor = Fill(OwnRecords(), cursor)
    relayCursor = Fill(RelayRecords(), relayCursor)
  end
  if #parts == 0 then return nil end
  return table.concat(parts, ";")
end
ns.PackForTest = Pack

local function Send()
  if not (Enabled() and channelId and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
  local msg = Pack()
  if not msg then return end
  local ok = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "CHANNEL", channelId)
  if ok then ns.net.sent = ns.net.sent + 1 end
end

---------------------------------------------------------------- réception
-- Consensus mis en cache : recalculé seulement quand une nouvelle donnée arrive
local unpack = unpack or table.unpack
local memo = {}
ns.netVersion = 0
local function Dirty() memo = {}; ns.netVersion = ns.netVersion + 1 end
ns.NetDirty = Dirty
local function Memo(tag, key, fn)
  local k = tag .. (Enabled() and "+" or "-") .. tostring(key)
  local m = memo[k]
  if m == nil then m = { fn() }; memo[k] = m end
  return unpack(m)
end

local function Remember(kind, key, sender, value)
  Dirty()
  local store = Store()[kind]
  store[key] = store[key] or {}
  local entry = store[key]
  entry[sender] = value
  value.t = time and time() or 0
  -- garder au plus MAX_SENDERS empreintes, les plus récentes
  local n, oldestK, oldestT = 0, nil, math.huge
  for s, v in pairs(entry) do
    n = n + 1
    if v.t < oldestT then oldestK, oldestT = s, v.t end
  end
  if n > MAX_SENDERS and oldestK then entry[oldestK] = nil end
end

function ns.Receive(text, senderName)
  if not Enabled() or not text or not senderName then return end
  if senderName == Me() or senderName == (UnitName and UnitName("player")) then return end
  local sender = Hash(senderName)
  ns.net.heard[sender] = true
  for rec in text:gmatch("[^;]+") do
    local f = {}
    for part in (rec .. ","):gmatch("([^,]*),") do f[#f + 1] = part end
    local kind = f[1]
    if kind == "P" then   -- les « E » des anciennes versions sont ignorés
      local x, y = Num(f[3], 0, 100), Num(f[4], 0, 100)
      if f[2] and f[2] ~= "" and x and y then
        Remember(kind, tonumber(f[2]) or f[2], sender, { x = x, y = y }); ns.net.received = ns.net.received + 1
      end
    elseif kind == "L" then
      local r = Num(f[3], 0.9, 4)
      if f[2] and r then Remember("L", (f[2]:gsub("~", "|")), sender, { r = r }); ns.net.received = ns.net.received + 1 end
    elseif kind == "R" then
      local r = Num(f[3], 0.9, 4)
      if f[2] and r then Remember("R", f[2], sender, { r = r }); ns.net.received = ns.net.received + 1 end
    elseif kind == "S" then
      local mn, x, y = Num(f[3], 0.5, 30), Num(f[5], 0, 100), Num(f[6], 0, 100)
      if f[2] and f[2]:find(">", 1, true) and mn and x and y then
        Remember("S", f[2], sender, { min = mn, m = tonumber(f[4]), x = x, y = y }); ns.net.received = ns.net.received + 1
      end
    elseif kind == "W" then
      local x, y = Num(f[4], 0, 100), Num(f[5], 0, 100)
      if f[2] and x and y then Remember("W", f[2], sender, { m = tonumber(f[3]), x = x, y = y }); ns.net.received = ns.net.received + 1 end
    elseif kind == "D" and ns.DangerReceive then
      if ns.DangerReceive(sender, f[2], f[3], f[4], f[5], f[6]) then Dirty(); ns.net.received = ns.net.received + 1 end
    elseif kind == "T" and ns.EntryReceive then
      if ns.EntryReceive(sender, f[2], f[3], f[4], f[5]) then Dirty(); ns.net.received = ns.net.received + 1 end
    elseif kind == "G" and ns.PathReceive then
      if ns.PathReceive(sender, f[2], f[3]) > 0 then Dirty(); ns.net.received = ns.net.received + 1 end
    end
  end
end

---------------------------------------------------------------- consensus
-- Position : au moins QUORUM joueurs, dont QUORUM à moins de `tol` unités de la médiane.
local function PointConsensus(entry, tol)
  if not entry then return nil end
  local xs, ys, pts = {}, {}, {}
  for _, v in pairs(entry) do xs[#xs + 1] = v.x; ys[#ys + 1] = v.y; pts[#pts + 1] = v end
  if #pts < QUORUM then return nil end
  local mx, my = Median(xs), Median(ys)
  -- le groupe d'accord : les points proches de la médiane ; la valeur finale ne vient que de lui
  local cx, cy = {}, {}
  for _, v in ipairs(pts) do
    if math.abs(v.x - mx) <= tol and math.abs(v.y - my) <= tol then cx[#cx + 1] = v.x; cy[#cy + 1] = v.y end
  end
  if #cx < QUORUM then return nil end
  return Median(cx), Median(cy), #cx
end

function ns.NetPosition(key)
  if not Enabled() then return nil end
  return Memo("P", key, function() return PointConsensus(Store().P[key], 2) end)
end

local function RatioConsensus(entry)
  if not entry then return nil end
  local rs = {}
  for _, v in pairs(entry) do rs[#rs + 1] = v.r end
  if #rs < QUORUM then return nil end
  return Median(rs), #rs
end

function ns.NetLeg(legKey)
  if Enabled() then return Memo("L", legKey, function() return RatioConsensus(Store().L[legKey]) end) end
end
function ns.NetRugged(zone)
  if Enabled() then return Memo("R", zone, function() return RatioConsensus(Store().R[zone]) end) end
end

-- Passage : 2 joueurs suffisent (donnée peu risquée), à moins de 3 unités
function ns.NetPass(key)
  if not Enabled() then return nil end
  local entry = Store().W[key]
  if not entry then return nil end
  local xs, ys, m, n = {}, {}, nil, 0
  for _, v in pairs(entry) do xs[#xs + 1] = v.x; ys[#ys + 1] = v.y; m = m or v.m; n = n + 1 end
  if n < 2 then return nil end
  local mx, my = Median(xs), Median(ys)
  local close = 0
  for _, v in pairs(entry) do if math.abs(v.x - mx) <= 3 and math.abs(v.y - my) <= 3 then close = close + 1 end end
  if close < 2 then return nil end
  return { x = mx, y = my, m = m }
end

-- Raccourcis confirmés par au moins QUORUM joueurs : temps médian, départ médian
function ns.NetShortcuts()
  local out = {}
  if not Enabled() then return out end
  for key, entry in pairs(Store().S) do
    local mins, xs, ys, m = {}, {}, {}, nil
    for _, v in pairs(entry) do mins[#mins + 1] = v.min; xs[#xs + 1] = v.x; ys[#ys + 1] = v.y; m = m or v.m end
    if #mins >= QUORUM then out[key] = { min = Median(mins), x = Median(xs), y = Median(ys), m = m } end
  end
  return out
end

function ns.NetStatus()
  local heard = 0
  for _ in pairs(ns.net.heard) do heard = heard + 1 end
  local keys = 0
  for _, kind in pairs(Store()) do for _ in pairs(kind) do keys = keys + 1 end end
  return { enabled = Enabled(), joined = channelId ~= nil, heard = heard, received = ns.net.received,
    sent = ns.net.sent, keys = keys }
end

---------------------------------------------------------------- canal
-- Le canal est masqué des fenêtres de discussion et ses annonces sont filtrées.
local function HideChannel()
  if ChatFrame_RemoveChannel then
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
      local cf = _G["ChatFrame" .. i]
      if cf then pcall(ChatFrame_RemoveChannel, cf, CHANNEL) end
    end
  end
end

local function Join()
  if not Enabled() or not JoinTemporaryChannel then return end
  pcall(JoinTemporaryChannel, CHANNEL)
  C_Timer.After(2, function()
    local id = GetChannelName and GetChannelName(CHANNEL)
    if id and id > 0 then channelId = id; HideChannel() end
  end)
end

function ns.SetShare(on)
  Dirty()
  FogbreakerDB.share = on and true or false
  if on then
    Join()
  else
    if channelId and LeaveChannelByName then pcall(LeaveChannelByName, CHANNEL) end
    channelId = nil
  end
end

if ChatFrame_AddMessageEventFilter then
  local needle = CHANNEL:lower()
  local function filter(_, _, _, _, _, chanString, _, _, _, _, baseName)
    for _, s in ipairs({ chanString, baseName }) do
      if s and tostring(s):lower():find(needle, 1, true) then return true end
    end
  end
  ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE", filter)
  ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE_USER", filter)
  ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", filter)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, event, prefix, text, _, sender)
  if event == "CHAT_MSG_ADDON" and prefix == PREFIX then pcall(ns.Receive, text, sender) end
end)

ns.On("LOGIN", function()
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
  -- après les canaux habituels (Général, Commerce…), pour ne pas décaler leurs numéros
  C_Timer.After(15, Join)
  if C_Timer.NewTicker then C_Timer.NewTicker(SEND_EVERY, function() pcall(Send) end) end
end)

-- une découverte part en priorité
ns.On("DISCOVERY", function(it)
  local p = FogbreakerDB.pos and FogbreakerDB.pos[it.key]
  if p and p.x then ns.ShareSoon(string.format("P,%s,%.1f,%.1f", tostring(it.key), p.x, p.y)) end
end)

---------------------------------------------------------------- statistiques (onglet Données)
local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

function ns.DataStats()
  local db = FogbreakerDB
  local d = { auto = 0, manual = 0 }
  for _, p in pairs(db.pos or {}) do
    if p.src == "auto" then d.auto = d.auto + 1 elseif p.src ~= "import" then d.manual = d.manual + 1 end
  end
  d.passes = count(db.passes)
  d.legs, d.rugged = 0, 0
  for _, s in pairs(db.legs or {}) do if not s.imported then d.legs = d.legs + 1 end end
  for _, s in pairs(db.rugged or {}) do if not s.imported then d.rugged = d.rugged + 1 end end
  local tm = db.times or {}
  d.flights, d.crossings = count(tm.fly), count(tm.cross)

  local store = Store()
  local function kind(k, test)
    local r = { total = 0, kept = 0 }
    for key in pairs(store[k]) do
      r.total = r.total + 1
      if test(key) then r.kept = r.kept + 1 end
    end
    return r
  end
  local was = db.share
  db.share = true          -- compter ce qui serait retenu, même partage coupé
  d.netP = kind("P", function(k) return ns.NetPosition(k) ~= nil end)
  d.netL = kind("L", function(k) return ns.NetLeg(k) ~= nil end)
  d.netR = kind("R", function(k) return ns.NetRugged(k) ~= nil end)
  d.netW = kind("W", function(k) return ns.NetPass(k) ~= nil end)
  db.share = was
  d.netTotal = d.netP.total + d.netL.total + d.netR.total + d.netW.total
  d.netKept = d.netP.kept + d.netL.kept + d.netR.kept + d.netW.kept
  return d
end

-- Ce que le réseau t'a appris (seulement les données confirmées), pour l'export :
-- tu peux ainsi faire remonter au développeur les relevés des joueurs croisés sur le canal.
function ns.NetConsensus()
  local out = { P = {}, W = {}, L = {}, R = {} }
  if not FogbreakerDB or not FogbreakerDB.net then return out end
  local was = FogbreakerDB.share
  FogbreakerDB.share = true
  local st = Store()
  for k in pairs(st.P) do local x, y, n = ns.NetPosition(k); if x then out.P[k] = { x = x, y = y, n = n } end end
  for k in pairs(st.W) do local w = ns.NetPass(k); if w then out.W[k] = w end end
  for k in pairs(st.L) do local r, n = ns.NetLeg(k); if r then out.L[k] = { r = r, n = n } end end
  for k in pairs(st.R) do local r, n = ns.NetRugged(k); if r then out.R[k] = { r = r, n = n } end end
  FogbreakerDB.share = was
  return out
end

-- Tout ce qui a été reçu, même non confirmé (un seul ami, par exemple), pour l'export vers le
-- développeur : il fait le tri avant de l'intégrer à la base. Un joueur = une empreinte, jamais un nom.
function ns.NetRawLines()
  local out = {}
  local net = FogbreakerDB.net
  if not net then return out end
  local function each(kind, fn)
    for key, bySender in pairs(net[kind] or {}) do
      if type(bySender) == "table" then
        for sender, v in pairs(bySender) do if type(v) == "table" then fn(key, sender, v) end end
      end
    end
  end
  each("P", function(k, s, v) out[#out + 1] = string.format("XP;%s;%.1f;%.1f;%s", tostring(k), v.x, v.y, tostring(s)) end)
  each("W", function(k, s, v) out[#out + 1] = string.format("XW;%s;%s;%.1f;%.1f;%s", k, tostring(v.m or 0), v.x, v.y, tostring(s)) end)
  each("L", function(k, s, v) out[#out + 1] = string.format("XL;%s;%.3f;%s", k, v.r, tostring(s)) end)
  each("R", function(k, s, v) out[#out + 1] = string.format("XR;%s;%.3f;%s", k, v.r, tostring(s)) end)
  each("S", function(k, s, v) out[#out + 1] = string.format("XS;%s;%.2f;%s;%s;%s;%s", k, v.min, tostring(v.m or 0), tostring(v.x), tostring(v.y), tostring(s)) end)
  for key, buckets in pairs(net.T or {}) do
    for _, b in pairs(buckets) do
      for s, v in pairs(b) do out[#out + 1] = string.format("XT;%s;%s;%.1f;%.1f;%s", tostring(key), tostring(v.m), v.x, v.y, tostring(s)) end
    end
  end
  for m, cells in pairs(net.D or {}) do
    for id, e in pairs(cells) do
      for s, v in pairs(e) do out[#out + 1] = string.format("XD;%s;%s;%d;%d;%d;%s", tostring(m), tostring(id), v.d, v.c, v.lv, tostring(s)) end
    end
  end
  table.sort(out)
  return out
end

function ns.ClearReceived()
  Dirty()
  FogbreakerDB.net = nil
  ns.net.heard = {}
  ns.net.received = 0
end

ns.Hash = Hash
ns.SyncSend = Send
