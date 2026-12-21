-- Fogbreaker - chemins connus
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
  local db = FogbreakerDB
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
  if FogbreakerDB.pathRecord == false then last = nil; return end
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
  for _, p in pairs(FogbreakerDB.paths or {}) do
    if p.n and p.n > 0 then zones = zones + 1; edges = edges + p.n end
  end
  return edges, zones
end

function ns.PathForget(mapID)
  if FogbreakerDB.paths then FogbreakerDB.paths[mapID] = nil end
  if ns.PathIndexReset then ns.PathIndexReset(mapID) end
end

-- Segments à dessiner pour une carte : chaque passage une fois (« walk » ou « swim »).
-- Le sens des passages (sauts de falaise) servira au calcul des chemins.
local function OwnSegments(p, limit)
  local out, seen = {}, {}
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
      if limit and #out >= limit then return out, seen end
    end
  end
  return out, seen
end

---------------------------------------------------------------- calcul de chemins sur la grille
-- Graphe des cases connues (passages dans leur sens, diagonales comprises, nage plus lente),
-- reconstruit seulement quand de nouveaux passages ont été appris.
local SNAP = 8              -- cases : on raccroche un point à la case connue la plus proche
local SWIM_COST = 1.5       -- la nage est plus lente que la course
local DANGER_STEP = 1.5     -- surcoût d'un pas dans une case dangereuse (Dangers.lua)
local CELL = 100 / GRID     -- taille d'une case, en % de la carte
local floor, sqrt = math.floor, math.sqrt
local index = {}
local INDEX_EVERY = 10      -- s : le graphe d'une carte est refait au plus aussi souvent
function ns.PathIndexReset(mapID) index[mapID] = nil end

-- Un passage reçu sert s'il est confirmé par 2 joueurs, ou relevé par un joueur assez crédible
local function NetEdgeOK(v, need)
  if v == true then return true end
  return ns.SenderWeight ~= nil and ns.SenderWeight(v) >= (need or ns.TRUST_USE or 0.5)
end

local function Index(mapID)
  local p = Store(mapID)
  local g = ns.PathNetStore and ns.PathNetStore(mapID)
  local own, net = p and p.n or 0, g and ((g.ok or 0) + (g.n or 0)) or 0
  if own == 0 and net == 0 then return nil end
  local danger = ns.DangerCells and ns.DangerCells(mapID) or {}
  local nd = 0
  for _ in pairs(danger) do nd = nd + 1 end
  local ver = own .. "+" .. net .. "+" .. nd .. "+" .. (ns.repVersion or 0)
  local ix = index[mapID]
  if ix and ix.n == ver then return ix end
  -- en marchant, tu apprends un passage par seconde et les autres joueurs en envoient : on
  -- garde le graphe un moment plutôt que de le refaire à chaque calcul (petits blocages du jeu).
  -- Seulement pour quelques passages en plus : chemins effacés, importés ou dangers changés, on refait tout de suite.
  local now = GetTime and GetTime() or 0
  if ix and ix.t and now - ix.t < INDEX_EVERY and ix.p == p and ix.g == g and ix.nd == nd and ix.rep == (ns.repVersion or 0)
    and own >= ix.own and net >= ix.net and (own - ix.own) + (net - ix.net) <= math.max(50, (ix.own + ix.net) * 0.05) then
    return ix
  end
  ix = { n = ver, t = now, adj = {}, any = {}, p = p, g = g, own = own, net = net, nd = nd, rep = ns.repVersion or 0 }
  local seen = {}
  local function add(k, sw)
    if seen[k] then return end
    seen[k] = true
    local a, b = floor(k / EDGE_MUL), k % EDGE_MUL
    local diag = floor(a / GRID) ~= floor(b / GRID) and (a % GRID) ~= (b % GRID)
    local w = (diag and 1.4142 or 1) * CELL
    if sw[a] and sw[b] then w = w * SWIM_COST end
    if nd > 0 then
      local bx, by = ns.PathCellXY(b)
      if ns.DangerAtCell(mapID, bx, by) then w = w + DANGER_STEP end
    end
    local l = ix.adj[a]
    if not l then l = {}; ix.adj[a] = l end
    l[#l + 1] = b; l[#l + 1] = w
    ix.any[a] = true; ix.any[b] = true
  end
  if p then for k in pairs(p.e) do add(k, p.sw) end end
  if g then for k, v in pairs(g.e) do if NetEdgeOK(v) then add(k, g.sw) end end end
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

---------------------------------------------------------------- partage des chemins
-- Les passages voyagent sur le canal sous forme de « chaînes » : une case de départ (3 caractères)
-- puis une lettre par pas dans l'une des 8 directions (a-h à pied, i-p à la nage).
-- Un passage reçu sert selon la confiance de ceux qui l'ont envoyé (NetEdgeOK).
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DIRS = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } }
local DIR_OF = {}
for i, d in ipairs(DIRS) do DIR_OF[d[1] .. "," .. d[2]] = i - 1 end
local MAX_CHAIN = 170         -- caractères par chaîne (le message entier fait 240 au plus)

