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

local TAB_NAMES = { "Zone", "Azeroth", "Vols", "Données", "Notes" }
for i, name in ipairs(TAB_NAMES) do
  local b = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
  b:SetSize(69, 24)
  b:SetPoint("TOPLEFT", 20 + (i - 1) * 71, -66)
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

-- « Et ensuite ? » : prochaines zones conseillées depuis ta position
local function ZoneNameOf(zone)
  for _, a in ipairs(ns.achs) do
    if a.data and a.data.name == zone and a.mapName then return a.mapName end
  end
  return zone
end

function ns.NextItems()
  local out = {}
  if not ns.NextOptions then return out end
  local st = ns.state
  for i, o in ipairs(ns.NextOptions(3)) do
    local d = o.first and o.first.depart
    if o.first and o.first.kind == "walk" and ns.WalkDepart then
      d = ns.WalkDepart(o.first.from, o.first.to, st and st.mapID)
      if d then d.name = (d.learned and "au passage vers " or "vers la sortie vers ") .. ZoneNameOf(o.first.to) end
    end
    out[#out + 1] = {
      nextOpt = true, best = (i == 1), name = o.row.name, zone = o.zone,
      step = ns.FirstStepText(o.first, ZoneNameOf), hops = ns.HopsText(o.hops, ZoneNameOf),
      cost = o.cost, tag = o.row.tag, focus = o.focus, left = o.row.total - o.row.done,
      departName = d and d.name, x = d and d.x, y = d and d.y, map = st and st.mapID,
    }
  end
  return out
end

-- Clic sur une sous-zone (fenêtre complète ou cadre réduit)
function ns.ItemClick(it, button)
  if not it or it.done then return end
  if it.hop then
    if button ~= "RightButton" and ns.Goto(it) then
      Sound("MAP_PING"); ns.Print("cap sur le maître de vol de " .. it.depName .. ", puis vol vers " .. it.arrName .. ".")
    end
    return
  end
  if it.nextOpt then
    if button == "RightButton" then return end
    if it.x and it.map and ns.Goto(it) then
      Sound("MAP_PING"); ns.Print("marqueur posé " .. it.departName .. ".")
    else
      ns.Print(it.step .. " : pas de position connue pour ce départ.")
    end
    if ns.RefreshAll then ns.RefreshAll() end
    return
  end
  local st = ns.state
  if button == "RightButton" then
    if IsShiftKeyDown() and it.custom then
      ns.Forget(it); ns.Print(it.name .. " : position de la base rétablie.")
    elseif it.x then
      local zone = st and st.ach and st.ach.data and st.ach.data.name
      if ns.ToggleFlag(it, zone) then
        ns.Print(string.format("%s : position %s signalée erronée. Elle partira dans ton export (/explo export).", it.name, ns.XY(it.x, it.y)))
        Sound("IG_MAINMENU_OPTION_CHECKBOX_OFF", "MAP_PING")
      else
        ns.Print(it.name .. " : signalement annulé.")
      end
    end
    ns.Update(ns.placed)
  else
    if it.flagged then ns.Print(it.name .. " : position signalée erronée, pas de marqueur. Clic droit pour annuler le signalement.")
    elseif ns.Goto(it) then Sound("MAP_PING"); ns.Print("cap sur " .. it.name .. " !")
    else ns.Print(it.name .. " : position inconnue. Clic droit sur place pour l'enregistrer.") end
    if ns.RefreshAll then ns.RefreshAll() end
  end
end

