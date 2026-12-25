-- Fogbreaker - carte des dangers
-- Là où les joueurs meurent ou se font attaquer pendant qu'ils explorent : camps d'élites,
-- villes de la faction adverse, gardes… La carte est découpée en cases de 2 % (50 × 50).
-- Un danger compte s'il a touché un joueur de ton niveau ou plus (sinon il ne te concerne pas),
-- et le trajet le contourne comme une montagne.
local ADDON, ns = ...
local floor = math.floor

local DGRID = 50
local DCELL = 100 / DGRID
local DEATH, COMBAT = 3, 1           -- poids d'une mort, d'un combat difficile
local THRESHOLD = 3                  -- score à partir duquel une case est dangereuse
local LEVEL_MARGIN = 3               -- un danger pour un niveau 30 l'est encore pour un 33
local PENALTY = 6                    -- unités de carte ajoutées par case dangereuse traversée

local function DId(x, y)
  local cx = math.min(DGRID - 1, math.max(0, floor(x / DCELL)))
  local cy = math.min(DGRID - 1, math.max(0, floor(y / DCELL)))
  return cx * DGRID + cy
end
local function DXY(id) return (floor(id / DGRID) + 0.5) * DCELL, (id % DGRID + 0.5) * DCELL end
ns.DangerCellXY = DXY

local function Own(mapID, create)
  local db = FogbreakerDB
  if create then db.danger = db.danger or {}; db.danger[mapID] = db.danger[mapID] or {} end
  return db.danger and db.danger[mapID]
end

local function MyLevel() return (UnitLevel and UnitLevel("player")) or 60 end

-- Un événement (« death » ou « combat ») à ta position
function ns.DangerEvent(kind)
  if UnitOnTaxi and UnitOnTaxi("player") then return end
  local mapID = ns.PlayerZone and ns.PlayerZone()
  if not mapID then return end
  local x, y = ns.PlayerXY(mapID)
  if not x then return end
  local id = DId(x, y)
  local t = Own(mapID, true)
  local c = t[id] or { d = 0, c = 0, lv = 0 }
  if kind == "death" then c.d = c.d + 1 else c.c = c.c + 1 end
  c.lv = math.max(c.lv, MyLevel())
  t[id] = c
  if ns.Invalidate then ns.Invalidate() end
end

---------------------------------------------------------------- réseau
local function Net(create)
  local db = FogbreakerDB
  if create then db.net = db.net or {}; db.net.D = db.net.D or {} end
  return db.net and db.net.D
end

function ns.DangerReceive(sender, mapID, id, d, c, lv)
  mapID, id, d, c, lv = tonumber(mapID), tonumber(id), tonumber(d), tonumber(c), tonumber(lv)
  if not (mapID and id and d and c and lv) or id < 0 or id >= DGRID * DGRID or lv < 1 or lv > 80 then return false end
  local N = Net(true)
  N[mapID] = N[mapID] or {}
  N[mapID][id] = N[mapID][id] or {}
  d, c = math.min(d, 20), math.min(c, 50)
  local old = N[mapID][id][sender]
  if old and old.d == d and old.c == c and old.lv == lv then return true, false end   -- déjà connu
  N[mapID][id][sender] = { d = d, c = c, lv = lv }
  return true, true
end

-- Dangers connus d'avance (relevés envoyés par les joueurs) : [carte][case] = { morts, combats, niveau }
-- (liste à plat { carte, case, morts, combats, niveau } : tools/integrate.py y ajoute des lignes)
local SEED_DANGER_LIST = {
  { 1430, 1132, 1, 0, 60 },
  { 1444, 1155, 1, 0, 60 },
  { 1444, 1471, 1, 0, 59 },
  { 1413, 1241, 1, 0, 23 },
  { 1413, 1462, 1, 0, 20 },
  { 1424, 1132, 1, 0, 28 },
  { 1424, 1414, 1, 0, 28 },
  { 1424, 1680, 1, 0, 26 },
  { 1424, 2020, 1, 0, 26 },
  { 1424, 721, 1, 0, 27 },
  { 1424, 726, 1, 0, 27 },
  { 1437, 1228, 1, 0, 26 },
  { 1426, 836, 1, 0, 60 },
  { 1417, 1531, 1, 0, 17 },
  { 1428, 765, 1, 0, 60 },
  { 1428, 814, 1, 0, 60 },
  { 1458, 1385, 1, 0, 17 },
  { 1423, 811, 1, 0, 59 }, { 1423, 912, 1, 0, 59 },
}
local SEED_DANGER = {}
for _, e in ipairs(SEED_DANGER_LIST) do
  SEED_DANGER[e[1]] = SEED_DANGER[e[1]] or {}
  SEED_DANGER[e[1]][e[2]] = { d = e[3], c = e[4], lv = e[5] }
end
ns.BASE = ns.BASE or {}
ns.BASE.dangers = SEED_DANGER

