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
  f:SetSize(440, 330); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
  f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
  if f.SetBackdrop then
    f:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end
  tinsert(UISpecialFrames, "FogbreakerShare")
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  f.title:SetPoint("TOPLEFT", 20, -18)
  f.help = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.help:SetPoint("TOPLEFT", 20, -40); f.help:SetPoint("RIGHT", -20, 0); f.help:SetJustifyH("LEFT")

  local ok, sf = pcall(CreateFrame, "ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  if not ok then sf = CreateFrame("ScrollFrame", nil, f) end
  sf:SetPoint("TOPLEFT", 20, -72); sf:SetPoint("BOTTOMRIGHT", ok and -40 or -20, 48)
  local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetColorTexture(0, 0, 0, 0.5)
  bg:SetPoint("TOPLEFT", sf, -4, 4); bg:SetPoint("BOTTOMRIGHT", sf, 4, -4)
  local eb = CreateFrame("EditBox", nil, sf)
  eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetFontObject(ChatFontNormal)
  eb:SetWidth(370); eb:SetMaxLetters(0)
  eb:SetScript("OnEscapePressed", function() f:Hide() end)
  sf:SetScrollChild(eb)
  f.edit = eb

  f.action = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.action:SetSize(150, 22); f.action:SetPoint("BOTTOMLEFT", 20, 18)
  local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  close:SetSize(90, 22); close:SetPoint("BOTTOMRIGHT", -20, 18); close:SetText(T("Fermer"))
  close:SetScript("OnClick", function() f:Hide() end)
  frame = f
  return f
end

function ns.ShowShare(mode)
  local f = Frame()
  if mode == "import" then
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