function ns.ItemTooltip(owner, it)
  if not it then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  if it.hop then
    GameTooltip:AddLine("Plus rapide en vol")
    GameTooltip:AddLine(string.format("Prends le vol de %s vers %s, puis rejoins %s.", it.depName, it.arrName, it.target), 1, 1, 1, true)
    GameTooltip:AddLine(string.format("~%d min au lieu de ~%d min à pied.", math.max(1, math.floor(it.flyMin + 0.5)), math.floor(it.walkMin + 0.5)), 0.55, 0.83, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Clic : marqueur vers le maître de vol", 0.8, 0.8, 0.8)
    GameTooltip:Show()
    return
  end
  if it.nextOpt then
    GameTooltip:AddLine((it.best and "Recommandé : " or "Option : ") .. it.name)
    GameTooltip:AddLine(it.left .. " sous-zone(s) à explorer · ~" .. it.cost .. " min de trajet", 1, 1, 1)
    if it.tag == "level" then GameTooltip:AddLine("À ton niveau.", 0.5, 1, 0.5) end
    if it.focus then GameTooltip:AddLine("Sur le continent le plus proche de son point d'Héritage.", 1, 0.82, 0, true) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Trajet : " .. it.hops, 0.55, 0.83, 1, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(it.x and "Clic : marqueur vers le point de départ" or "Départ à pied : suis la route.", 0.8, 0.8, 0.8)
    GameTooltip:Show()
    return
  end
  if it.fp then
    local my = ns.MyFaction and ns.MyFaction()
    GameTooltip:AddLine("Point de vol : " .. it.name)
    GameTooltip:AddLine("Pas encore découvert" .. (my == "A" and " (Alliance)." or (my == "H" and " (Horde)." or ".")), 1, 1, 1)
    GameTooltip:AddLine("Parle au maître de vol sur place pour l'apprendre.", 0.8, 0.8, 0.8, true)
    if it.flagged then GameTooltip:AddLine("Position signalée erronée par toi.", 1, 0.3, 0.3) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Clic gauche : y aller", 0.8, 0.8, 0.8)
    GameTooltip:AddLine(it.flagged and "Clic droit : annuler le signalement" or "Clic droit : signaler la position comme erronée", 0.8, 0.8, 0.8)
    GameTooltip:Show()
    return
  end
  GameTooltip:AddLine(it.name)
  if it.done then
    GameTooltip:AddLine("Déjà explorée.", 0.5, 1, 0.5)
  else
    if it.x then
      GameTooltip:AddLine("Coordonnées : " .. ns.XY(it.x, it.y), 1, 1, 1)
      local label, color = ns.SourceLabel(it.src)
      local c = color == "Green" and { 0.5, 1, 0.5 } or (color == "Yellow" and { 1, 0.82, 0 } or { 0.6, 0.6, 0.6 })
      GameTooltip:AddLine("Fiabilité : " .. label, c[1], c[2], c[3])
      if it.netFlagged then GameTooltip:AddLine("Signalée erronée par plusieurs joueurs.", 1, 0.3, 0.3)
      elseif it.flagged then GameTooltip:AddLine("Signalée erronée par toi.", 1, 0.3, 0.3) end
      if it.netCount then GameTooltip:AddLine("Confirmée par " .. it.netCount .. " joueurs.", 0.5, 1, 0.5) end
    else
      GameTooltip:AddLine("Position inconnue.", 1, 0.5, 0.5)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Clic gauche : y aller (un seul marqueur)", 0.8, 0.8, 0.8)
    GameTooltip:AddLine(it.flagged and "Clic droit : annuler le signalement" or "Clic droit : signaler la position comme erronée", 0.8, 0.8, 0.8)
    if it.custom then GameTooltip:AddLine("Maj + clic droit : revenir à la position de la base", 0.8, 0.8, 0.8) end
  end
  GameTooltip:Show()
end

-- Fiabilité d'une position : pastille de couleur + libellé
local SOURCES = {
  verified = { "Green", "Vérifiée en jeu" },
  guide = { "Green", "Position exacte du critère (guide Forever de Wowhead)" },
  network = { "Green", "Confirmée par plusieurs joueurs (partage automatique)" },
  auto = { "Green", "Relevée automatiquement à ta découverte" },
  manual = { "Green", "Ta correction" },
  import = { "Yellow", "Importée" },
  community = { "Yellow", "D'après les cartes communautaires" },
  estimate = { "Gray", "Estimée d'après la carte Classic" },
}
local function SourceDot(src)
  local s = SOURCES[src or "estimate"] or SOURCES.estimate
  return "|TInterface\\COMMON\\Indicator-" .. s[1] .. ":10|t"
end
function ns.SourceLabel(src)
  local s = SOURCES[src or "estimate"] or SOURCES.estimate
  return s[2], s[1]
end

-- Texte de droite d'une sous-zone : distance, coordonnées ou position inconnue
local function InfoText(it)
  if it.hop then
    return BLUE .. string.format("-%d min", math.max(1, math.floor(it.walkMin - it.flyMin + 0.5))) .. "|r"
  end
  if it.flagged then return RED .. "signalée|r |TInterface\\COMMON\\Indicator-Red:10|t" end
  local star = it.fp and "" or (" " .. SourceDot(it.src))
  if not it.x then return RED .. "position ?|r" end
  if it.dist then
    local d = it.dist >= 1000 and string.format("%.1f km", it.dist / 1000) or (math.floor(it.dist / 10 + 0.5) * 10 .. " m")
    return d .. star
  end
  return GREY .. ns.XY(it.x, it.y) .. "|r" .. star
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

  local function ShowNext(startIndex)
    local i = startIndex
    for _, it in ipairs(ns.NextItems()) do
      i = i + 1
      local r = ZoneRow(i); r.item = it; r:Show()
      r.num:SetText(it.best and (GOLD .. "»|r") or (GREY .. "·|r")); r.num:Show(); r.check:Hide()
      r.name:SetText((it.best and GOLD or "") .. it.name .. "|r" .. GREY .. "  " .. it.step .. "|r")
      r.info:SetText("~" .. it.cost .. " min")
    end
    return i
  end

  if not st.ach then
    zName:SetText(st.zoneName or "Zone inconnue")
    zBar:Hide()
    bPlace:Disable(); bClear:Disable()
    local n = ShowNext(0)
    if n > 0 then
      zMood:SetText(GOLD .. "Et ensuite ?|r  Le plus rentable depuis ici :")
      zEmpty:Hide(); zScroll:Show()
      zContent:SetHeight(n * ROW_H)
    else
      zMood:SetText("")
      zEmpty:SetText(GREY .. "Pas de haut fait d'exploration ici.|r")
      zEmpty:Show(); zScroll:Hide()
    end
    return
  end

  local done, total = #st.done, st.total
  zName:SetText(st.ach.mapName or st.zoneName or st.ach.name)
  zBar:Show(); zBar:Set(done, total)
  zBar.text:SetText(string.format("%d / %d  —  %d %%", done, total, math.floor(done / math.max(total, 1) * 100 + 0.5)))
  bClear:Enable()

  if #st.missing == 0 then
    zMood:SetText(GREEN .. "Zone explorée !|r " ..
      (#st.flights > 0 and (BLUE .. "Prends le vol, puis :|r ") or "") .. GOLD .. "Et ensuite ?|r")
    if #st.route > 0 then bPlace:Enable() else bPlace:Disable() end
  else
    local pct, mood = done / math.max(total, 1), MOODS[1][2]
    for _, m in ipairs(MOODS) do if pct >= m[1] then mood = m[2] end end
    local relief = ""
    local r, kind = ns.Ratio(st.ach.data and st.ach.data.name)
    if kind then relief = GREY .. string.format("  · relief ×%.1f (appris)", r) .. "|r" end
    zMood:SetText(mood .. (ns.placed and (GREEN .. "  Marqueurs posés.|r") or "") .. relief)
    bPlace:Enable()
  end
  zEmpty:Hide(); zScroll:Show()

  -- manquantes d'abord (dans l'ordre de parcours), puis les explorées
  local i = 0
  if #st.missing == 0 then
    for _, it in ipairs(st.route) do   -- points de vol à prendre avant de partir
      i = i + 1
      local r = ZoneRow(i); r.item = it; r:Show()
      r.num:SetText(FLY_ICON); r.num:Show(); r.check:Hide()
      r.name:SetText(BLUE .. "Vol : " .. it.name .. "|r")
      r.info:SetText(InfoText(it))
    end
    i = ShowNext(i)
    for _, it in ipairs(st.done) do
      i = i + 1
      local r = ZoneRow(i); r.item = it; r:Show()
      r.num:Hide(); r.check:Show()
      r.name:SetText(GREY .. it.name .. "|r")
      r.info:SetText("")
    end
    zContent:SetHeight(math.max(1, i * ROW_H))
    return
  end
  for _, it in ipairs(st.route) do
    i = i + 1
    local r = ZoneRow(i); r.item = it; r:Show()
    r.num:SetText((it.fp or it.hop) and FLY_ICON or (GOLD .. it.index .. ".|r")); r.num:Show(); r.check:Hide()
    if it.hop then
      r.name:SetText(BLUE .. it.name .. "|r" .. GREY .. "  depuis " .. it.depName .. "|r")
    else
      r.name:SetText(it.fp and (BLUE .. "Vol : " .. it.name .. "|r") or it.name)
    end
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
-- En-tête : points d'Héritage + une carte par continent (cliquer = filtrer).
-- Puis deux vues : la liste des zones, ou l'itinéraire optimisé pour finir.
local ap = pages[2]
local CONT_NAME = { EK = "Royaumes de l'Est", K = "Kalimdor" }
local RefreshAzeroth

local aSummary = CreateFrame("Frame", nil, ap)
aSummary:SetPoint("TOPLEFT", 0, 0); aSummary:SetPoint("RIGHT", 0, 0); aSummary:SetHeight(18)
aSummary:EnableMouse(true)
aSummary.text = aSummary:CreateFontString(nil, "OVERLAY", "GameFontNormal")
aSummary.text:SetPoint("LEFT"); aSummary.text:SetPoint("RIGHT"); aSummary.text:SetJustifyH("LEFT")
aSummary:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Défis d'Héritage d'exploration : 3 points")
  GameTooltip:AddLine("• Royaumes de l'Est (23 zones) : 1 point", 1, 1, 1)
  GameTooltip:AddLine("• Kalimdor (20 zones) : 1 point", 1, 1, 1)
  GameTooltip:AddLine("• Azeroth, les deux continents : 1 point de plus", 1, 1, 1)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("L'exploration compte par personnage, les points pour tout le compte. Finir d'abord le continent le plus avancé fait gagner son point plus tôt.", 0.8, 0.8, 0.8, true)
  GameTooltip:Show()
end)
aSummary:SetScript("OnLeave", GameTooltip_Hide)

-- cartes de continent
local cards = {}
for i, key in ipairs({ "EK", "K" }) do
  local c = CreateFrame("Button", nil, ap)
  c:SetSize(169, 40)
  c:SetPoint("TOPLEFT", (i - 1) * 181, -22)
  c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints()
  local hl = c:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  c.label:SetPoint("TOPLEFT", 6, -4); c.label:SetPoint("RIGHT", -6, 0); c.label:SetJustifyH("LEFT")
  c.bar = Bar(c, 12)
  c.bar:SetPoint("BOTTOMLEFT", 6, 5); c.bar:SetPoint("RIGHT", -6, 0)
  c.key = key
  c:SetScript("OnClick", function(self)
    ExploreForeverDB.azFilter = (ExploreForeverDB.azFilter == self.key) and nil or self.key
    Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
    RefreshAzeroth()
  end)
  c:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(CONT_NAME[self.key])
    GameTooltip:AddLine(ExploreForeverDB.azFilter == self.key and "Clic : afficher les deux continents" or "Clic : n'afficher que ce continent", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  c:SetScript("OnLeave", GameTooltip_Hide)
  cards[key] = c
end

-- vue et options
local bZones = CreateFrame("Button", nil, ap, "UIPanelButtonTemplate")
bZones:SetSize(64, 20); bZones:SetPoint("TOPLEFT", 0, -68); bZones:SetText("Zones")
local bRoute = CreateFrame("Button", nil, ap, "UIPanelButtonTemplate")
bRoute:SetSize(80, 20); bRoute:SetPoint("LEFT", bZones, "RIGHT", 3, 0); bRoute:SetText("Itinéraire")
local bChars = CreateFrame("Button", nil, ap, "UIPanelButtonTemplate")
bChars:SetSize(64, 20); bChars:SetPoint("LEFT", bRoute, "RIGHT", 3, 0); bChars:SetText("Persos")
bZones:SetScript("OnClick", function() ExploreForeverDB.azView = "zones"; RefreshAzeroth() end)
bRoute:SetScript("OnClick", function() ExploreForeverDB.azView = "route"; RefreshAzeroth() end)
bChars:SetScript("OnClick", function() ExploreForeverDB.azView = "chars"; RefreshAzeroth() end)
bChars:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Tes personnages")
  GameTooltip:AddLine("L'exploration compte par personnage : voici où en est chacun, et lequel est le plus proche d'un point d'Héritage. Un personnage apparaît ici après une connexion avec l'addon.", 1, 1, 1, true)
  GameTooltip:Show()
end)
bChars:SetScript("OnLeave", GameTooltip_Hide)

-- 8. durée de session pour l'itinéraire
local SESSIONS = { { "30m", 30 }, { "1h", 60 }, { "2h", 120 }, { "Tout", false } }
local sessionBar = CreateFrame("Frame", nil, ap)
sessionBar:SetSize(120, 20); sessionBar:SetPoint("LEFT", bChars, "RIGHT", 6, 0)
local sessionBtns = {}
for i, s in ipairs(SESSIONS) do
  local b = TinyButton(sessionBar, s[1], s[2] and ("Session de " .. s[1] .. " : l'itinéraire s'arrête là où le temps est écoulé") or "Itinéraire complet")
  b:SetSize(i == 4 and 32 or 26, 18)
  b:SetPoint("LEFT", sessionBar, "LEFT", (i - 1) * 29, 0)
  b.value = s[2]
  b:SetScript("OnClick", function(self)
    ExploreForeverDB.session = self.value or nil
    RefreshAzeroth()
  end)
  sessionBtns[i] = b
end
bRoute:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Itinéraire optimisé")
  GameTooltip:AddLine("L'ordre des zones qui demande le moins de déplacements pour finir le continent choisi : à pied, en vol (tes points de vol connus, et ceux que tu récupères en route), en bateau, en zeppelin ou en tram, selon ta faction. Les zones trop hautes pour ton niveau sont gardées pour plus tard.", 1, 1, 1, true)
  GameTooltip:Show()
end)
bRoute:SetScript("OnLeave", GameTooltip_Hide)