-- Score d'une case pour toi : le tien, plus celui des autres s'ils sont assez crédibles
local function Score(mapID, id, lvl)
  local s = 0
  local o = Own(mapID)
  local c = (o and o[id]) or (SEED_DANGER[mapID] and SEED_DANGER[mapID][id])
  if c and c.lv + LEVEL_MARGIN >= lvl then s = s + c.d * DEATH + c.c * COMBAT end
  local N = Net()
  local e = N and N[mapID] and N[mapID][id]
  if e and FogbreakerDB.share ~= false then
    local who, ns_ = {}, 0
    for sender, v in pairs(e) do
      if v.lv + LEVEL_MARGIN >= lvl then who[#who + 1] = sender; ns_ = ns_ + v.d * DEATH + v.c * COMBAT end
    end
    -- un danger demande plus de certitude qu'une position : deux joueurs, ou un joueur déjà vérifié
    if #who > 0 and ns.Confidence and ns.Confidence(who) >= (ns.TRUST_RELAY or 0.75) then s = s + ns_ end
  end
  return s
end

-- Cases dangereuses d'une carte pour ton niveau : { [id] = score }
local dangerCache = {}
function ns.DangerCells(mapID)
  local lvl = MyLevel()
  local key = table.concat({ mapID, lvl, ns.cacheVersion or 0, ns.netVersion or 0 }, ":")
  local c = dangerCache[mapID]
  if c and c.key == key then return c.cells end
  local ids = {}
  for id in pairs(Own(mapID) or {}) do ids[id] = true end
  for id in pairs(SEED_DANGER[mapID] or {}) do ids[id] = true end
  local N = Net()
  for id in pairs((N and N[mapID]) or {}) do ids[id] = true end
  local cells = {}
  for id in pairs(ids) do
    local s = Score(mapID, id, lvl)
    if s >= THRESHOLD then cells[id] = s end
  end
  dangerCache[mapID] = { key = key, cells = cells }
  return cells
end

-- Coût ajouté à un trajet en ligne droite qui traverse des cases dangereuses
function ns.DangerAlong(mapID, ax, ay, bx, by)
  if not mapID then return 0 end
  local cells = ns.DangerCells(mapID)
  if not next(cells) then return 0 end
  local len = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
  local steps = math.max(1, floor(len / (DCELL / 2)))
  local seen, extra = {}, 0
  for i = 0, steps do
    local id = DId(ax + (bx - ax) * i / steps, ay + (by - ay) * i / steps)
    if cells[id] and not seen[id] then seen[id] = true; extra = extra + PENALTY end
  end
  -- on ne pénalise pas la case d'arrivée elle-même : la sous-zone y est peut-être
  local last = DId(bx, by)
  if seen[last] then extra = extra - PENALTY end
  return math.max(0, extra)
end

-- Facteur appliqué aux passages de la grille des chemins qui traversent une case dangereuse
function ns.DangerAtCell(mapID, x, y)
  local cells = ns.DangerCells(mapID)
  return cells[DId(x, y)] and true or false
end

function ns.DangerOwnRecords()
  local out = {}
  for m, t in pairs(FogbreakerDB.danger or {}) do
    for id, c in pairs(t) do out[#out + 1] = string.format("D,%s,%d,%d,%d,%d", m, id, c.d, c.c, c.lv) end
  end
  return out
end

function ns.DangerRelayRecords()
  local out = {}
  local N = Net()
  for m, t in pairs(N or {}) do
    for id, e in pairs(t) do
      local who, d, c, lv = {}, 0, 0, 0
      for sender, v in pairs(e) do who[#who + 1] = sender; d = d + v.d; c = c + v.c; lv = math.max(lv, v.lv) end
      if #who > 0 and ns.Confidence and ns.Confidence(who) >= (ns.TRUST_RELAY or 0.75) then out[#out + 1] = string.format("D,%s,%d,%d,%d,%d", m, id, d, c, lv) end
    end
  end
  return out
end

function ns.DangerStats()
  local own = 0
  for _, t in pairs(FogbreakerDB.danger or {}) do for _ in pairs(t) do own = own + 1 end end
  return own
end

---------------------------------------------------------------- événements
-- Une mort compte toujours. Un combat ne compte que s'il a été chaud (tu es descendu sous
-- la moitié de ta vie) : les combats ordinaires de quête ne rendent pas un endroit dangereux.
local f = CreateFrame("Frame")
local hot, counted = false, false
f:RegisterEvent("PLAYER_DEAD")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("UNIT_HEALTH")
function ns.DangerOnEvent(event, unit)
  if not FogbreakerDB then return end
  if event == "PLAYER_DEAD" then
    ns.DangerEvent("death"); counted = true
  elseif event == "PLAYER_REGEN_DISABLED" then
    hot, counted = true, false
  elseif event == "PLAYER_REGEN_ENABLED" then
    hot = false
  elseif event == "UNIT_HEALTH" and unit == "player" and hot and not counted then
    local hp, max = UnitHealth and UnitHealth("player"), UnitHealthMax and UnitHealthMax("player")
    if hp and max and max > 0 and hp / max < 0.5 then ns.DangerEvent("combat"); counted = true end
  end
end
f:SetScript("OnEvent", function(_, event, unit) pcall(ns.DangerOnEvent, event, unit) end)
