-- Fogbreaker - interface (fenêtre à onglets, bouton minicarte, célébrations, notes de version)
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage
local W, H = 420, 500
local GOLD, GREY, GREEN, RED = "|cffffd100", "|cff9d9d9d", "|cff7fff7f", "|cffff7f7f"
local MAP_ICON = "Interface\\Icons\\INV_Misc_Map_01"
local LOGO = "Interface\\AddOns\\Fogbreaker\\Media\\icon"          -- l'icône de Fogbreaker
local LOGO_ROUND = "Interface\\AddOns\\Fogbreaker\\Media\\minimap"
local BAR_TEX = "Interface\\TargetingFrame\\UI-StatusBar"
local CHECK_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready"
local FLY_ICON = "|TInterface\\TaxiFrame\\UI-Taxi-Icon-Green:14|t"
local BLUE = "|cff8fd3ff"
-- style « carnet de voyage » (fenêtre principale) : textures générées par art/journal_textures.py
local J = "Interface\\AddOns\\Fogbreaker\\Media\\journal\\"
local TITLE_FONT = "Fonts\\MORPHEUS.TTF"
local TICK_TEX = J .. "tick"
local TAXI_TEX = "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"

-- Titre de section à la manière d'un carnet : lettres gravées, filet d'encre dorée dessous
local function JournalTitle(fs, size)
  if fs.SetFont then fs:SetFont(TITLE_FONT, size or 15) end
  fs:SetTextColor(0.96, 0.82, 0.52)
  if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.9); fs:SetShadowOffset(1, -1) end
