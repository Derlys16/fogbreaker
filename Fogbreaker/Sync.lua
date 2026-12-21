-- Fogbreaker - partage automatique entre joueurs
-- Un canal discret, commun à tous les utilisateurs de l'addon (même royaume, même faction).
-- On y diffuse ses propres relevés par petits paquets ; on écoute ceux des autres.
-- Chaque donnée reçue a une confiance pondérée par le crédit de ceux qui l'envoient (voir plus bas).
-- Les noms des joueurs ne sont jamais conservés : seulement une empreinte pour les compter.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage

local PREFIX = "Fogbrk1"
local CHANNEL = "FogbreakerData"
local SEND_EVERY = 20           -- s entre deux paquets
local MAX_LEN = 240             -- octets par message (limite du jeu : 255)
local USE, RELAY = 0.5, 0.75  -- confiance pour utiliser / relayer une donnée reçue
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

---------------------------------------------------------------- travail lourd étalé
-- Préparer les paquets (tes chemins, le consensus de tout ce qui a été reçu) créait plus de
-- 30 Mo et figeait le jeu d'un coup. Ce travail tourne maintenant en tâche de fond, quelques
-- millisecondes par image ; les paquets utilisent la dernière version prête.
-- Sans minuteur (tests), il se fait d'un coup, comme avant.
local SLICE_MS = 4
local job = { co = nil, start = 0, sync = false }
function ns.Slice()
  if job.co and not job.sync and debugprofilestop and coroutine.running() == job.co
    and debugprofilestop() - job.start > SLICE_MS then
    coroutine.yield()
  end
end
local function StepJob()
  if not job.co then return end
  job.start = debugprofilestop and debugprofilestop() or 0
  local ok, err = coroutine.resume(job.co)
  if not ok then
    -- tâche de fond impossible sur ce client : on revient au calcul d'un coup
    job.co, job.sync, ns.sliceError = nil, true, tostring(err)
  elseif coroutine.status(job.co) == "dead" then
    job.co = nil
  end
end
local function StartJob(fn)
  if job.co then return end
  if job.sync or not (C_Timer and C_Timer.NewTicker and coroutine and debugprofilestop) then
    fn()
    return
  end
  job.co = coroutine.create(fn)
  StepJob()
end
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(0.05, StepJob) end