local cbDone = CreateFrame("CheckButton", nil, ap, "UICheckButtonTemplate")
cbDone:SetSize(22, 22); cbDone:SetPoint("LEFT", bChars, "RIGHT", 4, 0)
local cbDoneText = ap:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbDoneText:SetPoint("LEFT", cbDone, "RIGHT", 0, 1); cbDoneText:SetText("Cacher finies")
cbDone:SetScript("OnClick", function(self) ExploreForeverDB.hideDone = self:GetChecked() and true or false; RefreshAzeroth() end)

local aScroll = Scroll(ap)
aScroll:SetPoint("TOPLEFT", 0, -94)
aScroll:SetPoint("BOTTOMRIGHT", aScroll.hasBar and -24 or 0, 0)
local aContent = aScroll.content

---------------------------------------------------------------- lignes (trois modèles réutilisés)
local zonePool, stepPool, headPool = {}, {}, {}
local AROW_H, STEP_H, HEAD_H = 30, 34, 22

local function ZoneTooltip(self)
  local row = self.row
  if not row then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(row.name)
  if row.info then
    GameTooltip:AddLine(string.format("Niveaux %d-%d · %s", row.info[2], row.info[3], CONT_NAME[row.info[1]]), 0.8, 0.8, 0.8)
  else
    GameTooltip:AddLine("Ne compte pas pour les défis d'Héritage.", 0.6, 0.6, 0.6)
  end
  if self.hops then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Pour y aller : " .. self.hops, 0.55, 0.83, 1, true)
  end
  GameTooltip:AddLine(" ")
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
end

local function NewZoneRow()
  local r = CreateFrame("Frame", nil, aContent)
  r:SetHeight(AROW_H); r:EnableMouse(true)
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(24, 24); r.icon:SetPoint("LEFT", 2, 0)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("TOPLEFT", 32, -2); r.name:SetPoint("RIGHT", -116, 0); r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.tag:SetPoint("BOTTOMLEFT", 32, 2); r.tag:SetPoint("RIGHT", -116, 0); r.tag:SetJustifyH("LEFT")
  r.tag:SetWordWrap(false)
  r.bar = Bar(r, 14)
  r.bar:SetPoint("RIGHT", -4, 0); r.bar:SetWidth(106)
  r:SetScript("OnEnter", ZoneTooltip)
  r:SetScript("OnLeave", GameTooltip_Hide)
  return r
end

local function NewStepRow()
  local r = CreateFrame("Frame", nil, aContent)
  r:SetHeight(STEP_H); r:EnableMouse(true)
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  r.num = r:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  r.num:SetPoint("LEFT", 2, 0); r.num:SetWidth(26); r.num:SetJustifyH("CENTER")
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("TOPLEFT", 32, -3); r.name:SetPoint("RIGHT", -96, 0); r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.right:SetPoint("TOPRIGHT", -4, -4); r.right:SetWidth(92); r.right:SetJustifyH("RIGHT")
  r.hopsText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.hopsText:SetPoint("BOTTOMLEFT", 32, 3); r.hopsText:SetPoint("RIGHT", -4, 0); r.hopsText:SetJustifyH("LEFT")
  r.hopsText:SetWordWrap(false)
  r:SetScript("OnEnter", ZoneTooltip)
  r:SetScript("OnLeave", GameTooltip_Hide)
  return r
end

local function NewHeadRow()
  local r = CreateFrame("Frame", nil, aContent)
  r:SetHeight(HEAD_H)
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  r.text:SetPoint("BOTTOMLEFT", 2, 3); r.text:SetPoint("RIGHT", -4, 0); r.text:SetJustifyH("LEFT")
  r.text:SetWordWrap(false)
  local line = r:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1); line:SetPoint("BOTTOMLEFT", 0, 0); line:SetPoint("BOTTOMRIGHT", 0, 0)
  line:SetColorTexture(1, 0.82, 0, 0.3)
  return r
end

-- Distributeur de lignes : chaque rafraîchissement repart du haut
local cursor, used
local function Take(pool, maker, height)
  used[pool] = (used[pool] or 0) + 1
  local r = pool[used[pool]]
  if not r then r = maker(); pool[used[pool]] = r end
  r:ClearAllPoints()
  r:SetPoint("TOPLEFT", aContent, "TOPLEFT", 0, -cursor)
  r:SetPoint("RIGHT", aContent, "RIGHT", 0, 0)
  r:Show()
  cursor = cursor + height
  return r
end

