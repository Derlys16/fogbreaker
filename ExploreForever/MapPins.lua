-- Explore Forever - trajet sur la carte du monde
-- Repères numérotés reliés par le trajet proposé, pour la zone affichée sur la carte.
local ADDON, ns = ...

local GOLD, BLUE = "|cffffd100", "|cff8fd3ff"
local DOT_TEX = "Interface\\COMMON\\Indicator-Yellow"
local FLY_TEX = "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"
local PLAYER_TEX = "Interface\\COMMON\\Indicator-Green"

local overlay, pins, lines = nil, {}, {}

-- Le « canevas » de la carte du monde : ce qui défile et zoome
local function Canvas()
  local sc = WorldMapFrame and WorldMapFrame.ScrollContainer
  return sc and sc.Child, sc
end

local function CanvasScale()
  local _, sc = Canvas()
  local s = sc and sc.GetCanvasScale and sc:GetCanvasScale()
  return (s and s > 0) and s or 1
end

local function Overlay()
  if overlay then return overlay end
  local child = Canvas()
  if not child then return nil end
  overlay = CreateFrame("Frame", nil, child)
  overlay:SetAllPoints(child)
  overlay:SetFrameLevel(child:GetFrameLevel() + 2000)
  return overlay
end

local function Pin(i)
  if pins[i] then return pins[i] end
  local p = CreateFrame("Button", nil, overlay)
  p:SetSize(22, 22)
  p:RegisterForClicks("LeftButtonUp")
  p.icon = p:CreateTexture(nil, "ARTWORK")
  p.icon:SetAllPoints()
  p.num = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.num:SetPoint("CENTER", 0, 0)
  p.num:SetShadowOffset(1, -1)
  p:SetScript("OnEnter", function(self)
    local it = self.item
    if not it then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if it.hop then
      GameTooltip:AddLine(BLUE .. it.name .. "|r")
      GameTooltip:AddLine("Depuis le maître de vol de " .. it.depName .. ", puis " .. it.target .. ".", 1, 1, 1, true)
      GameTooltip:Show()
      return
    end
    GameTooltip:AddLine((it.fp and (BLUE .. "Vol : ") or (GOLD .. it.index .. ". ")) .. it.name .. "|r")
    GameTooltip:AddLine(ns.XY(it.x, it.y), 1, 1, 1)
    if not it.fp and ns.SourceLabel then GameTooltip:AddLine("Fiabilité : " .. ns.SourceLabel(it.src), 0.8, 0.8, 0.8) end
    if it.flagged then GameTooltip:AddLine("Signalée erronée par toi.", 1, 0.3, 0.3) end
    GameTooltip:AddLine("Clic : un seul marqueur vers ce point", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  p:SetScript("OnLeave", GameTooltip_Hide)
  p:SetScript("OnClick", function(self)
    if self.item and ns.Goto(self.item) then ns.Print("cap sur " .. self.item.name .. " !") end
  end)
  pins[i] = p
  return p
end

local function Line(i)
  if lines[i] then return lines[i] end
  local l = overlay:CreateLine(nil, "BACKGROUND")
  l:SetColorTexture(1, 0.82, 0, 0.75)
  lines[i] = l
  return l
end

local function HideAll()
  for _, p in ipairs(pins) do p:Hide(); p.item = nil end
  for _, l in ipairs(lines) do l:Hide() end
end

function ns.DrawMapPins()
  if not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
  if not Overlay() then return end
  HideAll()
  if ExploreForeverDB.mapPins == false then return end

  local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
  local route, px, py = ns.RouteForMap(mapID)
  if not route or #route == 0 then return end

  local w, h = overlay:GetWidth(), overlay:GetHeight()
  if not w or w == 0 then return end
  local inv = 1 / CanvasScale()     -- taille constante quel que soit le zoom

  -- points : le joueur (s'il est sur cette carte), puis le trajet
  local pts = {}
  if px then pts[#pts + 1] = { x = px, y = py, player = true } end
  local flagged = {}
  for _, it in ipairs(route) do
    if it.x and it.flagged then flagged[#flagged + 1] = { x = it.x, y = it.y, item = it }
    elseif it.hop then
      pts[#pts + 1] = { x = it.x, y = it.y, item = it }
      pts[#pts + 1] = { x = it.toX, y = it.toY, arrival = true }     -- le vol : tracé en bleu
    elseif it.x then pts[#pts + 1] = { x = it.x, y = it.y, item = it } end
  end

  local nl = 0
  for k = 2, #pts do
    local a, b = pts[k - 1], pts[k]
    nl = nl + 1
    local l = Line(nl)
    l:SetThickness(3 * inv)
    l:SetStartPoint("TOPLEFT", overlay, a.x / 100 * w, -a.y / 100 * h)
    l:SetEndPoint("TOPLEFT", overlay, b.x / 100 * w, -b.y / 100 * h)
    -- premier tronçon (depuis le joueur) en vert, le reste en or
    if b.arrival then l:SetColorTexture(0.55, 0.83, 1, 0.9)
    elseif a.player then l:SetColorTexture(0.4, 1, 0.4, 0.8)
    else l:SetColorTexture(1, 0.82, 0, 0.75) end
    l:Show()
  end

  -- les positions signalées erronées : en rouge, hors du trajet
  for _, pt in ipairs(flagged) do pts[#pts + 1] = pt end
  local np = 0
  for _, pt in ipairs(pts) do
    if pt.item then
      np = np + 1
      local p = Pin(np)
      p.item = pt.item
      p:SetScale(inv)
      p:ClearAllPoints()
      p:SetPoint("CENTER", overlay, "TOPLEFT", pt.x / 100 * w / inv, -pt.y / 100 * h / inv)
      if pt.item.hop then
        p.icon:SetTexture(FLY_TEX); p.num:SetText("")
      elseif pt.item.flagged then
        p.icon:SetTexture("Interface\\COMMON\\Indicator-Red"); p.num:SetText("")
      elseif pt.item.fp then
        p.icon:SetTexture(FLY_TEX); p.num:SetText("")
      else
        p.icon:SetTexture(DOT_TEX); p.num:SetText(pt.item.index)
      end
      p:Show()
    end
  end
end

---------------------------------------------------------------- rafraîchissements
local pending = false
local function Soon()
  if pending then return end
  pending = true
  C_Timer.After(0.1, function() pending = false; ns.DrawMapPins() end)
end

local hooked = false
local function Hook()
  if hooked or not WorldMapFrame then return end
  hooked = true
  WorldMapFrame:HookScript("OnShow", Soon)
  if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", Soon) end
  local _, sc = Canvas()
  if sc then
    sc:HookScript("OnMouseWheel", Soon)                       -- zoom : taille des repères
    if sc.SetZoomTarget then hooksecurefunc(sc, "SetZoomTarget", Soon) end
  end
end

ns.On("LOGIN", function() Hook() end)
ns.On("UPDATE", function() Soon() end)
