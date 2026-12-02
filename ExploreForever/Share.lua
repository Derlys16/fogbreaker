-- Explore Forever - export / import des relevés
-- Positions relevées (auto, corrections), passages entre zones et noms de vols appris,
-- sous forme de texte à copier : pour les partager, ou pour enrichir la base de l'addon.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage

local HEADER = "EXPLOREFOREVER 1"
local function Clean(s) return (tostring(s or ""):gsub("[;\n]", ",")) end

function ns.ExportText()
  local db = ExploreForeverDB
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
  -- positions signalées erronées (avec la vraie position si tu l'as découverte depuis)
  local nflags = 0
  for k, e in pairs(db.flags or {}) do
    if e.src ~= "import" then
      nflags = nflags + 1
      lines[#lines + 1] = table.concat({ "E", Clean(k), Clean(e.zone), e.x or "", e.y or "", Clean(e.src), Clean(e.name),
        e.realX or "", e.realY or "" }, ";")
    end
  end
  return table.concat(lines, "\n"), #keys, #pk, nflags
end

-- Renvoie le nombre de positions, de passages et de noms ajoutés. N'écrase jamais tes propres relevés.
function ns.ImportText(text)
  local db = ExploreForeverDB
  db.pos = db.pos or {}; db.passes = db.passes or {}; db.fpNames = db.fpNames or {}
  if not text or not text:find(HEADER, 1, true) then return nil end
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
    elseif f[1] == "E" and #f >= 7 then
      db.flags = db.flags or {}
      local key = tonumber(f[2]) or f[2]
      if not db.flags[key] then
        db.flags[key] = { zone = f[3], x = tonumber(f[4]), y = tonumber(f[5]), src = "import", name = f[7],
          realX = tonumber(f[8]), realY = tonumber(f[9]) }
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
  local f = CreateFrame("Frame", "ExploreForeverShare", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
  tinsert(UISpecialFrames, "ExploreForeverShare")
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
      if not np then ns.Print(T("texte non reconnu : il doit commencer par « EXPLOREFOREVER 1 ».")) return end
      ns.Print(string.format(T("import : %d position(s), %d passage(s), %d nom(s) de vol ajoutés."), np, nw, nf))
      f:Hide()
      ns.Update(ns.placed)
    end)
  else
    local text, np, nw, nflags = ns.ExportText()
    f.title:SetText(T("Exporter mes relevés"))
    f.help:SetText(string.format(T("%d position(s), %d passage(s), %d signalement(s). Ctrl+C pour copier, puis partage le texte ou envoie-le au développeur pour corriger la base."), np, nw, nflags))
    f.edit:SetText(text)
    f.action:SetText(T("Tout sélectionner"))
    f.action:SetScript("OnClick", function() f.edit:SetFocus(); f.edit:HighlightText() end)
  end
  f:Show()
  if mode ~= "import" then f.edit:SetFocus(); f.edit:HighlightText() else f.edit:SetFocus() end
end