local function Head(text) local h = Take(headPool, NewHeadRow, HEAD_H); h.text:SetText(text); return h end

local TAGS = {
  level = GREEN .. "À ton niveau|r",
  easy = GREY .. "Facile|r",
  high = RED .. "Trop haut|r",
}

local function ZoneTag(row)
  if row.done == row.total then
    return (ns.FlightsSynced() and #ns.MissingFlights(row.ach.data, row.ach.mapID) > 0) and (BLUE .. "Vol à prendre|r") or ""
  elseif row.info then
    local tag = string.format("%s  %s(%d-%d)|r", TAGS[row.tag] or "", GREY, row.info[2], row.info[3])
    if row.hostile then tag = tag .. RED .. " · ennemi|r" end
    if #ns.MissingFlights(row.ach.data, row.ach.mapID) > 0 then tag = tag .. BLUE .. " · vol|r" end
    return tag
  end
  return GREY .. "hors défis d'Héritage|r"
end

local function FillZone(r, row, hops)
  r.row, r.hops = row, hops
  r.icon:SetTexture(row.icon or MAP_ICON)
  r.name:SetText(row.done == row.total and (GREY .. row.name .. "|r") or row.name)
  r.bar:Set(row.done, row.total)
  r.bar.text:SetText(row.done == row.total and "Terminé" or (row.done .. " / " .. row.total))
  r.tag:SetText(ZoneTag(row))
end

local function NameOfZone(rowsByZone)
  return function(zone)
    local r = rowsByZone[zone]
    if r then return r.name end
    for _, a in ipairs(ns.achs) do
      if a.data and a.data.name == zone and a.mapName then return a.mapName end
    end
    return zone
  end
end

---------------------------------------------------------------- vue « Persos »
local charPool = {}
local CROW_H = 28
local function NewCharRow()
  local r = CreateFrame("Frame", nil, aContent)
  r:SetHeight(CROW_H)
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  r:EnableMouse(true)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("TOPLEFT", 4, -2); r.name:SetPoint("RIGHT", -150, 0); r.name:SetJustifyH("LEFT")
  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("BOTTOMLEFT", 4, 2); r.sub:SetPoint("RIGHT", -150, 0); r.sub:SetJustifyH("LEFT")
  r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.right:SetPoint("RIGHT", -4, 0); r.right:SetWidth(146); r.right:SetJustifyH("RIGHT")
  return r
end

local function ClassColor(class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if not c then return "|cffffffff" end
  return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

local function ShowChars()
  local chars = ns.Chars()
  if #chars == 0 then Head(GREY .. "Aucun personnage enregistré pour l'instant.|r") return end
  local best = chars[1]
  local remEK, remK = 23 - best.ek, 20 - best.k
  local cont, rem = (remEK <= remK) and "Royaumes de l'Est" or "Kalimdor", math.min(remEK, remK)
  if rem > 0 then
    Head(string.format("%sLe plus proche d'un point :|r %s%s|r", GOLD, ClassColor(best.class), best.name))
    local h = Head(GREY .. string.format("encore %d zone(s) en %s", rem, cont) .. "|r")
    h.text:SetFontObject("GameFontHighlightSmall")
  else
    Head(GREEN .. "Un continent est déjà terminé sur " .. best.name .. " !|r")
  end
  Head(GOLD .. "Tes personnages|r")
  local me = UnitName and UnitName("player")
  for _, c in ipairs(chars) do
    local r = Take(charPool, NewCharRow, CROW_H)
    r.name:SetText(ClassColor(c.class) .. c.name .. "|r" .. (c.name == me and (GREY .. "  (connecté)|r") or ""))
    r.sub:SetText(GREY .. string.format("niv. %d · %s · %s", c.level or 0,
      c.faction == "H" and "Horde" or (c.faction == "A" and "Alliance" or "?"), c.realm or "") .. "|r")
    local function part(label, n, total) return (n >= total and GREEN or "") .. label .. " " .. n .. "/" .. total .. "|r" end
    r.right:SetText(part("Est", c.ek, 23) .. "  " .. part("Kal", c.k, 20) .. "  " .. GOLD .. (c.points or 0) .. " pt|r")
  end
end

---------------------------------------------------------------- vue « Zones »
local function ShowZones(rows, filter)
  local shown = 0
  for _, row in ipairs(rows) do
    local inFilter = not filter or (row.info and row.info[1] == filter)
    local hidden = ExploreForeverDB.hideDone and row.done == row.total
    if inFilter and not hidden then
      shown = shown + 1
      FillZone(Take(zonePool, NewZoneRow, AROW_H), row)
    end
  end
  if shown == 0 then Head(GREEN .. "Rien à faire ici, tout est exploré !|r") end
end

---------------------------------------------------------------- vue « Itinéraire »
local function ShowRoute(rows, filter)
  local budget = ExploreForeverDB.session
  local plan = ns.PlanRoute(filter, budget)
  local byZone = {}
  for _, row in ipairs(rows) do if row.ach.data then byZone[row.ach.data.name] = row end end
  local nameOf = NameOfZone(byZone)

  local title = filter and CONT_NAME[filter] or "Azeroth"
  if #plan.steps == 0 and #plan.later == 0 and #plan.unreachable == 0 then
    Head(GREEN .. title .. " : tout est exploré !|r")
    return
  end
  if budget then
    local n = plan.cut and (plan.cut - 1) or #plan.steps
    local subs = 0
    for k = 1, n do subs = subs + (plan.steps[k].row.total - plan.steps[k].row.done) end
    Head(string.format("Session de %s : %d zone(s), ~%d sous-zones", budget >= 60 and (budget / 60 .. " h") or (budget .. " min"), n, subs))
  else
    Head(string.format("%s : %d zone(s), ~%d min (trajets ~%d min)", title, #plan.steps, math.floor(plan.elapsed + 0.5), plan.total))
  end
  if ns.SpeedFactor then
    local _, label = ns.SpeedFactor()
    local hs = ns.Hearth and ns.Hearth()
    local h = Head(GREY .. "Vitesse : " .. label .. (hs and ("  ·  Foyer : " .. hs.name .. (hs.ready and " (prête)" or (" (" .. hs.remain .. " min)"))) or "") .. "|r")
    h.text:SetFontObject("GameFontHighlightSmall")
  end
  if not plan.flightsKnown then
    local h = Head(GREY .. "Points de vol inconnus : ouvre un maître de vol pour un meilleur calcul.|r")
    h.text:SetFontObject("GameFontHighlightSmall")
  end
  for i, s in ipairs(plan.steps) do
    if plan.cut and i == plan.cut then
      Head(GREY .. "Fin de la session. La suite pour une prochaine fois :|r")
    end
    local after = plan.cut and i >= plan.cut
    local r = Take(stepPool, NewStepRow, STEP_H)
    local hops = ns.HopsText(s.hops, nameOf)
    r.row, r.hops = s.row, hops
    r.num:SetText((after and GREY or GOLD) .. i .. "|r")
    r.name:SetText((after and GREY or "") .. s.row.name .. "|r" .. GREY .. "  " .. (s.row.total - s.row.done) .. " restante(s) · " .. math.floor(s.elapsed + 0.5) .. " min|r")
    r.right:SetText((TAGS[s.row.tag] or "") .. (s.row.hostile and (RED .. " · ennemi|r") or ""))
    r.hopsText:SetText(BLUE .. hops .. "|r")
  end
  if #plan.later > 0 then
    Head(RED .. "Plus tard (trop haut pour ton niveau)|r")
    for _, row in ipairs(plan.later) do FillZone(Take(zonePool, NewZoneRow, AROW_H), row) end
  end
  if #plan.unreachable > 0 then
    Head(GREY .. "Pas de trajet connu|r")
    for _, row in ipairs(plan.unreachable) do FillZone(Take(zonePool, NewZoneRow, AROW_H), row) end
  end
end

---------------------------------------------------------------- rafraîchissement de l'onglet
RefreshAzeroth = function()
  local db = ExploreForeverDB
  if db.hideDone == nil then db.hideDone = true end
  local rows, ex = ns.AllProgress()
  local filter = db.azFilter

  aSummary.text:SetText(string.format("%sDéfis d'Héritage d'exploration : %d / 3 points|r  %s(%d/43 zones)|r",
    GOLD, ex.points, GREY, ex.done))
  for key, c in pairs(cards) do
    local n, total, done = ex[key], ns.CONTINENT_TOTAL[key], ex[key .. "done"]
    c.label:SetText((done and GREEN or "") .. CONT_NAME[key] .. "|r" ..
      (ex.focus == key and not done and (GOLD .. "  prioritaire|r") or "") ..
      (done and "  |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t" or ""))
    c.bar:Set(n, total)
    c.bar.text:SetText(n .. " / " .. total)
    if filter == key then c.bg:SetColorTexture(1, 0.82, 0, 0.18)
    elseif filter then c.bg:SetColorTexture(0, 0, 0, 0.5)
    else c.bg:SetColorTexture(1, 1, 1, 0.05) end
  end

  local view = db.azView or "zones"
  for b, v in pairs({ [bZones] = "zones", [bRoute] = "route", [bChars] = "chars" }) do
    if v == view then b:LockHighlight() else b:UnlockHighlight() end
  end
  cbDone:SetChecked(db.hideDone)
  if view == "zones" then cbDone:Show(); cbDoneText:Show() else cbDone:Hide(); cbDoneText:Hide() end
  if view == "route" then sessionBar:Show() else sessionBar:Hide() end
  for _, b in ipairs(sessionBtns) do
    b.t:SetTextColor(1, 1, 1)
    if (b.value or nil) == (db.session or nil) then b.t:SetTextColor(1, 0.82, 0) end
  end

  for _, pool in ipairs({ zonePool, stepPool, headPool, charPool }) do
    for _, r in ipairs(pool) do r:Hide(); r.row = nil; r.hops = nil end
  end
  cursor, used = 0, {}
  if view == "route" then ShowRoute(rows, filter)
  elseif view == "chars" then ns.SaveChar(); ShowChars()
  else ShowZones(rows, filter) end
  aContent:SetHeight(math.max(1, cursor))
end

---------------------------------------------------------------- page 3 : Vols
local vp = pages[3]

local vSummary = vp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
vSummary:SetPoint("TOPLEFT", 0, -2); vSummary:SetPoint("RIGHT", 0, 0); vSummary:SetJustifyH("LEFT")

local vBar = Bar(vp, 16)
vBar:SetPoint("TOPLEFT", 0, -22); vBar:SetPoint("RIGHT", 0, 0)

local cbKnown = CreateFrame("CheckButton", nil, vp, "UICheckButtonTemplate")
cbKnown:SetSize(22, 22); cbKnown:SetPoint("TOPLEFT", -2, -42)
local cbKnownText = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbKnownText:SetPoint("LEFT", cbKnown, "RIGHT", 0, 1); cbKnownText:SetText("Masquer les vols connus")
cbKnown:SetScript("OnClick", function(self) ExploreForeverDB.hideKnownFP = self:GetChecked() and true or false; ns.RefreshFlights() end)

local cbRoute = CreateFrame("CheckButton", nil, vp, "UICheckButtonTemplate")
cbRoute:SetSize(22, 22); cbRoute:SetPoint("TOPLEFT", 180, -42)
local cbRouteText = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbRouteText:SetPoint("LEFT", cbRoute, "RIGHT", 0, 1); cbRouteText:SetText("Ajouter au trajet")
cbRoute:SetScript("OnClick", function(self)
  ExploreForeverDB.flights = self:GetChecked() and true or false
  ns.Update(ns.placed)
end)
cbRoute:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Ajouter au trajet")
  GameTooltip:AddLine("Les vols de ta zone que tu ne connais pas s'ajoutent aux marqueurs et au trajet d'exploration.", 1, 1, 1, true)
  GameTooltip:Show()
end)
cbRoute:SetScript("OnLeave", GameTooltip_Hide)

local vNote = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
vNote:SetPoint("TOPLEFT", 0, -68); vNote:SetPoint("RIGHT", 0, 0); vNote:SetJustifyH("LEFT")

local vScroll = Scroll(vp)
vScroll:SetPoint("TOPLEFT", 0, -84)
vScroll:SetPoint("BOTTOMRIGHT", vScroll.hasBar and -24 or 0, 0)
local vContent = vScroll.content
local vRows, vHeads = {}, {}
local VROW_H = 24

local function FlightRow(i)
  if vRows[i] then return vRows[i] end
  local r = CreateFrame("Button", nil, vContent)
  r:SetHeight(VROW_H)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 4, 0)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("LEFT", 26, 0); r.name:SetPoint("RIGHT", -150, 0); r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.zone = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.zone:SetPoint("RIGHT", -4, 0); r.zone:SetWidth(146); r.zone:SetJustifyH("RIGHT")
  r.zone:SetWordWrap(false)
  r:SetScript("OnClick", function(self, button)
    local it = self.item
    if not it then return end
    if button == "RightButton" then
      if ns.ToggleFlag(it, it.zone) then ns.Print(it.name .. " : position signalée erronée.") else ns.Print(it.name .. " : signalement annulé.") end
      ns.RefreshFlights()
      return
    end
    if it.known then return end
    if it.map and ns.Goto(it) then ns.Print("cap sur le point de vol " .. it.name .. " !"); Sound("MAP_PING")
    else ns.Print(it.name .. " : impossible de poser un marqueur (carte de la zone inconnue).") end
  end)
  r:SetScript("OnEnter", function(self)
    local it = self.item
    if not it then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(it.name)
    GameTooltip:AddLine(it.zoneName .. "  (" .. ns.XY(it.x, it.y) .. ")", 0.8, 0.8, 0.8)
    if it.flagged then GameTooltip:AddLine("Position signalée erronée par toi.", 1, 0.3, 0.3) end
    if it.known then GameTooltip:AddLine("Déjà connu.", 0.5, 1, 0.5)
    elseif it.unsure then GameTooltip:AddLine("Pas encore vérifié : ouvre la carte d'un maître de vol.", 1, 0.82, 0, true)
    else GameTooltip:AddLine("À récupérer. Clic : poser un marqueur.", 0.55, 0.83, 1) end
    GameTooltip:AddLine(it.flagged and "Clic droit : annuler le signalement" or "Clic droit : signaler la position comme erronée", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", GameTooltip_Hide)
  vRows[i] = r
  return r
end

local function FlightHead(i)
  if vHeads[i] then return vHeads[i] end
  local h = CreateFrame("Frame", nil, vContent)
  h:SetHeight(22)
  h.text = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.text:SetPoint("BOTTOMLEFT", 2, 3)
  local line = h:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1); line:SetPoint("BOTTOMLEFT", 0, 0); line:SetPoint("BOTTOMRIGHT", 0, 0)
  line:SetColorTexture(1, 0.82, 0, 0.3)
  vHeads[i] = h
  return h
end

function ns.RefreshFlights()
  local db = ExploreForeverDB
  if db.hideKnownFP == nil then db.hideKnownFP = true end
  cbKnown:SetChecked(db.hideKnownFP)
  cbRoute:SetChecked(db.flights ~= false)
  for _, r in ipairs(vRows) do r:Hide(); r.item = nil end
  for _, h in ipairs(vHeads) do h:Hide() end

  local my = ns.MyFaction and ns.MyFaction()
  local list = ns.AllFlights()
  local known, total = 0, #list
  for _, f in ipairs(list) do if f.known then known = known + 1 end end
  vSummary:SetText(string.format("%sPoints de vol %s|r", GOLD, my == "H" and "de la Horde" or (my == "A" and "de l'Alliance" or "")))
  vBar:Set(known, total)
  vBar.text:SetText(known .. " / " .. total .. " connus")
  if ns.FlightsSynced() then
    vNote:SetText(GREY .. "Synchronisé. Clic sur un vol à récupérer : marqueur.|r")
  else
    vNote:SetText(RED .. "Pas encore vérifié : ouvre la carte d'un maître de vol pour savoir lesquels tu connais.|r")
  end

  local y, nr, nh, lastCont, lastZone = 0, 0, 0, nil, nil
  local CONT = { EK = "Royaumes de l'Est", K = "Kalimdor" }
  for _, f in ipairs(list) do
    if not (db.hideKnownFP and f.known) then
      if f.cont ~= lastCont then
        nh = nh + 1
        local h = FlightHead(nh)
        h:ClearAllPoints(); h:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, -y); h:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
        h.text:SetText(CONT[f.cont] or "Autres")
        h:Show()
        y = y + 22
        lastCont = f.cont
      end
      nr = nr + 1
      local r = FlightRow(nr)
      r.item = f
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, -y); r:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
      if f.known then
        r.icon:SetTexture(CHECK_TEX); r.name:SetText(GREY .. f.name .. "|r")
      else
        r.icon:SetTexture("Interface\\TaxiFrame\\UI-Taxi-Icon-Green")
        r.name:SetText((f.unsure and "" or BLUE) .. f.name .. (f.unsure and (GREY .. "  ?|r") or "|r"))
      end
      r.zone:SetText(GREY .. f.zoneName .. "|r" .. (f.flagged and " |TInterface\\COMMON\\Indicator-Red:10|t" or ""))
      r:Show()
      y = y + VROW_H
    end
  end
  if nr == 0 then
    nh = nh + 1
    local h = FlightHead(nh)
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, 0); h:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
    h.text:SetText(GREEN .. "Tous les points de vol de ta faction sont connus !|r")
    h:Show(); y = 22
  end
  vContent:SetHeight(math.max(1, y))
