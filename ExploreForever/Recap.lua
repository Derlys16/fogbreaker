-- Explore Forever - bilan de zone et estimations calibrées
-- Pour chaque zone commencée : le temps passé à explorer (seulement quand tu te déplaces,
-- hors vols ; les pauses ne comptent pas) et l'estimation de l'addon au départ. À la fin de
-- la zone, un bilan dans le chat ; l'écart moyen corrige ensuite les estimations de temps.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end

local IDLE = 20              -- s sans bouger : pause, le chrono s'arrête
local runs = {}              -- [achID] = { zone, name, est, active }
local lastMove = nil

local function Now() return GetTime and GetTime() or 0 end

-- Facteur de correction des estimations (1 tant qu'on a moins de 2 bilans)
function ns.Calibration()
  local c = ExploreForeverDB and ExploreForeverDB.calib
  if not c or c.n < 2 then return 1 end
  return math.max(0.5, math.min(2, c.sum / c.n))
end

-- Démarre le suivi d'une zone quand tu y es et qu'il reste à explorer
function ns.RecapTrack(st)
  if not (st and st.ach and #st.missing > 0) then return end
  local id = st.ach.id
  if not runs[id] then
    local perSub = ns.ExploreMinutes and ns.ExploreMinutes() or 2
    if not perSub or perSub ~= perSub or perSub <= 0 or perSub == math.huge then perSub = 2 end
    runs[id] = { name = st.ach.mapName or st.ach.name, est = #st.missing * perSub * ns.Calibration(), active = 0, left = #st.missing }
  end
end

-- Chaque seconde : compte le temps actif dans la zone suivie
function ns.RecapTick()
  local st = ns.state
  if not (st and st.ach) then return end
  local run = runs[st.ach.id]
  if not run then return end
  if UnitOnTaxi and UnitOnTaxi("player") then return end
  local speed = GetUnitSpeed and GetUnitSpeed("player") or 0
  local now = Now()
  if speed > 0 then lastMove = now end
  if lastMove and now - lastMove <= IDLE then run.active = run.active + 1 end
end

-- Zone terminée : bilan, et mise à jour de la calibration
function ns.RecapComplete(achID)
  local run = runs[achID]
  runs[achID] = nil
  if not run or run.active < 60 or run.est <= 0 then return nil end
  local mins = run.active / 60
  local db = ExploreForeverDB
  -- on mesure l'écart sur l'estimation brute (sans la correction déjà appliquée)
  local raw = run.est / ns.Calibration()
  local ratio = math.max(0.3, math.min(3, mins / raw))
  db.calib = db.calib or { sum = 0, n = 0 }
  db.calib.sum, db.calib.n = db.calib.sum + ratio, db.calib.n + 1
  if db.calib.n > 20 then db.calib.sum = db.calib.sum * 20 / db.calib.n; db.calib.n = 20 end
  db.recaps = db.recaps or {}
  table.insert(db.recaps, 1, { name = run.name, mins = mins, est = run.est, left = run.left, t = time and time() or 0 })
  while #db.recaps > 15 do table.remove(db.recaps) end
  local diff = mins - run.est
  local verdict
  if math.abs(diff) < 1.5 then verdict = T("pile dans l'estimation")
  elseif diff < 0 then verdict = string.format(T("%d min de mieux que prévu"), math.floor(-diff + 0.5))
  else verdict = string.format(T("%d min de plus que prévu"), math.floor(diff + 0.5)) end
  ns.Print(string.format(T("bilan %s : %d sous-zone(s) en %d min de déplacement (estimé %d min), %s."),
    run.name, run.left, math.floor(mins + 0.5), math.floor(run.est + 0.5), verdict))
  if db.calib.n >= 2 then
    ns.Print(string.format(T("tes estimations sont maintenant corrigées ×%.2f d'après tes %d bilans."), ns.Calibration(), db.calib.n))
  end
  if ns.Invalidate then ns.Invalidate() end
  return mins, run.est
end

function ns.PrintRecaps()
  local list = ExploreForeverDB.recaps or {}
  if #list == 0 then ns.Print(T("aucun bilan pour l'instant : termine une zone.")) return end
  ns.Print(string.format(T("derniers bilans (correction actuelle ×%.2f) :"), ns.Calibration()))
  for i = 1, math.min(10, #list) do
    local r = list[i]
    ns.Print(string.format(T("  %s : %d min (estimé %d)"), r.name, math.floor(r.mins + 0.5), math.floor(r.est + 0.5)))
  end
end

ns.On("UPDATE", function(st) ns.RecapTrack(st) end)
ns.On("COMPLETE", function(a) ns.RecapComplete(a.id) end)
if C_Timer and C_Timer.NewTicker then
  ns.On("LOGIN", function() C_Timer.NewTicker(1, function() pcall(ns.RecapTick) end) end)
end
