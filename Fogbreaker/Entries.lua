-- Fogbreaker - points d'entrée des sous-zones
-- Une découverte se déclenche dès qu'on franchit le bord de la sous-zone, souvent bien avant
-- la position « centrale » du guide. Chaque découverte enregistre l'endroit exact du
-- déclenchement ; avec plusieurs joueurs venus de directions différentes, une sous-zone a
-- plusieurs points d'entrée, et le trajet vise le plus proche de ta direction d'arrivée.
local ADDON, ns = ...
local floor = math.floor

local MAX_OWN = 8            -- points d'entrée gardés par sous-zone (les tiens)
local MERGE = 2              -- unités : deux points plus proches sont le même
local BUCKET = 4             -- unités : regroupement des points reçus
local MAX_FROM_CENTER = 25   -- unités : au-delà, ce n'est pas un bord de la sous-zone (erreur)

-- Points d'entrée déjà relevés sur le terrain (premiers joueurs) : [critère] = { carte, x, y }
local SEED = {
  [1048] = { 1420, 75.7, 52.3 }, [1049] = { 1420, 78.2, 37.0 },
  [1351] = { 1442, 72.3, 86.4 }, [1352] = { 1442, 70.1, 91.2 }, [1354] = { 1442, 65.9, 89.6 },
  [1355] = { 1442, 57.1, 76.3 }, [1360] = { 1442, 44.0, 17.7 },
  [1365] = { 1443, 53.8, 12.0 }, [1366] = { 1443, 68.1, 17.0 }, [1382] = { 1443, 77.7, 75.8 },
  [1014] = { 1418, 76, 33 }, [1015] = { 1418, 59, 69 }, [1022] = { 1418, 50, 54 }, [1023] = { 1418, 45, 37 },
  [1024] = { 1418, 62, 30 }, [1025] = { 1418, 51, 32 }, [1026] = { 1418, 51, 14 }, [1027] = { 1418, 62, 25 },
  [1221] = { 1434, 36, 80 }, [1326] = { 1440, 34, 37 }, [1327] = { 1440, 21, 59 }, [1328] = { 1440, 29, 63 },
  [1330] = { 1440, 40, 42 }, [1331] = { 1440, 38, 69 }, [1333] = { 1440, 52, 38 }, [1335] = { 1440, 66, 87 },
  [1338] = { 1440, 90, 40 }, [1411] = { 1447, 74, 11 }, [1429] = { 1447, 88, 31 }, [822] = { 1411, 49, 68 },
  [824] = { 1411, 51, 79 }, [825] = { 1411, 57, 82 }, [826] = { 1411, 55, 59 }, [828] = { 1411, 50, 47 },
}

local function Near(a, x, y, d) return math.abs(a.x - x) <= d and math.abs(a.y - y) <= d end