end

---------------------------------------------------------------- page 4 : Données
-- Partage automatique, tes relevés (export / import), ce qui vient des autres joueurs.
local dp = pages[4]

local function Section(text, y)
  local fs = dp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  fs:SetPoint("TOPLEFT", 0, y); fs:SetText(text)
  local line = dp:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1); line:SetPoint("TOPLEFT", 0, y - 16); line:SetPoint("RIGHT", dp, "RIGHT", 0, 0)
  line:SetColorTexture(1, 0.82, 0, 0.3)
  return fs
end
local function Lines(y)
  local fs = dp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", 0, y); fs:SetPoint("RIGHT", dp, "RIGHT", 0, 0)
  fs:SetJustifyH("LEFT"); fs:SetJustifyV("TOP"); fs:SetSpacing(2)
  return fs
end

-- partage automatique
Section("Partage automatique", 0)
local cbShare = CreateFrame("CheckButton", nil, dp, "UICheckButtonTemplate")
cbShare:SetSize(22, 22); cbShare:SetPoint("TOPLEFT", -2, -20)
local shareLabel = dp:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
shareLabel:SetPoint("LEFT", cbShare, "RIGHT", 0, 1)
cbShare:SetScript("OnClick", function(self) ns.SetShare(self:GetChecked()); ns.RefreshUI() end)
local shareStatus = Lines(-46)
local shareHelp = Lines(-62)
shareHelp:SetText(GREY .. "Tes relevés circulent en arrière-plan entre les joueurs qui ont l'addon (ton royaume, ta faction). Une donnée reçue ne sert que si au moins 3 joueurs la confirment. Aucun nom n'est conservé.|r")

