-- Explore Forever - interface (fenêtre à onglets, bouton minicarte, célébrations, notes de version)
local ADDON, ns = ...
local W, H = 390, 500
local GOLD, GREY, GREEN, RED = "|cffffd100", "|cff9d9d9d", "|cff7fff7f", "|cffff7f7f"
local MAP_ICON = "Interface\\Icons\\INV_Misc_Map_01"
local BAR_TEX = "Interface\\TargetingFrame\\UI-StatusBar"
local CHECK_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready"
local FLY_ICON = "|TInterface\\TaxiFrame\\UI-Taxi-Icon-Green:14|t"
local BLUE = "|cff8fd3ff"

local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

---------------------------------------------------------------- utilitaires
local function Sound(...)
  if not (PlaySound and SOUNDKIT) then return end
  for _, key in ipairs({ ... }) do
    if SOUNDKIT[key] then PlaySound(SOUNDKIT[key]); return end
  end
end

local function BigMessage(text)
  if RaidNotice_AddMessage and RaidWarningFrame then
    RaidNotice_AddMessage(RaidWarningFrame, text, (ChatTypeInfo and ChatTypeInfo["RAID_WARNING"]) or { r = 1, g = 1, b = 1 })
  end
end

local function Pick(t) return t[math.random(1, #t)] end

local function VersionLess(a, b)   -- "1.2.10" < "1.3.0"
  local pa, pb = {}, {}
  for n in tostring(a):gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
  for n in tostring(b):gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
  for i = 1, math.max(#pa, #pb) do
    local x, y = pa[i] or 0, pb[i] or 0
    if x ~= y then return x < y end
  end
  return false
end

local function Bar(parent, height)
  local bar = CreateFrame("StatusBar", nil, parent)
  bar:SetHeight(height)
  bar:SetStatusBarTexture(BAR_TEX)
  bar:SetMinMaxValues(0, 1)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.5)
  bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.text:SetPoint("CENTER")
  function bar:Set(done, total)
    total = math.max(total or 0, 1)
    local pct = done / total
    self:SetMinMaxValues(0, total); self:SetValue(done)
    -- du rouge au vert selon l'avancement
    self:SetStatusBarColor(1 - pct * 0.7, 0.35 + pct * 0.55, 0.2)
  end
  return bar
end

-- Zone défilante ; repli sans gabarit si UIPanelScrollFrameTemplate n'existe pas
local function Scroll(parent)
  local ok, sf = pcall(CreateFrame, "ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
  local hasBar = ok
  if not ok then
    sf = CreateFrame("ScrollFrame", nil, parent)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
      local max = self:GetVerticalScrollRange()
      self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 30)))
    end)
  end
  local content = CreateFrame("Frame", nil, sf)
  content:SetSize(W - 64, 1)
  sf:SetScrollChild(content)
  sf.content, sf.hasBar = content, hasBar
  return sf
end

---------------------------------------------------------------- fenêtre principale
local main = CreateFrame("Frame", "ExploreForeverMain", UIParent, BACKDROP_TEMPLATE)
main:SetSize(W, H)
main:SetPoint("CENTER", 260, 40)
main:SetFrameStrata("MEDIUM")
main:SetMovable(true); main:EnableMouse(true); main:RegisterForDrag("LeftButton")
main:SetClampedToScreen(true)
main:Hide()
if main.SetBackdrop then
  main:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
end
main:SetScript("OnDragStart", main.StartMoving)
main:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  ExploreForeverDB.ui = { p, rp, x, y }
end)
tinsert(UISpecialFrames, "ExploreForeverMain")   -- Échap ferme la fenêtre

local headIcon = main:CreateTexture(nil, "ARTWORK")
headIcon:SetSize(38, 38); headIcon:SetPoint("TOPLEFT", 20, -18)
headIcon:SetTexture(MAP_ICON)

local headTitle = main:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
headTitle:SetPoint("TOPLEFT", headIcon, "TOPRIGHT", 10, -2)
headTitle:SetText("Explore Forever")

local headSub = main:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
headSub:SetPoint("TOPLEFT", headTitle, "BOTTOMLEFT", 0, -4)

local close = CreateFrame("Button", nil, main, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -6, -6)
close:HookScript("OnClick", function() ExploreForeverDB.shown = false end)