-- À une découverte : ton point d'entrée
function ns.AddEntry(key, m, x, y)
  if not (key and m and x and y) then return end
  local db = FogbreakerDB
  db.entries = db.entries or {}
  local list = db.entries[key] or {}
  for _, e in ipairs(list) do if e.m == m and Near(e, x, y, MERGE) then return end end
  list[#list + 1] = { m = m, x = floor(x * 10 + 0.5) / 10, y = floor(y * 10 + 0.5) / 10 }
  if #list > MAX_OWN then table.remove(list, 1) end
  db.entries[key] = list
  if ns.ShareSoon then ns.ShareSoon(string.format("T,%s,%s,%.1f,%.1f", tostring(key), tostring(m), x, y)) end
end

---------------------------------------------------------------- réseau
local function NetT(create)
  local db = FogbreakerDB
  if create then db.net = db.net or {}; db.net.T = db.net.T or {} end
  return db.net and db.net.T
end

function ns.EntryReceive(sender, key, m, x, y)
  key = tonumber(key) or key
  m, x, y = tonumber(m), tonumber(x), tonumber(y)
  if not (key and key ~= "" and m and x and y) or x < 0 or x > 100 or y < 0 or y > 100 then return false end
  local T = NetT(true)
  local byKey = T[key] or {}
  T[key] = byKey
  local b = floor(x / BUCKET) .. ":" .. floor(y / BUCKET)
  local bucket = byKey[b] or {}
  byKey[b] = bucket
  bucket[sender] = { m = m, x = x, y = y }
  local n = 0
  for s in pairs(bucket) do n = n + 1; if n > 8 then bucket[s] = nil end end
  return true
end

local function Median(t) table.sort(t); local n = #t; if n % 2 == 1 then return t[(n + 1) / 2] end return (t[n / 2] + t[n / 2 + 1]) / 2 end

-- Points reçus assez crédibles (un joueur fiable, ou plusieurs qui s'accordent)
local function NetEntries(key)
  local T = NetT()
  local byKey = T and T[key]
  local out = {}
  if not byKey then return out end
  for _, bucket in pairs(byKey) do
    -- le groupe d'accord le plus crédible du secteur (confiance pondérée, voir Sync.lua)
    local c = ns.TrustCluster and ns.TrustCluster(bucket, 3)
    if c and c.conf >= (ns.TRUST_USE or 0.5) then out[#out + 1] = { m = c.m, x = c.x, y = c.y, n = c.n, conf = c.conf } end
  end
  return out
end

-- Tous les points d'entrée connus d'une sous-zone, sur une carte donnée, sans doublons
function ns.EntryPoints(key, m, cx, cy)
  local out = {}
  local function add(e)
    if e.m ~= m then return end
    if cx and not Near(e, cx, cy, MAX_FROM_CENTER) then return end
    for _, o in ipairs(out) do if Near(o, e.x, e.y, MERGE) then return end end
    out[#out + 1] = { x = e.x, y = e.y }
  end
  for _, e in ipairs((FogbreakerDB.entries or {})[key] or {}) do add(e) end
  local sd = SEED[key]
  if sd then add({ m = sd[1], x = sd[2], y = sd[3] }) end
  if FogbreakerDB.share ~= false then for _, e in ipairs(NetEntries(key)) do add(e) end end
  return out
end

function ns.EntryOwnRecords()
  local out = {}
  for key, list in pairs(FogbreakerDB.entries or {}) do
    for _, e in ipairs(list) do out[#out + 1] = string.format("T,%s,%s,%.1f,%.1f", tostring(key), tostring(e.m), e.x, e.y) end
  end
  return out
end

function ns.EntryRelayRecords()
  local out = {}
  for key in pairs(NetT() or {}) do
    for _, e in ipairs(NetEntries(key)) do if (e.conf or 0) >= (ns.TRUST_RELAY or 0.75) then out[#out + 1] = string.format("T,%s,%s,%.1f,%.1f", tostring(key), tostring(e.m), e.x, e.y) end end
  end
  return out
end

function ns.EntryStats()
  local own, net = 0, 0
  for _, list in pairs(FogbreakerDB.entries or {}) do own = own + #list end
  for key in pairs(NetT() or {}) do net = net + #NetEntries(key) end
  return own, net
end

---------------------------------------------------------------- choix du point visé
-- Le long d'un trajet ordonné, chaque étape vise le point (bord appris ou centre) qui
-- minimise « depuis l'étape précédente + vers l'étape suivante ». Renvoie true si un point a changé.
function ns.PickEntries(seq, sx, sy)
  local changed = false
  local cx, cy = sx, sy
  local function d(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
  for i, it in ipairs(seq) do
    if it.cands and #it.cands > 0 then
      local nxt = seq[i + 1]
      local function cost(x, y)
        return (cx and d(cx, cy, x, y) or 0) + (nxt and nxt.x and d(x, y, nxt.x, nxt.y) or 0)
      end
      local bx, by, bd = it.cx, it.cy, cost(it.cx, it.cy)
      for _, c in ipairs(it.cands) do
        local v = cost(c.x, c.y)
        if v < bd - 0.01 then bx, by, bd = c.x, c.y, v end
      end
      if bx ~= it.x or by ~= it.y then changed = true end
      it.x, it.y = bx, by
      it.entry = (bx ~= it.cx or by ~= it.cy) or nil
    end
    cx, cy = it.x, it.y
  end
  return changed
end
