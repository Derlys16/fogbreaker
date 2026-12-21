-- Fogbreaker - flèche intégrée
-- Une flèche déplaçable vers la prochaine étape : direction, distance, temps restant.
-- Elle passe toute seule à l'étape suivante à chaque découverte. Utile surtout sans TomTom.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end
local atan2 = math.atan2 or math.atan
local GOLD, GREY = "|cffffd100", "|cff9d9d9d"

local f = CreateFrame("Button", "FogbreakerArrow", UIParent)
f:SetSize(56, 56)
f:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
f:RegisterForClicks("RightButtonUp")
f:SetClampedToScreen(true)
f:Hide()
f.tex = f:CreateTexture(nil, "ARTWORK")
f.tex:SetAllPoints(); f.tex:SetTexture("Interface\\Minimap\\MinimapArrow")
f.name = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.name:SetPoint("TOP", f, "BOTTOM", 0, -2)
f.info = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.info:SetPoint("TOP", f.name, "BOTTOM", 0, -1)
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local p, _, rp, x, y = self:GetPoint()
  FogbreakerDB.arrowPos = { p, rp, x, y }
end)
f:SetScript("OnClick", function()
  ns.SetArrow(false)
  ns.Print(T("flèche masquée. /fog fleche pour la réafficher."))
end)
f:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(T("Flèche vers la prochaine étape"))
  GameTooltip:AddLine(T("Glisser : déplacer · clic droit : masquer"), 0.8, 0.8, 0.8)
  GameTooltip:Show()
end)
f:SetScript("OnLeave", GameTooltip_Hide)

-- Départ conseillé vers la zone suivante (recalculé au plus toutes les 2 s)
local nextCache = { t = nil, it = nil }
local function NextTarget()
  local now = GetTime and GetTime() or 0
  if nextCache.t and now - nextCache.t < 2 then return nextCache.it end
  nextCache.t, nextCache.it = now, nil
  local here = ns.PlayerZone and ns.PlayerZone()
  for _, o in ipairs(ns.NextItems and ns.NextItems() or {}) do
    if o.x and o.map and o.map == here then nextCache.it = o; break end
  end
  return nextCache.it
end

-- Annuler la destination (bouton Effacer, /fog stop, clic droit, ou abandon détecté)
function ns.CancelGoal(why)
  local goal = ns.travelGoal
  if not goal then return end
  ns.travelGoal = nil
  if ns.arrowTarget and ns.arrowTarget.goal then ns.arrowTarget = nil end
  if why == "detour" then
    ns.Print(string.format(T("destination « %s » abandonnée : tu as pris un autre chemin. Choisis-la de nouveau dans « Et ensuite ? » si besoin."), goal.name or goal.zone))
  elseif why == "explore" then
    ns.Print(string.format(T("destination « %s » abandonnée : tu explores ici. Choisis-la de nouveau dans « Et ensuite ? » si besoin."), goal.name or goal.zone))
  elseif why == "manual" then
    ns.Print(string.format(T("destination « %s » annulée."), goal.name or goal.zone))
  end
  if ns.RefreshArrow then ns.RefreshArrow() end
  if ns.RefreshAll then ns.RefreshAll() end
end

