-- Explore Forever - chemins connus
-- Chaque seconde, ta position est posée sur une grille de la zone (200 × 200 cases, une case
-- = 0,5 % de la carte, quelques mètres). On retient les passages d'une case à sa voisine, dans
-- un sens : une falaise qu'on saute n'est pas forcément une falaise qu'on remonte. Ces passages
-- dessinent peu à peu les vrais chemins (routes, cols, gués), affichables sur la carte du monde.
-- Ignoré : vols, mort/fantôme, transports (bateau, zeppelin, tram), téléportations.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)

local GRID = 200            -- cases par côté
local MAX_GAP = 6           -- au-delà, en une seconde : saut de position, on ne relie pas
local EDGE_MUL = 65536      -- clé d'un passage : from * EDGE_MUL + to
ns.PATH_GRID = GRID

local last                  -- { m, cx, cy }

local function Store(mapID, create)
  local db = ExploreForeverDB
  if create then db.paths = db.paths or {} end
  local p = db.paths and db.paths[mapID]
  if not p and create then
    p = { e = {}, sw = {}, n = 0 }
    db.paths[mapID] = p
  end
  return p
end
ns.PathStore = Store

local function Cell(x, y)
  local cx = math.min(GRID - 1, math.max(0, math.floor(x / 100 * GRID)))
  local cy = math.min(GRID - 1, math.max(0, math.floor(y / 100 * GRID)))
  return cx, cy
end
local function Id(cx, cy) return cx * GRID + cy end
ns.PathCellId = function(x, y) return Id(Cell(x, y)) end
ns.PathCellXY = function(id)   -- centre de la case, en % de la carte
  local cx, cy = math.floor(id / GRID), id % GRID
  return (cx + 0.5) * 100 / GRID, (cy + 0.5) * 100 / GRID
end

local function AddEdge(p, a, b, swim)
  if a == b then return end
  local k = a * EDGE_MUL + b
  if not p.e[k] then p.n = p.n + 1 end
  p.e[k] = math.min(255, (p.e[k] or 0) + 1)
  if swim then p.sw[a] = true; p.sw[b] = true end
end

-- Relie deux cases par une suite de cases voisines (8 directions)
local function AddSegment(p, ax, ay, bx, by, swim)
  local x, y = ax, ay
  local prev = Id(x, y)
  local guard = 0
  while (x ~= bx or y ~= by) and guard < 2 * MAX_GAP + 2 do
    guard = guard + 1
    local dx, dy = bx - x, by - y
    if dx ~= 0 and math.abs(dx) >= math.abs(dy) then x = x + (dx > 0 and 1 or -1) end
    if dy ~= 0 and math.abs(dy) >= math.abs(dx) then y = y + (dy > 0 and 1 or -1) end
    local cur = Id(x, y)
    AddEdge(p, prev, cur, swim)
    prev = cur
  end
end

local function Ignored()
  if UnitOnTaxi and UnitOnTaxi("player") then return true end
  if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return true end
  if UnitInVehicle and UnitInVehicle("player") then return true end
  return false
end

function ns.PathTick()
  if ExploreForeverDB.pathRecord == false then last = nil; return end
  local mapID = ns.PlayerZone and ns.PlayerZone()
  if not mapID then last = nil; return end
  local x, y = ns.PlayerXY(mapID)
  if not x or Ignored() then last = nil; return end
  local cx, cy = Cell(x, y)
  -- passager d'un transport : la position change alors que tu ne te déplaces pas toi-même
  local speed = GetUnitSpeed and GetUnitSpeed("player") or 1
  if last and last.m == mapID and (last.cx ~= cx or last.cy ~= cy) and speed == 0 then last = nil; return end
  if last and last.m == mapID and (last.cx ~= cx or last.cy ~= cy) then
    if math.abs(cx - last.cx) <= MAX_GAP and math.abs(cy - last.cy) <= MAX_GAP then
      AddSegment(Store(mapID, true), last.cx, last.cy, cx, cy, IsSwimming and IsSwimming() or false)
    end
  end
  last = { m = mapID, cx = cx, cy = cy }
end

-- Statistiques : passages appris, zones couvertes
function ns.PathStats()
  local edges, zones = 0, 0
  for _, p in pairs(ExploreForeverDB.paths or {}) do
    if p.n and p.n > 0 then zones = zones + 1; edges = edges + p.n end
  end
  return edges, zones
end

function ns.PathForget(mapID)
  if ExploreForeverDB.paths then ExploreForeverDB.paths[mapID] = nil end
end

-- Segments à dessiner pour une carte : chaque passage une fois (« walk » ou « swim »).
-- Le sens des passages (sauts de falaise) servira au calcul des chemins.
function ns.PathSegments(mapID, limit)
  local p = Store(mapID)
  local out = {}
  if not p then return out end
  local seen = {}
  for k in pairs(p.e) do
    local a, b = math.floor(k / EDGE_MUL), k % EDGE_MUL
    local lo, hi = math.min(a, b), math.max(a, b)
    local u = lo * EDGE_MUL + hi
    if not seen[u] then
      seen[u] = true
      local kind = (p.sw[a] and p.sw[b]) and "swim" or "walk"
      local ax, ay = ns.PathCellXY(a)
      local bx, by = ns.PathCellXY(b)
      out[#out + 1] = { ax, ay, bx, by, kind }
      if limit and #out >= limit then break end
    end
  end
  return out
end