-- mes relevés
Section("Mes relevés", -104)
local mineText = Lines(-126)
local bExport = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bExport:SetSize(110, 22); bExport:SetPoint("TOPLEFT", 0, -178); bExport:SetText("Exporter")
bExport:SetScript("OnClick", function() ns.ShowShare("export") end)
bExport:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Exporter mes relevés")
  GameTooltip:AddLine("Un texte à copier : pour le partager, ou l'envoyer au développeur pour corriger la base de l'addon.", 1, 1, 1, true)
  GameTooltip:Show()
end)
bExport:SetScript("OnLeave", GameTooltip_Hide)
local bImport = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bImport:SetSize(110, 22); bImport:SetPoint("LEFT", bExport, "RIGHT", 6, 0); bImport:SetText("Importer")
bImport:SetScript("OnClick", function() ns.ShowShare("import") end)

-- reçu des autres
Section("Reçu des autres joueurs", -214)
local netText = Lines(-236)
local bClear = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bClear:SetSize(200, 22); bClear:SetPoint("TOPLEFT", 0, -292); bClear:SetText("Effacer les données reçues")
bClear:SetScript("OnClick", function()
  ns.ClearReceived()
  ns.Print("données reçues des autres joueurs effacées (tes relevés sont conservés).")
  ns.Update(ns.placed)
end)
bClear:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Effacer les données reçues")
  GameTooltip:AddLine("Oublie tout ce qui vient des autres joueurs. Tes propres relevés ne sont pas touchés. Le partage recommencera à se remplir.", 1, 1, 1, true)
  GameTooltip:Show()
end)
bClear:SetScript("OnLeave", GameTooltip_Hide)

local function RefreshData()
  local s = ns.NetStatus()
  local d = ns.DataStats()
  cbShare:SetChecked(s.enabled)
  shareLabel:SetText(s.enabled and (GREEN .. "Activé|r") or (RED .. "Désactivé|r"))
  if s.enabled then
    shareStatus:SetText(string.format("%s  ·  %d joueur(s) entendu(s)  ·  %d paquet(s) envoyé(s)",
      s.joined and (GREEN .. "Canal rejoint|r") or (GREY .. "Connexion au canal…|r"), s.heard, s.sent))
  else
    shareStatus:SetText(GREY .. "Rien n'est envoyé ni utilisé.|r")
  end
  mineText:SetText(string.format(
    "Positions relevées : %s%d|r   ·   corrections : %s%d|r   ·   signalements : %s%d|r\n" ..
    "Passages entre zones : %s%d|r   ·   relief : %s%d|r paire(s), %s%d|r zone(s)\n" ..
    "Vols chronométrés : %s%d|r   ·   traversées mesurées : %s%d|r",
    GOLD, d.auto, GOLD, d.manual, GOLD, d.flags, GOLD, d.passes, GOLD, d.legs, GOLD, d.rugged, GOLD, d.flights, GOLD, d.crossings))
  netText:SetText(string.format(
    "Données reçues : %s%d|r, dont %s%d|r retenue(s) (confirmées par 3 joueurs ou plus)\n" ..
    "Positions : %s%d|r / %d   ·   signalements : %s%d|r / %d\n" ..
    "Relief : %s%d|r / %d   ·   passages : %s%d|r / %d",
    GOLD, d.netTotal, GREEN, d.netKept,
    GREEN, d.netP.kept, d.netP.total, GREEN, d.netE.kept, d.netE.total,
    GREEN, d.netL.kept + d.netR.kept, d.netL.total + d.netR.total, GREEN, d.netW.kept, d.netW.total))