---------------------------------------------------------------- ce qu'on diffuse : ses propres relevés
local ownPaths = {}               -- tes chemins prêts à partir (préparés en tâche de fond)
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
  for _, r in ipairs(ownPaths) do out[#out + 1] = r end
  return out
end

-- Relais : on renvoie aussi ce que le réseau a confirmé (confiance de relais, voir plus bas). Les données circulent ainsi de proche en proche, même entre joueurs jamais
-- connectés en même temps. Liste reconstruite au plus toutes les 10 minutes.
local RELAY_EVERY = 600
local relay = { t = nil, list = {} }
local function BuildRelay()
  local now = GetTime and GetTime() or 0
  local out = {}
  if ns.NetConsensus then
    local net = ns.NetConsensus()
    -- on ne relaie que ce qui est assez sûr (deux joueurs, ou un joueur déjà vérifié)
    local function sure(v) return (v.conf or 0) >= RELAY end
    for k, v in pairs(net.P) do if sure(v) then out[#out + 1] = string.format("P,%s,%.1f,%.1f", tostring(k), v.x, v.y) end end
    for k, v in pairs(net.W) do if sure(v) then out[#out + 1] = string.format("W,%s,%s,%.1f,%.1f", k, tostring(v.m or 0), v.x, v.y) end end
    for k, v in pairs(net.L) do if sure(v) then out[#out + 1] = string.format("L,%s,%.2f", (tostring(k):gsub("|", "~")), v.r) end end
    for k, v in pairs(net.R) do if sure(v) then out[#out + 1] = string.format("R,%s,%.2f", k, v.r) end end
  end
  if ns.NetShortcuts then
    for k, v in pairs(ns.NetShortcuts()) do
      if v.x and (v.conf or 0) >= RELAY then out[#out + 1] = string.format("S,%s,%.1f,%s,%d,%d", k, v.min, tostring(v.m or 0), v.x, v.y) end
    end
  end
  ns.Slice()
  if ns.EntryRelayRecords then for _, r in ipairs(ns.EntryRelayRecords()) do out[#out + 1] = r end end
  ns.Slice()
  if ns.DangerRelayRecords then for _, r in ipairs(ns.DangerRelayRecords()) do out[#out + 1] = r end end
  ns.Slice()
  if ns.PathRelayRecords then for _, r in ipairs(ns.PathRelayRecords()) do out[#out + 1] = r end end
  relay.t, relay.list, relay.v = now, out, ns.netVersion
end

-- Tâche de fond : tes chemins (seule la carte qui a changé est refaite), puis le relais s'il est dû
local function Prepare()
  StartJob(function()
    if ns.PathOwnRecords then ownPaths = ns.PathOwnRecords() end
    local now = GetTime and GetTime() or 0
    if not relay.t or now - relay.t >= RELAY_EVERY then BuildRelay() end
  end)
end
-- la dernière liste prête (la refaire coûte cher : au plus toutes les 10 min)
local function RelayRecords() return relay.list end
-- tâche de fond en cours ?, nombre de chaînes de tes chemins prêtes, taille du relais prêt
function ns.ShareJobState() return job.co ~= nil, #ownPaths, #relay.list end

-- Une nouveauté (découverte) part au prochain envoi
function ns.ShareSoon(record) if record then table.insert(queue, 1, record) end end

local relayCursor, relayTurn = 1, false
local function Pack()
  Prepare()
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
-- Chaque donnée reçue relançait aussitôt les calculs lourds (itinéraire, « Et ensuite ? »,
-- carte) : avec beaucoup de joueurs sur le canal, le jeu se figeait par à-coups et le serveur
-- te ramenait en arrière. Le consensus reste à jour tout de suite ; les calculs lourds suivent
-- au plus toutes les NET_REFRESH secondes (tout de suite là où il n'y a pas de minuteur).
local NET_REFRESH = 15
local netBumpT, netPending = nil, false
local function BumpNet()
  netPending = false
  netBumpT = GetTime and GetTime() or 0
  ns.netVersion = ns.netVersion + 1
end
-- Les calculs lourds sont à refaire (au plus toutes les NET_REFRESH secondes)
local function Touch()
  local now = GetTime and GetTime() or 0
  if not (C_Timer and C_Timer.NewTicker) or not netBumpT or now - netBumpT >= NET_REFRESH then BumpNet()
  else netPending = true end
end
-- Tout le consensus est à refaire (crédit d'un joueur, partage coupé ou rallumé, nettoyage)
local function Dirty() memo = {}; Touch() end
if C_Timer and C_Timer.NewTicker then
  C_Timer.NewTicker(5, function()
    if netPending and (GetTime() - (netBumpT or 0)) >= NET_REFRESH then BumpNet() end
  end)
end
ns.NetDirty = Dirty
local function Memo(tag, key, fn)
  local k = tag .. (Enabled() and "+" or "-") .. tostring(key)
  local m = memo[k]
  if m == nil then m = { fn() }; memo[k] = m end
  return unpack(m)
end

-- Le résultat du consensus pour une donnée : deux valeurs et la confiance
local function Result(kind, key)
  if kind == "P" then local x, y, _, c = ns.NetPosition(key); return x, y, c end
  if kind == "L" then local r, _, c = ns.NetLeg(key); return r, 0, c end
  if kind == "R" then local r, _, c = ns.NetRugged(key); return r, 0, c end
  if kind == "W" then local w = ns.NetPass(key); if w then return w.x, w.y, w.conf end return nil end
end
local TOLERANCE = { P = 0.3, W = 0.3, L = 0.03, R = 0.03 }

-- Les joueurs renvoient sans cesse les mêmes relevés. Les calculs lourds ne sont relancés que si
-- le résultat du consensus change vraiment, et seulement s'il a déjà servi (sinon, rien n'en dépend).
local function Remember(kind, key, sender, value)
  local store = Store()[kind]
  store[key] = store[key] or {}
  local entry = store[key]
  local old = entry[sender]
  value.t = time and time() or 0
  entry[sender] = value
  if type(old) == "table" and old.x == value.x and old.y == value.y and old.r == value.r
    and old.m == value.m and old.min == value.min then return end
  -- garder au plus MAX_SENDERS empreintes, les plus récentes
  local n, oldestK, oldestT = 0, nil, math.huge
  for s, v in pairs(entry) do
    n = n + 1
    if v.t < oldestT then oldestK, oldestT = s, v.t end
  end
  if n > MAX_SENDERS and oldestK then entry[oldestK] = nil end
  local tol, k = TOLERANCE[kind], kind .. "+" .. tostring(key)
  if not tol then Touch() return end          -- raccourcis : peu nombreux, pas de consensus gardé
  if memo[k] == nil then return end           -- jamais demandé : rien n'en dépend
  local a, b, c = Result(kind, key)           -- l'ancien résultat (gardé en mémoire)
  memo[k] = nil
  local a2, b2, c2 = Result(kind, key)
  if (a == nil) ~= (a2 == nil) or (a and (math.abs(a - a2) > tol or math.abs(b - b2) > tol
    or (c >= RELAY) ~= (c2 >= RELAY))) then Touch() end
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
      local ok, changed = ns.DangerReceive(sender, f[2], f[3], f[4], f[5], f[6])
      if ok then ns.net.received = ns.net.received + 1 end
      if changed then Touch() end
    elseif kind == "T" and ns.EntryReceive then
      local ok, changed = ns.EntryReceive(sender, f[2], f[3], f[4], f[5])
      if ok then ns.net.received = ns.net.received + 1 end
      if changed then Touch() end
    elseif kind == "G" and ns.PathReceive then
      -- le graphe et la carte suivent d'eux-mêmes le nombre de passages (Paths.lua, MapPins.lua)
      if ns.PathReceive(sender, f[2], f[3]) > 0 then ns.net.received = ns.net.received + 1 end
    end
  end
end

-- À la connexion : ce que personne n'a renvoyé depuis longtemps est oublié (la date est remise à
-- jour à chaque réception, un relevé encore partagé ne part donc jamais).
local MAX_AGE = 60 * 86400
function ns.NetExpire()
  local net, now, removed = FogbreakerDB.net, time and time() or 0, 0
  if not net then return 0 end
  for _, kind in ipairs({ "P", "L", "R", "W", "S" }) do
    for key, entry in pairs(net[kind] or {}) do
      for sender, v in pairs(entry) do
        if type(v) == "table" and v.t and now - v.t > MAX_AGE then entry[sender] = nil; removed = removed + 1 end
      end
      if next(entry) == nil then net[kind][key] = nil end
    end
  end
  if removed > 0 then Dirty() end
  return removed
end
ns.On("LOGIN", function() pcall(ns.NetExpire) end)

---------------------------------------------------------------- consensus
---------------------------------------------------------------- confiance pondérée
-- Plus de seuil fixe de joueurs : chaque donnée reçue a une confiance, qui combine le crédit de
-- ceux qui l'ont envoyée (1 - produit des « chances d'erreur »). Le crédit d'un joueur part de
-- 0,5 et évolue quand ton propre jeu vérifie ses données (découverte, passage franchi) : juste,
-- il monte ; faux, il baisse, et un tricheur finit à zéro. Les joueurs restent des empreintes.
--   confiance >= 0,5 (un joueur inconnu suffit) : la donnée sert, là où on n'a rien de mieux ;
--   confiance >= 0,75 (deux joueurs, ou un joueur déjà vérifié) : elle est aussi relayée.
ns.TRUST_USE, ns.TRUST_RELAY = USE, RELAY
ns.repVersion = 0

function ns.SenderWeight(sender)
  local r = FogbreakerDB and FogbreakerDB.rep and FogbreakerDB.rep[sender]
  local ok, bad = r and r.ok or 0, r and r.bad or 0
  if bad >= 3 and ok == 0 then return 0 end
  return (ok + 1) / (ok + bad + 2)
end

function ns.Confidence(senders)
  local p = 1
  for _, sd in ipairs(senders) do p = p * (1 - ns.SenderWeight(sd)) end
  return 1 - p
end

local function Vouch(sender, good)
  FogbreakerDB.rep = FogbreakerDB.rep or {}
  local r = FogbreakerDB.rep[sender] or { ok = 0, bad = 0 }
  if good then r.ok = r.ok + 1 else r.bad = r.bad + 1 end
  FogbreakerDB.rep[sender] = r
  ns.repVersion = ns.repVersion + 1
  Dirty()
end
ns.Vouch = Vouch

-- Ton jeu vérifie : tu viens de découvrir une sous-zone en (x, y)
function ns.VerifyPosition(key, x, y, m)
  if not (FogbreakerDB.net and x) then return end
  for sender, v in pairs((Store().P[key]) or {}) do
    local d = math.max(math.abs(v.x - x), math.abs(v.y - y))
    if d <= 6 then Vouch(sender, true) elseif d > 15 then Vouch(sender, false) end
  end
  -- points d'entrée : un point proche du tien est confirmé (un point loin vient d'ailleurs, pas faux)
  for _, bucket in pairs((FogbreakerDB.net.T and FogbreakerDB.net.T[key]) or {}) do
    for sender, v in pairs(bucket) do
      if (not m or not v.m or v.m == m) and math.abs(v.x - x) <= 4 and math.abs(v.y - y) <= 4 then Vouch(sender, true) end
    end
  end
end

-- Ton jeu vérifie : tu viens de franchir le passage `key` en (x, y)
function ns.VerifyPass(key, x, y, m)
  if not (FogbreakerDB.net and x) then return end
  for sender, v in pairs((Store().W[key]) or {}) do
    if not (m and v.m and v.m ~= m) then
      local d = math.max(math.abs(v.x - x), math.abs(v.y - y))
      if d <= 6 then Vouch(sender, true) elseif d > 20 then Vouch(sender, false) end
    end
  end
end

-- Groupe de points d'accord (à `tol` près) le plus crédible : médiane, nombre, confiance
-- Appelé très souvent : listes de travail réutilisées, et listes de la médiane pour le seul gagnant.
local cX, cY, cW, cM = {}, {}, {}, {}
local function Cluster(entry, tol)
  if not entry then return nil end
  local n = 0
  for sender, v in pairs(entry) do
    if type(v) == "table" and v.x then
      local w = ns.SenderWeight(sender)
      if w > 0 then n = n + 1; cX[n], cY[n], cW[n], cM[n] = v.x, v.y, w, v.m or false end
    end
  end
  local best, bestConf
  for i = 1, n do
    local x, y, p = cX[i], cY[i], 1
    for j = 1, n do
      if math.abs(cX[j] - x) <= tol and math.abs(cY[j] - y) <= tol then p = p * (1 - cW[j]) end
    end
    if not best or 1 - p > bestConf then best, bestConf = i, 1 - p end
  end
  if not best then return nil end
  local x, y, xs, ys = cX[best], cY[best], {}, {}
  for j = 1, n do
    if math.abs(cX[j] - x) <= tol and math.abs(cY[j] - y) <= tol then xs[#xs + 1] = cX[j]; ys[#ys + 1] = cY[j] end
  end
  return { x = Median(xs), y = Median(ys), n = #xs, conf = bestConf, m = cM[best] or nil }
end
ns.TrustCluster = Cluster

-- Position : le groupe d'accord le plus crédible, s'il atteint la confiance d'usage
local function PointConsensus(entry, tol)
  local c = Cluster(entry, tol)
  if not c or c.conf < USE then return nil end
  return c.x, c.y, c.n, c.conf
end

function ns.NetPosition(key)
  if not Enabled() then return nil end
  return Memo("P", key, function() return PointConsensus(Store().P[key], 2) end)
end

local function RatioConsensus(entry)
  if not entry then return nil end
  local rs, senders = {}, {}
  for sender, v in pairs(entry) do
    if type(v) == "table" and v.r and ns.SenderWeight(sender) > 0 then rs[#rs + 1] = v.r; senders[#senders + 1] = sender end
  end
  if #rs == 0 then return nil end
  local conf = ns.Confidence(senders)
  if conf < USE then return nil end
  return Median(rs), #rs, conf
end

function ns.NetLeg(legKey)
  if Enabled() then return Memo("L", legKey, function() return RatioConsensus(Store().L[legKey]) end) end
end
function ns.NetRugged(zone)
  if Enabled() then return Memo("R", zone, function() return RatioConsensus(Store().R[zone]) end) end
end

-- Passage : le groupe d'accord le plus crédible (à 3 unités près)
function ns.NetPass(key)
  if not Enabled() then return nil end
  return Memo("W", key, function()
    local c = Cluster(Store().W[key], 3)
    if not c or c.conf < USE then return nil end
    return { x = c.x, y = c.y, m = c.m, n = c.n, conf = c.conf }
  end)
end

-- Raccourcis : temps et départ médians, si la confiance d'usage est atteinte
function ns.NetShortcuts()
  local out = {}
  if not Enabled() then return out end
  for key, entry in pairs(Store().S) do
    local mins, xs, ys, m, senders = {}, {}, {}, nil, {}
    for sender, v in pairs(entry) do
      if type(v) == "table" and v.min and ns.SenderWeight(sender) > 0 then
        mins[#mins + 1] = v.min; xs[#xs + 1] = v.x; ys[#ys + 1] = v.y; m = m or v.m; senders[#senders + 1] = sender
      end
    end
    local conf = #senders > 0 and ns.Confidence(senders) or 0
    if conf >= USE then out[key] = { min = Median(mins), x = Median(xs), y = Median(ys), m = m, conf = conf } end
  end
  return out
end

function ns.NetStatus()
  local heard = 0
  for _ in pairs(ns.net.heard) do heard = heard + 1 end
  local keys = 0
  for _, kind in pairs(Store()) do for _ in pairs(kind) do keys = keys + 1 end end
  local trusted, banned = 0, 0
  for sender in pairs(FogbreakerDB.rep or {}) do
    local w = ns.SenderWeight(sender)
    if w >= 0.75 then trusted = trusted + 1 elseif w < 0.34 then banned = banned + 1 end
  end
  return { enabled = Enabled(), joined = channelId ~= nil, heard = heard, received = ns.net.received,
    sent = ns.net.sent, keys = keys, trusted = trusted, banned = banned }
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
  -- partage coupé : on le rallume le temps du calcul, alors sans pause (tâche de fond) au milieu
  if was == false then FogbreakerDB.share = true end
  local slice = was ~= false and ns.Slice or function() end
  local st = Store()
  -- les clés d'abord : des données peuvent arriver pendant une pause
  local function keys(t) local o = {} for k in pairs(t) do o[#o + 1] = k end return o end
  for i, k in ipairs(keys(st.P)) do local x, y, n, c = ns.NetPosition(k); if x then out.P[k] = { x = x, y = y, n = n, conf = c } end; if i % 25 == 0 then slice() end end
  slice()
  for i, k in ipairs(keys(st.W)) do local w = ns.NetPass(k); if w then out.W[k] = w end; if i % 25 == 0 then slice() end end
  slice()
  for i, k in ipairs(keys(st.L)) do local r, n, c = ns.NetLeg(k); if r then out.L[k] = { r = r, n = n, conf = c } end; if i % 25 == 0 then slice() end end
  slice()
  for k in pairs(st.R) do local r, n, c = ns.NetRugged(k); if r then out.R[k] = { r = r, n = n, conf = c } end end
  if was == false then FogbreakerDB.share = false end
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
