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

---------------------------------------------------------------- calcul de chemins sur la grille
-- Graphe des cases connues (passages dans leur sens, diagonales comprises, nage plus lente),
-- reconstruit seulement quand de nouveaux passages ont été appris.
local SNAP = 8              -- cases : on raccroche un point à la case connue la plus proche
local SWIM_COST = 1.5       -- la nage est plus lente que la course
local CELL = 100 / GRID     -- taille d'une case, en % de la carte
local floor, sqrt = math.floor, math.sqrt
local index = {}

local function Index(mapID)
  local p = Store(mapID)
  if not p or not p.n or p.n == 0 then return nil end
  local ix = index[mapID]
  if ix and ix.n == p.n then return ix end
  ix = { n = p.n, adj = {}, any = {} }
  for k in pairs(p.e) do
    local a, b = floor(k / EDGE_MUL), k % EDGE_MUL
    local diag = floor(a / GRID) ~= floor(b / GRID) and (a % GRID) ~= (b % GRID)
    local w = (diag and 1.4142 or 1) * CELL
    if p.sw[a] and p.sw[b] then w = w * SWIM_COST end
    local l = ix.adj[a]
    if not l then l = {}; ix.adj[a] = l end
    l[#l + 1] = b; l[#l + 1] = w
    ix.any[a] = true; ix.any[b] = true
  end
  index[mapID] = ix
  return ix
end

-- Case connue la plus proche d'un point (x, y en %), et la distance pour l'atteindre
local function Snap(ix, x, y)
  local cx, cy = floor(x / CELL), floor(y / CELL)
  local best, bd
  for r = 0, SNAP do
    for dx = -r, r do
      for dy = -r, r do
        if math.max(math.abs(dx), math.abs(dy)) == r then
          local nx, ny = cx + dx, cy + dy
          if nx >= 0 and ny >= 0 and nx < GRID and ny < GRID then
            local id = nx * GRID + ny
            if ix.any[id] then
              local px, py = (nx + 0.5) * CELL, (ny + 0.5) * CELL
              local d = sqrt((px - x) ^ 2 + (py - y) ^ 2)
              if not bd or d < bd then best, bd = id, d end
            end
          end
        end
      end
    end
    if best and r >= 1 then break end
  end
  return best, bd
end

-- Dijkstra (tas binaire) depuis une case ; s'arrête quand toutes les cibles sont atteintes
local function Search(ix, src, targets, ntargets, wantPrev)
  local dist, prev, done = { [src] = 0 }, wantPrev and {} or nil, {}
  local hk, hv, hn = { src }, { 0 }, 1
  local found = 0
  while hn > 0 do
    local u, du = hk[1], hv[1]
    hk[1], hv[1] = hk[hn], hv[hn]; hk[hn], hv[hn] = nil, nil; hn = hn - 1
    local i = 1
    while true do
      local l, r, m = 2 * i, 2 * i + 1, i
      if l <= hn and hv[l] < hv[m] then m = l end
      if r <= hn and hv[r] < hv[m] then m = r end
      if m == i then break end
      hk[i], hk[m] = hk[m], hk[i]; hv[i], hv[m] = hv[m], hv[i]; i = m
    end
    if not done[u] then
      done[u] = true
      if targets and targets[u] then
        found = found + 1
        if found >= ntargets then break end
      end
      local l = ix.adj[u]
      if l then
        for j = 1, #l, 2 do
          local v, nd = l[j], du + l[j + 1]
          if not done[v] and (not dist[v] or nd < dist[v]) then
            dist[v] = nd
            if prev then prev[v] = u end
            hn = hn + 1; hk[hn], hv[hn] = v, nd
            local c = hn
            while c > 1 do
              local pa = floor(c / 2)
              if hv[pa] <= hv[c] then break end
              hk[pa], hk[c] = hk[c], hk[pa]; hv[pa], hv[c] = hv[c], hv[pa]; c = pa
            end
          end
        end
      end
    end
  end
  return dist, prev
end

-- Distances réelles entre des points d'une carte (nodes[0..n], champs x, y en %) :
-- M[i][j] = longueur du chemin connu (raccords compris), ou rien si aucun chemin connu.
local matrixCache = {}
function ns.PathMatrix(mapID, nodes, n)
  local ix = mapID and Index(mapID)
  if not ix then return nil end
  local parts = { mapID, ix.n }
  for i = 0, n do parts[#parts + 1] = floor(nodes[i].x * 10) .. "," .. floor(nodes[i].y * 10) end
  local key = table.concat(parts, ":")
  if matrixCache.key == key then return matrixCache.M end
  local cell, snapD = {}, {}
  for i = 0, n do cell[i], snapD[i] = Snap(ix, nodes[i].x, nodes[i].y) end
  local M = {}
  for i = 0, n do
    M[i] = {}
    if cell[i] then
      local targets, nt = {}, 0
      for j = 1, n do if j ~= i and cell[j] and not targets[cell[j]] then targets[cell[j]] = true; nt = nt + 1 end end
      local dist = Search(ix, cell[i], targets, nt)
      for j = 1, n do
        if j ~= i and cell[j] and dist[cell[j]] then M[i][j] = snapD[i] + dist[cell[j]] + snapD[j] end
      end
    end
  end
  matrixCache.key, matrixCache.M = key, M
  return M
end

-- Le chemin connu entre deux points, en suite de points à tracer (ou rien)
local pathCache = {}
local MAX_DETOUR = 2.1      -- au-delà, le chemin connu est un trop grand détour : on garde la ligne droite
function ns.PathBetween(mapID, ax, ay, bx, by)
  local ix = mapID and Index(mapID)
  if not ix then return nil end
  local key = table.concat({ mapID, ix.n, floor(ax * 10), floor(ay * 10), floor(bx * 10), floor(by * 10) }, ":")
  local c = pathCache[key]
  if c ~= nil then return c or nil end
  local res = false
  local sa, da = Snap(ix, ax, ay)
  local sb, db = Snap(ix, bx, by)
  if sa and sb then
    local dist, prev = Search(ix, sa, { [sb] = true }, 1, true)
    local len = dist[sb] and (da + dist[sb] + db)
    local straight = sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
    if len and len <= math.max(straight * MAX_DETOUR, straight + 4 * CELL) then
      local cells, cur = {}, sb
      while cur do table.insert(cells, 1, cur); cur = prev[cur] end
      -- on ne garde que les changements de direction
      local pts = { { ax, ay } }
      local lastDir
      for i = 1, #cells do
        local x, y = ns.PathCellXY(cells[i])
        local nxt = cells[i + 1]
        local dir = nxt and (nxt - cells[i]) or nil
        if i == 1 or i == #cells or dir ~= lastDir then pts[#pts + 1] = { x, y } end
        lastDir = dir
      end
      pts[#pts + 1] = { bx, by }
      res = { pts = pts, len = len }
    end
  end
  pathCache[key] = res
  -- le cache ne grossit pas indéfiniment
  pathCache.count = (pathCache.count or 0) + 1
  if pathCache.count > 400 then pathCache = {} end
  return res or nil
end