-- Petit bouton texte (réduire, agrandir, fermer)
local function TinyButton(parent, label, tip)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(16, 16)
  b.t = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.t:SetPoint("CENTER", 0, 1); b.t:SetText(label)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(tip); GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  return b
end

local collapse = TinyButton(main, "-", "Réduire")
collapse:SetSize(20, 20); collapse:SetPoint("RIGHT", close, "LEFT", -2, 0)

---------------------------------------------------------------- onglets
local tabs, pages = {}, {}
local currentTab = 1
local Refresh

local TAB_NAMES = { "Zone", "Azeroth", "Nouveautés" }
for i, name in ipairs(TAB_NAMES) do
  local b = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
  b:SetSize(112, 24)
  b:SetPoint("TOPLEFT", 20 + (i - 1) * 117, -66)
  b:SetText(name)
  b:SetScript("OnClick", function() ns.SelectTab(i) end)
  tabs[i] = b

  local p = CreateFrame("Frame", nil, main)
  p:SetPoint("TOPLEFT", 20, -98)
  p:SetPoint("BOTTOMRIGHT", -20, 18)
  p:Hide()
  pages[i] = p
end

function ns.SelectTab(i)
  currentTab = i
  for j = 1, #tabs do
    if j == i then tabs[j]:LockHighlight(); pages[j]:Show()
    else tabs[j]:UnlockHighlight(); pages[j]:Hide() end
  end
  Refresh()
end

---------------------------------------------------------------- page 1 : Zone
local zp = pages[1]

local zName = zp:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
zName:SetPoint("TOPLEFT", 0, -2); zName:SetPoint("RIGHT", 0, 0); zName:SetJustifyH("LEFT")

local zBar = Bar(zp, 18)
zBar:SetPoint("TOPLEFT", 0, -28); zBar:SetPoint("RIGHT", 0, 0)

local zMood = zp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
zMood:SetPoint("TOPLEFT", 0, -52); zMood:SetPoint("RIGHT", 0, 0); zMood:SetJustifyH("LEFT")

local bPlace = CreateFrame("Button", nil, zp, "UIPanelButtonTemplate")
bPlace:SetSize(150, 22); bPlace:SetPoint("TOPLEFT", 0, -70)
bPlace:SetText("Poser les marqueurs")
bPlace:SetScript("OnClick", function()
  local st = ns.Update(false)
  local n = ns.PlaceMarkers(st.route)
  if n > 0 then Sound("MAP_PING", "IG_MAINMENU_OPTION_CHECKBOX_ON") end
  Refresh()
end)

local bClear = CreateFrame("Button", nil, zp, "UIPanelButtonTemplate")
bClear:SetSize(80, 22); bClear:SetPoint("LEFT", bPlace, "RIGHT", 6, 0)
bClear:SetText("Effacer")
bClear:SetScript("OnClick", function() ns.ClearMarkers(); Refresh() end)

local cbAuto = CreateFrame("CheckButton", nil, zp, "UICheckButtonTemplate")
cbAuto:SetSize(24, 24); cbAuto:SetPoint("LEFT", bClear, "RIGHT", 8, 0)
local cbText = zp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbText:SetPoint("LEFT", cbAuto, "RIGHT", 0, 1); cbText:SetText("Auto")
cbAuto:SetScript("OnClick", function(self) ExploreForeverDB.auto = self:GetChecked() and true or false end)
cbAuto:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Marqueurs automatiques")
  GameTooltip:AddLine("Pose les marqueurs dès que tu arrives dans une zone.", 1, 1, 1, true)
  GameTooltip:Show()
end)
cbAuto:SetScript("OnLeave", GameTooltip_Hide)

local zEmpty = zp:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
zEmpty:SetPoint("TOP", 0, -150); zEmpty:SetWidth(W - 60)

local zScroll = Scroll(zp)
zScroll:SetPoint("TOPLEFT", 0, -100)
zScroll:SetPoint("BOTTOMRIGHT", zScroll.hasBar and -24 or 0, 0)
local zContent = zScroll.content

local zRows = {}
local ROW_H = 26