end
-- Police ordinaire, rétablie entièrement : une ligne réutilisée après un titre garderait sinon
-- la police gravée (SetFont l'emporte sur SetFontObject), sa couleur et son ombre
local function PlainFont(fs, obj)
  obj = obj or GameFontHighlight
  fs:SetFontObject(obj)
  if obj and obj.GetFont and fs.SetFont then
    local f, size, flags = obj:GetFont()
    if f then fs:SetFont(f, size, flags) end
  end
  if obj and obj.GetTextColor then fs:SetTextColor(obj:GetTextColor()) end
  if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
end
local function Divider(parent, layer)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  t:SetTexture(J .. "divider"); t:SetHeight(8)
  return t
end
ns.JournalTitle, ns.JournalDivider = JournalTitle, Divider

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
  bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.04, 0.02, 0.75)
  -- liseré doré, comme une jauge dessinée dans le carnet
  for _, side in ipairs({
    { "TOPLEFT", -1, 1, "TOPRIGHT", 1, 1, "h" }, { "BOTTOMLEFT", -1, -1, "BOTTOMRIGHT", 1, -1, "h" },
    { "TOPLEFT", -1, 1, "BOTTOMLEFT", -1, -1, "v" }, { "TOPRIGHT", 1, 1, "BOTTOMRIGHT", 1, -1, "v" } }) do
    local l = bar:CreateTexture(nil, "OVERLAY")
    l:SetColorTexture(0.84, 0.67, 0.38, 0.55)
    l:SetPoint(side[1], side[2], side[3]); l:SetPoint(side[4], side[5], side[6])
    if side[7] == "h" then l:SetHeight(1) else l:SetWidth(1) end
  end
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
local main = CreateFrame("Frame", "FogbreakerMain", UIParent, BACKDROP_TEMPLATE)
main:SetSize(W, H)
main:SetPoint("CENTER", 260, 40)
-- au-dessus des barres d'action, des cadres d'unité et des autres addons (mais sous les fenêtres
-- de dialogue du jeu) ; un clic la remet devant les autres fenêtres de même niveau
main:SetFrameStrata("HIGH")
if main.SetToplevel then main:SetToplevel(true) end
main:SetMovable(true); main:EnableMouse(true); main:RegisterForDrag("LeftButton")
main:SetClampedToScreen(true)
main:Hide()
if main.SetBackdrop then
  main:SetBackdrop({
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = false, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  if main.SetBackdropBorderColor then main:SetBackdropBorderColor(0.72, 0.55, 0.3, 1) end
end
-- la page du carnet, une rose des vents en filigrane, des ornements dorés aux angles
local pageTex = main:CreateTexture(nil, "BACKGROUND")
pageTex:SetPoint("TOPLEFT", 4, -4); pageTex:SetPoint("BOTTOMRIGHT", -4, 4)
pageTex:SetTexture(J .. "page")
local rose = main:CreateTexture(nil, "BORDER")
rose:SetSize(230, 230); rose:SetPoint("BOTTOMRIGHT", -14, 14)
rose:SetTexture(J .. "compass"); rose:SetAlpha(0.07)
for _, c in ipairs({ { "TOPLEFT", 0, 1, 0, 1, 6, -6 }, { "TOPRIGHT", 1, 0, 0, 1, -6, -6 },
                     { "BOTTOMLEFT", 0, 1, 1, 0, 6, 6 }, { "BOTTOMRIGHT", 1, 0, 1, 0, -6, 6 } }) do
  local t = main:CreateTexture(nil, "BORDER")
  t:SetSize(36, 36); t:SetPoint(c[1], c[6], c[7])
  t:SetTexture(J .. "corner"); t:SetTexCoord(c[2], c[3], c[4], c[5]); t:SetAlpha(0.85)
end
main:SetScript("OnDragStart", main.StartMoving)
main:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  FogbreakerDB.ui = { p, rp, x, y }
end)
tinsert(UISpecialFrames, "FogbreakerMain")   -- Échap ferme la fenêtre

local headIcon = main:CreateTexture(nil, "ARTWORK")
headIcon:SetSize(38, 38); headIcon:SetPoint("TOPLEFT", 20, -18)
headIcon:SetTexture(LOGO)

local headTitle = main:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
headTitle:SetPoint("TOPLEFT", headIcon, "TOPRIGHT", 10, 0)
headTitle:SetText("Fogbreaker")
JournalTitle(headTitle, 22)

local headSub = main:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
headSub:SetPoint("TOPLEFT", headTitle, "BOTTOMLEFT", 0, -4)

local close = CreateFrame("Button", nil, main, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -6, -6)
close:HookScript("OnClick", function() FogbreakerDB.shown = false end)

-- Petit bouton texte (réduire, agrandir, fermer)
local function TinyButton(parent, label, tip)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(16, 16)
  b.t = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.t:SetPoint("CENTER", 0, 1); b.t:SetText(label)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(type(tip) == "function" and tip() or T(tip)); GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  return b
end

local collapse = TinyButton(main, "-", L("Réduire"))
collapse:SetSize(20, 20); collapse:SetPoint("RIGHT", close, "LEFT", -2, 0)

-- Interrupteur général de l'exploration (marqueurs automatiques + affichage sur la carte)
local function PauseTip()
  return ns.IsPaused() and T("Exploration en pause : clic pour la réactiver")
    or T("Exploration active : clic pour la mettre en pause (plus rien sur la carte)")
end
local pauseButtons = {}
local function PauseButton(parent)
  local b = TinyButton(parent, "", PauseTip)
  b:SetSize(30, 16)
  b:SetScript("OnClick", function() ns.SetPaused(not ns.IsPaused()) end)
  pauseButtons[#pauseButtons + 1] = b
  return b
end
local function UpdatePauseButtons()
  local label = ns.IsPaused() and "|cffff5f5fOFF|r" or "|cff7fff7fON|r"
  for _, b in ipairs(pauseButtons) do b.t:SetText(label) end
end
local mainPause = PauseButton(main)
mainPause:SetPoint("RIGHT", collapse, "LEFT", -2, 0)

---------------------------------------------------------------- onglets
local tabs, pages = {}, {}
local currentTab = 1
local Refresh

local TAB_NAMES = { L("Zone"), L("Azeroth"), L("Vols"), L("Données"), L("Notes"), L("Crédits") }
local TAB_ICONS = { "Interface\\Icons\\INV_Misc_Spyglass_02", "Interface\\Icons\\INV_Misc_Map_01",
  "Interface\\Icons\\Ability_Mount_Wyvern_01", "Interface\\Icons\\INV_Misc_Book_09", "Interface\\Icons\\INV_Scroll_03",
  "Interface\\Icons\\INV_Crown_01" }
-- le bord des onglets : ils sont posés sur ce filet, comme des marque-pages de cuir
local tabLine = main:CreateTexture(nil, "ARTWORK")
tabLine:SetHeight(1); tabLine:SetPoint("TOPLEFT", 14, -93); tabLine:SetPoint("TOPRIGHT", -14, -93)
tabLine:SetColorTexture(0.84, 0.67, 0.38, 0.6)
for i, name in ipairs(TAB_NAMES) do
  local b = CreateFrame("Button", nil, main)
  -- le dernier onglet (Crédits) ne montre que son icône, la couronne ; son nom est dans l'infobulle
  local iconOnly = i == #TAB_NAMES
  b:SetSize(iconOnly and 24 or 71, 27)
  b:SetPoint("TOPLEFT", 18 + (i - 1) * 72, -66)
  b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetTexture(J .. "tab")
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(14, 14)
  if iconOnly then b.icon:SetPoint("CENTER", 0, -1) else b.icon:SetPoint("LEFT", 5, -1) end
  b.icon:SetTexture(TAB_ICONS[i]); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.label:SetPoint("LEFT", b.icon, "RIGHT", 2, 0); b.label:SetPoint("RIGHT", -2, -1)
  b.label:SetJustifyH("LEFT"); b.label:SetWordWrap(false)
  ns.TS(b.label, name)
  if iconOnly then
    b.label:Hide()
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:AddLine(T(name)); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
  end
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetPoint("TOPLEFT", 2, -2); hl:SetPoint("BOTTOMRIGHT", -2, 0)
  hl:SetColorTexture(1, 0.85, 0.5, 0.1)
  b:SetScript("OnClick", function() ns.SelectTab(i); Sound("IG_MAINMENU_OPTION_CHECKBOX_ON") end)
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
    local on = j == i
    tabs[j].bg:SetTexture(J .. (on and "tab_on" or "tab"))
    tabs[j].label:SetTextColor(on and 1 or 0.72, on and 0.86 or 0.6, on and 0.55 or 0.42)
    tabs[j].icon:SetDesaturated(not on); tabs[j].icon:SetAlpha(on and 1 or 0.75)
    if on then pages[j]:Show() else pages[j]:Hide() end
  end
  Refresh()
end

---------------------------------------------------------------- page 1 : Zone
local zp = pages[1]

local zName = zp:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
zName:SetPoint("TOPLEFT", 0, -2); zName:SetPoint("RIGHT", 0, 0); zName:SetJustifyH("LEFT")
JournalTitle(zName, 19)

local zBar = Bar(zp, 18)
zBar:SetPoint("TOPLEFT", 0, -28); zBar:SetPoint("RIGHT", 0, 0)

local zMood = zp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
zMood:SetPoint("TOPLEFT", 0, -52); zMood:SetPoint("RIGHT", 0, 0); zMood:SetJustifyH("LEFT")

local bPlace = CreateFrame("Button", nil, zp, "UIPanelButtonTemplate")
bPlace:SetSize(150, 22); bPlace:SetPoint("TOPLEFT", 0, -70)
ns.TS(bPlace, "Poser les marqueurs")
bPlace:SetScript("OnClick", function()
  local st = ns.Update(false)
  local n = ns.PlaceMarkers(st.route)
  if n > 0 then Sound("MAP_PING", "IG_MAINMENU_OPTION_CHECKBOX_ON") end
  Refresh()
end)

local bClear = CreateFrame("Button", nil, zp, "UIPanelButtonTemplate")
bClear:SetSize(80, 22); bClear:SetPoint("LEFT", bPlace, "RIGHT", 6, 0)
ns.TS(bClear, "Effacer")
bClear:SetScript("OnClick", function() ns.ClearMarkers(); ns.CancelGoal("manual"); Refresh() end)

local cbAuto = CreateFrame("CheckButton", nil, zp, "UICheckButtonTemplate")
cbAuto:SetSize(24, 24); cbAuto:SetPoint("LEFT", bClear, "RIGHT", 8, 0)
local cbText = zp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbText:SetPoint("LEFT", cbAuto, "RIGHT", 0, 1); ns.TS(cbText, "Auto")
cbAuto:SetScript("OnClick", function(self) FogbreakerDB.auto = self:GetChecked() and true or false end)
cbAuto:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Marqueurs automatiques"))
  GameTooltip:AddLine(T("Pose les marqueurs dès que tu arrives dans une zone."), 1, 1, 1, true)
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
    if a.data and a.data.name == zone then return ns.AchLabel(a) end
  end
  return zone
end

local function DestItem(o, best)
  local st = ns.state
  local d = o.first and ns.DepartOnMap and ns.DepartOnMap(o.first, st and st.mapID)
  if d and o.first.kind == "walk" then
    d.name = (d.learned and T("au passage vers ") or T("vers la sortie vers ")) .. ZoneNameOf(o.first.to)
  end
  return {
    nextOpt = true, best = best, name = o.row.name, zone = o.zone,
    step = ns.FirstStepText(o.first, ZoneNameOf), hops = ns.HopsText(o.hops, ZoneNameOf), nhops = #o.hops,
    cost = math.max(1, math.floor(o.cost + 0.5)), tag = o.row.tag, focus = o.focus, left = o.row.total - o.row.done,
    cont = o.row.info and o.row.info[1], lmin = o.row.info and o.row.info[2], lmax = o.row.info and o.row.info[3],
    hostile = o.row.hostile, icon = o.row.icon,
    departName = d and d.name, x = d and d.x, y = d and d.y, map = d and d.map or (st and st.mapID),
    learned = d and d.learned, kind = o.first and o.first.kind, via = o.first and ns.PassVia and ns.PassVia(o.first.from, o.first.to),
  }
end

function ns.NextItems()
  local out = {}
  if not ns.NextOptions then return out end
  for i, o in ipairs(ns.NextOptions(3)) do out[#out + 1] = DestItem(o, i == 1) end
  return out
end

-- Toutes les destinations possibles (choix libre), de la plus proche à la plus lointaine
function ns.DestinationItems()
  local out = {}
  if not ns.AllDestinations then return out end
  for _, o in ipairs(ns.AllDestinations()) do out[#out + 1] = DestItem(o, false) end
  return out
end

-- La zone choisie devient la destination : la flèche guide zone après zone jusqu'à elle
function ns.SetDestination(zone, name, it)
  ns.travelGoal = zone and { zone = zone, name = name } or nil
  if ns.travelGoal and ns.FirstHopTo then
    -- les zones du trajet prévu : en sortir (hors vol) veut dire que tu as changé d'idée
    local _, hops = ns.FirstHopTo(zone)
    local path = { [zone] = true }
    local here = ns.CurrentDataZone and ns.CurrentDataZone()
    if here then path[here] = true end
    for _, h in ipairs(hops or {}) do path[h.from] = true; path[h.to] = true end
    ns.travelGoal.path = path
  end
  local g = ns.GoalTarget and ns.GoalTarget()
  local target = (g and g.x and g) or (it and it.x and it.map and it) or nil
  if target then
    -- la flèche suit le départ même si le jeu refuse le marqueur sur cette carte
    ns.Goto(target)
    Sound("MAP_PING"); ns.Print(string.format(T("destination : %s. Marqueur posé %s."), name, target.departName or ""))
  else
    ns.Print(string.format(T("destination : %s. Pas de position connue pour le départ : suis les consignes."), name))
  end
  if ns.RefreshAll then ns.RefreshAll() end
end

-- Clic sur une sous-zone (fenêtre complète ou cadre réduit)
function ns.ItemClick(it, button)
  if not it or it.done then return end
  if it.action then it.action(button); return end
  if it.hop then
    if button ~= "RightButton" and ns.Goto(it) then
      Sound("MAP_PING"); ns.Print(T("cap sur le maître de vol de ") .. it.depName .. T(", puis vol vers ") .. it.arrName .. ".")
    end
    return
  end
  if it.nextOpt then
    if button == "RightButton" then
      if it.goal or (ns.travelGoal and it.zone == ns.travelGoal.zone) then ns.CancelGoal("manual") end   -- clic droit sur la destination : l'annuler
      return
    end
    ns.SetDestination(it.zone, it.name, it)
    if ns.ClosePicker then ns.ClosePicker() end
    return
  end
  local st = ns.state
  if button == "RightButton" then
    if IsShiftKeyDown() and it.custom then
      ns.Forget(it); ns.Print(it.name .. T(" : position de la base rétablie."))
    elseif it.x then
      local set = ns.SetNext(it)
      if set then
        ns.Print(string.format(T("%s : prochain point à visiter. Le reste du trajet part de là."), it.name))
        Sound("MAP_PING")
      else
        ns.Print(it.name .. T(" : retour au trajet optimisé."))
      end
    else
      ns.Print(it.name .. T(" : position inconnue, impossible d'en faire la prochaine étape."))
    end
    ns.Update(ns.placed)
  else
    if ns.Goto(it) then Sound("MAP_PING"); ns.Print(T("cap sur ") .. it.name .. " !")
    else ns.Print(it.name .. T(" : position inconnue. Sur place, tape /fog ici N pour l'enregistrer.")) end
    if ns.RefreshAll then ns.RefreshAll() end
  end
end

function ns.ItemTooltip(owner, it)
  if not it then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  if it.action then
    if not it.tip then GameTooltip:Hide(); return end
    GameTooltip:AddLine(it.tip[1])
    if it.tip[2] then GameTooltip:AddLine(it.tip[2], 1, 1, 1, true) end
    GameTooltip:Show()
    return
  end
  if it.hop then
    GameTooltip:AddLine(T("Plus rapide en vol"))
    GameTooltip:AddLine(string.format(T("Prends le vol de %s vers %s, puis rejoins %s."), it.depName, it.arrName, it.target), 1, 1, 1, true)
    GameTooltip:AddLine(string.format(T("~%d min au lieu de ~%d min à pied."), math.max(1, math.floor(it.flyMin + 0.5)), math.floor(it.walkMin + 0.5)), 0.55, 0.83, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("Clic : marqueur vers le maître de vol"), 0.8, 0.8, 0.8)
    GameTooltip:Show()
    return
  end
  if it.nextOpt then
    GameTooltip:AddLine((it.best and T("Recommandé : ") or T("Option : ")) .. it.name)
    if it.lmin then
      GameTooltip:AddLine(string.format(T("Niveaux %d-%d"), it.lmin, it.lmax) .. (it.tag == "high" and T(" · plus haut que toi") or ""),
        it.tag == "high" and 1 or 0.8, it.tag == "high" and 0.5 or 0.8, it.tag == "high" and 0.4 or 0.8)
    end
    GameTooltip:AddLine(it.left .. T(" sous-zone(s) à explorer · ~") .. it.cost .. T(" min de trajet"), 1, 1, 1)
    if it.tag == "level" then GameTooltip:AddLine(T("À ton niveau."), 0.5, 1, 0.5) end
    if it.focus then GameTooltip:AddLine(T("Sur ton continent : le finir avant de traverser évite des allers-retours."), 1, 0.82, 0, true) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("Trajet : ") .. it.hops, 0.55, 0.83, 1, true)
    GameTooltip:AddLine(T("Première étape : ") .. it.step, 0.55, 0.83, 1, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("Clic : en faire ta destination (la flèche te guide zone après zone)"), 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
    return
  end
  if it.fp then
    local my = ns.MyFaction and ns.MyFaction()
    GameTooltip:AddLine(T("Point de vol : ") .. it.name)
    GameTooltip:AddLine(T("Pas encore découvert") .. (my == "A" and T(" (Alliance).") or (my == "H" and T(" (Horde).") or ".")), 1, 1, 1)
    GameTooltip:AddLine(T("Parle au maître de vol sur place pour l'apprendre."), 0.8, 0.8, 0.8, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("Clic gauche : y aller"), 0.8, 0.8, 0.8)
    GameTooltip:AddLine(ns.IsNext(it) and T("Clic droit : rendre la main au trajet optimisé") or T("Clic droit : en faire le prochain point à visiter"), 0.8, 0.8, 0.8)
    GameTooltip:Show()
    return
  end
  GameTooltip:AddLine(it.name)
  if it.done then
    GameTooltip:AddLine(T("Déjà explorée."), 0.5, 1, 0.5)
  else
    if it.x then
      GameTooltip:AddLine(T("Coordonnées : ") .. ns.XY(it.x, it.y), 1, 1, 1)
      local label, color = ns.SourceLabel(it.src)
      local c = color == "Green" and { 0.5, 1, 0.5 } or (color == "Yellow" and { 1, 0.82, 0 } or { 0.6, 0.6, 0.6 })
      GameTooltip:AddLine(T("Fiabilité : ") .. label, c[1], c[2], c[3])
      if it.entry then GameTooltip:AddLine(T("Vise le bord de la sous-zone le plus proche (point d'entrée appris), pas son centre."), 0.55, 0.83, 1, true) end
      if ns.IsNext(it) then GameTooltip:AddLine(T("Choisie comme prochain point."), 1, 0.82, 0) end
      if it.netCount then
        local pct = math.floor((it.netConf or 0) * 100 + 0.5)
        local line = it.netCount == 1 and string.format(T("Relevée par un joueur (confiance %d %%)."), pct)
          or string.format(T("Confirmée par %d joueurs (confiance %d %%)."), it.netCount, pct)
        GameTooltip:AddLine(line, 0.5, 1, 0.5)
      end
    else
      GameTooltip:AddLine(T("Position inconnue."), 1, 0.5, 0.5)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("Clic gauche : y aller (un seul marqueur)"), 0.8, 0.8, 0.8)
    if it.x then
      GameTooltip:AddLine(ns.IsNext(it) and T("Clic droit : rendre la main au trajet optimisé") or T("Clic droit : en faire le prochain point à visiter"), 0.8, 0.8, 0.8)
    end
    if it.custom then GameTooltip:AddLine(T("Maj + clic droit : revenir à la position de la base"), 0.8, 0.8, 0.8) end
  end
  GameTooltip:Show()
end

-- Fiabilité d'une position : pastille de couleur + libellé
local SOURCES = {
  verified = { "Green", L("Vérifiée en jeu") },
  guide = { "Green", L("Position exacte du critère (guide Forever de Wowhead)") },
  network = { "Green", L("Reçue d'autres joueurs (partage automatique)") },
  auto = { "Green", L("Relevée automatiquement à ta découverte") },
  manual = { "Green", L("Ta correction") },
  import = { "Yellow", L("Importée") },
  community = { "Yellow", L("D'après les cartes communautaires") },
  estimate = { "Gray", L("Estimée d'après la carte Classic") },
}
local function SourceDot(src)
  local s = SOURCES[src or "estimate"] or SOURCES.estimate
  return "|TInterface\\COMMON\\Indicator-" .. s[1] .. ":10|t"
end
function ns.SourceLabel(src)
  local s = SOURCES[src or "estimate"] or SOURCES.estimate
  return T(s[2]), s[1]
end

-- Texte de droite d'une sous-zone : distance, coordonnées ou position inconnue
local function InfoText(it)
  if it.hop then
    return BLUE .. string.format("-%d min", math.max(1, math.floor(it.walkMin - it.flyMin + 0.5))) .. "|r"
  end
  local star = it.fp and "" or (" " .. SourceDot(it.src))
  if not it.x then return RED .. T("position ?|r") end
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
  r.stripe = r:CreateTexture(nil, "BACKGROUND"); r.stripe:SetAllPoints()
  r.stripe:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.03 or 0)
  -- en-tête de section : un filet d'encre dorée sous le titre
  r.line = Divider(r)
  r.line:SetPoint("BOTTOMLEFT", 30, 1); r.line:SetPoint("BOTTOMRIGHT", -30, 1)
  r.icon = r:CreateTexture(nil, "OVERLAY")
  r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 14, 0)
  -- pastille numérotée des étapes
  r.seal = r:CreateTexture(nil, "ARTWORK")
  r.seal:SetSize(22, 22); r.seal:SetPoint("LEFT", 13, 0); r.seal:SetTexture(J .. "seal")
  r.sealNum = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  r.sealNum:SetPoint("CENTER", r.seal, "CENTER", 0, 0)

  r.num = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  r.num:SetPoint("LEFT", 2, 0); r.num:SetWidth(36); r.num:SetJustifyH("RIGHT")
  r.check = r:CreateTexture(nil, "OVERLAY")
  r.check:SetSize(16, 16); r.check:SetPoint("LEFT", 16, 0); r.check:SetTexture(TICK_TEX)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
  r.info = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.info:SetPoint("RIGHT", -4, 0); r.info:SetWidth(106); r.info:SetJustifyH("RIGHT")

  r:SetScript("OnClick", function(self, button) ns.ItemClick(self.item, button) end)
  r:SetScript("OnEnter", function(self) ns.ItemTooltip(self, self.item) end)
  r:SetScript("OnLeave", GameTooltip_Hide)
  zRows[i] = r
  return r
end

-- Une ligne, sous l'une de ses formes : "item" (par défaut), "head" (titre de section), "link" (action)
local function UseRow(i, it, kind)
  local r = ZoneRow(i)
  r.item = it; r:Show()
  r.num:Hide(); r.check:Hide(); r.icon:Hide(); r.line:Hide(); r.seal:Hide(); r.sealNum:Hide(); r.info:SetText("")
  r.icon:SetTexCoord(0, 1, 0, 1)
  r.stripe:SetShown(kind == nil)
  r.name:ClearAllPoints()
  r.name:SetJustifyH(kind == "head" and "CENTER" or "LEFT")
  if kind == "head" then
    r.line:Show()
    r.name:SetFontObject("GameFontNormal"); JournalTitle(r.name, 15)
    r.name:SetPoint("TOPLEFT", 0, -1); r.name:SetPoint("TOPRIGHT", 0, -1)
  elseif kind == "link" then
    PlainFont(r.name, GameFontHighlightSmall)
    r.name:SetPoint("LEFT", 42, 0); r.name:SetPoint("RIGHT", -110, 0)
  else
    PlainFont(r.name, GameFontHighlight)
    r.name:SetPoint("LEFT", 42, 0); r.name:SetPoint("RIGHT", -110, 0)
  end
  return r
end

local function ShowSeal(r, text)
  r.seal:Show(); r.sealNum:SetText(text); r.sealNum:Show()
end
local function ShowIcon(r, tex, crop)
  r.icon:SetTexture(tex)
  if crop then r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
  r.icon:Show()
end

local MOODS = {
  { 0, L("Le brouillard t'attend. En route !") },
  { 0.25, L("Bon début, la carte commence à se dévoiler.") },
  { 0.5, L("À mi-chemin. Le cartographe est content.") },
  { 0.75, L("Presque ! Encore quelques coins de brouillard.") },
  { 0.99, L("Plus qu'une ! Tu la sens, celle-là ?") },
}

-- Choix libre de la destination : la liste de toutes les zones remplace les suggestions
local picker = false
function ns.ClosePicker() if picker then picker = false; if ns.RefreshAll then ns.RefreshAll() end end end
local function OpenPicker() picker = true; if ns.RefreshAll then ns.RefreshAll() end end
ns.OpenPicker = OpenPicker

local NOOP = { action = function() end }
local PLUS = "|TInterface\\Buttons\\UI-PlusButton-Up:14|t "
local MINUS = "|TInterface\\Buttons\\UI-MinusButton-Up:14|t "
local PICK_ICON = "Interface\\Icons\\INV_Misc_Map02"

local function IsGoal(it) return ns.travelGoal and it.zone and ns.travelGoal.zone == it.zone end

local function RefreshZone()
  local st = ns.state or ns.ZoneState()
  for _, r in ipairs(zRows) do r:Hide(); r.item = nil end
  cbAuto:SetChecked(FogbreakerDB.auto)
  headIcon:SetTexture(LOGO)
  local i = 0

  local function Head(text, it)
    i = i + 1
    local r = UseRow(i, it or NOOP, "head")
    r.name:SetText(text)
    return r
  end

  local function DestRow(it, mark)
    i = i + 1
    local r = UseRow(i, it)
    local goal = IsGoal(it)
    ShowIcon(r, it.icon or MAP_ICON, true)
    if not (goal or it.best) then r.icon:SetDesaturated(true) else r.icon:SetDesaturated(false) end
    local detail
    if mark then detail = (it.nhops or 0) > 1 and it.hops or it.step
    else
      detail = string.format(T("%d à explorer · niv. %d-%d"), it.left or 0, it.lmin or 0, it.lmax or 0)
    end
    local color = (goal or it.best) and GOLD or (it.tag == "high" and GREY) or ""
    r.name:SetText(color .. it.name .. "|r" .. GREY .. "  " .. detail .. "|r")
    r.info:SetText((goal and (GREEN .. T("cap  ") .. "|r") or "") .. "~" .. it.cost .. T(" min"))
  end

  -- « Et ensuite ? » : les suggestions, puis le choix libre
  local function ShowNext()
    local items = ns.NextItems()
    Head(T("Et ensuite ?"))
    for _, it in ipairs(items) do DestRow(it, true) end
    i = i + 1
    local r = UseRow(i, { action = OpenPicker, tip = { T("Choisir une autre destination"),
      T("Toutes les zones qui te restent à explorer, de la plus proche à la plus lointaine, même hors des suggestions (autre continent, zone de plus haut niveau…).") } }, "link")
    ShowIcon(r, PICK_ICON, true)
    r.name:SetText(BLUE .. T("Choisir une autre destination…") .. "|r")
  end

  local function ShowPicker()
    i = i + 1
    local back = UseRow(i, { action = ns.ClosePicker }, "link")
    back.name:SetText(GREY .. T("‹ Retour aux suggestions") .. "|r")
    local items = ns.DestinationItems()
    local order = { "EK", "K" }
    if items[1] and items[1].cont == "K" then order = { "K", "EK" } end
    for _, cont in ipairs(order) do
      local any = false
      for _, it in ipairs(items) do
        if it.cont == cont then
          if not any then Head(cont == "EK" and T("Royaumes de l'Est") or T("Kalimdor")); any = true end
          DestRow(it, nil)
        end
      end
    end
    if #items == 0 then Head(GREY .. T("Aucune autre zone à explorer n'est accessible d'ici.") .. "|r") end
  end

  -- sous-zones déjà explorées : repliées par défaut, pour ne pas noyer la suite
  local function ShowDone()
    if #st.done == 0 then return end
    local open = FogbreakerDB.showDone
    Head((open and MINUS or PLUS) .. GREY .. string.format(T("Déjà explorées (%d)"), #st.done) .. "|r",
      { action = function() FogbreakerDB.showDone = not FogbreakerDB.showDone or nil; if ns.RefreshAll then ns.RefreshAll() end end,
        tip = { open and T("Replier") or T("Déplier") } })
    if not open then return end
    for _, it in ipairs(st.done) do
      i = i + 1
      local r = UseRow(i, it)
      r.check:Show()
      r.name:SetText(GREY .. it.name .. "|r")
    end
  end

  local function Finish()
    zEmpty:Hide(); zScroll:Show()
    zContent:SetHeight(math.max(1, i * ROW_H))
  end

  if not st.ach then
    zName:SetText(st.zoneName or T("Zone inconnue"))
    zBar:Hide()
    bPlace:Disable(); bClear:Disable()
    if picker then
      zMood:SetText(GOLD .. T("Choisis ta destination|r"))
      ShowPicker(); Finish(); return
    end
    if #ns.NextItems() > 0 then
      zMood:SetText(GREY .. T("Le plus rentable depuis ici :") .. "|r")
      ShowNext(); Finish()
    else
      zMood:SetText("")
      zEmpty:SetText(GREY .. T("Pas de haut fait d'exploration ici.|r"))
      zEmpty:Show(); zScroll:Hide()
    end
    return
  end

  local done, total = #st.done, st.total
  zName:SetText(ns.AchLabel(st.ach))
  zBar:Show(); zBar:Set(done, total)
  zBar.text:SetText(string.format("%d / %d  —  %d %%", done, total, math.floor(done / math.max(total, 1) * 100 + 0.5)))
  bClear:Enable()

  if picker then
    zMood:SetText(GOLD .. T("Choisis ta destination|r"))
    ShowPicker(); Finish(); return
  end

  if #st.missing == 0 then
    zMood:SetText(GREEN .. T("Zone explorée !|r") .. (#st.flights > 0 and (BLUE .. T("  Prends le vol avant de partir.|r")) or ""))
    if #st.route > 0 then bPlace:Enable() else bPlace:Disable() end
    if #st.route > 0 then
      Head(BLUE .. T("Avant de partir") .. "|r")
      for _, it in ipairs(st.route) do   -- points de vol à prendre avant de partir
        i = i + 1
        local r = UseRow(i, it)
        ShowIcon(r, TAXI_TEX)
        r.name:SetText(BLUE .. T("Vol : ") .. it.name .. "|r")
        r.info:SetText(InfoText(it))
      end
    end
    ShowNext()
    ShowDone()
    Finish()
    return
  end

  local pct, mood = done / math.max(total, 1), MOODS[1][2]
  for _, m in ipairs(MOODS) do if pct >= m[1] then mood = m[2] end end
  mood = T(mood)
  local relief = ""
  local r, kind = ns.Ratio(st.ach.data and st.ach.data.name)
  if kind then relief = GREY .. string.format(T("  · relief ×%.1f (appris)"), r) .. "|r" end
  zMood:SetText(mood .. (ns.placed and (GREEN .. T("  Marqueurs posés.|r")) or "") .. relief)
  bPlace:Enable()

  Head(string.format(T("À explorer (%d)"), #st.missing))
  for _, it in ipairs(st.route) do
    i = i + 1
    local row = UseRow(i, it)
    local nextMark = ns.IsNext(it) and " |TInterface\\COMMON\\Indicator-Yellow:10|t" or ""
    if it.hop then
      ShowIcon(row, TAXI_TEX)
      row.name:SetText(BLUE .. it.name .. "|r" .. GREY .. T("  depuis ") .. it.depName .. "|r")
    else
      ShowSeal(row, GOLD .. it.index .. "|r")
      row.name:SetText((it.fp and (BLUE .. T("Vol : ") .. it.name .. "|r") or it.name) .. nextMark)
    end
    row.info:SetText(InfoText(it))
  end
  ShowDone()
  Finish()
end

---------------------------------------------------------------- page 2 : Azeroth
-- En-tête : le défi d'Héritage (un point pour les 43 zones) + une carte par continent (cliquer = filtrer).
-- Puis deux vues : la liste des zones, ou l'itinéraire optimisé pour finir.
local ap = pages[2]
local CONT_NAME = { EK = L("Royaumes de l'Est"), K = L("Kalimdor") }
local RefreshAzeroth

local aSummary = CreateFrame("Frame", nil, ap)
aSummary:SetPoint("TOPLEFT", 0, 0); aSummary:SetPoint("RIGHT", 0, 0); aSummary:SetHeight(18)
aSummary:EnableMouse(true)
aSummary.text = aSummary:CreateFontString(nil, "OVERLAY", "GameFontNormal")
aSummary.text:SetPoint("LEFT"); aSummary.text:SetPoint("RIGHT"); aSummary.text:SetJustifyH("LEFT")
aSummary:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Défi d'Héritage d'exploration : 1 point"))
  GameTooltip:AddLine(T("• Explorer les 43 zones d'Azeroth : 23 dans les Royaumes de l'Est, 20 à Kalimdor"), 1, 1, 1, true)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(T("L'exploration compte par personnage, le point pour tout le compte. Finir un continent avant de passer à l'autre évite des allers-retours."), 0.8, 0.8, 0.8, true)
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
    FogbreakerDB.azFilter = (FogbreakerDB.azFilter == self.key) and nil or self.key
    Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
    RefreshAzeroth()
  end)
  c:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(T(CONT_NAME[self.key]))
    GameTooltip:AddLine(FogbreakerDB.azFilter == self.key and T("Clic : afficher les deux continents") or T("Clic : n'afficher que ce continent"), 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  c:SetScript("OnLeave", GameTooltip_Hide)
  cards[key] = c
end

-- vue et options
local bZones = CreateFrame("Button", nil, ap, "UIPanelButtonTemplate")
bZones:SetSize(70, 20); bZones:SetPoint("TOPLEFT", 0, -68); ns.TS(bZones, "Zones")
local bRoute = CreateFrame("Button", nil, ap, "UIPanelButtonTemplate")
bRoute:SetSize(80, 20); bRoute:SetPoint("LEFT", bZones, "RIGHT", 3, 0); ns.TS(bRoute, "Itinéraire")
local bChars = CreateFrame("Button", nil, ap, "UIPanelButtonTemplate")
bChars:SetSize(84, 20); bChars:SetPoint("LEFT", bRoute, "RIGHT", 3, 0); ns.TS(bChars, "Persos")
bZones:SetScript("OnClick", function() FogbreakerDB.azView = "zones"; RefreshAzeroth() end)
bRoute:SetScript("OnClick", function() FogbreakerDB.azView = "route"; RefreshAzeroth() end)
bChars:SetScript("OnClick", function() FogbreakerDB.azView = "chars"; RefreshAzeroth() end)
bChars:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Tes personnages"))
  GameTooltip:AddLine(T("L'exploration compte par personnage : voici où en est chacun, et lequel est le plus proche du point d'Héritage. Un personnage apparaît ici après une connexion avec l'addon."), 1, 1, 1, true)
  GameTooltip:Show()
end)
bChars:SetScript("OnLeave", GameTooltip_Hide)

-- 8. durée de session pour l'itinéraire
local SESSIONS = { { "30m", 30 }, { "1h", 60 }, { "2h", 120 }, { "Tout", false } }
local sessionBar = CreateFrame("Frame", nil, ap)
sessionBar:SetSize(120, 20); sessionBar:SetPoint("LEFT", bChars, "RIGHT", 6, 0)
local sessionBtns = {}
for i, s in ipairs(SESSIONS) do
  local label = s[1]
  local b = TinyButton(sessionBar, label, function()
    if s[2] then return T("Session de %s : l'itinéraire s'arrête là où le temps est écoulé", T(label)) end
    return T("Itinéraire complet")
  end)
  b:SetSize(i == 4 and 32 or 26, 18)
  b:SetPoint("LEFT", sessionBar, "LEFT", (i - 1) * 29, 0)
  b.value = s[2]
  b:SetScript("OnClick", function(self)
    FogbreakerDB.session = self.value or nil
    RefreshAzeroth()
  end)
  sessionBtns[i] = b
end
bRoute:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Itinéraire optimisé"))
  GameTooltip:AddLine(T("L'ordre des zones qui demande le moins de déplacements pour finir le continent choisi : à pied, en vol (tes points de vol connus, et ceux que tu récupères en route), en bateau, en zeppelin ou en tram, selon ta faction. Les zones trop hautes pour ton niveau sont gardées pour plus tard."), 1, 1, 1, true)
  GameTooltip:Show()
end)
bRoute:SetScript("OnLeave", GameTooltip_Hide)

local cbDone = CreateFrame("CheckButton", nil, ap, "UICheckButtonTemplate")
cbDone:SetSize(22, 22); cbDone:SetPoint("LEFT", bChars, "RIGHT", 4, 0)
local cbDoneText = ap:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbDoneText:SetPoint("LEFT", cbDone, "RIGHT", 0, 1); ns.TS(cbDoneText, "Cacher finies")
cbDone:SetScript("OnClick", function(self) FogbreakerDB.hideDone = self:GetChecked() and true or false; RefreshAzeroth() end)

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
    GameTooltip:AddLine(string.format(T("Niveaux %d-%d · %s"), row.info[2], row.info[3], T(CONT_NAME[row.info[1]])), 0.8, 0.8, 0.8)
  else
    GameTooltip:AddLine(T("Ne compte pas pour les défis d'Héritage."), 0.6, 0.6, 0.6)
  end
  if self.hops then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("Pour y aller : ") .. self.hops, 0.55, 0.83, 1, true)
  end
  GameTooltip:AddLine(" ")
  if #row.missing == 0 then
    GameTooltip:AddLine(T("Entièrement explorée !"), 0.5, 1, 0.5)
  else
    GameTooltip:AddLine(#row.missing .. T(" sous-zone(s) manquante(s) :"), 1, 1, 1)
    for k, n in ipairs(row.missing) do
      if k > 15 then GameTooltip:AddLine("…", 0.7, 0.7, 0.7) break end
      GameTooltip:AddLine("• " .. n, 0.8, 0.8, 0.8)
    end
    if row.unknown > 0 then GameTooltip:AddLine(row.unknown .. T(" sans position connue."), 1, 0.5, 0.5) end
    if row.ach and row.ach.data then
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(T("Clic : en faire ta destination (la flèche te guide zone après zone)"), 0.8, 0.8, 0.8, true)
    end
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
  -- clic : cette zone devient ta destination
  r:SetScript("OnMouseUp", function(self, button)
    local row = self.row
    if button == "LeftButton" and row and row.ach and row.ach.data and row.done < row.total then
      ns.SetDestination(row.ach.data.name, row.name)
    end
  end)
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
  r.text:SetPoint("BOTTOMLEFT", 0, 7); r.text:SetPoint("BOTTOMRIGHT", 0, 7); r.text:SetJustifyH("CENTER")
  r.text:SetWordWrap(false); JournalTitle(r.text, 14)
  local line = Divider(r)
  line:SetPoint("BOTTOMLEFT", 30, 0); line:SetPoint("BOTTOMRIGHT", -30, 0)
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

local function Head(text)
  local h = Take(headPool, NewHeadRow, HEAD_H)
  h.text:SetFontObject("GameFontNormal"); JournalTitle(h.text, 14)   -- une ligne réutilisée peut avoir changé de police
  h.text:SetText(text)
  return h
end

local TAGS = {
  level = { GREEN, L("À ton niveau") },
  easy = { GREY, L("Facile") },
  high = { RED, L("Trop haut") },
}

local function TagText(tag)
  local c = TAGS[tag]
  return c and (c[1] .. T(c[2]) .. "|r") or ""
end

local function ZoneTag(row)
  if row.done == row.total then
    return (ns.FlightsSynced() and #ns.MissingFlights(row.ach.data, row.ach.mapID) > 0) and (BLUE .. T("Vol à prendre|r")) or ""
  elseif row.info then
    local tag = string.format("%s  %s(%d-%d)|r", TagText(row.tag), GREY, row.info[2], row.info[3])
    if row.hostile then tag = tag .. RED .. T(" · ennemi|r") end
    if #ns.MissingFlights(row.ach.data, row.ach.mapID) > 0 then tag = tag .. BLUE .. T(" · vol|r") end
    return tag
  end
  return GREY .. T("hors défis d'Héritage|r")
end

local function FillZone(r, row, hops)
  r.row, r.hops = row, hops
  r.icon:SetTexture(row.icon or MAP_ICON)
  r.name:SetText(row.done == row.total and (GREY .. row.name .. "|r") or row.name)
  r.bar:Set(row.done, row.total)
  r.bar.text:SetText(row.done == row.total and T("Terminé") or (row.done .. " / " .. row.total))
  r.tag:SetText(ZoneTag(row))
end

local function NameOfZone(rowsByZone)
  return function(zone)
    local r = rowsByZone[zone]
    if r then return r.name end
    for _, a in ipairs(ns.achs) do
      if a.data and a.data.name == zone then return ns.AchLabel(a) end
    end
    return zone
  end
end

---------------------------------------------------------------- vue « Persos »
local charPool = {}
local CROW_H = 30
local function NewCharRow()
  local r = CreateFrame("Frame", nil, aContent)
  r:SetHeight(CROW_H)
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  r:EnableMouse(true)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("TOPLEFT", 4, -2); r.name:SetPoint("RIGHT", -124, 0); r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)   -- une seule ligne : coupée par « … » plutôt que de déborder sur la suivante
  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("BOTTOMLEFT", 4, 2); r.sub:SetPoint("RIGHT", -124, 0); r.sub:SetJustifyH("LEFT")
  r.sub:SetWordWrap(false)
  r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.right:SetPoint("RIGHT", -4, 0); r.right:SetWidth(120); r.right:SetJustifyH("RIGHT")
  return r
end

local function ClassColor(class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if not c then return "|cffffffff" end
  return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

function ns.FmtDuration(m)
  m = math.floor(m + 0.5)
  if m < 60 then return string.format(T("~%d min"), math.max(1, m)) end
  return string.format(T("~%d h %02d"), math.floor(m / 60), m % 60)
end
function ns.FmtAgo(t)
  local d = (time and time() or 0) - (t or 0)
  if not t or t <= 0 then return "" end
  if d < 3600 then return T("vu à l'instant") end
  if d < 86400 then return string.format(T("vu il y a %d h"), math.floor(d / 3600)) end
  return string.format(T("vu il y a %d j"), math.floor(d / 86400))
end

-- Avec qui finir le défi le plus vite ? Seulement tant que le point n'est pas obtenu, et s'il y a
-- au moins deux personnages : une zone finie l'est pour tout le compte, ce qui les départage, ce sont
-- le niveau, les vols connus, la vitesse et l'endroit où chacun se trouve.
local function ShowChars()
  local _, ex = ns.AllProgress()
  if ex.points > 0 then
    Head(GREEN .. T("Point d'Héritage obtenu : il compte pour tout le compte.|r"))
    local h = Head(GREY .. T("Rien de plus à faire sur tes autres personnages pour ce défi.") .. "|r")
    PlainFont(h.text, GameFontHighlightSmall)
    return
  end
  local list = ns.CharEstimates()
  if #list < 2 then
    Head(GREY .. T("Connecte-toi une fois avec tes autres personnages : l'addon te dira avec lequel finir le plus vite.|r"))
    return
  end
  local best = list[1]
  Head(string.format(T("%sLe plus rapide pour finir :|r %s%s|r"), GOLD, ClassColor(best.char.class), best.char.full or best.char.name))
  local h = Head(GREY .. T("Temps estimé avec ses vols, son niveau, sa vitesse, depuis sa dernière position.") .. "|r")
  PlainFont(h.text, GameFontHighlightSmall)
  local me = UnitName and UnitName("player")
  for i, e in ipairs(list) do
    local c = e.char
    local r = Take(charPool, NewCharRow, CROW_H)
    r.name:SetText((i == 1 and GOLD .. "» |r" or "") .. ClassColor(c.class) .. (c.full or c.name) .. "|r" .. (c.name == me and (GREY .. T("  (connecté)|r")) or ""))
    r.sub:SetText(GREY .. string.format(T("niv. %d · %d vol(s) connu(s) · %s"), c.level or 0, e.flights, ns.FmtAgo(c.t)) .. "|r")
    r.right:SetText((i == 1 and GOLD or "") .. ns.FmtDuration(e.minutes) .. "|r"
      .. (e.high > 0 and ("\n" .. RED .. string.format(T("%d zone(s) trop haute(s)"), e.high) .. "|r") or ""))
  end
end

---------------------------------------------------------------- vue « Zones »
local function ShowZones(rows, filter)
  local shown = 0
  for _, row in ipairs(rows) do
    local inFilter = not filter or (row.info and row.info[1] == filter)
    local hidden = FogbreakerDB.hideDone and row.done == row.total
    if inFilter and not hidden then
      shown = shown + 1
      FillZone(Take(zonePool, NewZoneRow, AROW_H), row)
    end
  end
  if shown == 0 then Head(GREEN .. T("Rien à faire ici, tout est exploré !|r")) end
end

---------------------------------------------------------------- vue « Itinéraire »
local function ShowRoute(rows, filter)
  local budget = FogbreakerDB.session
  local plan = ns.PlanRoute(filter, budget)
  local byZone = {}
  for _, row in ipairs(rows) do if row.ach.data then byZone[row.ach.data.name] = row end end
  local nameOf = NameOfZone(byZone)

  local title = filter and T(CONT_NAME[filter]) or "Azeroth"
  if #plan.steps == 0 and #plan.later == 0 and #plan.unreachable == 0 then
    Head(GREEN .. title .. T(" : tout est exploré !|r"))
    return
  end
  if budget then
    local n = plan.cut and (plan.cut - 1) or #plan.steps
    local subs = 0
    for k = 1, n do subs = subs + (plan.steps[k].row.total - plan.steps[k].row.done) end
    Head(string.format(T("Session de %s : %d zone(s), ~%d sous-zones"), budget >= 60 and (budget / 60 .. " h") or (budget .. T(" min")), n, subs))
  else
    Head(string.format(T("%s : %d zone(s), ~%d min (trajets ~%d min)"), title, #plan.steps, math.floor(plan.elapsed + 0.5), math.floor(plan.total + 0.5)))
  end
  if ns.SpeedFactor then
    local _, label = ns.SpeedFactor()
    local hs = ns.Hearth and ns.Hearth()
    local h = Head(GREY .. T("Vitesse : ") .. label .. (hs and (T("  ·  Foyer : ") .. hs.name .. (hs.ready and T(" (prête)") or (" (" .. hs.remain .. T(" min)")))) or "") .. "|r")
    h.text:SetFontObject("GameFontHighlightSmall")
  end
  if not plan.flightsKnown then
    local h = Head(GREY .. T("Points de vol inconnus : ouvre un maître de vol pour un meilleur calcul.|r"))
    h.text:SetFontObject("GameFontHighlightSmall")
  end
  for i, s in ipairs(plan.steps) do
    if plan.cut and i == plan.cut then
      Head(GREY .. T("Fin de la session. La suite pour une prochaine fois :|r"))
    end
    local after = plan.cut and i >= plan.cut
    local r = Take(stepPool, NewStepRow, STEP_H)
    local hops = ns.HopsText(s.hops, nameOf)
    r.row, r.hops = s.row, hops
    r.num:SetText((after and GREY or GOLD) .. i .. "|r")
    r.name:SetText((after and GREY or "") .. s.row.name .. "|r" .. GREY .. "  " .. (s.row.total - s.row.done) .. T(" restante(s) · ") .. math.floor(s.elapsed + 0.5) .. T(" min|r"))
    r.right:SetText((TagText(s.row.tag)) .. (s.row.hostile and (RED .. T(" · ennemi|r")) or ""))
    r.hopsText:SetText(BLUE .. hops .. "|r")
  end
  if #plan.later > 0 then
    Head(RED .. T("Plus tard (trop haut pour ton niveau)|r"))
    for _, row in ipairs(plan.later) do FillZone(Take(zonePool, NewZoneRow, AROW_H), row) end
  end
  if #plan.unreachable > 0 then
    Head(GREY .. T("Pas de trajet connu|r"))
    for _, row in ipairs(plan.unreachable) do FillZone(Take(zonePool, NewZoneRow, AROW_H), row) end
  end
end

---------------------------------------------------------------- rafraîchissement de l'onglet
RefreshAzeroth = function()
  local db = FogbreakerDB
  if db.hideDone == nil then db.hideDone = true end
  local rows, ex = ns.AllProgress()
  local filter = db.azFilter

  aSummary.text:SetText(string.format(T("%sDéfi d'Héritage d'exploration : %d / 43 zones|r"), GOLD, ex.EK + ex.K)
    .. (ex.points > 0 and (GREEN .. T("  point obtenu|r")) or ""))
  for key, c in pairs(cards) do
    local n, total, done = ex[key], ns.CONTINENT_TOTAL[key], ex[key .. "done"]
    c.label:SetText((done and GREEN or "") .. T(CONT_NAME[key]) .. "|r" ..
      (ex.focus == key and not done and (GOLD .. T("  en cours|r")) or "") ..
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
cbKnownText:SetPoint("LEFT", cbKnown, "RIGHT", 0, 1); ns.TS(cbKnownText, "Masquer connus")
cbKnown:SetScript("OnClick", function(self) FogbreakerDB.hideKnownFP = self:GetChecked() and true or false; ns.RefreshFlights() end)

local cbRoute = CreateFrame("CheckButton", nil, vp, "UICheckButtonTemplate")
cbRoute:SetSize(22, 22); cbRoute:SetPoint("TOPLEFT", 112, -42)
local cbRouteText = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbRouteText:SetPoint("LEFT", cbRoute, "RIGHT", 0, 1); ns.TS(cbRouteText, "Dans le trajet")

local cbMapFP = CreateFrame("CheckButton", nil, vp, "UICheckButtonTemplate")
cbMapFP:SetSize(22, 22); cbMapFP:SetPoint("TOPLEFT", 228, -42)
local cbMapFPText = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbMapFPText:SetPoint("LEFT", cbMapFP, "RIGHT", 0, 1); ns.TS(cbMapFPText, "Sur la carte")
cbMapFP:SetScript("OnClick", function(self)
  FogbreakerDB.mapFlights = self:GetChecked() and true or false
  if ns.DrawMapPins then ns.DrawMapPins() end
end)
cbMapFP:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Vols sur la carte du monde"))
  GameTooltip:AddLine(T("Affiche les points de vol de ta faction sur la carte : en rouge ceux que tu ne connais pas, normaux ceux que tu connais."), 1, 1, 1, true)
  GameTooltip:Show()
end)
cbMapFP:SetScript("OnLeave", GameTooltip_Hide)
cbRoute:SetScript("OnClick", function(self)
  FogbreakerDB.flights = self:GetChecked() and true or false
  ns.Update(ns.placed)
end)
cbRoute:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Ajouter au trajet"))
  GameTooltip:AddLine(T("Les vols de ta zone que tu ne connais pas s'ajoutent aux marqueurs et au trajet d'exploration."), 1, 1, 1, true)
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
    if button == "RightButton" then return end
    if it.known then return end
    if it.map and ns.Goto(it) then ns.Print(T("cap sur le point de vol ") .. it.name .. " !"); Sound("MAP_PING")
    else ns.Print(it.name .. T(" : impossible de poser un marqueur (carte de la zone inconnue).")) end
  end)
  r:SetScript("OnEnter", function(self)
    local it = self.item
    if not it then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(it.name)
    GameTooltip:AddLine(it.zoneName .. "  (" .. ns.XY(it.x, it.y) .. ")", 0.8, 0.8, 0.8)
    if it.known then GameTooltip:AddLine(T("Déjà connu."), 0.5, 1, 0.5)
    elseif it.unsure then GameTooltip:AddLine(T("Pas encore vérifié : ouvre la carte d'un maître de vol."), 1, 0.82, 0, true)
    else GameTooltip:AddLine(T("À récupérer. Clic : poser un marqueur."), 0.55, 0.83, 1) end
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
  h.text:SetPoint("BOTTOMLEFT", 0, 7); h.text:SetPoint("BOTTOMRIGHT", 0, 7); h.text:SetJustifyH("CENTER")
  JournalTitle(h.text, 14)
  local line = Divider(h)
  line:SetPoint("BOTTOMLEFT", 30, 0); line:SetPoint("BOTTOMRIGHT", -30, 0)
  vHeads[i] = h
  return h
end

function ns.RefreshFlights()
  local db = FogbreakerDB
  if db.hideKnownFP == nil then db.hideKnownFP = true end
  cbKnown:SetChecked(db.hideKnownFP)
  cbRoute:SetChecked(db.flights ~= false)
  cbMapFP:SetChecked(db.mapFlights and true or false)
  for _, r in ipairs(vRows) do r:Hide(); r.item = nil end
  for _, h in ipairs(vHeads) do h:Hide() end

  local my = ns.MyFaction and ns.MyFaction()
  local list = ns.AllFlights()
  local known, total = 0, #list
  for _, f in ipairs(list) do if f.known then known = known + 1 end end
  vSummary:SetText(string.format(T("%sPoints de vol %s|r"), GOLD, my == "H" and T("de la Horde") or (my == "A" and T("de l'Alliance") or "")))
  vBar:Set(known, total)
  vBar.text:SetText(known .. " / " .. total .. T(" connus"))
  if ns.FlightsSynced() then
    vNote:SetText(GREY .. T("Référence : la carte du maître de vol. Clic : marqueur.|r"))
  else
    vNote:SetText(RED .. T("Pas encore vérifié : ouvre la carte d'un maître de vol pour savoir lesquels tu connais.|r"))
  end

  local y, nr, nh, lastCont, lastZone = 0, 0, 0, nil, nil
  local CONT = { EK = T("Royaumes de l'Est"), K = "Kalimdor" }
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
      r.zone:SetText(GREY .. f.zoneName .. "|r" .. "")
      r:Show()
      y = y + VROW_H
    end
  end
  if nr == 0 then
    nh = nh + 1
    local h = FlightHead(nh)
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, 0); h:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
    h.text:SetText(GREEN .. T("Tous les points de vol de ta faction sont connus !|r"))
    h:Show(); y = 22
  end
  -- vols connus du jeu que la base ne sait pas relier : pour repérer une erreur de nom
  local unmatched = ns.UnmatchedFlights()
  if #unmatched > 0 then
    nh = nh + 1
    local h = FlightHead(nh)
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, -y); h:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
    h.text:SetText(RED .. T("Vols connus non reconnus|r") .. GREY .. T("  (à signaler au développeur)|r"))
    h:Show(); y = y + 22
    for _, name in ipairs(unmatched) do
      nr = nr + 1
      local r = FlightRow(nr)
      r.item = nil
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", vContent, "TOPLEFT", 0, -y); r:SetPoint("RIGHT", vContent, "RIGHT", 0, 0)
      r.icon:SetTexture(CHECK_TEX); r.name:SetText(GREY .. name .. "|r"); r.zone:SetText("")
      r:Show()
      y = y + VROW_H
    end
  end
  vContent:SetHeight(math.max(1, y))
end

---------------------------------------------------------------- page 4 : Données
-- Partage automatique, tes relevés (export / import), ce qui vient des autres joueurs.
local dp = pages[4]

local function Section(text, y)
  local fs = dp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  fs:SetPoint("TOPLEFT", 0, y + 1); fs:SetPoint("RIGHT", dp, "RIGHT", 0, 0); fs:SetJustifyH("CENTER")
  JournalTitle(fs, 14); ns.TS(fs, text)
  local line = Divider(dp)
  line:SetPoint("TOPLEFT", 30, y - 14); line:SetPoint("RIGHT", dp, "RIGHT", -30, 0)
  return fs
end
local function Lines(y)
  local fs = dp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", 0, y); fs:SetPoint("RIGHT", dp, "RIGHT", 0, 0)
  fs:SetJustifyH("LEFT"); fs:SetJustifyV("TOP"); fs:SetSpacing(2)
  return fs
end

-- partage automatique
Section(L("Partage automatique"), 0)
local cbShare = CreateFrame("CheckButton", nil, dp, "UICheckButtonTemplate")
cbShare:SetSize(22, 22); cbShare:SetPoint("TOPLEFT", -2, -20)
local shareLabel = dp:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
shareLabel:SetPoint("LEFT", cbShare, "RIGHT", 0, 1)
cbShare:SetScript("OnClick", function(self) ns.SetShare(self:GetChecked()); ns.RefreshUI() end)
-- l'explication détaillée est dans l'infobulle de la case : le panneau reste lisible dans toutes les langues
cbShare:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Partage automatique"))
  GameTooltip:AddLine(T("Tes relevés circulent en arrière-plan entre les joueurs qui ont l'addon (ton royaume, ta faction). Chaque donnée reçue a une confiance : un seul joueur suffit quand on n'a rien de mieux, et ton propre jeu vérifie les autres (juste, il gagne du crédit ; faux, il est écarté). Aucun nom n'est conservé."), 1, 1, 1, true)
  GameTooltip:Show()
end)
cbShare:SetScript("OnLeave", GameTooltip_Hide)
local shareStatus = Lines(-46)

-- mes relevés
Section(L("Mes relevés"), -104)
local mineText = Lines(-126)
local bExport = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bExport:SetSize(76, 22); bExport:SetPoint("TOPLEFT", 0, -178); ns.TS(bExport, "Exporter")
bExport:SetScript("OnClick", function() ns.ShowShare("export") end)
bExport:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Exporter mes relevés"))
  GameTooltip:AddLine(T("Un texte à copier : pour le partager, ou l'envoyer au développeur pour corriger la base de l'addon."), 1, 1, 1, true)
  GameTooltip:Show()
end)
bExport:SetScript("OnLeave", GameTooltip_Hide)
local bImport = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bImport:SetSize(76, 22); bImport:SetPoint("LEFT", bExport, "RIGHT", 4, 0); ns.TS(bImport, "Importer")
bImport:SetScript("OnClick", function() ns.ShowShare("import") end)
-- contribuer : seulement ce que la base n'a pas encore, avec le nombre bien visible
local bContrib = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bContrib:SetSize(104, 22); bContrib:SetPoint("LEFT", bImport, "RIGHT", 4, 0)
bContrib:SetScript("OnClick", function() ns.ShowShare("contrib") end)
bContrib:SetScript("OnEnter", function(self)
  local c = ns.Contribution()
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Contribuer à la base"))
  if c.n > 0 then
    GameTooltip:AddLine(string.format(T("%d de tes relevés ne sont pas encore dans la base de l'addon : %s."), c.n, ns.ContributionZones(4)), 1, 1, 1, true)
  else
    GameTooltip:AddLine(T("Tout ce que tu as relevé est déjà dans la base. Merci !"), 1, 1, 1, true)
  end
  GameTooltip:AddLine(T("Le partage automatique aide les joueurs que tu croises. Ce que tu envoies ici entre dans l'addon lui-même : tout le monde en profite dès l'installation, sur tous les royaumes."), 0.8, 0.8, 0.8, true)
  GameTooltip:Show()
end)
bContrib:SetScript("OnLeave", GameTooltip_Hide)
ns.RefreshContrib = function()
  local n = ns.Contribution().n
  bContrib:SetText(n > 0 and string.format(T("Contribuer (%d)"), n) or T("Contribuer"))
end
-- chemins connus : les passages réellement empruntés, affichés sur la carte du monde
local cbPaths = CreateFrame("CheckButton", nil, dp, "UICheckButtonTemplate")
cbPaths:SetSize(22, 22); cbPaths:SetPoint("LEFT", bContrib, "RIGHT", 2, 0)
local cbPathsText = cbPaths:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbPathsText:SetPoint("LEFT", cbPaths, "RIGHT", 0, 1); ns.TS(cbPathsText, "Chemins")
cbPaths:SetScript("OnClick", function(self)
  FogbreakerDB.pathLayer = self:GetChecked() and true or nil
  if ns.DrawMapPins then ns.DrawMapPins() end
end)
cbPaths:SetScript("OnEnter", function(self)
  local edges, zones = ns.PathStats()
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Chemins connus sur la carte"))
  GameTooltip:AddLine(T("Affiche sur la carte du monde les passages que tu as réellement empruntés (en vert, en bleu à la nage). Ils serviront à tracer le vrai chemin plutôt que la ligne droite."), 1, 1, 1, true)
  GameTooltip:AddLine(string.format(T("%d passage(s) appris dans %d zone(s)."), edges, zones), 1, 0.82, 0)
  local ne, nz = ns.PathNetStats()
  GameTooltip:AddLine(string.format(T("%d endroit(s) dangereux relevé(s) (morts, combats difficiles), en rouge."), ns.DangerStats()), 1, 0.4, 0.3)
  GameTooltip:AddLine(string.format(T("%d passage(s) confirmé(s) par d'autres joueurs dans %d zone(s) (en blanc)."), ne, nz), 0.85, 0.85, 1)
  GameTooltip:Show()
end)
cbPaths:SetScript("OnLeave", GameTooltip_Hide)

-- reçu des autres
Section(L("Reçu des autres joueurs"), -214)
local netText = Lines(-236)
local bClear = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bClear:SetSize(200, 22); bClear:SetPoint("TOPLEFT", 0, -292); ns.TS(bClear, "Effacer les données reçues")
bClear:SetScript("OnClick", function()
  ns.ClearReceived()
  ns.Print(T("données reçues des autres joueurs effacées (tes relevés sont conservés)."))
  ns.Update(ns.placed)
end)
bClear:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Effacer les données reçues"))
  GameTooltip:AddLine(T("Oublie tout ce qui vient des autres joueurs. Tes propres relevés ne sont pas touchés. Le partage recommencera à se remplir."), 1, 1, 1, true)
  GameTooltip:Show()
end)
bClear:SetScript("OnLeave", GameTooltip_Hide)

-- langue et diagnostic
Section(L("Langue et diagnostic"), -330)
local langBtns = {}
for i, code in ipairs(ns.LANGS) do
  local b = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
  b:SetSize(41, 22); b:SetPoint("TOPLEFT", (i - 1) * 44, -352)
  b:SetText(code:upper())
  b:SetScript("OnClick", function() ns.SetLang(code) end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(ns.LANG_NAMES[code]); GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  langBtns[code] = b
end
local bDiag = CreateFrame("Button", nil, dp, "UIPanelButtonTemplate")
bDiag:SetSize(96, 22); bDiag:SetPoint("TOPLEFT", 180, -352)
ns.TS(bDiag, "Diagnostic")
bDiag:SetScript("OnClick", function() ns.PrintDiagnostic(false) end)
bDiag:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Diagnostic"))
  GameTooltip:AddLine(T("Vérifie dans ton jeu ce qui fonctionne (positions, vols, partage, carte…) et l'écrit dans le chat."), 1, 1, 1, true)
  GameTooltip:Show()
end)
bDiag:SetScript("OnLeave", GameTooltip_Hide)
local cbArrow = CreateFrame("CheckButton", nil, dp, "UICheckButtonTemplate")
cbArrow:SetSize(22, 22); cbArrow:SetPoint("LEFT", bDiag, "RIGHT", 4, 0)
local cbArrowText = cbArrow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cbArrowText:SetPoint("LEFT", cbArrow, "RIGHT", 0, 1); ns.TS(cbArrowText, "Flèche")
cbArrow:SetScript("OnClick", function(self) ns.SetArrow(self:GetChecked() and true or false) end)
cbArrow:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Flèche vers la prochaine étape"))
  GameTooltip:AddLine(T("Direction, distance et temps restant ; passe toute seule à l'étape suivante. Par défaut, affichée seulement sans TomTom."), 1, 1, 1, true)
  GameTooltip:Show()
end)
cbArrow:SetScript("OnLeave", GameTooltip_Hide)

local function RefreshData()
  for code, b in pairs(langBtns) do
    if code == ns.lang then b:LockHighlight() else b:UnlockHighlight() end
  end
  local s = ns.NetStatus()
  local d = ns.DataStats()
  cbShare:SetChecked(s.enabled)
  cbPaths:SetChecked(FogbreakerDB.pathLayer and true or false)
  cbArrow:SetChecked(ns.ArrowShown() or FogbreakerDB.arrow == true)
  shareLabel:SetText(s.enabled and (GREEN .. T("Activé|r")) or (RED .. T("Désactivé|r")))
  if s.enabled then
    shareStatus:SetText(string.format(T("%s  ·  %d joueur(s) entendu(s)  ·  %d paquet(s) envoyé(s)"),
      s.joined and (GREEN .. T("Canal rejoint|r")) or (GREY .. T("Connexion au canal…|r")), s.heard, s.sent)
      .. "\n" .. string.format(T("Joueurs vérifiés par ton jeu : %d fiable(s), %d écarté(s)"), s.trusted or 0, s.banned or 0)
      .. "\n" .. GREY .. T("Aucun nom n'est conservé. Survole la case pour le détail.") .. "|r")
  else
    shareStatus:SetText(GREY .. T("Rien n'est envoyé ni utilisé.|r"))
  end
  if ns.RefreshContrib then ns.RefreshContrib() end
  mineText:SetText(string.format(
    T("Positions relevées : %s%d|r   ·   corrections : %s%d|r\n") ..
    T("Passages entre zones : %s%d|r   ·   relief : %s%d|r paire(s), %s%d|r zone(s)\n") ..
    T("Vols chronométrés : %s%d|r   ·   traversées mesurées : %s%d|r"),
    GOLD, d.auto, GOLD, d.manual, GOLD, d.passes, GOLD, d.legs, GOLD, d.rugged, GOLD, d.flights, GOLD, d.crossings))
  netText:SetText(string.format(
    T("Données reçues : %s%d|r, dont %s%d|r retenue(s) (assez fiables)\n") ..
    T("Positions : %s%d|r / %d\n") ..
    T("Relief : %s%d|r / %d   ·   passages : %s%d|r / %d"),
    GOLD, d.netTotal, GREEN, d.netKept,
    GREEN, d.netP.kept, d.netP.total,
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
  -- notes de version : français et anglais (allemand, espagnol : en anglais, et on le dit)
  if ns.lang == "de" or ns.lang == "es" then out[#out + 1] = GREY .. T("Notes de version en anglais.") .. "|r"; out[#out + 1] = " " end
  for _, e in ipairs(ns.CHANGELOG or {}) do
    local isNew = seen and VersionLess(seen, e.v)
    local tr = ns.lang ~= "fr" and ns.CHANGELOG_EN and ns.CHANGELOG_EN[e.v] or e
    out[#out + 1] = string.format("%sv%s|r  %s  %s%s|r%s", GOLD, e.v, tr.title or "", GREY, e.date or "",
      isNew and ("  " .. GREEN .. T("NOUVEAU") .. "|r") or "")
    for _, n in ipairs(tr.notes or {}) do out[#out + 1] = "  • " .. n end
    out[#out + 1] = " "
  end
  nText:SetText(table.concat(out, "\n"))
  nScroll.content:SetHeight(nText:GetStringHeight() + 10)
end

---------------------------------------------------------------- page 6 : Crédits
-- Les contributeurs, du plus gros au plus petit. Les 5 premiers mis en valeur (médailles, barre),
-- puis les autres, puis les anonymes comptés ensemble, et ce que toi tu pourrais apporter.
local cp = pages[6]
local cTitle = cp:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
cTitle:SetPoint("TOP", 0, -2); JournalTitle(cTitle, 18); ns.TS(cTitle, "Merci aux explorateurs")
local cDiv = Divider(cp); cDiv:SetPoint("TOPLEFT", 40, -24); cDiv:SetPoint("TOPRIGHT", -40, -24)
local cSummary = cp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cSummary:SetPoint("TOPLEFT", 0, -38); cSummary:SetPoint("RIGHT", 0, 0); cSummary:SetJustifyH("CENTER"); cSummary:SetSpacing(2)

local MEDAL = { { 1, 0.84, 0.2 }, { 0.82, 0.85, 0.9 }, { 0.85, 0.55, 0.3 }, { 0.75, 0.62, 0.4 }, { 0.75, 0.62, 0.4 } }
local TOP_H = 40
local topRows = {}
local function TopRow(i)
  if topRows[i] then return topRows[i] end
  local r = CreateFrame("Frame", nil, cp)
  r:SetHeight(TOP_H); r:SetPoint("TOPLEFT", 0, -78 - (i - 1) * (TOP_H + 4)); r:SetPoint("RIGHT", 0, 0)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(0, 0, 0, 0.25)
  r.seal = r:CreateTexture(nil, "ARTWORK"); r.seal:SetSize(30, 30); r.seal:SetPoint("LEFT", 6, 0); r.seal:SetTexture(J .. "seal")
  r.rank = r:CreateFontString(nil, "OVERLAY", "GameFontNormal"); r.rank:SetPoint("CENTER", r.seal, "CENTER", 0, 0)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); r.name:SetPoint("TOPLEFT", 44, -5)
  r.stats = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.stats:SetPoint("TOPRIGHT", -8, -7)
  r.barBg = r:CreateTexture(nil, "ARTWORK"); r.barBg:SetHeight(6); r.barBg:SetPoint("BOTTOMLEFT", 44, 7); r.barBg:SetPoint("RIGHT", -8, 0)
  r.barBg:SetColorTexture(0, 0, 0, 0.5)
  r.bar = r:CreateTexture(nil, "OVERLAY"); r.bar:SetHeight(6); r.bar:SetPoint("BOTTOMLEFT", 44, 7)
  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.sub:SetPoint("BOTTOMRIGHT", r.barBg, "TOPRIGHT", 0, 2)
  topRows[i] = r
  return r
end
local cOthers = cp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cOthers:SetPoint("LEFT", 0, 0); cOthers:SetPoint("RIGHT", 0, 0); cOthers:SetJustifyH("LEFT"); cOthers:SetSpacing(2)
if cOthers.SetMaxLines then cOthers:SetMaxLines(2) end   -- la place sous le top 5 est comptée
local cYou = cp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cYou:SetPoint("BOTTOMLEFT", 0, 34); cYou:SetPoint("RIGHT", 0, 0); cYou:SetJustifyH("CENTER"); cYou:SetSpacing(2)
local cBtn = CreateFrame("Button", nil, cp, "UIPanelButtonTemplate")
cBtn:SetSize(150, 22); cBtn:SetPoint("BOTTOM", 0, 4)
cBtn:SetScript("OnClick", function() ns.ShowShare("contrib") end)

local function ClassHex(class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if not c then return "|cffffd100" end
  return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

function ns.SortedCredits()
  local list = {}
  for _, c in ipairs(ns.CREDITS or {}) do list[#list + 1] = c end
  table.sort(list, function(a, b)
    if (a.records or 0) ~= (b.records or 0) then return (a.records or 0) > (b.records or 0) end
    if (a.zones or 0) ~= (b.zones or 0) then return (a.zones or 0) > (b.zones or 0) end
    return a.name < b.name
  end)
  return list
end

function ns.RefreshCredits()
  local list = ns.SortedCredits()
  local total, zmax = 0, 0
  for _, c in ipairs(list) do total = total + (c.records or 0); zmax = math.max(zmax, c.zones or 0) end
  local anon = ns.CREDITS_ANON or {}
  cSummary:SetText(string.format(T("%s%d|r contributeur(s) cité(s) · %s%d|r relevé(s) apporté(s) à la base"), GOLD, #list, GOLD, total)
    .. ((anon.players or 0) > 0 and ("\n" .. GREY .. string.format(T("et %d explorateur(s) anonyme(s), %d relevé(s) partagé(s)"), anon.players, anon.records or 0) .. "|r") or ""))
  local top = list[1] and list[1].records or 1
  for i = 1, 5 do
    local c, r = list[i], TopRow(i)
    if c then
      r:Show()
      local m = MEDAL[i]
      r.rank:SetText(i); r.rank:SetTextColor(m[1], m[2], m[3])
      r.seal:SetVertexColor(m[1], m[2], m[3])
      r.name:SetText(ClassHex(c.class) .. c.name .. "|r")
      if i == 1 then JournalTitle(r.name, 17) else r.name:SetFontObject("GameFontNormal") end
      r.stats:SetText(string.format(T("%s%d|r relevés · %s%d|r zones"), GOLD, c.records or 0, GOLD, c.zones or 0))
      r.sub:SetText(GREY .. (c.first and string.format(T("depuis la v%s"), c.first) or "") .. "|r")
      local w = math.max(2, (cp:GetWidth() > 0 and (cp:GetWidth() - 52) or 320) * (c.records or 0) / math.max(top, 1))
      r.bar:SetWidth(w); r.bar:SetColorTexture(m[1], m[2], m[3], 0.8)
      r.bg:SetColorTexture(m[1], m[2], m[3], i <= 3 and 0.08 or 0.04)
    else
      r:Hide()
    end
  end
  -- les suivants, en une liste
  local rest = {}
  for i = 6, #list do rest[#rest + 1] = ClassHex(list[i].class) .. list[i].name .. "|r " .. GREY .. "(" .. (list[i].records or 0) .. ")|r" end
  local shown = math.min(#list, 5)
  cOthers:ClearAllPoints()
  cOthers:SetPoint("TOPLEFT", 0, -78 - shown * (TOP_H + 4) - 6); cOthers:SetPoint("RIGHT", 0, 0)
  if #list == 0 then
    cOthers:SetText(GREY .. T("Personne n'est encore cité ici. Sois le premier !") .. "|r")
  elseif #rest > 0 then
    cOthers:SetText(GOLD .. T("Et aussi : ") .. "|r" .. table.concat(rest, ", "))
  else
    cOthers:SetText("")
  end
  -- et toi ?
  local mine = ns.Contribution and ns.Contribution().n or 0
  local cr = ns.CreditSettings and ns.CreditSettings() or {}
  local where
  for i, c in ipairs(list) do if cr.name and c.name == cr.name then where = i end end
  if where then
    cYou:SetText(string.format(T("Classement : tu es %s%d|r sur %d."), GOLD, where, #list) ..
      (mine > 0 and ("\n" .. string.format(T("%d nouveau(x) relevé(s) à envoyer pour monter encore."), mine)) or ""))
  elseif mine > 0 then
    cYou:SetText(string.format(T("Tu as %s%d|r relevé(s) que la base n'a pas encore."), GOLD, mine) .. "\n" ..
      GREY .. T("Envoie-les en cochant « Me remercier sous le nom » pour apparaître ici.") .. "|r")
  else
    cYou:SetText(GREY .. T("Explore, puis envoie tes relevés en cochant « Me remercier sous le nom » pour apparaître ici.") .. "|r")
  end
  cBtn:SetText(mine > 0 and string.format(T("Contribuer (%d)"), mine) or T("Contribuer"))
end

---------------------------------------------------------------- rafraîchissement
Refresh = function()
  UpdatePauseButtons()
  if not main:IsShown() then return end
  -- la version ; « TomTom » seulement si les marqueurs passent par cet addon (sinon, repère du jeu)
  headSub:SetText(GREY .. "v" .. ns.VERSION .. (ns.HasTomTom() and "  ·  TomTom" or "") .. "|r")
  if currentTab == 1 then RefreshZone()
  elseif currentTab == 2 then RefreshAzeroth()
  elseif currentTab == 3 then ns.RefreshFlights()
  elseif currentTab == 4 then RefreshData()
  elseif currentTab == 5 then RefreshNotes()
  else ns.RefreshCredits() end
end
ns.RefreshUI = Refresh

main:SetScript("OnShow", function() Refresh() end)

---------------------------------------------------------------- mode réduit (petit cadre)
local MINI_W, LINE_H, MAX_LINES = 250, 15, 12
local mini = CreateFrame("Frame", "FogbreakerMini", UIParent, BACKDROP_TEMPLATE)
mini:SetSize(MINI_W, 40)
mini:SetFrameStrata("HIGH")
if mini.SetToplevel then mini:SetToplevel(true) end
mini:SetPoint("RIGHT", UIParent, "RIGHT", -40, 80)
mini:SetMovable(true); mini:EnableMouse(true); mini:RegisterForDrag("LeftButton")
mini:SetClampedToScreen(true)
mini:Hide()
if mini.SetBackdrop then
  mini:SetBackdrop({
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  if mini.SetBackdropBorderColor then mini:SetBackdropBorderColor(0.72, 0.55, 0.3, 1) end
end
-- même carnet que la fenêtre principale : page vieillie, ornements aux angles
local mPage = mini:CreateTexture(nil, "BACKGROUND")
mPage:SetPoint("TOPLEFT", 3, -3); mPage:SetPoint("BOTTOMRIGHT", -3, 3)
mPage:SetTexture(J .. "page"); mPage:SetTexCoord(0.15, 0.85, 0.1, 0.9); mPage:SetAlpha(0.96)
for _, c in ipairs({ { "TOPLEFT", 0, 1, 0, 1, 3, -3 }, { "TOPRIGHT", 1, 0, 0, 1, -3, -3 },
                     { "BOTTOMLEFT", 0, 1, 1, 0, 3, 3 }, { "BOTTOMRIGHT", 1, 0, 1, 0, -3, 3 } }) do
  local t = mini:CreateTexture(nil, "BORDER")
  t:SetSize(20, 20); t:SetPoint(c[1], c[6], c[7])
  t:SetTexture(J .. "corner"); t:SetTexCoord(c[2], c[3], c[4], c[5]); t:SetAlpha(0.8)
end
mini:SetScript("OnDragStart", mini.StartMoving)
mini:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  FogbreakerDB.mini = { p, rp, x, y }
end)

local mClose = TinyButton(mini, "x", L("Fermer"))
mClose:SetPoint("TOPRIGHT", -5, -5)
local mExpand = TinyButton(mini, "+", L("Agrandir"))
mExpand:SetPoint("RIGHT", mClose, "LEFT", -2, 0)
local mPause = PauseButton(mini)
mPause:SetPoint("RIGHT", mExpand, "LEFT", -2, 0)

local mTitle = mini:CreateFontString(nil, "OVERLAY", "GameFontNormal")
mTitle:SetPoint("TOPLEFT", 10, -7); mTitle:SetPoint("RIGHT", mPause, "LEFT", -4, 0)
mTitle:SetJustifyH("LEFT"); mTitle:SetWordWrap(false)
JournalTitle(mTitle, 14)
local mDiv = Divider(mini)
mDiv:SetHeight(6); mDiv:SetPoint("TOPLEFT", 14, -24); mDiv:SetPoint("TOPRIGHT", -14, -24)
local MINI_TOP = 16   -- les lignes commencent sous le titre et son filet

local mLines = {}
local function MiniLine(i)
  if mLines[i] then return mLines[i] end
  local b = CreateFrame("Button", nil, mini)
  b:SetHeight(LINE_H)
  b:SetPoint("TOPLEFT", 10, -MINI_TOP - i * LINE_H); b:SetPoint("RIGHT", -8, 0)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  b.left = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.left:SetPoint("LEFT"); b.left:SetPoint("RIGHT", -58, 0); b.left:SetJustifyH("LEFT"); b.left:SetWordWrap(false)
  b.right = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.right:SetPoint("RIGHT"); b.right:SetWidth(56); b.right:SetJustifyH("RIGHT")
  -- pastille numérotée (étapes) ou icône (zone, vol) devant le texte
  b.seal = b:CreateTexture(nil, "ARTWORK"); b.seal:SetSize(15, 15); b.seal:SetPoint("LEFT", -1, 0)
  b.seal:SetTexture(J .. "seal")
  b.num = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.num:SetPoint("CENTER", b.seal, "CENTER", 0, 0)
  if b.num.SetFont then local f = GameFontNormalSmall and GameFontNormalSmall.GetFont and GameFontNormalSmall:GetFont(); if f then b.num:SetFont(f, 9) end end
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(13, 13); b.icon:SetPoint("LEFT", 0, 0)
  b:SetScript("OnClick", function(self, button) ns.ItemClick(self.item, button) end)
  b:SetScript("OnEnter", function(self) ns.ItemTooltip(self, self.item) end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  mLines[i] = b
  return b
end

-- Forme d'une ligne : nil (texte), "seal" (numéro d'étape), "icon", "head" (titre gravé)
local function MiniStyle(l, mode, value)
  l.seal:Hide(); l.num:Hide(); l.icon:Hide()
  l.left:ClearAllPoints()
  l.left:SetPoint("LEFT", (mode == "seal" or mode == "icon") and 18 or 0, 0); l.left:SetPoint("RIGHT", -58, 0)
  if mode == "head" then
    l.left:SetFontObject("GameFontNormal"); JournalTitle(l.left, 12)
  else
    PlainFont(l.left, GameFontHighlightSmall)
  end
  if mode == "seal" then l.seal:Show(); l.num:SetText(value); l.num:Show()
  elseif mode == "icon" then
    l.icon:SetTexture(value); l.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); l.icon:Show()
  end
end

local function MiniMessage(n, text, mode)
  local l = MiniLine(n); l.item = nil; l:Show()
  MiniStyle(l, mode)
  l.left:SetText(text); l.right:SetText("")
end

local function RefreshMini()
  UpdatePauseButtons()
  if not mini:IsShown() then return end
  local st = ns.state or ns.ZoneState()
  for _, l in ipairs(mLines) do l:Hide(); l.item = nil end
  local n = 0
  local function MiniNext()
    local opts = ns.NextItems()
    if #opts == 0 then return end
    n = n + 1; MiniMessage(n, T("Et ensuite ?"), "head")
    for _, it in ipairs(opts) do
      n = n + 1
      local l = MiniLine(n); l.item = it; l:Show()
      MiniStyle(l, "icon", it.icon or MAP_ICON)
      l.icon:SetDesaturated(not (it.best or IsGoal(it)))
      l.left:SetText(((it.best or IsGoal(it)) and GOLD or "") .. it.name .. "|r")
      l.right:SetText(GREY .. "~" .. it.cost .. T(" min|r"))
      n = n + 1
      local l2 = MiniLine(n); l2.item = it; l2:Show()
      MiniStyle(l2, "icon")   -- aligné sous le nom
      l2.icon:Hide()
      -- plusieurs zones à traverser : toutes les étapes (à pied > Orneval > Gangrebois)
      l2.left:SetText(GREY .. ((it.nhops or 0) > 1 and it.hops or it.step) .. "|r"); l2.right:SetText("")
    end
  end
  -- destination en cours : rappel des étapes restantes
  local goal = ns.GoalTarget and ns.GoalTarget()
  if goal then
    n = n + 1; MiniMessage(n, T("Cap sur ") .. goal.name, "head")
    MiniLine(n).item = { action = function(button)
        if button == "RightButton" then ns.CancelGoal("manual") else local g = ns.GoalTarget(); if g then ns.Goto(g) end end
      end, tip = { T("Cap sur ") .. goal.name, T("Clic : marqueur vers le prochain départ · clic droit : annuler la destination") } }
    n = n + 1; MiniMessage(n, GREY .. ns.HopsText(goal.hops or {}, ZoneNameOf) .. "|r")
    local via = goal.hops and goal.hops[1] and ns.PassVia(goal.hops[1].from, goal.hops[1].to)
    if via then n = n + 1; MiniMessage(n, GREY .. (via:match("^(.-) %(") or via) .. "|r") end   -- version courte
  end
  if not st.ach then
    mTitle:SetText(st.zoneName or T("Zone inconnue"))
    n = n + 1; MiniMessage(n, GREY .. T("Pas d'exploration ici.|r"))
    MiniNext()
  elseif #st.route == 0 then
    mTitle:SetText(ns.AchLabel(st.ach))
    n = n + 1; MiniMessage(n, GREEN .. T("Tout est exploré !|r"))
    MiniNext()
  else
    mTitle:SetText(string.format("%s  |cffc8b48a%d/%d|r", ns.AchLabel(st.ach), #st.done, st.total))
    local base = n
    for i, it in ipairs(st.route) do
      if i > MAX_LINES then break end
      n = base + i
      local l = MiniLine(n); l.item = it; l:Show()
      if it.hop then
        MiniStyle(l, "icon", TAXI_TEX); l.icon:SetTexCoord(0, 1, 0, 1); l.icon:SetDesaturated(false)
        l.left:SetText(BLUE .. it.name .. "|r" .. GREY .. " (" .. it.depName .. ")|r")
      else
        MiniStyle(l, "seal", GOLD .. it.index .. "|r")
        l.left:SetText(it.fp and (BLUE .. T("Vol : ") .. it.name .. "|r") or it.name)
      end
      l.right:SetText(InfoText(it))
    end
    if #st.route > MAX_LINES then
      n = n + 1; MiniMessage(n, GREY .. "+ " .. (#st.route - MAX_LINES) .. T(" autres…|r"))
    end
    -- conseil de vol impossible faute de connaître tes vols : le dire quand ça vaut le coup
    local first = st.route[1]
    if not st.hop and first and first.dist and first.dist > 800 and not ns.FlightsSynced() then
      n = n + 1; MiniMessage(n, GREY .. T("Astuce : ouvre un maître de vol pour les conseils de vol.|r"))
    end
  end
  mini:SetHeight(MINI_TOP + 12 + (n + 1) * LINE_H)
end

mini:SetScript("OnShow", RefreshMini)

ns.RefreshAll = function() Refresh(); RefreshMini() end

-- compact = true : petit cadre ; false : fenêtre complète
local function ShowMode(compact)
  FogbreakerDB.compact = compact
  FogbreakerDB.shown = true
  if compact then main:Hide(); mini:Show()
  else mini:Hide(); main:Show(); ns.SelectTab(currentTab) end
end

mExpand:SetScript("OnClick", function() ShowMode(false) end)
collapse:SetScript("OnClick", function() ShowMode(true) end)
mClose:SetScript("OnClick", function() mini:Hide(); FogbreakerDB.shown = false end)

function ns.ToggleUI()
  if main:IsShown() or mini:IsShown() then
    main:Hide(); mini:Hide(); FogbreakerDB.shown = false
  else
    ShowMode(FogbreakerDB.compact ~= false)
  end
end

function ns.ShowNotes()
  mini:Hide(); main:Show(); ns.SelectTab(5)
end

---------------------------------------------------------------- bouton de la minicarte
local mb = CreateFrame("Button", "FogbreakerMinimapButton", Minimap)
mb:SetSize(31, 31)
mb:SetFrameStrata("MEDIUM"); mb:SetFrameLevel(8)
mb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mb:RegisterForDrag("LeftButton")
mb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local mbBg = mb:CreateTexture(nil, "BACKGROUND")
mbBg:SetSize(20, 20); mbBg:SetPoint("TOPLEFT", 7, -5)
mbBg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
local mbIcon = mb:CreateTexture(nil, "ARTWORK")
mbIcon:SetSize(20, 20); mbIcon:SetPoint("TOPLEFT", 6, -5)
mbIcon:SetTexture(LOGO_ROUND)
local mbBorder = mb:CreateTexture(nil, "OVERLAY")
mbBorder:SetSize(53, 53); mbBorder:SetPoint("TOPLEFT")
mbBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

local function PlaceMinimapButton()
  local a = math.rad(FogbreakerDB.minimap.angle or 200)
  local r = (Minimap:GetWidth() / 2) + 10
  mb:ClearAllPoints()
  mb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function ns.UpdateMinimapButton()
  if FogbreakerDB.minimap.hide then mb:Hide() else mb:Show(); PlaceMinimapButton() end
end

local atan2 = math.atan2 or math.atan
mb:SetScript("OnDragStart", function(self)
  self:SetScript("OnUpdate", function()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local s = Minimap:GetEffectiveScale()
    FogbreakerDB.minimap.angle = math.deg(atan2(cy / s - my, cx / s - mx))
    PlaceMinimapButton()
  end)
end)
mb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
mb:SetScript("OnClick", function(_, button)
  if button == "RightButton" then
    local st = ns.Update(false)
    local n = ns.PlaceMarkers(st.route)
    ns.Print(n > 0 and (n .. T(" marqueur(s) posé(s).")) or T("rien à marquer ici."))
  else
    ns.ToggleUI()
  end
end)
mb:SetScript("OnEnter", function(self)
  local st = ns.state
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("Fogbreaker " .. GREY .. "v" .. ns.VERSION .. "|r")
  if st and st.ach then
    GameTooltip:AddLine(string.format("%s : %d / %d", ns.AchLabel(st.ach), #st.done, st.total), 1, 1, 1)
  else
    GameTooltip:AddLine(T("Pas d'exploration dans cette zone."), 0.7, 0.7, 0.7)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(T("Clic gauche : ouvrir la fenêtre"), 0.8, 0.8, 0.8)
  GameTooltip:AddLine(T("Clic droit : poser les marqueurs"), 0.8, 0.8, 0.8)
  GameTooltip:AddLine(T("Glisser : déplacer le bouton"), 0.8, 0.8, 0.8)
  GameTooltip:Show()
end)
mb:SetScript("OnLeave", GameTooltip_Hide)

---------------------------------------------------------------- abonnements au moteur
local CHEERS = {
  L("Bien joué, explorateur !"),
  L("La carte se dévoile…"),
  L("Un coin de brouillard en moins !"),
  L("Le cartographe est fier de toi."),
  L("Encore une pour la collection !"),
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
    ns.Print(T("bienvenue ! Clique sur l'icône de carte près de la minicarte, ou tape ") .. GOLD .. "/fog|r.")
  elseif VersionLess(previous, ns.VERSION) then
    ns.prevVersion = previous
    ns.Print(string.format(T("mis à jour : v%s > %sv%s|r. Les nouveautés : %s/fog notes|r."), previous, GREEN, ns.VERSION, GOLD))
  end
  if FogbreakerDB.shown then ShowMode(FogbreakerDB.compact ~= false) end
end)

ns.On("UPDATE", function() Refresh(); RefreshMini() end)

ns.On("DISCOVERY", function(it, st)
  local left = #st.missing
  if left > 0 then
    BigMessage(string.format(T("%s%s|r — encore %d !"), GREEN, it.name, left))
    ns.Print(string.format(T("%s %s découverte, plus que %d."), T(Pick(CHEERS)), it.name, left))
    Sound("MAP_PING", "IG_QUEST_LIST_COMPLETE")
  end
end)

ns.On("COMPLETE", function(a)
  BigMessage(GOLD .. ns.AchLabel(a) .. T(" entièrement explorée !|r"))
  ns.Print(GOLD .. ns.AchLabel(a) .. T("|r terminée ! Direction l'onglet Azeroth pour la suite."))
  Sound("READY_CHECK", "IG_QUEST_LIST_COMPLETE")
end)