local function EncCell(id)
  local a, b, c = floor(id / 4096), floor(id / 64) % 64, id % 64
  return B64:sub(a + 1, a + 1) .. B64:sub(b + 1, b + 1) .. B64:sub(c + 1, c + 1)
end
local DEC = {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end
local function DecCell(s)
  local a, b, c = DEC[s:byte(1)], DEC[s:byte(2)], DEC[s:byte(3)]
  if not (a and b and c) then return nil end
  local id = a * 4096 + b * 64 + c
  if id >= GRID * GRID then return nil end
  return id
end

-- Chaînes couvrant un ensemble de passages ; `edges` = { [clé] = valeur }, `ok(valeur)` filtre
local function Chains(edges, swim, ok)
  local out, used, nexts = {}, {}, {}
  for k, v in pairs(edges) do
    if ok(v) then
      local a = floor(k / EDGE_MUL)
      local l = nexts[a]; if not l then l = {}; nexts[a] = l end
      l[#l + 1] = k
    end
  end
  local keys = {}
  for k, v in pairs(edges) do if ok(v) then keys[#keys + 1] = k end end
  table.sort(keys)
  for i0, k0 in ipairs(keys) do
    if i0 % 200 == 0 and ns.Slice then ns.Slice() end   -- grosse carte : pauses possibles (tâche de fond)
    if not used[k0] then
      local cur = floor(k0 / EDGE_MUL)
      local parts, len, k = { EncCell(cur) }, 3, k0
      while k and len < MAX_CHAIN do
        used[k] = true
        local b = k % EDGE_MUL
        local dx, dy = floor(b / GRID) - floor(cur / GRID), (b % GRID) - (cur % GRID)
        local d = DIR_OF[dx .. "," .. dy]
        if not d then break end
        if swim[cur] and swim[b] then d = d + 8 end
        parts[#parts + 1] = string.char(97 + d); len = len + 1
        cur, k = b, nil
        for _, nk in ipairs(nexts[cur] or {}) do if not used[nk] then k = nk; break end end
      end
      out[#out + 1] = table.concat(parts)
    end
  end
  return out
end

local function NetStore(mapID, create)
  local db = FogbreakerDB
  if create then db.net = db.net or {}; db.net.G = db.net.G or {} end
  local g = db.net and db.net.G and db.net.G[mapID]
  if not g and create then g = { e = {}, sw = {}, ok = 0 }; db.net.G[mapID] = g end
  return g
end
ns.PathNetStore = NetStore

-- Chaînes prêtes à partir, gardées carte par carte : quand tu explores, seule la carte où tu
-- marches change, et recalculer toutes les cartes à chaque envoi figeait le jeu un instant.
-- `maps` = { [mapID] = store }, `ver(store)` = signature de la carte, `ok` = filtre des passages
local function ChainsByMap(cache, maps, ver, ok)
  local list, changed, seen = {}, false, {}
  local ids = {}
  for m in pairs(maps) do ids[#ids + 1] = m end
  table.sort(ids)
  for _, m in ipairs(ids) do
    if ns.Slice then ns.Slice() end      -- tâche de fond : une pause possible entre deux cartes
    local p = maps[m]
    seen[m] = p ~= nil
    local v = p and ver(p)
    local c = cache.maps[m]
    if p and (not c or c.v ~= v) then
      local chains = {}
      if v then
        for _, s in ipairs(Chains(p.e, p.sw, ok)) do chains[#chains + 1] = "G," .. m .. "," .. s end
      end
      c = { v = v, list = chains }
      cache.maps[m] = c
      changed = true
    end
  end
  for m in pairs(cache.maps) do if not seen[m] then cache.maps[m] = nil; changed = true end end
  if not changed and cache.list then return cache.list end
  for _, m in ipairs(ids) do
    for _, s in ipairs((cache.maps[m] or { list = {} }).list) do list[#list + 1] = s end
  end
  cache.list = list
  return list
end

-- Tes chemins, prêts à partir (mis en cache tant qu'ils ne changent pas)
local ownChains = { maps = {} }
function ns.PathOwnRecords()
  return ChainsByMap(ownChains, FogbreakerDB.paths or {}, function(p) return p.n or 0 end, function() return true end)
end

-- Les chemins confirmés par d'autres joueurs, à relayer
local relayChains = { maps = {} }
function ns.PathRelayRecords()
  local rep = ns.repVersion or 0
  return ChainsByMap(relayChains, (FogbreakerDB.net and FogbreakerDB.net.G) or {}, function(g)
    local n = (g.ok or 0) + (g.n or 0)
    if n == 0 then return nil end
    return (g.ok or 0) .. "+" .. (g.n or 0) .. "+" .. rep
  end, function(v) return NetEdgeOK(v, ns.TRUST_RELAY or 0.75) end)
end

-- Réception d'une chaîne ; `sender` est une empreinte (jamais un nom)
function ns.PathReceive(sender, mapID, chain)
  mapID = tonumber(mapID)
  if not mapID or mapID < 1 or mapID > 100000 or type(chain) ~= "string" or #chain < 4 or #chain > 250 then return 0 end
  local cur = DecCell(chain:sub(1, 3))
  if not cur then return 0 end
  local g = NetStore(mapID, true)
  local n = 0
  for i = 4, #chain do
    local d = chain:byte(i) - 97
    if d < 0 or d > 15 then break end
    local swim = d >= 8
    local dir = DIRS[(d % 8) + 1]
    local cx, cy = floor(cur / GRID) + dir[1], (cur % GRID) + dir[2]
    if cx < 0 or cy < 0 or cx >= GRID or cy >= GRID then break end
    local nb = cx * GRID + cy
    local k = cur * EDGE_MUL + nb
    local v = g.e[k]
    local full = (g.ok or 0) + (g.n or 0) >= (ns.PATH_NET_MAX or math.huge) * 1.25   -- carte pleine : plus de nouveaux passages
    if v == nil then if not full then g.e[k] = sender; g.n = (g.n or 0) + 1 end
    elseif v ~= true and v ~= sender then g.e[k] = true; g.ok = g.ok + 1; g.n = math.max(0, (g.n or 1) - 1) end
    if swim then g.sw[cur] = true; g.sw[nb] = true end
    cur = nb; n = n + 1
  end
  return n
end

-- Les chemins reçus grossissaient sans limite (plusieurs Mo de sauvegarde, plus de mémoire et
-- de calcul) : au-delà de NET_MAX_EDGES passages pour une carte, on oublie d'abord ceux qu'un
-- seul joueur a envoyés. Les passages confirmés par deux joueurs ne partent qu'en dernier.
local NET_MAX_EDGES = 8000
ns.PATH_NET_MAX = NET_MAX_EDGES
function ns.PathNetPrune()
  local removed = 0
  for mapID, g in pairs((FogbreakerDB.net and FogbreakerDB.net.G) or {}) do
    local total = 0
    for _ in pairs(g.e) do total = total + 1 end
    if total > NET_MAX_EDGES then
      local extra = total - NET_MAX_EDGES
      for pass = 1, 2 do                  -- 1 : non confirmés ; 2 : confirmés, si cela ne suffit pas
        if extra <= 0 then break end
        local drop = {}
        for k, v in pairs(g.e) do
          if (pass == 1) == (v ~= true) then drop[#drop + 1] = k; if #drop >= extra then break end end
        end
        for _, k in ipairs(drop) do g.e[k] = nil end
        extra, removed = extra - #drop, removed + #drop
      end
      local ok, n = 0, 0
      for _, v in pairs(g.e) do if v == true then ok = ok + 1 else n = n + 1 end end
      g.ok, g.n = ok, n
      if ns.PathIndexReset then ns.PathIndexReset(mapID) end
    end
  end
  return removed
end
if ns.On then ns.On("LOGIN", function() pcall(ns.PathNetPrune) end) end

-- Passages confirmés par le réseau (pour les statistiques)
function ns.PathNetStats()
  local edges, zones = 0, 0
  for _, g in pairs((FogbreakerDB.net and FogbreakerDB.net.G) or {}) do
    if g.ok and g.ok > 0 then edges = edges + g.ok; zones = zones + 1 end
  end
  return edges, zones
end

-- Segments à dessiner pour une carte : les tiens (« walk », « swim »), puis ceux confirmés
-- par d'autres joueurs (« net »), chaque passage une seule fois.
function ns.PathSegments(mapID, limit)
  local p = Store(mapID)
  local out, seen = {}, {}
  if p then out, seen = OwnSegments(p, limit) end
  local g = NetStore(mapID)
  if g and ((g.ok or 0) + (g.n or 0)) > 0 then
    for k, v in pairs(g.e) do
      if limit and #out >= limit then break end
      if NetEdgeOK(v) then
        local a, b = floor(k / EDGE_MUL), k % EDGE_MUL
        local u = math.min(a, b) * EDGE_MUL + math.max(a, b)
        if not seen[u] then
          seen[u] = true
          local ax, ay = ns.PathCellXY(a)
          local bx, by = ns.PathCellXY(b)
          out[#out + 1] = { ax, ay, bx, by, (g.sw[a] and g.sw[b]) and "swim" or "net" }
        end
      end
    end
  end
  return out
end