-- Clic sur une sous-zone (fenêtre complète ou cadre réduit)
function ns.ItemClick(it, button)
  if not it or it.done then return end
  local st = ns.state
  if button == "RightButton" and it.fp then
    ns.Print(it.name .. " est un point de vol : sa position ne se corrige pas.")
    return
  end
  if button == "RightButton" then
    if IsShiftKeyDown() then
      ns.Forget(it); ns.Print(it.name .. " : position par défaut rétablie.")
    else
      local ok, x, y = ns.SaveHere(it, st and st.mapID)
      if ok then ns.Print(string.format("%s enregistré en %d, %d.", it.name, x, y)); Sound("MAP_PING")
      else ns.Print("position du joueur indisponible ici.") end
    end
    ns.Update(ns.placed)
  else
    if ns.Goto(it) then Sound("MAP_PING"); ns.Print("cap sur " .. it.name .. " !")
    else ns.Print(it.name .. " : position inconnue. Clic droit sur place pour l'enregistrer.") end
    if ns.RefreshAll then ns.RefreshAll() end
  end
end

function ns.ItemTooltip(owner, it)
  if not it then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  if it.fp then
    local my = ns.MyFaction and ns.MyFaction()
    GameTooltip:AddLine("Point de vol : " .. it.name)
    GameTooltip:AddLine("Pas encore découvert" .. (my == "A" and " (Alliance)." or (my == "H" and " (Horde)." or ".")), 1, 1, 1)
    GameTooltip:AddLine("Parle au maître de vol sur place pour l'apprendre.", 0.8, 0.8, 0.8, true)
    if it.unsure then
      GameTooltip:AddLine("Pas encore synchronisé : ouvre la carte d'un maître de vol pour que je sache lesquels tu connais déjà.", 1, 0.5, 0.5, true)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Clic gauche : y aller", 0.8, 0.8, 0.8)
    GameTooltip:Show()
    return
  end
  GameTooltip:AddLine(it.name)
  if it.done then
    GameTooltip:AddLine("Déjà explorée.", 0.5, 1, 0.5)
  else
    if it.x then
      GameTooltip:AddLine(string.format("Coordonnées : %d, %d%s", it.x, it.y, it.custom and " (ta correction)" or ""), 1, 1, 1)
    else
      GameTooltip:AddLine("Position inconnue.", 1, 0.5, 0.5)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Clic gauche : y aller (un seul marqueur)", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Clic droit : enregistrer ma position ici", 0.8, 0.8, 0.8)
    if it.custom then GameTooltip:AddLine("Maj + clic droit : oublier ma correction", 0.8, 0.8, 0.8) end
  end
  GameTooltip:Show()
end

-- Texte de droite d'une sous-zone : distance, coordonnées ou position inconnue
local function InfoText(it)
  local star = it.custom and (GREEN .. " *|r") or ""
  if not it.x then return RED .. "position ?|r" end
  if it.dist then
    local d = it.dist >= 1000 and string.format("%.1f km", it.dist / 1000) or (math.floor(it.dist / 10 + 0.5) * 10 .. " m")
    return d .. star
  end
  return GREY .. it.x .. ", " .. it.y .. "|r" .. star
end

local function ZoneRow(i)
  if zRows[i] then return zRows[i] end
  local r = CreateFrame("Button", nil, zContent)
  r:SetHeight(ROW_H)
  r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H); r:SetPoint("RIGHT", zContent, "RIGHT", 0, 0)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  local stripe = r:CreateTexture(nil, "BACKGROUND"); stripe:SetAllPoints()
  stripe:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.03 or 0)

  r.num = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  r.num:SetPoint("LEFT", 4, 0); r.num:SetWidth(22); r.num:SetJustifyH("RIGHT")
  r.check = r:CreateTexture(nil, "OVERLAY")
  r.check:SetSize(16, 16); r.check:SetPoint("LEFT", 10, 0); r.check:SetTexture(CHECK_TEX)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("LEFT", 32, 0); r.name:SetPoint("RIGHT", -110, 0); r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.info = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.info:SetPoint("RIGHT", -4, 0); r.info:SetWidth(106); r.info:SetJustifyH("RIGHT")

  r:SetScript("OnClick", function(self, button) ns.ItemClick(self.item, button) end)
  r:SetScript("OnEnter", function(self) ns.ItemTooltip(self, self.item) end)
  r:SetScript("OnLeave", GameTooltip_Hide)
  zRows[i] = r
  return r
end