end

---------------------------------------------------------------- page 5 : Notes
local np = pages[5]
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

---------------------------------------------------------------- rafraîchissement de l'onglet
RefreshAzeroth = function()
  local db = ExploreForeverDB
  if db.hideDone == nil then db.hideDone = true end
  local rows, ex = ns.AllProgress()
  local filter = db.azFilter

  aSummary.text:SetText(string.format("%sDéfis d'Héritage d'exploration : %d / 3 points|r  %s(%d/43 zones)|r",
    GOLD, ex.points, GREY, ex.done))
  for key, c in pairs(cards) do
    local n, total, done = ex[key], ns.CONTINENT_TOTAL[key], ex[key .. "done"]
    c.label:SetText((done and GREEN or "") .. CONT_NAME[key] .. "|r" ..
      (ex.focus == key and not done and (GOLD .. "  prioritaire|r") or "") ..
      (done and "  |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t" or ""))
    c.bar:Set(n, total)
    c.bar.text:SetText(n .. " / " .. total)
    if filter == key then c.bg:SetColorTexture(1, 0.82, 0, 0.18)
    elseif filter then c.bg:SetColorTexture(0, 0, 0, 0.5)
    else c.bg:SetColorTexture(1, 1, 1, 0.05) end
  end

  local view = db.azView or "zones"
  for b, v in pairs({ [bZones] = "zones", [bRoute] = "route", [bChars] = "chars" }) do
    if v == view then b:LockHighlight() else b:UnlockHighlight() end
  end
  cbDone:SetChecked(db.hideDone)
  if view == "zones" then cbDone:Show(); cbDoneText:Show() else cbDone:Hide(); cbDoneText:Hide() end
  if view == "route" then sessionBar:Show() else sessionBar:Hide() end
  for _, b in ipairs(sessionBtns) do
    b.t:SetTextColor(1, 1, 1)
    if (b.value or nil) == (db.session or nil) then b.t:SetTextColor(1, 0.82, 0) end
  end

  for _, pool in ipairs({ zonePool, stepPool, headPool, charPool }) do
    for _, r in ipairs(pool) do r:Hide(); r.row = nil; r.hops = nil end
  end
  cursor, used = 0, {}
  if view == "route" then ShowRoute(rows, filter)
  elseif view == "chars" then ns.SaveChar(); ShowChars()
  else ShowZones(rows, filter) end
  aContent:SetHeight(math.max(1, cursor))
end

---------------------------------------------------------------- page 3 : Vols
local vp = pages[3]

local vSummary = vp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
vSummary:SetPoint("TOPLEFT", 0, -2); vSummary:SetPoint("RIGHT", 0, 0); vSummary:SetJustifyH("LEFT")

local vBar = Bar(vp, 16)
vBar:SetPoint("TOPLEFT", 0, -22); vBar:SetPoint("RIGHT", 0, 0)

local cbKnown = CreateFrame("CheckButton", nil, vp, "UICheckButtonTemplate")
cbKnown:SetSize(22, 22); cbKnown:SetPoint("TOPLEFT", -2, -42)
local cbKnownText = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbKnownText:SetPoint("LEFT", cbKnown, "RIGHT", 0, 1); cbKnownText:SetText("Masquer les vols connus")
cbKnown:SetScript("OnClick", function(self) ExploreForeverDB.hideKnownFP = self:GetChecked() and true or false; ns.RefreshFlights() end)

local cbRoute = CreateFrame("CheckButton", nil, vp, "UICheckButtonTemplate")
cbRoute:SetSize(22, 22); cbRoute:SetPoint("TOPLEFT", 180, -42)
local cbRouteText = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbRouteText:SetPoint("LEFT", cbRoute, "RIGHT", 0, 1); cbRouteText:SetText("Ajouter au trajet")
cbRoute:SetScript("OnClick", function(self)
  ExploreForeverDB.flights = self:GetChecked() and true or false
  ns.Update(ns.placed)
end)
cbRoute:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Ajouter au trajet")
  GameTooltip:AddLine("Les vols de ta zone que tu ne connais pas s'ajoutent aux marqueurs et au trajet d'exploration.", 1, 1, 1, true)
  GameTooltip:Show()
end)
cbRoute:SetScript("OnLeave", GameTooltip_Hide)

local vNote = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
vNote:SetPoint("TOPLEFT", 0, -68); vNote:SetPoint("RIGHT", 0, 0); vNote:SetJustifyH("LEFT")

local vScroll = Scroll(vp)
vScroll:SetPoint("TOPLEFT", 0, -84)
vScroll:SetPoint("BOTTOMRIGHT", vScroll.hasBar and -24 or 0, 0)
local vContent = vScroll.content
local vRows, vHeads = {}, {}
local VROW_H = 24

local function FlightRow(i)
  if vRows[i] then return vRows[i] end
  local r = CreateFrame("Button", nil, vContent)
  r:SetHeight(VROW_H)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 4, 0)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("LEFT", 26, 0); r.name:SetPoint("RIGHT", -150, 0); r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.zone = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.zone:SetPoint("RIGHT", -4, 0); r.zone:SetWidth(146); r.zone:SetJustifyH("RIGHT")
  r.zone:SetWordWrap(false)
  r:SetScript("OnClick", function(self, button)
    local it = self.item
    if not it then return end
    if button == "RightButton" then
      if ns.ToggleFlag(it, it.zone) then ns.Print(it.name .. " : position signalée erronée.") else ns.Print(it.name .. " : signalement annulé.") end
      ns.RefreshFlights()
      return
    end
    if it.known then return end
    if it.map and ns.Goto(it) then ns.Print("cap sur le point de vol " .. it.name .. " !"); Sound("MAP_PING")
    else ns.Print(it.name .. " : impossible de poser un marqueur (carte de la zone inconnue).") end
  end)
  r:SetScript("OnEnter", function(self)
    local it = self.item
    if not it then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(it.name)
    GameTooltip:AddLine(it.zoneName .. "  (" .. ns.XY(it.x, it.y) .. ")", 0.8, 0.8, 0.8)
    if it.flagged then GameTooltip:AddLine("Position signalée erronée par toi.", 1, 0.3, 0.3) end
    if it.known then GameTooltip:AddLine("Déjà connu.", 0.5, 1, 0.5)
    elseif it.unsure then GameTooltip:AddLine("Pas encore vérifié : ouvre la carte d'un maître de vol.", 1, 0.82, 0, true)
    else GameTooltip:AddLine("À récupérer. Clic : poser un marqueur.", 0.55, 0.83, 1) end
    GameTooltip:AddLine(it.flagged and "Clic droit : annuler le signalement" or "Clic droit : signaler la position comme erronée", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", GameTooltip_Hide)
  vRows[i] = r
  return r
end

local function FlightHead(i)
  if vHeads[i] then return vHeads[i] end
  local h = CreateFrame("Frame", nil, vContent)
  h:SetHeight(22)
  h.text = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.text:SetPoint("BOTTOMLEFT", 2, 3)
  local line = h:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1); line:SetPoint("BOTTOMLEFT", 0, 0); line:SetPoint("BOTTOMRIGHT", 0, 0)
  line:SetColorTexture(1, 0.82, 0, 0.3)
  vHeads[i] = h
  return h
end

function ns.RefreshFlights()
  local db = ExploreForeverDB
  if db.hideKnownFP == nil then db.hideKnownFP = true end
  cbKnown:SetChecked(db.hideKnownFP)
  cbRoute:SetChecked(db.flights ~= false)
  for _, r in ipairs(vRows) do r:Hide(); r.item = nil end
  for _, h in ipairs(vHeads) do h:Hide() end

  local my = ns.MyFaction and ns.MyFaction()
  local list = ns.AllFlights()
  local known, total = 0, #list
  for _, f in ipairs(list) do if f.known then known = known + 1 end end
  vSummary:SetText(string.format("%sPoints de vol %s|r", GOLD, my == "H" and "de la Horde" or (my == "A" and "de l'Alliance" or "")))
  vBar:Set(known, total)
  vBar.text:SetText(known .. " / " .. total .. " connus")
  if ns.FlightsSynced() then
    vNote:SetText(GREY .. "Synchronisé. Clic sur un vol à récupérer : marqueur.|r")
  else
    vNote:SetText(RED .. "Pas encore vérifié : ouvre la carte d'un maître de vol pour savoir lesquels tu connais.|r")
  end

  local y, nr, nh, lastCont, lastZone = 0, 0, 0, nil, nil
  local CONT = { EK = "Royaumes de l'Est", K = "Kalimdor" }
  for _, f in ipairs(list) do
    if not (db.hideKnownFP and f.known) then
      if f.cont ~= lastCont then
        nh = nh + 1
        local h = FlightHead(nh)
        h:ClearAllPoints(); h:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, -y); h:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
        h.text:SetText(CONT[f.cont] or "Autres")
        h:Show()
        y = y + 22
        lastCont = f.cont
      end
      nr = nr + 1
      local r = FlightRow(nr)
      r.item = f
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, -y); r:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
      if f.known then
        r.icon:SetTexture(CHECK_TEX); r.name:SetText(GREY .. f.name .. "|r")
      else
        r.icon:SetTexture("Interface\\TaxiFrame\\UI-Taxi-Icon-Green")
        r.name:SetText((f.unsure and "" or BLUE) .. f.name .. (f.unsure and (GREY .. "  ?|r") or "|r"))
      end
      r.zone:SetText(GREY .. f.zoneName .. "|r" .. (f.flagged and " |TInterface\\COMMON\\Indicator-Red:10|t" or ""))
      r:Show()
      y = y + VROW_H
    end
  end
  if nr == 0 then
    nh = nh + 1
    local h = FlightHead(nh)
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, 0); h:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
    h.text:SetText(GREEN .. "Tous les points de vol de ta faction sont connus !|r")
    h:Show(); y = 22
  end
  vContent:SetHeight(math.max(1, y))
