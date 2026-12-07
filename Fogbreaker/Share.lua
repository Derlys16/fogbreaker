-- Fogbreaker - export / import des relevés
-- Positions relevées (auto, corrections), passages entre zones et noms de vols appris,
-- sous forme de texte à copier : pour les partager, ou pour enrichir la base de l'addon.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage

local HEADER = "FOGBREAKER 1"
local function Clean(s) return (tostring(s or ""):gsub("[;\n]", ",")) end

function ns.ExportText()
  local db = FogbreakerDB
  local lines = { HEADER }
  local keys = {}
  for k in pairs(db.pos or {}) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  for _, k in ipairs(keys) do
    local p = db.pos[k]
    if p.src ~= "import" then   -- on ne réexporte pas ce qu'on a importé
      lines[#lines + 1] = table.concat({ "P", Clean(k), Clean(p.zone), Clean(p.m), p.x, p.y, Clean(p.src or "manual"), Clean(p.name) }, ";")
    end
  end
  local pk = {}
  for k in pairs(db.passes or {}) do pk[#pk + 1] = k end
  table.sort(pk)
  for _, k in ipairs(pk) do
    local w = db.passes[k]
    lines[#lines + 1] = table.concat({ "W", Clean(k), Clean(w.m), w.x, w.y }, ";")
  end
  for k, v in pairs(db.fpNames or {}) do lines[#lines + 1] = table.concat({ "F", Clean(k), Clean(v) }, ";") end
  -- points d'entrée des sous-zones (là où la découverte s'est déclenchée)
  for k, list in pairs(db.entries or {}) do
    for _, e in ipairs(list) do lines[#lines + 1] = table.concat({ "T", Clean(k), Clean(e.m), string.format("%.1f", e.x), string.format("%.1f", e.y) }, ";") end
  end
  -- dangers relevés (morts, combats difficiles)
  for m, t in pairs(db.danger or {}) do
    for id, c in pairs(t) do lines[#lines + 1] = table.concat({ "D", m, id, c.d, c.c, c.lv }, ";") end
  end
  -- raccourcis appris
  for k, s in pairs(db.shortcuts or {}) do
    if s.n and s.n > 0 and not s.imported then
      lines[#lines + 1] = table.concat({ "C", Clean(k), Clean(s.m), s.x or "", s.y or "", string.format("%.2f", s.sum / s.n), s.n }, ";")
    end
  end
  -- relief appris : détours mesurés entre sous-zones, et moyenne par zone
  for k, s in pairs(db.legs or {}) do
    if not s.imported and s.n > 0 then lines[#lines + 1] = table.concat({ "L", Clean(k), Clean(s.zone), string.format("%.3f", s.sum / s.n), s.n }, ";") end
  end
  for z, s in pairs(db.rugged or {}) do
    if not s.imported and s.n > 0 then lines[#lines + 1] = table.concat({ "R", Clean(z), string.format("%.3f", s.sum / s.n), s.n }, ";") end
  end
  -- ce que le réseau t'a appris (confirmé par plusieurs joueurs) : tu le fais remonter aussi
  local nnet = 0
  if ns.NetConsensus then
    local net = ns.NetConsensus()
    local function sorted(t) local o = {} for k in pairs(t) do o[#o + 1] = k end table.sort(o, function(a, b) return tostring(a) < tostring(b) end) return o end
    for _, k in ipairs(sorted(net.P)) do local v = net.P[k]
      lines[#lines + 1] = table.concat({ "NP", Clean(k), string.format("%.1f", v.x), string.format("%.1f", v.y), v.n or 0 }, ";"); nnet = nnet + 1 end
    for _, k in ipairs(sorted(net.W)) do local v = net.W[k]
      lines[#lines + 1] = table.concat({ "NW", Clean(k), Clean(v.m), string.format("%.1f", v.x), string.format("%.1f", v.y) }, ";"); nnet = nnet + 1 end
    for _, k in ipairs(sorted(net.L)) do local v = net.L[k]
      lines[#lines + 1] = table.concat({ "NL", Clean(k), string.format("%.3f", v.r), v.n or 0 }, ";"); nnet = nnet + 1 end
    for _, k in ipairs(sorted(net.R)) do local v = net.R[k]
      lines[#lines + 1] = table.concat({ "NR", Clean(k), string.format("%.3f", v.r), v.n or 0 }, ";"); nnet = nnet + 1 end
    if ns.NetShortcuts then
      local was = FogbreakerDB.share; FogbreakerDB.share = true
      local sc = ns.NetShortcuts()
      FogbreakerDB.share = was
      for _, k in ipairs(sorted(sc)) do local v = sc[k]
        lines[#lines + 1] = table.concat({ "NC", Clean(k), string.format("%.2f", v.min), Clean(v.m), v.x or "", v.y or "" }, ";"); nnet = nnet + 1 end
    end
  end
  -- et tout le brut reçu, même non confirmé (le développeur trie)
  local nraw = 0
  if ns.NetRawLines then
    for _, l in ipairs(ns.NetRawLines()) do lines[#lines + 1] = l; nraw = nraw + 1 end
  end
  return table.concat(lines, "\n"), #keys, #pk, nnet + nraw
end

---------------------------------------------------------------- contribution
-- Seulement ce que la base livrée avec l'addon n'a pas encore : un texte court à envoyer, qui
-- profitera à tout le monde dès l'installation (autres royaumes et autre faction compris).
ns.CONTRIB_URL = "github.com/Derlys16/fogbreaker/issues"
ns.CONTRIB_LINK = "https://github.com/Derlys16/fogbreaker/issues/new?template=share-data.yml"

-- Un addon ne peut pas ouvrir le navigateur : on montre le lien, déjà sélectionné, prêt à copier
function ns.ShowLink(url)
  if not (StaticPopupDialogs and StaticPopup_Show) then ns.Print(url) return end
  StaticPopupDialogs["FOGBREAKER_LINK"] = StaticPopupDialogs["FOGBREAKER_LINK"] or {
    text = "", button1 = CLOSE or "OK", hasEditBox = true, editBoxWidth = 360,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    OnShow = function(self, data)
      local eb = self.editBox or self.EditBox
      if eb then eb:SetText(data or ""); eb:HighlightText(); eb:SetFocus() end
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
  }
  StaticPopupDialogs["FOGBREAKER_LINK"].text = T("Ctrl+C pour copier le lien, puis colle-le dans ton navigateur.")
  StaticPopup_Show("FOGBREAKER_LINK", nil, nil, url)
end

local function ContributionCore()
  local db, B = FogbreakerDB, ns.BASE or {}
  -- n : tes relevés à toi (ce que compte le bouton). netN : ce que le partage t'a appris, envoyé en
  -- plus mais pas compté (sinon le nombre monte tout seul, même sans bouger)
  local lines, zones, n, netN = { HEADER .. " CONTRIB v" .. tostring(ns.VERSION) }, {}, 0, 0
  local function add(line, zone)
    lines[#lines + 1] = line; n = n + 1
    if zone then zones[zone] = (zones[zone] or 0) + 1 end
  end
  local netLines = {}
  local function addNet(line) netLines[#netLines + 1] = line; netN = netN + 1 end
  local function fromKey(k) return type(k) == "string" and k:match("^(.-)>") or nil end
  -- tes corrections de position
  for k, p in pairs(db.pos or {}) do
    if p.src == "manual" then
      add(table.concat({ "P", Clean(k), Clean(p.zone), Clean(p.m), p.x, p.y, "manual", Clean(p.name) }, ";"), p.zone)
    end
  end
  -- points d'entrée absents de la base (ou loin de celui qu'elle connaît)
  for k, list in pairs(db.entries or {}) do
    local known = {}
    if B.entries and B.entries[k] then known[#known + 1] = B.entries[k] end
    for _, p in ipairs((B.entriesMore and B.entriesMore[k]) or {}) do known[#known + 1] = p end
    for _, e in ipairs(list) do
      local inBase = false
      for _, sd in ipairs(known) do
        if sd[1] == e.m and math.abs(sd[2] - e.x) <= 4 and math.abs(sd[3] - e.y) <= 4 then inBase = true end
      end
      if not inBase then
        add(table.concat({ "T", Clean(k), Clean(e.m), string.format("%.1f", e.x), string.format("%.1f", e.y) }, ";"),
          ns.ZoneOfMap and ns.ZoneOfMap(e.m))
      end
    end
  end
  for k, s in pairs(db.legs or {}) do
    if not s.imported and (s.n or 0) > 0 and not (B.legs and B.legs[k]) then
      add(table.concat({ "L", Clean(k), Clean(s.zone), string.format("%.3f", s.sum / s.n), s.n }, ";"), s.zone)
    end
  end
  for z, s in pairs(db.rugged or {}) do
    if not s.imported and (s.n or 0) > 0 and not (B.rugged and B.rugged[z]) then
      add(table.concat({ "R", Clean(z), string.format("%.3f", s.sum / s.n), s.n }, ";"), z)
    end
  end
  for k, w in pairs(db.passes or {}) do
    if not (B.passes and B.passes[k]) then
      add(table.concat({ "W", Clean(k), Clean(w.m), w.x, w.y }, ";"), fromKey(k))
    end
  end
  for k, s in pairs(db.shortcuts or {}) do
    if s.n and s.n > 0 and not s.imported and not (B.shortcuts and B.shortcuts[k]) then
      add(table.concat({ "C", Clean(k), Clean(s.m), s.x or "", s.y or "", string.format("%.2f", s.sum / s.n), s.n }, ";"), fromKey(k))
    end
  end
  for m, t in pairs(db.danger or {}) do
    for id, c in pairs(t) do
      local b = B.dangers and B.dangers[m] and B.dangers[m][id]
      if not (b and b.d >= c.d and b.c >= c.c) then
        add(table.concat({ "D", m, id, c.d, c.c, c.lv }, ";"), ns.ZoneOfMap and ns.ZoneOfMap(m))
      end
    end
  end
  -- ce que les autres joueurs t'ont appris et que la base n'a pas : tu le fais remonter
  if ns.NetConsensus then
    local net = ns.NetConsensus()
    for k, v in pairs(net.W or {}) do
      if not (B.passes and B.passes[k]) and not (db.passes and db.passes[k]) then
        addNet(table.concat({ "NW", Clean(k), Clean(v.m), string.format("%.1f", v.x), string.format("%.1f", v.y) }, ";"))
      end
    end
    for k, v in pairs(net.L or {}) do
      if not (B.legs and B.legs[k]) and not (db.legs and db.legs[k]) then
        addNet(table.concat({ "NL", Clean(k), string.format("%.3f", v.r), v.n or 0 }, ";"))
      end
    end
    for k, v in pairs(net.R or {}) do
      if not (B.rugged and B.rugged[k]) and not (db.rugged and db.rugged[k]) then
        addNet(table.concat({ "NR", Clean(k), string.format("%.3f", v.r), v.n or 0 }, ";"))
      end
    end
  end
  table.sort(lines, function(a, b)
    if a:find("^FOGBREAKER") then return true elseif b:find("^FOGBREAKER") then return false end
    return a < b
  end)
  table.sort(netLines)
  for _, l in ipairs(netLines) do lines[#lines + 1] = l end
  local list = {}
  for z, c in pairs(zones) do list[#list + 1] = { zone = z, n = c } end
  table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.zone < b.zone end)
  return { text = table.concat(lines, "\n"), n = n, net = netN, zones = list, byZone = zones }
end

-- Remerciements : on choisit parmi ses propres personnages (pas de texte libre). Le personnage
-- principal est proposé d'abord : le plus haut niveau, puis le plus joué, puis le plus avancé.
function ns.CreditChars()
  local list = {}
  for _, c in pairs(FogbreakerDB.chars or {}) do if c.name then list[#list + 1] = c end end
  table.sort(list, function(a, b)
    if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
    if (a.played or 0) ~= (b.played or 0) then return (a.played or 0) > (b.played or 0) end
    if (a.zones or 0) ~= (b.zones or 0) then return (a.zones or 0) > (b.zones or 0) end
    return a.name < b.name
  end)
  if #list == 0 and UnitName then list[1] = { name = UnitName("player") } end
  return list
end
-- Nom affiché : le nom complet quand le jeu le donne (« Gros Pépère »), sinon le prénom
local function Label(c) return c.full or c.name end
ns.CharLabel = Label
function ns.MainChar() local c = ns.CreditChars()[1]; return c and Label(c) end
local function FindChar(name)
  if not name then return nil end
  local low = tostring(name):lower()
  for i, c in ipairs(ns.CreditChars()) do
    if Label(c):lower() == low or c.name:lower() == low then return c, i end
  end
end
ns.FindCreditChar = FindChar

-- Choix gardé d'une fois sur l'autre ; un nom qui n'est plus un de tes personnages revient au principal
function ns.CreditSettings()
  local db = FogbreakerDB
  db.credit = db.credit or {}
  local c = FindChar(db.credit.name)
  -- toujours le nom complet (un choix fait avant la 1.0.43 gardait le seul prénom)
  db.credit.name = c and Label(c) or ns.MainChar() or ""
  return db.credit
end
-- Renvoie faux si le nom n'est pas un de tes personnages
function ns.SetCredit(on, name)
  local cr = ns.CreditSettings()
  if name then
    local c = FindChar(name)
    if not c then return false end
    cr.name = Label(c)
  end
  cr.on = on and true or false
  return true
end
-- Le texte à envoyer, avec ton nom en deuxième ligne si tu veux être remercié
-- Empreinte du texte (dernière ligne « CHECK; ») : un texte coupé au copier-coller ou modifié à
-- la main est refusé par l'intégration automatique (tools/integrate.py fait le même calcul).
-- Deux hachages 32 bits sur les octets des lignes non vides, jointes par des retours à la ligne.
-- Ce n'est pas une signature : c'est un garde-fou contre les erreurs, pas contre la triche.
function ns.Fingerprint(text)
  local parts = {}
  for line in text:gmatch("[^\n]+") do
    line = line:match("^%s*(.-)%s*$")
    if line ~= "" then parts[#parts + 1] = line end
  end
  local s = "FB1\n" .. table.concat(parts, "\n")
  local h1, h2 = 5381, 52711
  for i = 1, #s do
    local b = s:byte(i)
    h1 = (h1 * 33 + b) % 4294967296
    h2 = (h2 * 31 + b * 7 + 1) % 4294967296
  end
  return string.format("%08x%08x", h1, h2)
end

function ns.ContributionWithCredit()
  local text = ns.Contribution().text
  local cr = ns.CreditSettings()
  if cr.on and cr.name and cr.name ~= "" then
    text = text:gsub("^([^\n]*)", "%1\nCREDIT;" .. cr.name:gsub("%%", "%%%%"), 1)
  end
  return text .. "\nCHECK;" .. ns.Fingerprint(text)
end

function ns.Contribution()
  if ns.Cached then return ns.Cached("contrib", "all", 30, ContributionCore) end
  return ContributionCore()
end

-- Les zones où tu apportes le plus, en clair : « Silithus, Féralas, Tanaris »
function ns.ContributionZones(max)
  local out = {}
  for i, z in ipairs(ns.Contribution().zones) do
    if i > (max or 3) then break end
    out[#out + 1] = ns.ZoneDisplayName and ns.ZoneDisplayName(z.zone) or z.zone
  end
  return table.concat(out, ", ")
end

-- Fin d'une zone encore mal connue de la base : on le dit une fois, sans insister
ns.On("COMPLETE", function(a)
  local db = FogbreakerDB
  if db.contribHints == false then return end
  local zone = a and a.data and a.data.name
  if not zone then return end
  db.contribAsked = db.contribAsked or {}
  if db.contribAsked[zone] then return end
  local c = ns.Contribution()
  local here = c.byZone[zone] or 0
  if here < 3 then return end
  db.contribAsked[zone] = true
  ns.Print(string.format(T("tu viens de relever %s, encore peu connue de la base (%d relevé(s) nouveaux). Envoie-les pour tout le monde : onglet Données, bouton Contribuer, ou /fog contribuer. (/fog contribuer off pour ne plus voir ce message)"),
    ns.ZoneDisplayName and ns.ZoneDisplayName(zone) or zone, here))
end)

-- Renvoie le nombre de positions, de passages et de noms ajoutés. N'écrase jamais tes propres relevés.
function ns.ImportText(text)
  local db = FogbreakerDB
  db.pos = db.pos or {}; db.passes = db.passes or {}; db.fpNames = db.fpNames or {}
  if not text or not text:find(HEADER, 1, true) then return nil end
  if ns.Invalidate then ns.Invalidate() end
  local np, nw, nf = 0, 0, 0
  for line in text:gmatch("[^\n]+") do
    local f = {}
    for part in (line .. ";"):gmatch("([^;]*);") do f[#f + 1] = part end
    if f[1] == "P" and #f >= 6 then
      local key = tonumber(f[2]) or f[2]
      local x, y = tonumber(f[5]), tonumber(f[6])
      local old = db.pos[key]
      if x and y and not (old and old.src ~= "import") then
        db.pos[key] = { m = tonumber(f[4]), x = x, y = y, src = "import", zone = f[3], name = f[8] }
        np = np + 1
      end
    elseif f[1] == "W" and #f >= 5 then
      local x, y = tonumber(f[4]), tonumber(f[5])
      if x and y and not db.passes[f[2]] then
        db.passes[f[2]] = { m = tonumber(f[3]), x = x, y = y }
        nw = nw + 1
      end
    elseif f[1] == "C" and #f >= 7 then
      db.shortcuts = db.shortcuts or {}
      local mn, n = tonumber(f[6]), tonumber(f[7])
      if mn and n and not db.shortcuts[f[2]] then
        db.shortcuts[f[2]] = { sum = mn * n, n = n, m = tonumber(f[3]), x = tonumber(f[4]), y = tonumber(f[5]), imported = true }
      end
    elseif f[1] == "L" and #f >= 5 then
      db.legs = db.legs or {}
      local r, n = tonumber(f[4]), tonumber(f[5])
      if r and n and not db.legs[f[2]] then db.legs[f[2]] = { sum = r * n, n = n, zone = f[3], imported = true } end
    elseif f[1] == "R" and #f >= 4 then
      db.rugged = db.rugged or {}
      local r, n = tonumber(f[3]), tonumber(f[4])
      if r and n and not db.rugged[f[2]] then db.rugged[f[2]] = { sum = r * n, n = n, imported = true } end
    elseif f[1] == "NP" and #f >= 4 then
      local key = tonumber(f[2]) or f[2]
      local x, y = tonumber(f[3]), tonumber(f[4])
      if x and y and not db.pos[key] then
        db.pos[key] = { x = x, y = y, src = "import" }
        np = np + 1
      end
    elseif f[1] == "NW" and #f >= 5 then
      local x, y = tonumber(f[4]), tonumber(f[5])
      if x and y and not db.passes[f[2]] then db.passes[f[2]] = { m = tonumber(f[3]), x = x, y = y }; nw = nw + 1 end
    elseif (f[1] == "NL" or f[1] == "NR") and #f >= 3 then
      local t = f[1] == "NL" and "legs" or "rugged"
      db[t] = db[t] or {}
      local r = tonumber(f[3])
      if r and not db[t][f[2]] then db[t][f[2]] = { sum = r, n = 1, imported = true } end
    elseif f[1] == "NC" and #f >= 3 then
      db.shortcuts = db.shortcuts or {}
      local mn = tonumber(f[3])
      if mn and not db.shortcuts[f[2]] then
        db.shortcuts[f[2]] = { sum = mn, n = 1, m = tonumber(f[4]), x = tonumber(f[5]), y = tonumber(f[6]), imported = true }
      end
    elseif f[1] == "D" and #f >= 6 then
      local m, id = tonumber(f[2]), tonumber(f[3])
      if m and id then
        db.danger = db.danger or {}; db.danger[m] = db.danger[m] or {}
        if not db.danger[m][id] then db.danger[m][id] = { d = tonumber(f[4]) or 0, c = tonumber(f[5]) or 0, lv = tonumber(f[6]) or 60 } end
      end
    elseif f[1] == "T" and #f >= 5 then
      local x, y, m = tonumber(f[4]), tonumber(f[5]), tonumber(f[3])
      if x and y and m and ns.AddEntry then ns.AddEntry(tonumber(f[2]) or f[2], m, x, y) end
    elseif f[1] == "F" and #f >= 3 then
      if not db.fpNames[f[2]] then db.fpNames[f[2]] = f[3]; nf = nf + 1 end
    end
  end
  return np, nw, nf
end

---------------------------------------------------------------- fenêtre
local frame
local function Frame()
  if frame then return frame end
  local f = CreateFrame("Frame", "FogbreakerShare", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  f:SetSize(460, 380); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
  f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
  -- même carnet que la fenêtre principale
  if f.SetBackdrop then
    f:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(0.72, 0.55, 0.3, 1) end
  end
  local page = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  page:SetPoint("TOPLEFT", 4, -4); page:SetPoint("BOTTOMRIGHT", -4, 4)
  page:SetTexture("Interface\\AddOns\\Fogbreaker\\Media\\journal\\page")
  tinsert(UISpecialFrames, "FogbreakerShare")
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  f.title:SetPoint("TOPLEFT", 20, -16)
  if ns.JournalTitle then ns.JournalTitle(f.title, 18) end
  f.help = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.help:SetPoint("TOPLEFT", 20, -40); f.help:SetPoint("RIGHT", -20, 0); f.help:SetJustifyH("LEFT")

  local ok, sf = pcall(CreateFrame, "ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  if not ok then sf = CreateFrame("ScrollFrame", nil, f) end
  -- sous l'explication, quelle que soit sa longueur (elle prend 2 à 5 lignes selon la langue)
  sf:SetPoint("TOPLEFT", f.help, "BOTTOMLEFT", 0, -10); sf:SetPoint("BOTTOMRIGHT", ok and -40 or -20, 78)
  local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetColorTexture(0, 0, 0, 0.5)
  bg:SetPoint("TOPLEFT", sf, -4, 4); bg:SetPoint("BOTTOMRIGHT", sf, 4, -4)
  local eb = CreateFrame("EditBox", nil, sf)
  eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetFontObject(ChatFontNormal)
  eb:SetWidth(390); eb:SetMaxLetters(0)
  eb:SetScript("OnEscapePressed", function() f:Hide() end)
  sf:SetScrollChild(eb)
  f.edit = eb

  -- remerciements : ton nom dans l'onglet Notes et sur la page CurseForge, seulement si tu le veux
  f.credit = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
  f.credit:SetSize(22, 22); f.credit:SetPoint("BOTTOMLEFT", 18, 46)
  f.creditText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.creditText:SetPoint("LEFT", f.credit, "RIGHT", 2, 1)
  -- sélecteur parmi tes personnages : ‹ Nom ›
  local function Arrow(label)
    local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    b:SetSize(22, 20); b:SetText(label)
    return b
  end
  f.creditPrev = Arrow("<"); f.creditPrev:SetPoint("LEFT", f.creditText, "RIGHT", 8, 0)
  f.creditWho = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.creditWho:SetWidth(130); f.creditWho:SetPoint("LEFT", f.creditPrev, "RIGHT", 4, 0); f.creditWho:SetJustifyH("CENTER")
  f.creditNext = Arrow(">"); f.creditNext:SetPoint("LEFT", f.creditWho, "RIGHT", 4, 0)
  f.credit:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(T("Remerciements"))
    GameTooltip:AddLine(T("Coché, ton nom est joint à ta contribution : il apparaîtra dans l'onglet Notes de l'addon et sur sa page CurseForge. Décoché, tu restes anonyme."), 1, 1, 1, true)
    GameTooltip:Show()
  end)
  f.credit:SetScript("OnLeave", GameTooltip_Hide)

  f.action = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.action:SetSize(150, 22); f.action:SetPoint("BOTTOMLEFT", 20, 18)
  local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  close:SetSize(90, 22); close:SetPoint("BOTTOMRIGHT", -20, 18); close:SetText(T("Fermer"))
  -- le lien du formulaire GitHub, à copier (le jeu ne peut pas ouvrir de page web)
  f.link = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.link:SetSize(150, 22); f.link:SetPoint("RIGHT", close, "LEFT", -6, 0)
  f.link:SetScript("OnClick", function() ns.ShowLink(ns.CONTRIB_LINK) end)
  close:SetScript("OnClick", function() f:Hide() end)
  frame = f
  return f
end

function ns.ShowShare(mode)
  local f = Frame()
  local isContrib = mode == "contrib"
  for _, w in ipairs({ f.credit, f.creditText, f.creditPrev, f.creditWho, f.creditNext, f.link }) do w:SetShown(isContrib) end
  f.link:SetText(T("Lien du formulaire"))
  if isContrib then
    local cr = ns.CreditSettings()
    f.creditText:SetText(T("Me remercier sous le nom :"))
    f.credit:SetChecked(cr.on)
    local function show()
      local c = ns.FindCreditChar(ns.CreditSettings().name) or {}
      local col = c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
      local hex = col and string.format("|cff%02x%02x%02x", col.r * 255, col.g * 255, col.b * 255) or "|cffffd100"
      f.creditWho:SetText(hex .. (c.name and Label(c) or "?") .. "|r")
      local many = #ns.CreditChars() > 1
      f.creditPrev:SetEnabled(many); f.creditNext:SetEnabled(many)
      f.edit:SetText(ns.ContributionWithCredit())
    end
    local function step(d)
      local list = ns.CreditChars()
      local _, i = ns.FindCreditChar(ns.CreditSettings().name)
      i = ((i or 1) - 1 + d) % #list + 1
      ns.SetCredit(f.credit:GetChecked(), Label(list[i]))
      show()
    end
    f.credit:SetScript("OnClick", function(self) ns.SetCredit(self:GetChecked()); show() end)
    f.creditPrev:SetScript("OnClick", function() step(-1) end)
    f.creditNext:SetScript("OnClick", function() step(1) end)
    show()
  end
  if mode == "contrib" then
    local c = ns.Contribution()
    f.title:SetText(T("Contribuer à la base"))
    local extra = (c.net or 0) > 0 and (" " .. string.format(T("(+ %d donnée(s) apprise(s) des autres joueurs, jointes en bonus.)"), c.net)) or ""
    if c.n == 0 then
      f.help:SetText(T("Rien de nouveau pour la base pour l'instant : tout ce que tu as relevé y est déjà. Merci !") .. extra)
    else
      f.help:SetText(string.format(T("%d relevé(s) que la base n'a pas encore (%s). Ctrl+C pour copier, puis colle-le sur %s (« Partager mes relevés ») ou envoie-le à Derlys16. Ils seront dans la prochaine version, pour tout le monde."),
        c.n, ns.ContributionZones(3), ns.CONTRIB_URL) .. extra)
    end
    f.edit:SetText(ns.ContributionWithCredit())
    f.action:SetText(T("Tout sélectionner"))
    f.action:SetScript("OnClick", function() f.edit:SetFocus(); f.edit:HighlightText() end)
  elseif mode == "import" then
    f.title:SetText(T("Importer des relevés"))
    f.help:SetText(T("Colle ici un texte exporté (Ctrl+V), puis clique sur Importer. Tes propres relevés ne sont jamais écrasés."))
    f.edit:SetText("")
    f.action:SetText(T("Importer"))
    f.action:SetScript("OnClick", function()
      local np, nw, nf = ns.ImportText(f.edit:GetText())
      if not np then ns.Print(T("texte non reconnu : il doit commencer par « FOGBREAKER 1 ».")) return end
      ns.Print(string.format(T("import : %d position(s), %d passage(s), %d nom(s) de vol ajoutés."), np, nw, nf))
      f:Hide()
      ns.Update(ns.placed)
    end)
  else
    local text, np, nw, nnet = ns.ExportText()
    f.title:SetText(T("Exporter mes relevés"))
    f.help:SetText(string.format(T("%d position(s), %d passage(s), et %d donnée(s) confirmée(s) reçue(s) des autres joueurs. Ctrl+C pour copier, puis envoie le texte au développeur : il l'intègre à l'addon pour tout le monde."), np, nw, nnet))
    f.edit:SetText(text)
    f.action:SetText(T("Tout sélectionner"))
    f.action:SetScript("OnClick", function() f.edit:SetFocus(); f.edit:HighlightText() end)
  end
  f:Show()
  if mode ~= "import" then f.edit:SetFocus(); f.edit:HighlightText() else f.edit:SetFocus() end
end