local MOODS = {
  { 0, "Le brouillard t'attend. En route !" },
  { 0.25, "Bon début, la carte commence à se dévoiler." },
  { 0.5, "À mi-chemin. Le cartographe est content." },
  { 0.75, "Presque ! Encore quelques coins de brouillard." },
  { 0.99, "Plus qu'une ! Tu la sens, celle-là ?" },
}

local function RefreshZone()
  local st = ns.state or ns.ZoneState()
  for _, r in ipairs(zRows) do r:Hide(); r.item = nil end
  cbAuto:SetChecked(ExploreForeverDB.auto)
  headIcon:SetTexture((st.ach and st.ach.icon) or MAP_ICON)

  if not st.ach then
    zName:SetText(st.zoneName or "Zone inconnue")
    zBar:Hide(); zMood:SetText("")
    bPlace:Disable(); bClear:Disable()
    zEmpty:SetText(GREY .. "Pas de haut fait d'exploration ici.\n\nOuvre l'onglet " .. GOLD .. "Azeroth|r" .. GREY .. " pour choisir ta prochaine destination.|r")
    zEmpty:Show(); zScroll:Hide()
    return
  end

  local done, total = #st.done, st.total
  zName:SetText(st.ach.mapName or st.zoneName or st.ach.name)
  zBar:Show(); zBar:Set(done, total)
  zBar.text:SetText(string.format("%d / %d  —  %d %%", done, total, math.floor(done / math.max(total, 1) * 100 + 0.5)))
  bClear:Enable()

  if #st.missing == 0 then
    zMood:SetText(GREEN .. "Zone entièrement explorée. Bravo !|r" ..
      (#st.flights > 0 and (BLUE .. "  Il reste un point de vol à prendre.|r") or ""))
    if #st.route > 0 then bPlace:Enable() else bPlace:Disable() end
  else
    local pct, mood = done / math.max(total, 1), MOODS[1][2]
    for _, m in ipairs(MOODS) do if pct >= m[1] then mood = m[2] end end
    zMood:SetText(mood .. (ns.placed and (GREEN .. "  Marqueurs posés.|r") or ""))
    bPlace:Enable()
  end
  zEmpty:Hide(); zScroll:Show()

  -- manquantes d'abord (dans l'ordre de parcours), puis les explorées
  local i = 0
  for _, it in ipairs(st.route) do
    i = i + 1
    local r = ZoneRow(i); r.item = it; r:Show()
    r.num:SetText(it.fp and FLY_ICON or (GOLD .. it.index .. ".|r")); r.num:Show(); r.check:Hide()
    r.name:SetText(it.fp and (BLUE .. "Vol : " .. it.name .. "|r") or it.name)
    r.info:SetText(InfoText(it))
  end
  for _, it in ipairs(st.done) do
    i = i + 1
    local r = ZoneRow(i); r.item = it; r:Show()
    r.num:Hide(); r.check:Show()
    r.name:SetText(GREY .. it.name .. "|r")
    r.info:SetText("")
  end
  zContent:SetHeight(math.max(1, i * ROW_H))
end

---------------------------------------------------------------- page 2 : Azeroth
local ap = pages[2]

local aSummary = ap:CreateFontString(nil, "OVERLAY", "GameFontNormal")
aSummary:SetPoint("TOPLEFT", 0, -2); aSummary:SetPoint("RIGHT", 0, 0); aSummary:SetJustifyH("LEFT")

local aBar = Bar(ap, 18)
aBar:SetPoint("TOPLEFT", 0, -22); aBar:SetPoint("RIGHT", 0, 0)
aBar:EnableMouse(true)
aBar:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Défis d'Héritage d'exploration : 3 points")
  GameTooltip:AddLine("• Royaumes de l'Est (23 zones) : 1 point", 1, 1, 1)
  GameTooltip:AddLine("• Kalimdor (20 zones) : 1 point", 1, 1, 1)
  GameTooltip:AddLine("• Azeroth, les deux continents : 1 point de plus", 1, 1, 1)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("L'exploration compte par personnage, les points pour tout le compte. Le plus efficace : explorer chaque zone pendant que tu y montes de niveau, en finissant d'abord le continent le plus avancé pour toucher son point plus tôt.", 0.8, 0.8, 0.8, true)
  GameTooltip:Show()
end)
aBar:SetScript("OnLeave", GameTooltip_Hide)

local aSub = ap:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
aSub:SetPoint("TOPLEFT", 0, -46); aSub:SetPoint("RIGHT", 0, 0); aSub:SetJustifyH("LEFT")