end

---------------------------------------------------------------- page 4 : Notes
local np = pages[4]
local bExport = CreateFrame("Button", nil, np, "UIPanelButtonTemplate")
bExport:SetSize(150, 22); bExport:SetPoint("TOPLEFT", 0, 0); bExport:SetText("Exporter mes relevés")
bExport:SetScript("OnClick", function() ns.ShowShare("export") end)
local bImport = CreateFrame("Button", nil, np, "UIPanelButtonTemplate")
bImport:SetSize(90, 22); bImport:SetPoint("LEFT", bExport, "RIGHT", 6, 0); bImport:SetText("Importer")
bImport:SetScript("OnClick", function() ns.ShowShare("import") end)

local cbShare = CreateFrame("CheckButton", nil, np, "UICheckButtonTemplate")
cbShare:SetSize(22, 22); cbShare:SetPoint("TOPLEFT", -2, -28)
local shareText = np:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
shareText:SetPoint("LEFT", cbShare, "RIGHT", 0, 1); shareText:SetPoint("RIGHT", np, "RIGHT", 0, 0)
shareText:SetJustifyH("LEFT")
cbShare:SetScript("OnClick", function(self) ns.SetShare(self:GetChecked()); ns.RefreshUI() end)
cbShare:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("Partage automatique")
  GameTooltip:AddLine("Tes relevés (positions, signalements, relief, passages) circulent en arrière-plan entre les joueurs qui ont l'addon, sur ton royaume et ta faction. Une donnée reçue ne sert que si au moins 3 joueurs différents la confirment. Aucun nom de joueur n'est conservé.", 1, 1, 1, true)
  GameTooltip:Show()
end)
cbShare:SetScript("OnLeave", GameTooltip_Hide)

local nScroll = Scroll(np)
nScroll:SetPoint("TOPLEFT", 0, -56)
nScroll:SetPoint("BOTTOMRIGHT", nScroll.hasBar and -24 or 0, 0)
local nText = nScroll.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
nText:SetPoint("TOPLEFT", 0, 0); nText:SetWidth(W - 70)
nText:SetJustifyH("LEFT"); nText:SetSpacing(3)

local function RefreshNotes()
  local s = ns.NetStatus and ns.NetStatus()
  if s then
    cbShare:SetChecked(s.enabled)
    shareText:SetText("Partage automatique  " .. GREY .. (s.enabled and string.format("· %d joueur(s) entendu(s), %d donnée(s) reçue(s)", s.heard, s.received) or "· désactivé") .. "|r")
  end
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
  elseif currentTab == 3 then ns.RefreshFlights()
  elseif currentTab == 4 then RefreshData()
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
  local function MiniNext()
    local opts = ns.NextItems()
    if #opts == 0 then return end
    n = n + 1; MiniMessage(n, GOLD .. "Et ensuite ?|r")
    for _, it in ipairs(opts) do
      n = n + 1
      local l = MiniLine(n); l.item = it; l:Show()
      l.left:SetText((it.best and (GOLD .. "» " .. it.name .. "|r") or ("  " .. it.name)))
      l.right:SetText(GREY .. "~" .. it.cost .. " min|r")
      n = n + 1
      local l2 = MiniLine(n); l2.item = it; l2:Show()
      l2.left:SetText(GREY .. "   " .. it.step .. "|r"); l2.right:SetText("")
    end
  end
  if not st.ach then
    mTitle:SetText(st.zoneName or "Zone inconnue")
    n = 1; MiniMessage(1, GREY .. "Pas d'exploration ici.|r")
    MiniNext()
  elseif #st.route == 0 then
    mTitle:SetText(st.ach.mapName or st.zoneName or "")
    n = 1; MiniMessage(1, GREEN .. "Tout est exploré !|r")
    MiniNext()
  else
    mTitle:SetText(string.format("%s  %s%d/%d|r", st.ach.mapName or st.zoneName or "", GREY, #st.done, st.total))
    for i, it in ipairs(st.route) do
      if i > MAX_LINES then break end
      n = i
      local l = MiniLine(i); l.item = it; l:Show()
      if it.hop then
        l.left:SetText(FLY_ICON .. " " .. BLUE .. it.name .. "|r" .. GREY .. " (" .. it.depName .. ")|r")
      elseif it.fp then
        l.left:SetText(FLY_ICON .. " " .. BLUE .. "Vol : " .. it.name .. "|r")
      else
        l.left:SetText(GOLD .. it.index .. ".|r " .. it.name)
      end
      l.right:SetText(InfoText(it))
    end
    if #st.route > MAX_LINES then
      n = n + 1; MiniMessage(n, GREY .. "+ " .. (#st.route - MAX_LINES) .. " autres…|r")
    end
    -- conseil de vol impossible faute de connaître tes vols : le dire quand ça vaut le coup
    local first = st.route[1]
    if not st.hop and first and first.dist and first.dist > 800 and not ns.FlightsSynced() then
      n = n + 1; MiniMessage(n, GREY .. "Astuce : ouvre un maître de vol pour les conseils de vol.|r")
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
  mini:Hide(); main:Show(); ns.SelectTab(5)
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
    ns.Print(string.format("mis à jour : v%s > %sv%s|r. Les nouveautés : %s/explo notes|r.", previous, GREEN, ns.VERSION, GOLD))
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
