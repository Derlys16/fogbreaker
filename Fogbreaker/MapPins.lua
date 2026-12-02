-- Fogbreaker - trajet sur la carte du monde
-- Repères numérotés reliés par le trajet proposé, pour la zone affichée sur la carte.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage

local GOLD, BLUE = "|cffffd100", "|cff8fd3ff"
local DOT_TEX = "Interface\\COMMON\\Indicator-Yellow"
local FLY_TEX = "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"
local PLAYER_TEX = "Interface\\COMMON\\Indicator-Green"

local overlay, pins, lines, fpPins, pathLines, dangerTex = nil, {}, {}, {}, {}, {}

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
      GameTooltip:AddLine(T("Depuis le maître de vol de ") .. it.depName .. T(", puis ") .. it.target .. ".", 1, 1, 1, true)
      GameTooltip:Show()
      return
    end
    if it.depart then
      -- départ vers la zone suivante (« Et ensuite ? » ou destination)
      GameTooltip:AddLine(GOLD .. T("Départ vers ") .. (it.name or "?") .. "|r")
      if it.via then GameTooltip:AddLine(it.via, 0.55, 0.83, 1, true)
      elseif it.departName then GameTooltip:AddLine(it.departName, 0.55, 0.83, 1, true) end
      GameTooltip:AddLine(ns.XY(it.x, it.y), 1, 1, 1)
      if it.kind and it.kind ~= "walk" then -- maître de vol, quai, tour : pas une sortie estimée
      elseif it.learned then GameTooltip:AddLine(T("Passage relevé en jeu."), 0.5, 1, 0.5)
      else GameTooltip:AddLine(T("Sortie estimée : la direction de la zone, pas un passage relevé. Il sera appris quand quelqu'un le franchira."), 1, 0.6, 0.2, true) end
      GameTooltip:AddLine(T("Clic : un seul marqueur vers ce point"), 0.8, 0.8, 0.8)
      GameTooltip:Show()
      return
    end
    GameTooltip:AddLine((it.fp and (BLUE .. T("Vol : ")) or (GOLD .. it.index .. ". ")) .. it.name .. "|r")
    GameTooltip:AddLine(ns.XY(it.x, it.y), 1, 1, 1)
    if not it.fp and ns.SourceLabel then GameTooltip:AddLine(T("Fiabilité : ") .. ns.SourceLabel(it.src), 0.8, 0.8, 0.8) end
    if ns.IsNext and ns.IsNext(it) then GameTooltip:AddLine(T("Choisie comme prochain point."), 1, 0.82, 0) end
    GameTooltip:AddLine(T("Clic : un seul marqueur vers ce point"), 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  p:SetScript("OnLeave", GameTooltip_Hide)
  p:SetScript("OnClick", function(self)
    if self.item and ns.Goto(self.item) then ns.Print(T("cap sur ") .. self.item.name .. " !") end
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
  for _, p in ipairs(fpPins) do p:Hide(); p.item = nil end
end

-- La couche des chemins peut compter des milliers de traits : on ne la redessine que si
-- la carte, le zoom ou les chemins ont changé
local pathSig
local function HidePaths()
  if not pathSig then return end
  for _, l in ipairs(pathLines) do l:Hide() end
  for _, t in ipairs(dangerTex) do t:Hide() end
  pathSig = nil
end

-- Couche « chemins connus » : les passages réellement empruntés, sous le trajet
local PATH_LIMIT = 4000
local function DrawPaths(mapID, w, h, inv)
  if not (FogbreakerDB.pathLayer and ns.PathSegments and mapID) then HidePaths(); return end
  local store, net = ns.PathStore(mapID), ns.PathNetStore and ns.PathNetStore(mapID)
  local sig = table.concat({ mapID, store and store.n or 0, net and ((net.ok or 0) + (net.n or 0)) or 0, ns.repVersion or 0, math.floor(w), math.floor(h), math.floor(inv * 1000),
    ns.cacheVersion or 0, ns.netVersion or 0 }, ":")
  if sig == pathSig then return end
  HidePaths()
  pathSig = sig
  -- dangers : des carrés rouges, plus foncés selon le score
  local nd = 0
  for id, score in pairs(ns.DangerCells and ns.DangerCells(mapID) or {}) do
    nd = nd + 1
    local t = dangerTex[nd]
    if not t then t = overlay:CreateTexture(nil, "BACKGROUND"); dangerTex[nd] = t end
    local x, y = ns.DangerCellXY(id)
    t:ClearAllPoints()
    t:SetSize(2 / 100 * w, 2 / 100 * h)
    t:SetPoint("CENTER", overlay, "TOPLEFT", x / 100 * w, -y / 100 * h)
    t:SetColorTexture(1, 0.15, 0.1, math.min(0.55, 0.15 + score * 0.04))
    t:Show()
  end
  local segs = ns.PathSegments(mapID, PATH_LIMIT)
  for i, sg in ipairs(segs) do
    local l = pathLines[i]
    if not l then l = overlay:CreateLine(nil, "BACKGROUND", nil, -1); pathLines[i] = l end
    l:SetThickness(2 * inv)
    l:SetStartPoint("TOPLEFT", overlay, sg[1] / 100 * w, -sg[2] / 100 * h)
    l:SetEndPoint("TOPLEFT", overlay, sg[3] / 100 * w, -sg[4] / 100 * h)
    if sg[5] == "swim" then l:SetColorTexture(0.3, 0.6, 1, 0.7)
    elseif sg[5] == "net" then l:SetColorTexture(0.85, 0.85, 1, 0.45)     -- chemins des autres joueurs
    else l:SetColorTexture(0.45, 1, 0.75, 0.6) end
    l:Show()
  end
end

-- Couche « vols » : les points de vol de ta faction, en rouge ceux que tu ne connais pas
local function FlightPin(i)
  if fpPins[i] then return fpPins[i] end
  local p = CreateFrame("Button", nil, overlay)
  p:SetSize(18, 18)
  p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetAllPoints(); p.icon:SetTexture(FLY_TEX)
  p:SetScript("OnEnter", function(self)
    local it = self.item
    if not it then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine((it.known and "" or "|cffff7f7f") .. T("Vol : ") .. it.name .. "|r")
    if it.known then GameTooltip:AddLine(T("Connu."), 0.5, 1, 0.5)
    elseif it.unsure then GameTooltip:AddLine(T("Pas encore vérifié : ouvre la carte d'un maître de vol."), 1, 0.82, 0, true)
    else GameTooltip:AddLine(T("Pas encore découvert. Clic : marqueur."), 1, 0.5, 0.5) end
    GameTooltip:Show()
  end)
  p:SetScript("OnLeave", GameTooltip_Hide)
  p:SetScript("OnClick", function(self)
    if self.item and not self.item.known and ns.Goto(self.item) then ns.Print(T("cap sur le point de vol ") .. self.item.name .. " !") end
  end)
  fpPins[i] = p
  return p
end

local function DrawFlights(mapID, w, h, inv)
  if not (FogbreakerDB.mapFlights and ns.AllFlights) then return end
  local n = 0
  for _, f in ipairs(ns.AllFlights()) do
    if f.map == mapID then
      n = n + 1
      local p = FlightPin(n)
      p.item = f
      p:SetScale(inv)
      p:ClearAllPoints()
      p:SetPoint("CENTER", overlay, "TOPLEFT", f.x / 100 * w / inv, -f.y / 100 * h / inv)
      if f.known then p.icon:SetVertexColor(1, 1, 1)
      elseif f.unsure then p.icon:SetVertexColor(1, 0.82, 0.3)
      else p.icon:SetVertexColor(1, 0.25, 0.25) end
      p:Show()
    end
  end
end

function ns.DrawMapPins()
  if not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
  if not Overlay() then return end
  HideAll()
  if ns.IsPaused and ns.IsPaused() then HidePaths(); return end
  if FogbreakerDB.mapPins == false and not FogbreakerDB.mapFlights and not FogbreakerDB.pathLayer then HidePaths(); return end

  local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
  local w, h = overlay:GetWidth(), overlay:GetHeight()
  if not w or w == 0 then return end
  local inv = 1 / CanvasScale()     -- taille constante quel que soit le zoom
  DrawPaths(mapID, w, h, inv)
  DrawFlights(mapID, w, h, inv)
  if FogbreakerDB.mapPins == false then return end

  local route, px, py = ns.RouteForMap(mapID)
  -- zone terminée, ou point choisi hors du trajet (« Et ensuite ? ») : un trait du joueur
  -- jusqu'au départ suivi par la flèche
  local target = ns.ArrowTarget and ns.ArrowTarget()
  local inRoute = false
  for _, it in ipairs(route or {}) do if it == target then inRoute = true end end
  if target and not inRoute and target.x and target.map == mapID then
    if not px and ns.PlayerZone and ns.PlayerZone() == mapID then px, py = ns.PlayerXY(mapID) end
    route = { { x = target.x, y = target.y, map = mapID, index = "»", key = target.key or "next",
      name = target.name, departName = target.departName, learned = target.learned, via = target.via, kind = target.kind,
      nextOpt = true, depart = true } }
    if target.viaHop and target.final then
      -- vol dans la zone d'abord : joueur > maître de vol (vert), vol (bleu), puis le départ (or)
      local h = target.viaHop
      route = { { hop = true, x = h.x, y = h.y, toX = h.toX, toY = h.toY, map = mapID, name = h.name,
          depName = h.depName, target = target.name, key = "goalhop" },
        { x = target.final.x, y = target.final.y, map = mapID, index = "»", key = target.key or "next",
          name = target.name, departName = target.departName, nextOpt = true, depart = true, kind = target.kind } }
    end
  end
  if not route or #route == 0 then return end

  -- points : le joueur (s'il est sur cette carte), puis le trajet
  local pts = {}
  if px then pts[#pts + 1] = { x = px, y = py, player = true } end
  for _, it in ipairs(route) do
    if it.hop then
      pts[#pts + 1] = { x = it.x, y = it.y, item = it }
      pts[#pts + 1] = { x = it.toX, y = it.toY, arrival = true }     -- le vol : tracé en bleu
    elseif it.x then pts[#pts + 1] = { x = it.x, y = it.y, item = it } end
  end

  -- tronçons : le vrai chemin quand il est connu (chemins appris), sinon la ligne droite,
  -- plus fine et plus pâle si la zone a déjà des chemins (c'est une estimation)
  local netPaths = ns.PathNetStore and ns.PathNetStore(mapID)
  local hasPaths = ns.PathStore and (ns.PathStore(mapID) or (netPaths and netPaths.ok > 0)) and true or false
  local nl = 0
  local function Seg(ax, ay, bx, by, r, g, b, a, thick)
    nl = nl + 1
    local l = Line(nl)
    l:SetThickness(thick * inv)
    l:SetStartPoint("TOPLEFT", overlay, ax / 100 * w, -ay / 100 * h)
    l:SetEndPoint("TOPLEFT", overlay, bx / 100 * w, -by / 100 * h)
    l:SetColorTexture(r, g, b, a)
    l:Show()
  end
  for k = 2, #pts do
    local a, b = pts[k - 1], pts[k]
    -- premier tronçon (depuis le joueur) en vert, le reste en or, un vol en bleu
    local r, g, bl = 1, 0.82, 0
    if b.arrival then r, g, bl = 0.55, 0.83, 1 elseif a.player then r, g, bl = 0.4, 1, 0.4 end
    local path = not b.arrival and hasPaths and ns.PathBetween and ns.PathBetween(mapID, a.x, a.y, b.x, b.y)
    if path then
      for i = 2, #path.pts do
        local p1, p2 = path.pts[i - 1], path.pts[i]
        Seg(p1[1], p1[2], p2[1], p2[2], r, g, bl, 0.95, 3.5)
      end
    elseif hasPaths and not b.arrival then
      Seg(a.x, a.y, b.x, b.y, r, g, bl, 0.5, 2.5)
    else
      Seg(a.x, a.y, b.x, b.y, r, g, bl, b.arrival and 0.9 or 0.8, 3)
    end
  end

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
      elseif pt.item.fp then
        p.icon:SetTexture(FLY_TEX); p.num:SetText(pt.item.index or "")   -- numéroté comme les autres étapes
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