-- Destination choisie dans « Et ensuite ? » : la flèche mène zone après zone jusqu'à elle
-- (sortie à pied, quai, maître de vol), puis les étapes de la zone prennent le relais.
local goalCache = { t = nil, it = nil, zone = nil, goal = nil }
function ns.GoalTarget()
  local goal = ns.travelGoal
  if not goal then return nil end
  local here = ns.CurrentDataZone and ns.CurrentDataZone()
  if here == goal.zone then
    ns.travelGoal = nil
    ns.Print(string.format(T("tu es arrivé : %s."), goal.name or goal.zone))
    return nil
  end
  local now = GetTime and GetTime() or 0
  -- le cache dépend aussi de la destination : en choisir une autre doit se voir tout de suite
  if goalCache.t and goalCache.zone == here and goalCache.goal == goal.zone and now - goalCache.t < 2 then return goalCache.it end
  goalCache.t, goalCache.zone, goalCache.goal, goalCache.it = now, here, goal.zone, nil
  if not ns.FirstHopTo then return nil end
  local hop, hops = ns.FirstHopTo(goal.zone)
  if not hop then return nil end
  local mapID = ns.PlayerZone and ns.PlayerZone()
  local d = ns.DepartOnMap and ns.DepartOnMap(hop, mapID)
  if not (d and d.x) then return nil end
  -- départ loin dans la zone (quai de Baie-du-Butin depuis Grom'gol…) : un vol dans la zone peut
  -- y mener plus vite. La flèche vise alors d'abord le maître de vol.
  local viaHop
  if hop.kind ~= "fly" and ns.FlyShortcut and ns.PlayerXY then
    local px, py = ns.PlayerXY(d.map or mapID)
    if px then
      viaHop = ns.FlyShortcut({ route = { { x = d.x, y = d.y, name = goal.name } }, mapID = d.map or mapID }, here, px, py)
    end
  end
  if viaHop then
    goalCache.it = { nextOpt = true, goal = true, x = viaHop.x, y = viaHop.y, map = d.map or mapID, key = "goal:" .. goal.zone,
      kind = "fly", name = goal.name or goal.zone, hops = hops, viaHop = viaHop, final = { x = d.x, y = d.y },
      departName = viaHop.name .. " (" .. T("maître de vol de ") .. viaHop.depName .. ")" }
    return goalCache.it
  end
  goalCache.it = { nextOpt = true, goal = true, x = d.x, y = d.y, map = d.map or mapID, key = "goal:" .. goal.zone, kind = hop.kind,
    name = goal.name or goal.zone, hops = hops, learned = d.learned,
    departName = hop.kind == "walk" and ((d.learned and T("au passage vers ") or T("vers la sortie vers "))
      .. (ns.ZoneDisplayName and ns.ZoneDisplayName(hop.to) or hop.to)) or d.name,
    via = ns.PassVia and ns.PassVia(hop.from, hop.to) }
  return goalCache.it
end

-- La cible : le point choisi au clic (s'il reste à faire), sinon la première étape du trajet
function ns.ArrowTarget()
  local st = ns.state
  local route = st and st.route or {}
  local g = ns.GoalTarget()
  if g then return g end
  local chosen = ns.arrowTarget
  if chosen then
    for _, it in ipairs(route) do if it.key == chosen.key and it.x then return it end end
    -- une sous-zone déjà découverte n'est plus une cible, même si tu n'as pas touché son marqueur
    for _, it in ipairs(st and st.done or {}) do
      if it.key == chosen.key then ns.arrowTarget = nil; chosen = nil; break end
    end
  end
  if chosen then
    -- un point hors du trajet de la zone (« Et ensuite ? » : sortie à pied, quai, maître de vol) :
    -- la flèche le suit tant que tu es sur sa carte et que tu ne l'as pas atteint
    local here = ns.PlayerZone and ns.PlayerZone()
    if not chosen.done and chosen.x and chosen.map and chosen.map == here then
      local _, dist = ns.ArrowVector(chosen)
      if not dist or dist > 15 then return chosen end
    end
    ns.arrowTarget = nil
  end
  for _, it in ipairs(route) do if it.x then return it end end
  -- zone terminée (ou capitale) : la flèche montre le départ du meilleur « Et ensuite ? »
  return NextTarget()
end

-- Direction (radians, depuis le nord, sens trigonométrique), distance en mètres
function ns.ArrowVector(it)
  local mapID = ns.PlayerZone and ns.PlayerZone()
  if not (mapID and it and it.x) then return nil end
  local tmap = it.map or mapID
  if tmap ~= mapID then return nil end
  local px, py = ns.PlayerXY(mapID)
  if not px then return nil end
  local _, ax, ay = ns.WorldPos(mapID, px, py)
  local _, ex, ey = ns.WorldPos(mapID, px + 1, py)
  local _, sx2, sy2 = ns.WorldPos(mapID, px, py + 1)
  if not (ax and ex and sx2) then return nil end
  local yardsX = math.sqrt((ex - ax) ^ 2 + (ey - ay) ^ 2)      -- mètres par unité de carte vers l'est
  local yardsY = math.sqrt((sx2 - ax) ^ 2 + (sy2 - ay) ^ 2)    -- et vers le sud
  local east, south = (it.x - px) * yardsX, (it.y - py) * yardsY
  return atan2(-east, -south), math.sqrt(east ^ 2 + south ^ 2)
end

local function Speed()
  local s = GetUnitSpeed and GetUnitSpeed("player") or 0
  if s and s > 0 then return s end
  return 7 * (ns.SpeedFactor and ns.SpeedFactor() or 1)
end

local elapsed = 0
local function Tick(self, dt)
  elapsed = elapsed + (dt or 0)
  if elapsed < 0.05 then return end
  elapsed = 0
  local it = ns.ArrowTarget()
  local bearing, dist = ns.ArrowVector(it)
  if not bearing then
    self.tex:SetVertexColor(0.5, 0.5, 0.5)
    self.name:SetText(it and (GREY .. (it.goal and T("Cap sur ") or "") .. it.name .. "|r") or (GREY .. T("Rien à explorer ici") .. "|r"))
    self.info:SetText("")
    return
  end
  local facing = GetPlayerFacing and GetPlayerFacing() or 0
  self.tex:SetRotation(bearing - facing)
  if dist < 25 then self.tex:SetVertexColor(0.4, 1, 0.4) else self.tex:SetVertexColor(1, 0.82, 0) end
  local prefix = it.index and (it.index .. ". ") or ""
  if it.goal then prefix = T("Cap sur ") end   -- la flèche suit une destination, pas la zone
  self.name:SetText(GOLD .. prefix .. it.name .. "|r")
  local mins = dist / Speed() / 60
  self.info:SetText(string.format(T("%d m · ~%s"), math.floor(dist + 0.5),
    mins < 1 and T("moins d'1 min") or string.format(T("%d min"), math.floor(mins + 0.5))))
end
-- Une erreur dans la flèche ne doit jamais inonder le jeu : on la masque et on le dit une fois
local failed = false
f:SetScript("OnUpdate", function(self, dt)
  if failed then return end
  local ok, err = pcall(Tick, self, dt)
  if not ok then
    failed = true
    self:Hide()
    ns.Print(T("la flèche a rencontré une erreur et a été masquée. Envoie ce message au développeur : ") .. tostring(err))
  end
end)
ns.ArrowTick = function() Tick(f, 1) end

function ns.ArrowShown() return f:IsShown() end

function ns.RefreshArrow()
  local db = FogbreakerDB
  if not db then return end
  local want = db.arrow
  if want == nil then want = not (ns.HasTomTom and ns.HasTomTom()) end   -- par défaut : seulement sans TomTom
  local paused = ns.IsPaused and ns.IsPaused()
  if want and not paused and ns.ArrowTarget() then f:Show() else f:Hide() end
end

function ns.SetArrow(on)
  FogbreakerDB.arrow = on and true or false
  ns.RefreshArrow()
  if ns.RefreshAll then ns.RefreshAll() end
end

ns.On("LOGIN", function()
  local p = FogbreakerDB.arrowPos
  if p then f:ClearAllPoints(); f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
  ns.RefreshArrow()
end)
-- En route vers une destination : à chaque nouvelle zone, le marqueur passe au départ suivant
local lastZone
ns.On("UPDATE", function()
  local here = ns.CurrentDataZone and ns.CurrentDataZone()
  local goal = ns.travelGoal
  if goal and here and lastZone and here ~= lastZone and here ~= goal.zone and goal.path
    and not goal.path[here] and not (UnitOnTaxi and UnitOnTaxi("player")) then
    ns.CancelGoal("detour")            -- tu es parti ailleurs : la flèche reprend la zone où tu es
  elseif ns.travelGoal and here ~= lastZone then
    local g = ns.GoalTarget()
    if g then ns.Goto(g) end
  end
  lastZone = here
  ns.RefreshArrow()
end)
-- Plusieurs découvertes en route : tu explores plutôt que tu ne voyages
ns.On("DISCOVERY", function()
  local goal = ns.travelGoal
  if not goal then return end
  goal.found = (goal.found or 0) + 1
  if goal.found >= 3 then ns.CancelGoal("explore") end
end)

-- /fog diag fleche : ce que suit la flèche, et pourquoi
function ns.DumpArrow()
  local st = ns.state
  local mapID = ns.PlayerZone and ns.PlayerZone()
  local it = ns.ArrowTarget()
  local src = "?"
  if it and it.goal then src = "destination"
  elseif it and ns.arrowTarget and it == ns.arrowTarget then src = T("choisie au clic")
  elseif it and st and st.route and it == st.route[1] then src = T("trajet de la zone")
  elseif it then src = T("« Et ensuite ? »") end
  local _, dist = ns.ArrowVector(it)
  ns.Print(string.format(T("flèche : %s · cible %s (%s) · carte de la cible %s, ta carte %s · %s"),
    f:IsShown() and T("affichée") or T("masquée"), it and it.name or "-", src, tostring(it and it.map), tostring(mapID),
    dist and string.format("%d m", math.floor(dist + 0.5)) or T("hors carte")))
  ns.Print(string.format(T("état : carte %s, zone %s, %d étape(s), %d découverte(s) · destination : %s · erreur : %s"),
    tostring(st and st.mapID), tostring(ns.CurrentDataZone and ns.CurrentDataZone()), st and #(st.route or {}) or 0,
    st and #(st.done or {}) or 0, ns.travelGoal and (ns.travelGoal.name or ns.travelGoal.zone) or "-",
    failed and T("flèche en erreur") or (ns.lastError or "-")))
end

---------------------------------------------------------------- grottes, hauteurs
-- Arrivé à moins de 30 m d'une sous-zone qui ne se déclenche pas au bout de 30 s : elle est
-- sans doute en hauteur, en contrebas ou dans une grotte. Un conseil, une fois par sous-zone.
local near = { key = nil, since = nil }
local warned = {}
-- La prochaine étape du trajet de la zone, sans calculer « Et ensuite ? » (coûteux)
local function RouteTarget()
  for _, it in ipairs((ns.state and ns.state.route) or {}) do if it.x then return it end end
end

function ns.NearTargetCheck()
  -- flèche masquée : on regarde seulement le trajet de la zone, sans recalculer « Et ensuite ? »
  local it = (f:IsShown() and ns.ArrowTarget()) or (not f:IsShown() and RouteTarget()) or nil
  if not (it and it.key and not it.fp and not it.hop) then near.key = nil; return end
  local _, dist = ns.ArrowVector(it)
  local now = GetTime and GetTime() or 0
  if not dist or dist > 30 then near.key = nil; return end
  if near.key ~= it.key then near.key, near.since = it.key, now; return end
  if now - near.since >= 30 and not warned[it.key] then
    warned[it.key] = true
    ns.Print(string.format(T("%s ne se déclenche pas ? Le point est peut-être en hauteur, en contrebas ou dans une grotte : cherche un chemin qui monte, qui descend ou une entrée."), it.name))
    return true
  end
end
if C_Timer and C_Timer.NewTicker then
  ns.On("LOGIN", function() C_Timer.NewTicker(5, function() pcall(ns.NearTargetCheck) end) end)
end