local aScroll = Scroll(ap)
aScroll:SetPoint("TOPLEFT", 0, -64)
aScroll:SetPoint("BOTTOMRIGHT", aScroll.hasBar and -24 or 0, 0)
local aContent = aScroll.content
local aRows = {}
local AROW_H = 30

local function AzerothRow(i)
  if aRows[i] then return aRows[i] end
  local r = CreateFrame("Frame", nil, aContent)
  r:SetHeight(AROW_H); r:EnableMouse(true)
  r:SetPoint("TOPLEFT", 0, -(i - 1) * AROW_H); r:SetPoint("RIGHT", aContent, "RIGHT", 0, 0)
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(24, 24); r.icon:SetPoint("LEFT", 2, 0)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("TOPLEFT", 32, -2); r.name:SetPoint("RIGHT", -130, 0); r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.tag:SetPoint("BOTTOMLEFT", 32, 2); r.tag:SetPoint("RIGHT", -130, 0); r.tag:SetJustifyH("LEFT")
  r.tag:SetWordWrap(false)
  r.bar = Bar(r, 14)
  r.bar:SetPoint("RIGHT", -4, 0); r.bar:SetWidth(120)
  r:SetScript("OnEnter", function(self)
    local row = self.row
    if not row then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(row.name)
    if row.info then
      GameTooltip:AddLine(string.format("Niveaux %d-%d%s", row.info[2], row.info[3],
        row.info[1] == "EK" and " · Royaumes de l'Est" or " · Kalimdor"), 0.8, 0.8, 0.8)
      GameTooltip:AddLine("Compte pour les défis d'Héritage d'exploration.", 1, 0.82, 0)
      if row.focus then GameTooltip:AddLine("Continent prioritaire : le plus proche de son point.", 0.5, 1, 0.5, true) end
    else
      GameTooltip:AddLine("Ne compte pas pour les défis d'Héritage.", 0.6, 0.6, 0.6)
    end
    if #row.missing == 0 then
      GameTooltip:AddLine("Entièrement explorée !", 0.5, 1, 0.5)
    else
      GameTooltip:AddLine(#row.missing .. " sous-zone(s) manquante(s) :", 1, 1, 1)
      for k, n in ipairs(row.missing) do
        if k > 15 then GameTooltip:AddLine("…", 0.7, 0.7, 0.7) break end
        GameTooltip:AddLine("• " .. n, 0.8, 0.8, 0.8)
      end
      if row.unknown > 0 then GameTooltip:AddLine(row.unknown .. " sans position connue.", 1, 0.5, 0.5) end
    end
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", GameTooltip_Hide)
  aRows[i] = r
  return r
end

local TAGS = {
  level = GREEN .. "À ton niveau|r",
  easy = GREY .. "Facile, sous ton niveau|r",
  high = RED .. "Trop haut pour l'instant|r",
}

local function RefreshAzeroth()
  local rows, ex = ns.AllProgress()
  local zonesDone, sumDone, sumTotal = 0, 0, 0
  for _, r in ipairs(aRows) do r:Hide(); r.row = nil end
  for i, row in ipairs(rows) do
    sumDone, sumTotal = sumDone + row.done, sumTotal + row.total
    if row.done == row.total then zonesDone = zonesDone + 1 end
    local r = AzerothRow(i); r.row = row; r:Show()
    r.icon:SetTexture(row.icon or MAP_ICON)
    r.name:SetText(row.done == row.total and (GREY .. row.name .. "|r") or row.name)
    r.bar:Set(row.done, row.total)
    r.bar.text:SetText(row.done == row.total and "Terminé" or (row.done .. " / " .. row.total))
    local tag = ""
    if row.done == row.total then
      tag = (ns.FlightsSynced() and #ns.MissingFlights(row.ach.data, row.ach.mapID) > 0) and (BLUE .. "Vol à prendre|r") or ""
    elseif row.info then
      tag = string.format("%s  %s(%d-%d)|r", TAGS[row.tag] or "", GREY, row.info[2], row.info[3])
      if row.hostile then tag = tag .. RED .. " · territoire ennemi|r" end
      if row.focus then tag = tag .. GOLD .. " · prioritaire|r" end
      local fl = ns.MissingFlights(row.ach.data, row.ach.mapID)
      if #fl > 0 and ns.FlightsSynced() then tag = tag .. BLUE .. " · vol à prendre|r" end
    else
      tag = GREY .. "hors défis d'Héritage|r"
    end
    r.tag:SetText(tag)
  end
  aContent:SetHeight(math.max(1, #rows * AROW_H))
  aSummary:SetText(string.format("%sDéfis d'Héritage d'exploration : %d / 3 points|r", GOLD, ex.points))
  aBar:Set(ex.done, ex.total)
  aBar.text:SetText(ex.points >= 3 and "Les 3 points d'Héritage sont gagnés !"
    or string.format("%d / %d zones  —  %d %%", ex.done, ex.total, math.floor(ex.done / ex.total * 100 + 0.5)))
  local function cont(label, n, total, done, focus)
    local c = done and GREEN or (focus and GOLD or "")
    return string.format("%s%s %d/%d%s|r", c, label, n, total, done and " |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t" or "")
  end
  aSub:SetText(cont("Royaumes de l'Est", ex.EK, 23, ex.EKdone, ex.focus == "EK") .. "   " ..
    cont("Kalimdor", ex.K, 20, ex.Kdone, ex.focus == "K") .. "   " ..
    GREY .. "(prioritaire en or)|r")
end

---------------------------------------------------------------- page 3 : Nouveautés
local np = pages[3]
local nScroll = Scroll(np)
nScroll:SetPoint("TOPLEFT", 0, 0)
nScroll:SetPoint("BOTTOMRIGHT", nScroll.hasBar and -24 or 0, 0)
local nText = nScroll.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
nText:SetPoint("TOPLEFT", 0, 0); nText:SetWidth(W - 70)
nText:SetJustifyH("LEFT"); nText:SetSpacing(3)

local function RefreshNotes()
  local seen = ns.prevVersion   -- version avant la mise à jour (nil = rien à surligner)
  local out = {}
  for _, e in ipairs(ns.CHANGELOG or {}) do
    local isNew = seen and VersionLess(seen, e.v)
    out[#out + 1] = string.format("%sv%s|r  %s  %s%s|r%s", GOLD, e.v, e.title or "", GREY, e.date or "",
      isNew and ("  " .. GREEN .. "NOUVEAU|r") or "")
    for _, n in ipairs(e.notes or {}) do out[#out + 1] = "  • " .. n end
    out[#out + 1] = " "
  end
  nText:SetText(table.concat(out, "\n"))
  nScroll.content:SetHeight(nText:GetStringHeight() + 10)
end

---------------------------------------------------------------- rafraîchissement
Refresh = function()
  if not main:IsShown() then return end
  headSub:SetText(GREY .. "v" .. ns.VERSION .. (ns.HasTomTom() and "  ·  TomTom" or "  ·  repère natif") .. "|r")
  if currentTab == 1 then RefreshZone()
  elseif currentTab == 2 then RefreshAzeroth()
  else RefreshNotes() end
end
ns.RefreshUI = Refresh

main:SetScript("OnShow", function() Refresh() end)

---------------------------------------------------------------- mode réduit (petit cadre)
local MINI_W, LINE_H, MAX_LINES = 250, 15, 12
local mini = CreateFrame("Frame", "ExploreForeverMini", UIParent, BACKDROP_TEMPLATE)
mini:SetSize(MINI_W, 40)
mini:SetPoint("RIGHT", UIParent, "RIGHT", -40, 80)
mini:SetMovable(true); mini:EnableMouse(true); mini:RegisterForDrag("LeftButton")
mini:SetClampedToScreen(true)
mini:Hide()
if mini.SetBackdrop then
  mini:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  mini:SetBackdropColor(0, 0, 0, 0.75)
end
mini:SetScript("OnDragStart", mini.StartMoving)
mini:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  ExploreForeverDB.mini = { p, rp, x, y }
end)

local mClose = TinyButton(mini, "x", "Fermer")
mClose:SetPoint("TOPRIGHT", -5, -5)
local mExpand = TinyButton(mini, "+", "Agrandir")
mExpand:SetPoint("RIGHT", mClose, "LEFT", -2, 0)

local mTitle = mini:CreateFontString(nil, "OVERLAY", "GameFontNormal")
mTitle:SetPoint("TOPLEFT", 10, -8); mTitle:SetPoint("RIGHT", mExpand, "LEFT", -4, 0)
mTitle:SetJustifyH("LEFT"); mTitle:SetWordWrap(false)

local mLines = {}
local function MiniLine(i)
  if mLines[i] then return mLines[i] end
  local b = CreateFrame("Button", nil, mini)
  b:SetHeight(LINE_H)
  b:SetPoint("TOPLEFT", 10, -10 - i * LINE_H); b:SetPoint("RIGHT", -8, 0)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  b.left = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.left:SetPoint("LEFT"); b.left:SetPoint("RIGHT", -58, 0); b.left:SetJustifyH("LEFT"); b.left:SetWordWrap(false)
  b.right = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.right:SetPoint("RIGHT"); b.right:SetWidth(56); b.right:SetJustifyH("RIGHT")
  b:SetScript("OnClick", function(self, button) ns.ItemClick(self.item, button) end)
  b:SetScript("OnEnter", function(self) ns.ItemTooltip(self, self.item) end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  mLines[i] = b
  return b
end

local function MiniMessage(n, text)
  local l = MiniLine(n); l.item = nil; l:Show()
  l.left:SetText(text); l.right:SetText("")
end

local function RefreshMini()
  if not mini:IsShown() then return end
  local st = ns.state or ns.ZoneState()
  for _, l in ipairs(mLines) do l:Hide(); l.item = nil end
  local n = 0
  if not st.ach then
    mTitle:SetText(st.zoneName or "Zone inconnue")
    n = 1; MiniMessage(1, GREY .. "Pas d'exploration ici.|r")
  elseif #st.route == 0 then
    mTitle:SetText(st.ach.mapName or st.zoneName or "")
    n = 1; MiniMessage(1, GREEN .. "Tout est exploré !|r")
  else
    mTitle:SetText(string.format("%s  %s%d/%d|r", st.ach.mapName or st.zoneName or "", GREY, #st.done, st.total))
    for i, it in ipairs(st.route) do
      if i > MAX_LINES then break end
      n = i
      local l = MiniLine(i); l.item = it; l:Show()
      if it.fp then
        l.left:SetText(FLY_ICON .. " " .. BLUE .. "Vol : " .. it.name .. "|r")
      else
        l.left:SetText(GOLD .. it.index .. ".|r " .. it.name)
      end
      l.right:SetText(InfoText(it))
    end
    if #st.route > MAX_LINES then
      n = n + 1; MiniMessage(n, GREY .. "+ " .. (#st.route - MAX_LINES) .. " autres…|r")
    end
  end
  mini:SetHeight(18 + (n + 1) * LINE_H)
end

mini:SetScript("OnShow", RefreshMini)

ns.RefreshAll = function() Refresh(); RefreshMini() end

-- compact = true : petit cadre ; false : fenêtre complète
local function ShowMode(compact)
  ExploreForeverDB.compact = compact
  ExploreForeverDB.shown = true
  if compact then main:Hide(); mini:Show()
  else mini:Hide(); main:Show(); ns.SelectTab(currentTab) end
end

mExpand:SetScript("OnClick", function() ShowMode(false) end)
collapse:SetScript("OnClick", function() ShowMode(true) end)
mClose:SetScript("OnClick", function() mini:Hide(); ExploreForeverDB.shown = false end)

function ns.ToggleUI()
  if main:IsShown() or mini:IsShown() then
    main:Hide(); mini:Hide(); ExploreForeverDB.shown = false
  else
    ShowMode(ExploreForeverDB.compact ~= false)
  end
end

function ns.ShowNotes()
  mini:Hide(); main:Show(); ns.SelectTab(3)
end

---------------------------------------------------------------- bouton de la minicarte
local mb = CreateFrame("Button", "ExploreForeverMinimapButton", Minimap)
mb:SetSize(31, 31)
mb:SetFrameStrata("MEDIUM"); mb:SetFrameLevel(8)
mb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mb:RegisterForDrag("LeftButton")
mb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local mbBg = mb:CreateTexture(nil, "BACKGROUND")
mbBg:SetSize(20, 20); mbBg:SetPoint("TOPLEFT", 7, -5)
mbBg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
local mbIcon = mb:CreateTexture(nil, "ARTWORK")
mbIcon:SetSize(18, 18); mbIcon:SetPoint("TOPLEFT", 7, -6)
mbIcon:SetTexture(MAP_ICON); mbIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local mbBorder = mb:CreateTexture(nil, "OVERLAY")
mbBorder:SetSize(53, 53); mbBorder:SetPoint("TOPLEFT")
mbBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

local function PlaceMinimapButton()
  local a = math.rad(ExploreForeverDB.minimap.angle or 200)
  local r = (Minimap:GetWidth() / 2) + 10
  mb:ClearAllPoints()
  mb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function ns.UpdateMinimapButton()
  if ExploreForeverDB.minimap.hide then mb:Hide() else mb:Show(); PlaceMinimapButton() end
end

local atan2 = math.atan2 or math.atan
mb:SetScript("OnDragStart", function(self)
  self:SetScript("OnUpdate", function()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local s = Minimap:GetEffectiveScale()
    ExploreForeverDB.minimap.angle = math.deg(atan2(cy / s - my, cx / s - mx))
    PlaceMinimapButton()
  end)
end)
mb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
mb:SetScript("OnClick", function(_, button)
  if button == "RightButton" then
    local st = ns.Update(false)
    local n = ns.PlaceMarkers(st.route)
    ns.Print(n > 0 and (n .. " marqueur(s) posé(s).") or "rien à marquer ici.")
  else
    ns.ToggleUI()
  end
end)
mb:SetScript("OnEnter", function(self)
  local st = ns.state
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("Explore Forever " .. GREY .. "v" .. ns.VERSION .. "|r")
  if st and st.ach then
    GameTooltip:AddLine(string.format("%s : %d / %d", st.ach.mapName or st.zoneName or "", #st.done, st.total), 1, 1, 1)
  else
    GameTooltip:AddLine("Pas d'exploration dans cette zone.", 0.7, 0.7, 0.7)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Clic gauche : ouvrir la fenêtre", 0.8, 0.8, 0.8)
  GameTooltip:AddLine("Clic droit : poser les marqueurs", 0.8, 0.8, 0.8)
  GameTooltip:AddLine("Glisser : déplacer le bouton", 0.8, 0.8, 0.8)
  GameTooltip:Show()
end)
mb:SetScript("OnLeave", GameTooltip_Hide)

---------------------------------------------------------------- abonnements au moteur
local CHEERS = {
  "Bien joué, explorateur !",
  "La carte se dévoile…",
  "Un coin de brouillard en moins !",
  "Le cartographe est fier de toi.",
  "Encore une pour la collection !",
}

ns.On("LOADED", function(db)
  if db.ui then
    main:ClearAllPoints(); main:SetPoint(db.ui[1], UIParent, db.ui[2], db.ui[3], db.ui[4])
  end
  if db.mini then
    mini:ClearAllPoints(); mini:SetPoint(db.mini[1], UIParent, db.mini[2], db.mini[3], db.mini[4])
  end
  ns.UpdateMinimapButton()
end)

ns.On("LOGIN", function(previous)
  if not previous then
    ns.Print("bienvenue ! Clique sur l'icône de carte près de la minicarte, ou tape " .. GOLD .. "/explo|r.")
  elseif VersionLess(previous, ns.VERSION) then
    ns.prevVersion = previous
    ns.Print(string.format("mis à jour : v%s → %sv%s|r. Les nouveautés : %s/explo notes|r.", previous, GREEN, ns.VERSION, GOLD))
  end
  if ExploreForeverDB.shown then ShowMode(ExploreForeverDB.compact ~= false) end
end)

ns.On("UPDATE", function() Refresh(); RefreshMini() end)

ns.On("DISCOVERY", function(it, st)
  local left = #st.missing
  if left > 0 then
    BigMessage(string.format("%s%s|r — encore %d !", GREEN, it.name, left))
    ns.Print(string.format("%s %s découverte, plus que %d.", Pick(CHEERS), it.name, left))
    Sound("MAP_PING", "IG_QUEST_LIST_COMPLETE")
  end
end)

ns.On("COMPLETE", function(a)
  BigMessage(GOLD .. (a.mapName or a.name) .. " entièrement explorée !|r")
  ns.Print(GOLD .. (a.mapName or a.name) .. "|r terminée ! Direction l'onglet Azeroth pour la suite.")
  Sound("READY_CHECK", "IG_QUEST_LIST_COMPLETE")
end)
