-- Fogbreaker - moteur (données, calculs, marqueurs, événements, commandes)
-- L'interface est dans UI.lua ; elle s'abonne aux événements internes via ns.On().
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage
local CRITERIA_EXPLORE = 43

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.VERSION = (GetMeta and GetMeta(ADDON, "Version")) or "?"
ns.COLOR = "|cff4fc3f7"

-- « 61.8, 70 » : coordonnées lisibles, entières ou à une décimale
function ns.XY(x, y)
  local function f(v) v = math.floor(v * 10 + 0.5) / 10; return (v == math.floor(v)) and tostring(math.floor(v)) or tostring(v) end
  return f(x) .. ", " .. f(y)
end

function ns.Print(msg) DEFAULT_CHAT_FRAME:AddMessage(ns.COLOR .. "Fogbreaker|r : " .. msg) end
local Print = ns.Print

---------------------------------------------------------------- bus d'événements internes
local listeners = {}
function ns.On(event, fn) listeners[event] = listeners[event] or {}; table.insert(listeners[event], fn) end
local function Fire(event, ...)
  for _, fn in ipairs(listeners[event] or {}) do
    local ok, err = pcall(fn, ...)
    if not ok then geterrorhandler()(err) end
  end
end
ns.Fire = Fire

---------------------------------------------------------------- normalisation
local REPL = {
  { "à", "a" }, { "â", "a" }, { "ä", "a" }, { "á", "a" }, { "À", "a" }, { "Â", "a" },
  { "é", "e" }, { "è", "e" }, { "ê", "e" }, { "ë", "e" }, { "É", "e" }, { "È", "e" }, { "Ê", "e" },
  { "î", "i" }, { "ï", "i" }, { "í", "i" }, { "Î", "i" },
  { "ô", "o" }, { "ö", "o" }, { "ó", "o" }, { "Ô", "o" },
  { "ù", "u" }, { "û", "u" }, { "ü", "u" }, { "ú", "u" }, { "Û", "u" },
  { "ç", "c" }, { "Ç", "c" }, { "œ", "oe" }, { "’", " " },
}

local function norm(s)
  if not s then return "" end
  for _, r in ipairs(REPL) do s = s:gsub(r[1], r[2]) end
  s = s:lower():gsub("[^%w]", " "):gsub("%s+", " ")
  s = s:gsub("^ ", ""):gsub(" $", "")
  return s
end
ns.norm = norm

-- "a|b+c" -> { {"a"}, {"b","c"} }
local function parseKW(kw)
  local alts = {}
  for alt in (kw .. "|"):gmatch("([^|]*)|") do
    local parts = {}
    for p in (alt .. "+"):gmatch("([^+]*)%+") do
      p = norm(p)
      if p ~= "" then parts[#parts + 1] = p end
    end
    if #parts > 0 then alts[#alts + 1] = parts end
  end
  return alts
end

local function score(text, alts)
  local best = 0
  for _, parts in ipairs(alts) do
    local total = 0
    for _, p in ipairs(parts) do
      if text:find(p, 1, true) then total = total + #p else total = 0; break end
    end
    if total > best then best = total end
  end
  return best
end
ns.score = score

for _, z in ipairs(ns.Z) do
  z.alts = parseKW(z.kw)
  for _, p in ipairs(z.pts) do p.alts = parseKW(p[4]) end
end
-- mots-clés d'un vol : ceux de la base + son nom français lui-même
for zoneKey, list in pairs(ns.FP or {}) do
  for _, f in ipairs(list) do
    f.zone = zoneKey
    f.alts = parseKW(f[5] .. (f[6] and ("|" .. f[6]) or ""))
  end
end

---------------------------------------------------------------- index des cartes et hauts faits
local ZONE = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
local zoneMaps = {}   -- { id, name, n, core }
local achs = {}       -- { id, name, icon, mapID, mapName, data }
local mapToAch = {}
ns.achs = achs

local function BuildMapIndex()
  wipe(zoneMaps)
  for id = 1, 5000 do
    local info = C_Map.GetMapInfo(id)
    if info and info.mapType == ZONE and info.name and info.name ~= "" then
      local n = norm(info.name)
      -- version sans article ("les carmines" -> "carmines") : le titre du haut fait
      -- dit "Exploration DES Carmines"
      local core = n:gsub("^les ", ""):gsub("^le ", ""):gsub("^la ", ""):gsub("^l ", ""):gsub("^the ", "")
      zoneMaps[#zoneMaps + 1] = { id = id, name = info.name, n = n, core = core }
    end
  end
end

local function FindDataZone(text)
  local best, bestScore = nil, 0
  for _, z in ipairs(ns.Z) do
    local s = score(text, z.alts)
    if s > bestScore then best, bestScore = z, s end
  end
  return best
end

local function FindMapForAchievement(nAch)
  local best, bestLen = nil, 0
  for _, m in ipairs(zoneMaps) do
    if #m.n > bestLen and nAch:find(m.n, 1, true) then
      best, bestLen = m, #m.n
    elseif #m.core >= 4 and #m.core > bestLen and nAch:find(m.core, 1, true) then
      best, bestLen = m, #m.core
    end
  end
  return best
end

local function FindMapByData(data)
  if not data then return nil end
  for _, m in ipairs(zoneMaps) do
    if FindDataZone(m.n) == data then return m end
  end
end

local function BuildAchievementIndex()
  wipe(achs); wipe(mapToAch)
  local cats = GetCategoryList and GetCategoryList() or {}
  for _, cat in ipairs(cats) do
    local num = GetCategoryNumAchievements(cat, true) or 0
    for i = 1, num do
      local id, name, _, _, _, _, _, _, _, icon = GetAchievementInfo(cat, i)
      if id and (GetAchievementNumCriteria(id) or 0) > 0 then
        local _, ctype = GetAchievementCriteriaInfo(id, 1)
        if ctype == CRITERIA_EXPLORE then
          local nAch = norm(name)
          local m = FindMapForAchievement(nAch)
          local data = FindDataZone(nAch) or (m and FindDataZone(m.n))
          m = m or FindMapByData(data)
          local a = { id = id, name = name, icon = icon, mapID = m and m.id, mapName = m and m.name, data = data }
          achs[#achs + 1] = a
          if a.mapID and not mapToAch[a.mapID] then mapToAch[a.mapID] = a end
        end
      end
    end
  end
end

---------------------------------------------------------------- critères
local function KeyFor(achID, critID, index) return (critID and critID > 0) and critID or (achID .. ":" .. index) end

-- Tous les critères d'un haut fait, avec état et coordonnées
-- Noms affichés : ceux du jeu, sauf si l'addon est en anglais sur un client d'une autre langue.
-- La base connaît alors le nom anglais de chaque zone et sous-zone. (Pour l'allemand ou l'espagnol
-- sur un client français, la base n'a pas les noms : on garde ceux du jeu, comme sur ta carte.)
local function WantEnglishNames()
  if ns.lang ~= "en" then return false end
  local loc = GetLocale and GetLocale() or "enUS"
  return not loc:find("^en")
end
ns.WantEnglishNames = WantEnglishNames
-- Nom affiché d'une zone (haut fait d'exploration)
function ns.AchLabel(a)
  if not a then return "" end
  if WantEnglishNames() and a.data and a.data.name then return a.data.name end
  return a.mapName or a.name or ""
end

local function Criteria(a)
  local out = {}
  local n = GetAchievementNumCriteria(a.id) or 0
  for i = 1, n do
    local str, _, done, _, _, _, _, _, _, critID = GetAchievementCriteriaInfo(a.id, i)
    local item = { name = str, gameName = str, key = KeyFor(a.id, critID, i), map = a.mapID, done = done and true or false }
    -- nom anglais de la sous-zone (base), si l'addon est en anglais sur un client d'une autre langue
    if a.data and WantEnglishNames() then
      -- par les mots-clés de la base ; sans correspondance sûre, on garde le nom du jeu
      local nstr, best, bestScore = norm(str), nil, 0
      for _, p in ipairs(a.data.pts) do
        local s = score(nstr, p.alts)
        if s > bestScore then best, bestScore = p, s end
      end
      if best and best[1] then item.name = best[1] end
    end
    local o = FogbreakerDB.pos[item.key]
    local exact = ns.CRIT and critID and ns.CRIT[critID]
    -- priorité : tes relevés > position exacte du guide > import > estimation de la base
    if o and o.src ~= "import" then
      item.x, item.y, item.map, item.custom = o.x, o.y, o.m, true
      item.src = o.src or "manual"
    elseif exact then
      item.x, item.y, item.map, item.src = exact[1], exact[2], a.mapID or exact[3], "guide"
    elseif o then
      item.x, item.y, item.map, item.custom, item.src = o.x, o.y, o.m, true, "import"
    elseif a.data then
      local nstr = norm(str)
      local best, bestScore = nil, 0
      for _, p in ipairs(a.data.pts) do
        local s = score(nstr, p.alts)
        if s > bestScore then best, bestScore = p, s end
      end
      if best then
        item.x, item.y = best[2], best[3]
        item.src = (best[5] == "v" and "verified") or (best[5] == "c" and "community") or "estimate"
      end
    end
    -- partage entre joueurs : une position reçue assez crédible remplace les estimations
    if ns.NetPosition and not item.custom then
      local trusted = item.src == "guide" or item.src == "verified"
      local nx, ny, count, conf
      if not trusted then nx, ny, count, conf = ns.NetPosition(item.key) end   -- inutile si la base est sûre
      if nx then
        item.x, item.y, item.map, item.src, item.netCount, item.netConf = nx, ny, item.map or a.mapID, "network", count, conf
      end
    end
    out[#out + 1] = item
  end
  return out
end

---------------------------------------------------------------- position du joueur
local function PlayerZone()
  local m = C_Map.GetBestMapForUnit("player")
  local guard = 0
  while m and guard < 10 do
    local info = C_Map.GetMapInfo(m)
    if not info then return nil end
    if info.mapType == ZONE then return m, info.name end
    m = info.parentMapID; guard = guard + 1
  end
  return nil
end

local function PlayerXY(mapID)
  local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
  if not pos then return nil end
  local x, y = pos:GetXY()
  if not x or (x == 0 and y == 0) then return nil end
  return x * 100, y * 100
end
ns.PlayerXY = PlayerXY
ns.PlayerZone = PlayerZone

---------------------------------------------------------------- cache des calculs lourds
-- La progression de toutes les zones, l'itinéraire et « Et ensuite ? » coûtent cher : on les
-- garde tant que rien n'a changé (découverte, vol appris, import, réglage, donnée reçue),
-- et au plus quelques secondes pour suivre la pierre de foyer et ta position.
local unpackT = unpack or table.unpack
local cache = {}
ns.cacheVersion = 0
function ns.Invalidate() ns.cacheVersion = ns.cacheVersion + 1 end
function ns.Cached(name, key, ttl, fn)
  local db = FogbreakerDB or {}
  local k = table.concat({ tostring(key), ns.cacheVersion, ns.netVersion or 0, ns.lang or "",
    tostring(db.azFilter), tostring(db.flights), tostring(db.hideDone) }, "#")
  local now = GetTime and GetTime() or 0
  local c = cache[name]
  if c and c.k == k and now - c.t < ttl then return unpackT(c.v) end
  local v = { fn() }
  cache[name] = { k = k, t = now, v = v }
  return unpackT(v)
end

-- Distance en mètres (via les coordonnées monde), nil si indisponible
local function WorldPos(mapID, x, y)
  if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
  local ok, cont, wp = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x / 100, y / 100))
  if ok and wp then return cont, wp:GetXY() end
end

ns.WorldPos = WorldPos

local function Distance(mapID, x1, y1, x2, y2)
  local c1, ax, ay = WorldPos(mapID, x1, y1)
  local c2, bx, by = WorldPos(mapID, x2, y2)
  if not (ax and bx) or c1 ~= c2 then return nil end
  return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) * 0.9144
end

---------------------------------------------------------------- relief appris
-- Coefficient de détour = distance réellement parcourue / ligne droite, appris en jeu :
-- d'abord pour la paire de sous-zones, sinon la moyenne de la zone, sinon 1 (ligne droite).
local function LegKey(a, b)
  a, b = tostring(a), tostring(b)
  if a < b then return a .. "|" .. b end
  return b .. "|" .. a
end
ns.LegKey = LegKey

-- Relief déjà relevé sur le terrain (premiers joueurs) : sert tant que ni toi ni le réseau n'avez mieux
local SEED_LEGS = {
  ["116904|116905"] = 1.318,
  ["1299|1307"] = 2.822,
  ["1300|1304"] = 2.426,
  ["906|907"] = 1.011,
  ["910|914"] = 1.047,
  ["912|916"] = 1.012,
  ["913|916"] = 1.239,
  ["1331|1333"] = 2.090,
  ["1339|1340"] = 1.200,
  ["1476|1479"] = 1.250,
  ["917|918"] = 1.210,
  ["919|923"] = 2.750,
  ["1060|1062"] = 1.447,
  ["1062|1067"] = 1.663,
  ["823|827"] = 1.700,
  ["920|922"] = 1.474,
  ["920|924"] = 1.424,
  ["921|922"] = 2.170,
  ["925|926"] = 1.005,
  ["926|927"] = 1.035,
  ["929|930"] = 2.775,
  ["964|967"] = 1.183,
  ["967|973"] = 1.085,
  ["971|976"] = 1.059,
  ["1014|1027"] = 1.910,
  ["1015|1018"] = 1.040,
  ["1046|1051"] = 2.380,
  ["1047|1048"] = 2.480,
  ["1048|1049"] = 2.290,
  ["1048|1051"] = 1.040,
  ["1048|1052"] = 1.020,
  ["1053|1060"] = 1.210,
  ["1055|1056"] = 1.050,
  ["1055|1058"] = 1.060,
  ["1055|1060"] = 2.570,
  ["1056|1057"] = 1.150,
  ["1056|1059"] = 1.300,
  ["1058|1059"] = 1.060,
  ["1059|1065"] = 2.510,
  ["1061|1062"] = 1.130,
  ["1061|1063"] = 2.010,
  ["1062|1065"] = 1.480,
  ["1062|1066"] = 1.340,
  ["1063|1067"] = 1.060,
  ["1068|1070"] = 1.490,
  ["1069|1078"] = 3.280,
  ["1074|1075"] = 1.240,
  ["1078|1079"] = 1.070,
  ["1082|1086"] = 1.320,
  ["1086|1092"] = 1.980,
  ["1087|1088"] = 1.190,
  ["1088|1092"] = 1.050,
  ["1091|1094"] = 2.340,
  ["1095|1098"] = 2.130,
  ["1101|1102"] = 1.180,
  ["1103|1104"] = 1.030,
  ["1103|1110"] = 1.090,
  ["1104|1105"] = 2.570,
  ["1110|1113"] = 1.020,
  ["1115|1116"] = 1.320,
  ["1116|1122"] = 1.730,
  ["1122|1125"] = 1.040,
  ["1124|1125"] = 1.070,
  ["1124|1126"] = 1.050,
  ["1136|1137"] = 1.620,
  ["1136|1190"] = 1.650,
  ["1146|1156"] = 1.250,
  ["1147|1148"] = 1.120,
  ["1147|1150"] = 1.180,
  ["1147|1156"] = 1.220,
  ["1148|1157"] = 1.330,
  ["1151|1153"] = 1.020,
  ["1151|1156"] = 1.190,
  ["1161|1162"] = 1.120,
  ["1162|1164"] = 1.250,
  ["1163|1164"] = 1.030,
  ["1163|1166"] = 1.380,
  ["1165|1167"] = 1.180,
  ["1165|1168"] = 2.230,
  ["1165|1169"] = 1.220,
  ["1165|1170"] = 1.540,
  ["1166|1173"] = 2.150,
  ["1167|1169"] = 1.010,
  ["1168|1173"] = 1.390,
  ["1175|1176"] = 1.030,
  ["1175|1180"] = 1.040,
  ["1178|1182"] = 1.110,
  ["1179|1183"] = 1.280,
  ["1185|1189"] = 2.090,
  ["1186|1187"] = 1.050,
  ["1186|1194"] = 1.620,
  ["1187|1188"] = 1.100,
  ["1187|1194"] = 1.730,
  ["1188|1191"] = 1.440,
  ["1189|1190"] = 1.750,
  ["1190|1191"] = 1.050,
  ["1191|1192"] = 1.110,
  ["1196|1218"] = 1.640,
  ["1198|1218"] = 1.010,
  ["1199|1222"] = 1.660,
  ["1201|1203"] = 1.180,
  ["1201|1221"] = 1.050,
  ["1202|1203"] = 1.970,
  ["1202|1204"] = 2.010,
  ["1203|1221"] = 1.120,
  ["1204|1205"] = 1.110,
  ["1205|1207"] = 3.510,
  ["1207|1210"] = 1.660,
  ["1208|1210"] = 1.170,
  ["1208|1222"] = 1.200,
  ["1211|1222"] = 1.090,
  ["1223|1224"] = 2.980,
  ["1223|1225"] = 1.190,
  ["1248|1249"] = 1.010,
  ["1248|1254"] = 1.040,
  ["1249|1250"] = 1.000,
  ["1251|1252"] = 1.050,
  ["1252|1253"] = 1.130,
  ["1257|1259"] = 1.060,
  ["1262|1265"] = 1.180,
  ["1263|1264"] = 1.010,
  ["1265|1270"] = 3.710,
  ["1266|1268"] = 1.060,
  ["1267|1268"] = 1.050,
  ["1268|1270"] = 1.360,
  ["1268|1274"] = 1.080,
  ["1315|1321"] = 1.220,
  ["1323|1324"] = 1.580,
  ["1323|1326"] = 1.790,
  ["1324|1325"] = 1.250,
  ["1325|1327"] = 1.130,
  ["1329|1331"] = 1.740,
  ["1329|1332"] = 3.560,
  ["1332|1334"] = 1.990,
  ["1335|1336"] = 3.030,
  ["1336|1340"] = 1.240,
  ["1338|1339"] = 1.430,
  ["1344|1346"] = 1.930,
  ["1345|1348"] = 1.470,
  ["1346|1347"] = 1.480,
  ["1350|1351"] = 3.380,
  ["1351|1354"] = 1.050,
  ["1353|1354"] = 1.300,
  ["1355|1356"] = 3.080,
  ["1355|1357"] = 1.530,
  ["1356|1357"] = 3.170,
  ["1413|1421"] = 1.100,
  ["1421|1426"] = 1.040,
  ["1435|1436"] = 1.050,
  ["1436|1443"] = 1.470,
  ["1437|1443"] = 1.240,
  ["1453|1455"] = 1.050,
  ["1453|1458"] = 1.060,
  ["1455|1456"] = 1.000,
  ["1460|1470"] = 1.150,
  ["1462|1463"] = 1.400,
  ["2044|962"] = 1.190,
  ["2044|970"] = 1.020,
  ["502|505"] = 1.040,
  ["502|515"] = 1.050,
  ["503|515"] = 3.000,
  ["506|510"] = 1.350,
  ["507|510"] = 1.280,
  ["509|511"] = 1.110,
  ["512|518"] = 1.010,
  ["513|517"] = 1.050,
  ["828|829"] = 1.430,
  ["905|908"] = 1.160,
  ["907|916"] = 2.380,
  ["908|909"] = 1.020,
  ["908|916"] = 1.330,
  ["909|910"] = 2.290,
  ["912|915"] = 3.440,
  ["917|925"] = 1.040,
  ["919|920"] = 1.190,
  ["919|924"] = 1.560,
  ["920|934"] = 1.190,
  ["920|935"] = 1.350,
  ["924|928"] = 2.790,
  ["927|934"] = 1.330,
  ["931|935"] = 2.240,
  ["937|938"] = 3.760,
  ["949|951"] = 1.060,
  ["949|959"] = 1.790,
  ["958|959"] = 1.390,
  ["962|963"] = 1.280,
  ["963|970"] = 1.060,
  ["963|974"] = 1.070,
  ["965|966"] = 1.450,
  ["965|967"] = 1.050,
  ["966|969"] = 1.460,
  ["967|969"] = 1.100,
  ["967|970"] = 1.080,
  ["969|972"] = 1.030,
  ["970|971"] = 1.320,
  ["971|973"] = 1.090,
  ["972|973"] = 1.020,
  ["974|975"] = 1.030,
  ["930|932"] = 2.100, ["931|932"] = 1.070, ["931|933"] = 1.470,
  -- contribution de Gros Pépère (v1.0.43)
  ["1361|1398"] = 1.560, ["1396|1397"] = 1.110, ["822|826"] = 1.050, ["828|830"] = 1.130, ["920|928"] = 1.200, ["928|932"] = 1.050,
  ["824|825"] = 1.150, ["1361|1396"] = 1.450,
  ["1028|1030"] = 1.277, ["1029|1030"] = 1.102, ["1029|1031"] = 1.028, ["1031|1034"] = 1.330, ["1031|1036"] = 1.108,
  ["1032|1034"] = 1.106, ["1032|1035"] = 1.915, ["1033|1034"] = 1.100, ["1033|1036"] = 1.668, ["1040|1043"] = 1.020,
  ["1043|1044"] = 1.130, ["1069|1075"] = 1.067, ["1069|1079"] = 1.050, ["1071|1072"] = 1.376, ["1071|1075"] = 1.122,
  ["1072|1073"] = 1.347, ["1073|1074"] = 1.142, ["1074|1076"] = 1.128, ["1076|1077"] = 2.829, ["1077|1080"] = 3.690,
  ["1081|1082"] = 1.060, ["1082|1083"] = 1.038, ["1082|1084"] = 1.262, ["1083|1086"] = 2.100, ["1084|1085"] = 1.270,
  ["1084|1086"] = 1.439, ["1085|1086"] = 1.281, ["1085|1095"] = 2.016, ["1087|1091"] = 1.080, ["1087|1094"] = 1.800,
  ["1089|1090"] = 1.156, ["1092|1095"] = 2.170, ["1094|1095"] = 2.810, ["1096|1097"] = 1.260, ["1099|1101"] = 1.139,
  ["1116|1124"] = 1.630, ["1131|1133"] = 1.080, ["1132|1134"] = 1.045, ["1134|1135"] = 1.117, ["1136|1138"] = 1.310,
  ["1136|1141"] = 1.060, ["1137|1138"] = 1.130, ["1137|1139"] = 1.591, ["1137|1141"] = 1.081, ["1141|1143"] = 1.095,
  ["1143|1144"] = 1.216, ["1146|1147"] = 3.410, ["1147|1151"] = 1.080, ["1148|1150"] = 1.100, ["1148|1151"] = 1.030,
  ["1152|1153"] = 1.050, ["1152|1156"] = 1.110, ["1153|1157"] = 1.300, ["1154|1155"] = 1.040, ["1154|1157"] = 1.230,
  ["1161|1166"] = 1.640, ["116889|116893"] = 1.200, ["116889|116895"] = 1.270, ["116895|116896"] = 1.040, ["116896|116897"] = 1.890,
  ["116899|116904"] = 1.519, ["116900|116906"] = 1.296, ["116901|116906"] = 1.745, ["116901|116907"] = 1.131, ["116902|116905"] = 2.335,
  ["116903|116904"] = 1.551, ["116903|116905"] = 1.221, ["116910|116912"] = 1.414, ["1169|1170"] = 1.220, ["1175|1178"] = 1.320,
  ["1175|1179"] = 1.035, ["1175|1183"] = 1.165, ["1176|1180"] = 1.230, ["1176|1182"] = 1.060, ["1179|1180"] = 1.192,
  ["1180|1181"] = 1.027, ["1181|1183"] = 1.270, ["1182|1184"] = 1.039, ["1183|1184"] = 1.095, ["1187|1193"] = 1.020,
  ["1190|1192"] = 1.200, ["1192|1195"] = 1.120, ["1193|1194"] = 1.110, ["1194|1195"] = 1.890, ["1223|1226"] = 1.045,
  ["1224|1226"] = 1.133, ["1230|1232"] = 1.134, ["1248|1258"] = 1.060, ["1249|1252"] = 1.070, ["1249|1253"] = 1.050,
  ["1250|1251"] = 1.010, ["1250|1252"] = 1.020, ["1253|1254"] = 1.010, ["1254|1259"] = 1.010, ["1258|1259"] = 1.120,
  ["1262|1263"] = 1.160, ["1262|1264"] = 1.050, ["1263|1265"] = 1.480, ["1264|1266"] = 1.020, ["1266|1267"] = 1.020,
  ["1267|1274"] = 1.060, ["1274|1275"] = 1.180, ["1275|1276"] = 1.020, ["1299|1300"] = 1.922, ["1299|1301"] = 1.530,
  ["1299|1305"] = 1.166, ["1300|1301"] = 1.060, ["1300|1307"] = 1.743, ["1301|1303"] = 1.235, ["1301|1305"] = 1.081,
  ["1302|1303"] = 1.094, ["1302|1304"] = 1.187, ["1303|1305"] = 1.010, ["1304|1306"] = 1.420, ["1306|1307"] = 1.201,
  ["1314|1318"] = 1.043, ["1314|1319"] = 1.077, ["1315|1316"] = 1.127, ["1316|1317"] = 1.172, ["1317|1318"] = 1.057,
  ["1319|1320"] = 1.170, ["1320|1321"] = 1.037, ["1321|1322"] = 1.092, ["1324|1327"] = 2.200, ["1330|1333"] = 3.030,
  ["1331|1340"] = 1.160, ["1337|1338"] = 1.120, ["1337|1340"] = 1.090, ["1351|1359"] = 1.230, ["1359|1360"] = 1.140,
  ["1369|1370"] = 1.091, ["1370|1393"] = 1.409, ["1370|1394"] = 1.170, ["1385|1387"] = 1.054, ["1385|1392"] = 1.208,
  ["1386|1387"] = 1.060, ["1387|1388"] = 1.000, ["1387|1394"] = 2.234, ["1388|1391"] = 1.290, ["1389|1392"] = 1.390,
  ["1389|1395"] = 1.040, ["1391|1395"] = 1.360, ["1393|1394"] = 1.248, ["1402|1404"] = 1.151, ["1403|1404"] = 1.270,
  ["1403|1444"] = 1.120, ["1404|1451"] = 1.250, ["1413|1414"] = 1.220, ["1413|1428"] = 1.174, ["1414|1428"] = 1.230,
  ["1419|1422"] = 1.050, ["1419|1426"] = 1.080, ["1420|1421"] = 1.210, ["1420|1423"] = 1.330, ["1421|1425"] = 1.070,
  ["1422|1424"] = 1.222, ["1422|1428"] = 1.057, ["1423|1425"] = 1.617, ["1423|1428"] = 1.070, ["1424|1425"] = 1.101,
  ["1444|1445"] = 1.047, ["1446|1447"] = 1.117, ["1447|1448"] = 1.255, ["1448|1449"] = 1.061, ["1449|1451"] = 1.171,
  ["1450|1451"] = 1.120, ["1460|1468"] = 1.210, ["1468|1470"] = 1.340, ["1469|1470"] = 1.220, ["1473|1474"] = 1.451,
  ["1474|1476"] = 1.088, ["1475|1477"] = 1.179, ["1475|1478"] = 1.506, ["1476|1483"] = 3.910, ["1476|1485"] = 1.073,
  ["1477|1479"] = 1.420, ["1477|1482"] = 1.089, ["1479|1480"] = 1.043, ["1479|1481"] = 2.874, ["1481|1482"] = 1.334,
  ["1482|1483"] = 2.640, ["1483|1484"] = 1.120, ["1484|1485"] = 1.627, ["502|503"] = 1.074, ["502|514"] = 1.430,
  ["503|512"] = 1.399, ["504|517"] = 1.447, ["504|518"] = 1.160, ["504|519"] = 1.177, ["505|515"] = 1.138,
  ["506|508"] = 1.375, ["506|519"] = 1.121, ["507|508"] = 1.250, ["509|510"] = 1.166, ["509|516"] = 1.115,
  ["511|516"] = 1.786, ["512|513"] = 1.013, ["513|518"] = 1.339, ["514|515"] = 1.804, ["517|518"] = 1.410,
  ["903|904"] = 1.080, ["904|910"] = 1.020, ["905|906"] = 1.010, ["905|914"] = 1.010, ["907|910"] = 1.050,
  ["907|912"] = 1.080, ["912|913"] = 1.050,
  ["1037|1038"] = 1.230, ["1037|1041"] = 1.441, ["1038|1039"] = 1.186, ["1039|1040"] = 1.556, ["1040|1044"] = 1.167,
  ["1041|1042"] = 1.027, ["1044|1049"] = 1.133, ["1053|1056"] = 1.114, ["1055|1059"] = 1.200, ["1059|1061"] = 1.207,
  ["1061|1065"] = 1.262, ["1065|1066"] = 1.410, ["1066|1067"] = 1.349, ["1068|1069"] = 1.110, ["1085|1100"] = 2.850,
  ["1090|1093"] = 3.000, ["1094|1096"] = 1.660, ["1097|1098"] = 1.120, ["1098|1099"] = 1.150, ["1113|1114"] = 1.120,
  ["1159|1160"] = 2.560, ["1199|1200"] = 1.140, ["1199|1219"] = 1.410, ["1200|1222"] = 1.120, ["1224|1225"] = 1.090,
  ["1225|1227"] = 1.020, ["1227|1232"] = 1.090, ["1230|1233"] = 1.200, ["1232|1233"] = 1.040,
  ["1331|1335"] = 1.644, ["1328|1331"] = 1.129, ["1333|1338"] = 2.081, ["1326|1330"] = 1.261,
  ["1326|1327"] = 1.089, ["1327|1328"] = 1.220, ["1411|1429"] = 1.049,
  ["822|824"] = 1.352, ["822|825"] = 1.068, ["825|826"] = 1.274, ["826|828"] = 1.035,
  ["1365|1366"] = 1.037, ["1365|1382"] = 1.144,
  ["1355|1360"] = 1.194, ["1352|1354"] = 1.398, ["1351|1352"] = 3.228, ["1354|1355"] = 1.360,
}
local SEED_RUGGED = {
  ["Arathi Highlands"] = 1.109,
  ["Alterac Mountains"] = 1.420,
  ["Thousand Needles"] = 1.620,
  ["Un'Goro Crater"] = 1.040,
  ["The Barrens"] = 1.120,
  ["Dustwallow Marsh"] = 1.370,
  ["Ashenvale"] = 1.404, ["Azshara"] = 1.049, ["Blasted Lands"] = 1.288, ["Burning Steppes"] = 1.246,
  ["Darkshore"] = 1.097, ["Deadwind Pass"] = 2.560, ["Desolace"] = 1.091, ["Dun Morogh"] = 1.312,
  ["Durotar"] = 1.182, ["Duskwood"] = 1.430, ["Eastern Plaguelands"] = 1.960, ["Elwynn Forest"] = 1.370,
  ["Felwood"] = 1.146, ["Feralas"] = 1.374, ["Hillsbrad Foothills"] = 1.120, ["Loch Modan"] = 1.092,
  ["Mount Hyjal"] = 1.543, ["Mulgore"] = 1.040, ["Redridge Mountains"] = 1.270, ["Riverglades"] = 1.350,
  ["Searing Gorge"] = 1.081, ["Shen'dralas"] = 1.414, ["Silithus"] = 1.250, ["Silverpine Forest"] = 1.257,
  ["Stonetalon Mountains"] = 1.795, ["Stranglethorn Vale"] = 1.220, ["Swamp of Sorrows"] = 1.090, ["Tanaris"] = 1.234,
  ["Teldrassil"] = 1.329, ["The Hinterlands"] = 1.630, ["Tirisfal Glades"] = 1.248, ["Western Plaguelands"] = 1.110,
  ["Westfall"] = 1.040, ["Wetlands"] = 1.120, ["Winterspring"] = 1.399,
}
-- La base livrée avec l'addon (pour savoir ce qu'un joueur peut y ajouter : Share.lua)
ns.BASE = ns.BASE or {}
ns.BASE.legs, ns.BASE.rugged = SEED_LEGS, SEED_RUGGED

function ns.Ratio(zone, ka, kb)
  local db = FogbreakerDB
  if db.legs and ka and kb then
    local s = db.legs[LegKey(ka, kb)]
    if s and s.n > 0 then return s.sum / s.n, "pair" end
  end
  if ka and kb and ns.NetLeg then
    local nr = ns.NetLeg(LegKey(ka, kb))
    if nr then return nr, "pair" end
  end
  if ka and kb and SEED_LEGS[LegKey(ka, kb)] then return SEED_LEGS[LegKey(ka, kb)], "pair" end
  local r = zone and db.rugged and db.rugged[zone]
  if r and r.n > 0 then return r.sum / r.n, "zone" end
  if zone and ns.NetRugged then
    local nr = ns.NetRugged(zone)
    if nr then return nr, "zone" end
  end
  if zone and SEED_RUGGED[zone] then return SEED_RUGGED[zone], "zone" end
  return 1, nil
end

local function CostFn(zone)
  return function(a, b)
    local d = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
    return d * ns.Ratio(zone, a.key, b.key)
  end
end
local Euclid = function(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

-- 2-opt sur un chemin ouvert qui part de (sx, sy) : supprime les détours inutiles
local function TwoOpt(route, sx, sy, cost)
  cost = cost or Euclid
  local n = #route
  if n < 3 then return route end
  local start = { x = sx, y = sy }
  local function P(i) if i == 0 then return start end return route[i] end
  local improved, guard = true, 0
  while improved and guard < 50 do
    improved, guard = false, guard + 1
    for i = 1, n - 1 do
      for j = i + 1, n do
        local a, b, c = P(i - 1), P(i), P(j)
        local before, after
        if j == n then                -- bout libre : on retourne la fin du chemin
          before, after = cost(a, b), cost(a, c)
        else
          local d = P(j + 1)
          before = cost(a, b) + cost(c, d)
          after = cost(a, c) + cost(b, d)
        end
        if after < before - 0.01 then
          local x, y = i, j
          while x < y do route[x], route[y] = route[y], route[x]; x, y = x + 1, y - 1 end
          improved = true
        end
      end
    end
  end
  return route
end
ns.TwoOpt = TwoOpt

---------------------------------------------------------------- optimiseur de trajet
-- Chemin ouvert qui part du joueur. Coûts précalculés dans une matrice (indice 0 = départ).
-- Plusieurs départs (plus proche voisin depuis le joueur, ou en commençant par l'un des
-- points les plus proches, avec et sans le relief appris), chacun amélioré par 2-opt
-- (décroiser) et or-opt (déplacer 1 à 3 étapes ailleurs) ; on garde le meilleur.
local function PathCost(r, D)
  local s, prev = 0, 0
  for k = 1, #r do s = s + D[prev][r[k]]; prev = r[k] end
  return s
end

local function NearestFrom(D, n, first)
  local left, out, cur = {}, {}, 0
  for k = 1, n do if k ~= first then left[#left + 1] = k end end
  if first then out[1] = first; cur = first end
  while #left > 0 do
    local bi, bd = 1, math.huge
    for li, k in ipairs(left) do if D[cur][k] < bd then bi, bd = li, D[cur][k] end end
    cur = table.remove(left, bi)
    out[#out + 1] = cur
  end
  return out
end

local function TwoOptIdx(r, D)
  local n = #r
  local improved, guard = true, 0
  while improved and guard < 50 do
    improved, guard = false, guard + 1
    for i = 1, n - 1 do
      for j = i + 1, n do
        local a = i == 1 and 0 or r[i - 1]
        local before, after
        if j == n then before, after = D[a][r[i]], D[a][r[j]]
        else before, after = D[a][r[i]] + D[r[j]][r[j + 1]], D[a][r[j]] + D[r[i]][r[j + 1]] end
        if after < before - 0.01 then
          local x, y = i, j
          while x < y do r[x], r[y] = r[y], r[x]; x, y = x + 1, y - 1 end
          improved = true
        end
      end
    end
  end
  return r
end

-- Un déplacement or-opt qui raccourcit le chemin ; renvoie true s'il en a trouvé un.
local function OrOptStep(r, D)
  local n = #r
  for len = 1, math.min(3, n - 1) do
    for i = 1, n - len + 1 do
      local a = i == 1 and 0 or r[i - 1]
      local s1, sL, b = r[i], r[i + len - 1], r[i + len]
      local gain = D[a][s1] + (b and (D[sL][b] - D[a][b]) or 0)
      local rest = {}
      for k = 1, n do if k < i or k >= i + len then rest[#rest + 1] = k end end
      for pos = 0, #rest do
        local p = pos == 0 and 0 or r[rest[pos]]
        local q = rest[pos + 1] and r[rest[pos + 1]]
        if pos ~= i - 1 then
          for rev = 0, (len > 1 and 1 or 0) do
            local h, t = s1, sL
            if rev == 1 then h, t = sL, s1 end
            local add = D[p][h] + (q and (D[t][q] - D[p][q]) or 0)
            if add < gain - 0.01 then
              local seg = {}
              for k = i, i + len - 1 do seg[#seg + 1] = r[k] end
              local out = {}
              for k = 1, pos do out[#out + 1] = r[rest[k]] end
              if rev == 1 then for k = len, 1, -1 do out[#out + 1] = seg[k] end
              else for k = 1, len do out[#out + 1] = seg[k] end end
              for k = pos + 1, #rest do out[#out + 1] = r[rest[k]] end
              for k = 1, n do r[k] = out[k] end
              return true
            end
          end
        end
      end
    end
  end
  return false
end

local function Improve(r, D)
  TwoOptIdx(r, D)
  local guard = 0
  while guard < 60 and OrOptStep(r, D) do guard = guard + 1 end
  TwoOptIdx(r, D)
  return r
end

-- nodes[0] = départ, nodes[1..n] = étapes ; renvoie l'ordre (indices) du meilleur chemin
local function Solve(nodes, n, cost)
  local D, E = {}, {}
  for a = 0, n do
    D[a], E[a] = {}, {}
    for b = 1, n do
      if a ~= b then D[a][b] = cost(nodes[a], nodes[b]); E[a][b] = Euclid(nodes[a], nodes[b])
      else D[a][b], E[a][b] = 0, 0 end
    end
  end
  if n <= 1 then return n == 1 and { 1 } or {} end
  local firsts = {}
  for k = 1, n do firsts[k] = k end
  table.sort(firsts, function(x, y) return D[0][x] < D[0][y] end)
  local seeds = { NearestFrom(D, n) }
  for k = 1, math.min(5, n) do seeds[#seeds + 1] = NearestFrom(D, n, firsts[k]) end
  -- graines sans le relief : le relief appris ne couvre que quelques paires et peut piéger le glouton
  seeds[#seeds + 1] = Improve(NearestFrom(E, n), E)
  table.sort(firsts, function(x, y) return E[0][x] < E[0][y] end)
  for k = 1, math.min(3, n) do seeds[#seeds + 1] = Improve(NearestFrom(E, n, firsts[k]), E) end
  local best, bestCost
  for _, r in ipairs(seeds) do
    Improve(r, D)
    local c = PathCost(r, D)
    if not bestCost or c < bestCost - 0.001 then best, bestCost = r, c end
  end
  return best
end
ns.SolvePath = Solve

-- Coûts corrigés par le relief appris de la zone. Le point choisi au clic droit
-- (« prochain point ») passe en tête, le reste est optimisé depuis lui.
local function Order(items, px, py, zone)
  local cost = CostFn(zone)
  local known, unknown = {}, {}
  for _, it in ipairs(items) do
    it.forced = nil
    if it.x then known[#known + 1] = it else unknown[#unknown + 1] = it end
  end
  local out = {}
  local start = { x = px or 50, y = py or 50 }
  local forced = FogbreakerDB.nextKey
  if forced ~= nil then
    for i, it in ipairs(known) do
      if it.key == forced then
        it.forced = true
        out[1] = table.remove(known, i)
        start = it
        break
      end
    end
  end
  local nodes = { [0] = start }
  for k, it in ipairs(known) do nodes[k] = it end
  -- chemins réellement parcourus (Paths.lua) : là où un chemin connu relie deux étapes, on
  -- prend sa longueur réelle, sauf s'il fait un détour de plus de 50 % sur l'estimation
  local mapID = known[1] and known[1].map
  local M = ns.PathMatrix and #known > 0 and ns.PathMatrix(mapID, nodes, #known)
  local solveCost = cost
  if M then
    local pos = {}
    for k = 0, #known do pos[nodes[k]] = k end
    solveCost = function(a, b)
      local est = cost(a, b)
      local g = M[pos[a]] and M[pos[a]][pos[b]]
      if g and g <= est * 1.5 then return g end
      return est + (ns.DangerAlong and ns.DangerAlong(mapID, a.x, a.y, b.x, b.y) or 0)
    end
  elseif ns.DangerAlong and mapID and next(ns.DangerCells(mapID)) then
    -- pas de chemins connus, mais des dangers : la ligne droite qui les traverse coûte plus cher
    solveCost = function(a, b) return cost(a, b) + ns.DangerAlong(mapID, a.x, a.y, b.x, b.y) end
  end
  -- points d'entrée appris (Entries.lua) : chaque étape vise le bord le plus proche
  local withCands = false
  if ns.EntryPoints then
    for _, it in ipairs(known) do
      if not it.fp and not it.hop then
        it.cx, it.cy = it.cx or it.x, it.cy or it.y
        it.cands = ns.EntryPoints(it.key, it.map, it.cx, it.cy)
        if #it.cands > 0 then withCands = true else it.cands = nil end
      end
    end
  end
  local seq = {}
  for _, k in ipairs(Solve(nodes, #known, solveCost)) do seq[#seq + 1] = known[k] end
  if withCands and ns.PickEntries(seq, start.x, start.y) then
    -- les points visés ont bougé : on réoptimise l'ordre une fois avec eux
    if M then M = ns.PathMatrix(mapID, nodes, #known) end
    local again = {}
    for _, k in ipairs(Solve(nodes, #known, solveCost)) do again[#again + 1] = known[k] end
    for _, it in ipairs(again) do if it.cands then it.x, it.y = it.cx, it.cy end end
    ns.PickEntries(again, start.x, start.y)
    seq = again
  end
  for _, it in ipairs(seq) do out[#out + 1] = it end
  for _, it in ipairs(unknown) do out[#out + 1] = it end
  return out
end

ns.OrderItems = Order

---------------------------------------------------------------- points de vol
-- Les trajets connus sont propres à chaque personnage : on les lit quand la carte
-- d'un maître de vol s'ouvre (elle ne liste que les points déjà découverts).
-- Profil d'un autre personnage (vue Persos : « avec qui finir le plus vite ») : pendant un calcul,
-- ns.profile remplace le personnage connecté (faction, niveau, classe, vols, vitesse, auberge, zone).
ns.profile = nil
local function MyFaction()
  if ns.profile then return ns.profile.faction end
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return f == "Alliance" and "A" or (f == "Horde" and "H" or nil)
end
ns.MyFaction = MyFaction

local function CharFP()
  local key = (ns.profile and ns.profile.key) or ((UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?"))
  FogbreakerDB.fp = FogbreakerDB.fp or {}
  FogbreakerDB.fp[key] = FogbreakerDB.fp[key] or { known = {}, synced = false }
  local fp = FogbreakerDB.fp[key]
  fp.mapSync = fp.mapSync or {}
  -- v3 : les vols non découverts pouvaient être comptés comme connus (carte du monde, puis carte
  -- du maître de vol qui les montre aussi sur Forever) ;
  -- on repart de zéro, la prochaine visite d'un maître de vol remet tout d'aplomb
  if fp.v ~= 3 then fp.known, fp.knownKeys, fp.mapSync, fp.synced, fp.v = {}, {}, {}, false, 3 end
  return fp
end

-- Nom affiché d'un point de vol : celui vu en jeu, sinon le nom français de la base
local function FPName(f)
  local learned = FogbreakerDB.fpNames and FogbreakerDB.fpNames[f[1]]
  if learned and not learned:lower():find("^zz") then return learned end
  if ns.lang == "fr" then return f[6] or f[1] end
  return f[1]           -- nom anglais de la base, faute d'avoir vu le nom dans ton jeu
end
ns.FPName = FPName

-- « Colline des Sentinelles, Marche de l'Ouest » -> retient « Colline des Sentinelles »
local IsTechnicalNode
local function LearnName(gameName)
  if not gameName or gameName == "" or (IsTechnicalNode and IsTechnicalNode(gameName)) then return end
  local short = gameName:match("^([^,]+)") or gameName
  local n = norm(short)
  FogbreakerDB.fpNames = FogbreakerDB.fpNames or {}
  for _, list in pairs(ns.FP or {}) do
    for _, f in ipairs(list) do
      if score(n, f.alts) > 0 then FogbreakerDB.fpNames[f[1]] = short; return end
    end
  end
end

-- Nœuds techniques renvoyés par le jeu, qui ne sont pas de vrais vols :
-- « Générique, cible monde », anciens nœuds mis de côté (« zzOLD … »)
IsTechnicalNode = function(name)
  local n = norm(name)
  return n:find("^zz") ~= nil or n:find("^generique") ~= nil or n:find("^generic") ~= nil
end
ns.IsTechnicalNode = IsTechnicalNode

-- Noms des points de vol non découverts sur le continent où tu es (état 2 de GetAllTaxiNodes)
local function ContinentMap()
  local m = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local guard = 0
  while m and guard < 10 do
    local info = C_Map.GetMapInfo(m)
    if not info then return nil end
    if info.mapType and info.mapType <= 2 then return m end
    m = info.parentMapID; guard = guard + 1
  end
  return nil
end
-- Renvoie deux tables : les vols non découverts et les vols découverts, d'après l'état que le jeu
-- donne à chaque point, sur les deux continents (et celui où tu es, s'il est différent)
function ns.UndiscoveredTaxiNames()
  local out, found = {}, {}
  if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes) then return out, found end
  local conts, seen = { 1414, 1415 }, {}
  local here = ContinentMap()
  if here then table.insert(conts, 1, here) end
  for _, cont in ipairs(conts) do
    if not seen[cont] then
      seen[cont] = true
      local ok, nodes = pcall(C_TaxiMap.GetAllTaxiNodes, cont)
      if ok and nodes then
        for _, nd in ipairs(nodes) do
          if nd.name then
            if nd.state == 2 or nd.isUndiscovered then out[nd.name] = true
            elseif nd.state == 0 or nd.state == 1 then found[nd.name] = true end
          end
        end
      end
    end
  end
  return out, found
end

local function ScanTaxi()
  if not (NumTaxiNodes and TaxiNodeName) then return end
  ns.Invalidate()
  local fp = CharFP()
  local n = NumTaxiNodes() or 0
  if n == 0 then return end
  -- Sur WoW Forever, la carte du maître de vol montre aussi les vols NON découverts. Le jeu les
  -- distingue par leur état (C_TaxiMap.GetAllTaxiNodes : state 2 = non découvert).
  local undiscovered, discovered = ns.UndiscoveredTaxiNames()
  -- retenu pour la suite, continent par continent (un maître de vol des Royaumes de l'Est ne
  -- doit pas faire oublier ce qu'on sait de Kalimdor) : la carte du monde ne doit pas les rendre
  -- « connus » non plus
  fp.undiscovered = fp.undiscovered or {}
  for name in pairs(undiscovered) do
    fp.undiscovered[norm(name)] = true
    fp.known[norm(name)] = nil
  end
  for name in pairs(discovered) do
    fp.undiscovered[norm(name)] = nil
    if not IsTechnicalNode(name) then fp.known[norm(name)] = true end
  end
  for i = 1, n do
    local name = TaxiNodeName(i)
    local kind = TaxiNodeGetType and TaxiNodeGetType(i)
    if name and name ~= "" and not IsTechnicalNode(name) and kind ~= "NONE" and not undiscovered[name] then
      fp.known[norm(name)] = true
      fp.raw = fp.raw or {}; fp.raw[norm(name)] = name
      LearnName(name)
    end
  end
  if not fp.synced then Print(T("points de vol synchronisés pour ce personnage.")) end
  fp.synced = true
end

-- Détail brut de la carte du maître de vol (à ouvrir avant) : ce que le jeu dit de chaque
-- point, pour comprendre comment ce client distingue les vols découverts des autres
function ns.DumpTaxi()
  -- les deux continents, lisibles partout (pas besoin d'être chez un maître de vol)
  if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
    for _, cont in ipairs({ 1415, 1414 }) do
      local ok, nodes = pcall(C_TaxiMap.GetAllTaxiNodes, cont)
      if ok and nodes and #nodes > 0 then
        print(string.format(T("  == carte %d : %d point(s)"), cont, #nodes))
        for _, nd in ipairs(nodes) do
          print(string.format("  · %s · state=%s", tostring(nd.name), tostring(nd.state)))
        end
      end
    end
  end
  local n = NumTaxiNodes and NumTaxiNodes() or 0
  if n == 0 then Print(T("ouvre d'abord la carte d'un maître de vol, puis retape /fog diag vols.")) return end
  Print(string.format(T("carte du maître de vol : %d point(s)."), n))
  local und, nu = ns.UndiscoveredTaxiNames(), 0
  for _ in pairs(und) do nu = nu + 1 end
  print(string.format(T("  continent %s · non découverts selon le jeu : %d"), tostring(ContinentMap()), nu))
  for i = 1, n do
    local name = TaxiNodeName and TaxiNodeName(i) or "?"
    local kind = TaxiNodeGetType and TaxiNodeGetType(i) or "?"
    local x, y = nil, nil
    if TaxiNodePosition then x, y = TaxiNodePosition(i) end
    print(string.format("  %d. %s · %s%s", i, tostring(name), tostring(kind),
      x and string.format(" · %.2f, %.2f", x, y or 0) or ""))
  end
  local m = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local cont = m
  while cont and C_Map.GetMapInfo(cont) and C_Map.GetMapInfo(cont).mapType and C_Map.GetMapInfo(cont).mapType > 2 do
    cont = C_Map.GetMapInfo(cont).parentMapID
  end
  if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and cont then
    local ok, nodes = pcall(C_TaxiMap.GetAllTaxiNodes, cont)
    if ok and nodes then
      for _, nd in ipairs(nodes) do
        print(string.format("  · %s · state=%s · undiscovered=%s", tostring(nd.name), tostring(nd.state), tostring(nd.isUndiscovered)))
      end
    end
  end
end

-- Sans passer par un maître de vol : la carte du monde connaît les points de vol de la zone.
-- Selon la version du jeu, elle ne renvoie que les points découverts, ou tous avec un
-- indicateur « non découvert ». Dans les deux cas, on ne retient que les découverts.
local function SyncFromMap(mapID)
  if not (mapID and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then return end
  local ok, nodes = pcall(C_TaxiMap.GetTaxiNodesForMap, mapID)
  if not (ok and type(nodes) == "table") then return end
  local fp = CharFP()
  fp.knownKeys = fp.knownKeys or {}
  -- vols de la base pour cette carte : reconnus aussi par leur position, quelle que soit la
  -- langue du jeu (les noms allemands ou espagnols ne sont pas dans la base)
  local a = mapToAch[mapID]
  local base = a and a.data and ns.FP and ns.FP[a.data.name]
  -- découvert seulement si le jeu le dit explicitement : sur certains clients la carte renvoie
  -- tous les points de vol sans indicateur, et on les croyait alors tous connus
  local function Discovered(node)
    if node.isUndiscovered ~= nil then return not node.isUndiscovered end
    if node.state ~= nil then return node.state == 0 or node.state == 1 end   -- Current / Reachable
    return false
  end
  for _, node in ipairs(nodes) do
    local known = Discovered(node) and not (fp.undiscovered and node.name and fp.undiscovered[norm(node.name)])
    if node.name and node.name ~= "" then
      LearnName(node.name)
      if known then fp.known[norm(node.name)] = true end
    end
    local pos = node.position
    if base and pos and known then
      local nx, ny = pos.x, pos.y
      if pos.GetXY then nx, ny = pos:GetXY() end
      if nx and ny then
        for _, f in ipairs(base) do
          if math.abs(f[2] - nx * 100) <= 3 and math.abs(f[3] - ny * 100) <= 3 then fp.knownKeys[f[1]] = true end
        end
      end
    end
  end
  fp.mapSync[mapID] = true
end

local BASE_SPEED_MS = 7
-- Un nom connu (« crete des flammes steppes ardentes ») correspond-il à ce vol ?
-- 1) par ses mots-clés ; 2) en secours, par la zone après la virgule, si ta faction n'a
--    qu'un seul vol dans cette zone et que le nom ne correspond à aucun autre vol.
local function ZoneNorm(zoneKey)
  for _, a in ipairs(achs) do
    if a.data and a.data.name == zoneKey and a.mapName then return norm(a.mapName) end
  end
end

local function MatchesAnyByKeyword(name)
  for _, list in pairs(ns.FP or {}) do
    for _, g in ipairs(list) do if score(name, g.alts) > 0 then return true end end
  end
  return false
end

local function NameIsFlight(name, f)
  if score(name, f.alts) > 0 then return true end
  local zn = f.zone and ZoneNorm(f.zone)
  if not zn or #name <= #zn or name:sub(-#zn) ~= zn then return false end
  local my, mine = MyFaction(), 0
  for _, g in ipairs(ns.FP[f.zone] or {}) do if g[4] == my or g[4] == "N" then mine = mine + 1 end end
  return mine == 1 and (f[4] == my or f[4] == "N") and not MatchesAnyByKeyword(name)
end

local function FPKnown(f)
  local fp = CharFP()
  if fp.undiscovered then
    for name in pairs(fp.undiscovered) do if NameIsFlight(name, f) then return false end end
  end
  if fp.knownKeys and fp.knownKeys[f[1]] then return true end
  for name in pairs(fp.known) do
    if NameIsFlight(name, f) then return true end
  end
  return false
end

-- Points de vol de ta faction pas encore découverts, pour une zone de la base.
-- Tant qu'on ne sait pas lesquels tu connais, on ne propose rien (sauf includeUnsure).
function ns.MissingFlights(data, mapID, includeUnsure)
  local out = {}
  local my = MyFaction()
  if not (data and my and ns.FP and ns.FP[data.name]) then return out end
  SyncFromMap(mapID)
  local fp = CharFP()
  local unsure = not (fp.synced or (mapID and fp.mapSync[mapID]))
  if unsure and not includeUnsure then return out end
  for _, f in ipairs(ns.FP[data.name]) do
    if (f[4] == my or f[4] == "N") and not FPKnown(f) then
      local key = "fp:" .. f[1]
      out[#out + 1] = { name = FPName(f), key = key, fp = true, unsure = unsure,
        x = f[2], y = f[3], map = mapID }
    end
  end
  return out
end

-- Tous les points de vol de ta faction, connus ou non (onglet Vols)
function ns.AllFlights()
  local my = MyFaction()
  local out = {}
  if not my then return out end
  local fp = CharFP()
  local mapOf, nameOf = {}, {}
  for _, a in ipairs(achs) do
    if a.data then mapOf[a.data.name] = a.mapID; nameOf[a.data.name] = a.mapName end
  end
  for zone, list in pairs(ns.FP or {}) do
    local info = ns.ZONE_INFO and ns.ZONE_INFO[zone]
    local mapID = mapOf[zone]
    SyncFromMap(mapID)
    local unsure = not (fp.synced or (mapID and fp.mapSync[mapID]))
    for _, f in ipairs(list) do
      if f[4] == my or f[4] == "N" then
        local known = FPKnown(f)
        out[#out + 1] = { name = FPName(f), key = "fp:" .. f[1], fp = true, known = known,
          unsure = unsure and not known, zone = zone, zoneName = nameOf[zone] or zone,
          cont = info and info[1], lmin = info and info[2] or 0, x = f[2], y = f[3], map = mapID }
      end
    end
  end
  table.sort(out, function(x, y)
    if x.cont ~= y.cont then return (x.cont or "") < (y.cont or "") end
    if x.lmin ~= y.lmin then return x.lmin < y.lmin end
    return x.name < y.name
  end)
  return out
end

-- Noms de vols connus que la base ne reconnaît pas (pour corriger les mots-clés)
function ns.UnmatchedFlights()
  local out = {}
  local fp = CharFP()
  for name in pairs(fp.known) do
    local found = IsTechnicalNode(name)
    for _, list in pairs(ns.FP or {}) do
      for _, f in ipairs(list) do if NameIsFlight(name, f) then found = true break end end
      if found then break end
    end
    if not found then out[#out + 1] = (fp.raw and fp.raw[name]) or name end
  end
  table.sort(out)
  return out
end

function ns.FlightsSynced() return CharFP().synced end
ns.FPKnown = FPKnown
ns.FindDataZone = FindDataZone

---------------------------------------------------------------- état de la zone courante
local function AchForZone(mapID, zoneName)
  local a = mapToAch[mapID]
  if a then return a end
  local data = zoneName and FindDataZone(norm(zoneName))
  if not data then return nil end
  for _, x in ipairs(achs) do
    if x.data == data then
      x.mapID = x.mapID or mapID
      x.mapName = x.mapName or zoneName
      mapToAch[mapID] = x
      return x
    end
  end
end

-- Trajet pour n'importe quelle carte de zone (carte du monde) : depuis le joueur s'il y est,
-- sinon depuis le centre de la carte.
function ns.RouteForMap(mapID)
  if ns.state and ns.state.mapID == mapID and ns.state.ach then
    local px, py = PlayerXY(mapID)
    return ns.state.route, px, py
  end
  local info = mapID and C_Map.GetMapInfo(mapID)
  if not (info and info.mapType == ZONE) then return nil end
  local a = AchForZone(mapID, info.name)
  if not a then return nil end
  local all = {}
  for _, it in ipairs(Criteria(a)) do if not it.done then all[#all + 1] = it end end
  if FogbreakerDB.flights ~= false then
    for _, f in ipairs(ns.MissingFlights(a.data, mapID)) do all[#all + 1] = f end
  end
  local route = Order(all, nil, nil, a.data and a.data.name)
  for i, it in ipairs(route) do it.index = i end
  return route
end

function ns.ZoneState()
  local mapID, zoneName = PlayerZone()
  local st = { mapID = mapID, zoneName = zoneName, missing = {}, done = {}, total = 0, flights = {}, route = {} }
  local a = mapID and AchForZone(mapID, zoneName)
  st.ach = a
  if not a then return st end
  local missing = {}
  for _, it in ipairs(Criteria(a)) do
    if it.done then st.done[#st.done + 1] = it else missing[#missing + 1] = it end
  end
  st.total = #st.done + #missing
  local px, py = PlayerXY(mapID)
  local zoneName = a.data and a.data.name
  st.missing = Order(missing, px, py, zoneName)
  st.flights = FogbreakerDB.flights ~= false and ns.MissingFlights(a.data, a.mapID or mapID) or {}
  -- trajet : sous-zones manquantes + points de vol à prendre, au plus court
  local all = {}
  for _, it in ipairs(st.missing) do all[#all + 1] = it end
  for _, it in ipairs(st.flights) do all[#all + 1] = it end
  st.route = Order(all, px, py, zoneName)
  for i, it in ipairs(st.route) do
    it.index = i
    if it.x and px then it.dist = Distance(it.map or mapID, px, py, it.x, it.y) end
  end
  -- raccourci en vol vers la prochaine destination, si c'est nettement plus rapide
  local hop = ns.FlyShortcut(st, zoneName, px, py)
  if hop then table.insert(st.route, 1, hop) end
  st.hop = hop
  return st
end

---------------------------------------------------------------- raccourci en vol dans la zone
-- Pour la prochaine destination : à pied (distance × relief, à ta vitesse) contre
-- « rejoindre ton maître de vol + vol + trajet depuis l'arrivée ». On propose le vol
-- dès qu'il fait gagner au moins 30 secondes.
local FLIGHT_SPEED = 29          -- m/s, vitesse d'un vol
local FLIGHT_DETOUR = 1.15       -- les routes aériennes ne sont pas droites
local FLIGHT_OVERHEAD = 0.5      -- min : parler au maître de vol, décollage, atterrissage
function ns.FlyShortcut(st, zone, px, py)
  local function no(reason) ns.hopReason = reason; return nil end
  if not px then return no(T("ta position est inconnue")) end
  if not (zone and ns.FP and ns.FP[zone]) then return no(T("aucun point de vol connu de la base dans cette zone")) end
  if UnitOnTaxi and UnitOnTaxi("player") then return no(T("tu es déjà en vol")) end
  local target
  for _, it in ipairs(st.route) do
    if it.x then target = it; break end
  end
  if not target then return no(T("aucune sous-zone avec position à rejoindre")) end
  local my = MyFaction()
  local known = {}
  for _, f in ipairs(ns.FP[zone]) do
    if (f[4] == my or f[4] == "N") and FPKnown(f) then known[#known + 1] = f end
  end
  if #known < 2 then
    local names = {}
    for _, f in ipairs(known) do names[#names + 1] = FPName(f) end
    return no(string.format(T("il faut 2 points de vol connus dans la zone, j'en connais %d%s. Ouvre la carte d'un maître de vol pour que je sache lesquels tu as."),
      #known, #names > 0 and (" (" .. table.concat(names, ", ") .. ")") or ""))
  end
  local mapID = st.mapID
  local function M(x1, y1, x2, y2) return Distance(mapID, x1, y1, x2, y2) end
  local speed = BASE_SPEED_MS * (ns.SpeedFactor and ns.SpeedFactor() or 1) * 60   -- m/min
  -- un chemin réel n'est jamais droit : sans relief appris, on compte un détour de ×1.3
  local ratio, kind = ns.Ratio(zone, nil, target.key)
  if not kind then ratio = 1.3 end
  local walk = M(px, py, target.x, target.y)
  if not walk then return no(T("distances indisponibles sur cette carte")) end
  local walkMin = walk * ratio / speed
  local best
  for _, dep in ipairs(known) do
    for _, arr in ipairs(known) do
      if dep ~= arr then
        local toDep, flight, fromArr = M(px, py, dep[2], dep[3]), M(dep[2], dep[3], arr[2], arr[3]), M(arr[2], arr[3], target.x, target.y)
        if toDep and flight and fromArr then
          local flyMin = (toDep * ratio + fromArr * ratio) / speed + (flight * FLIGHT_DETOUR / FLIGHT_SPEED / 60) + FLIGHT_OVERHEAD
          if not best or flyMin < best.min then best = { dep = dep, arr = arr, min = flyMin } end
        end
      end
    end
  end
  if not best then return no(T("aucun trajet en vol possible")) end
  if walkMin - best.min < 0.5 then
    return no(string.format(T("le vol (%s > %s) prendrait ~%.1f min contre ~%.1f min à pied : pas assez de gain"),
      FPName(best.dep), FPName(best.arr), best.min, walkMin))
  end
  ns.hopReason = nil
  return {
    hop = true, key = "hop:" .. best.dep[1] .. ">" .. best.arr[1],
    name = T("Vol vers ") .. FPName(best.arr), depName = FPName(best.dep), arrName = FPName(best.arr),
    target = target.name, x = best.dep[2], y = best.dep[3], map = mapID,
    toX = best.arr[2], toY = best.arr[3], flyMin = best.min, walkMin = walkMin,
    dist = M(px, py, best.dep[2], best.dep[3]),
  }
end

-- Conseil pour une zone selon le niveau et la faction du personnage
-- tag : "level" (à ton niveau), "easy" (sous ton niveau), "high" (trop haut) ; hostile : zone de l'autre faction
local TAG_RANK = { level = 1, easy = 2, high = 3 }

-- Défi d'Héritage d'exploration : un seul point, pour les 43 zones d'Azeroth (les deux continents).
-- Continent à privilégier : celui où tu es, tant qu'il reste à y explorer (le finir avant de
-- traverser évite des allers-retours en bateau ou en zeppelin).
local function LegacyPoints(ex)
  local ct = ns.CONTINENT_TOTAL or { EK = 23, K = 20 }
  ex.EKdone, ex.Kdone = ex.EK >= ct.EK, ex.K >= ct.K
  ex.points = (ex.EKdone and ex.Kdone) and 1 or 0
  local here = ns.CurrentDataZone and ns.CurrentDataZone()
  local info = here and ns.ZONE_INFO and ns.ZONE_INFO[here]
  local cur = info and info[1]
  local remEK, remK = ct.EK - ex.EK, ct.K - ex.K
  if remEK == 0 then ex.focus = "K" elseif remK == 0 then ex.focus = "EK"
  elseif cur == "EK" or cur == "K" then ex.focus = cur
  else ex.focus = (remEK <= remK) and "EK" or "K" end
end
function ns.Advice(info)
  if not info then return nil end
  local lvl = (ns.profile and ns.profile.level) or (UnitLevel and UnitLevel("player")) or 1
  local my = MyFaction()
  local lmin, lmax, side = info[2], info[3], info[4]
  local tag
  if lvl >= lmax and lmax < 60 then tag = "easy"
  elseif lvl >= lmin - 3 then tag = "level"
  else tag = "high" end
  return tag, (side ~= "C" and my and side ~= my) or false
end

-- Progression de toutes les zones (onglet Azeroth et /fog tout)
local AllProgressRaw
function ns.AllProgress()
  -- refaite quand quelque chose change : découverte, relevé, donnée reçue (versions du cache),
  -- niveau, faction ou continent ; sinon une fois par minute, par sécurité
  local lvl = (ns.profile and ns.profile.level) or (UnitLevel and UnitLevel("player")) or 1
  local here = ns.CurrentDataZone and ns.CurrentDataZone()
  local info = here and ns.ZONE_INFO and ns.ZONE_INFO[here]
  local key = lvl .. "|" .. tostring(MyFaction()) .. "|" .. tostring(info and info[1])
  return ns.Cached("progress", key, 60, AllProgressRaw)
end
AllProgressRaw = function()
  local rows = {}
  local ex = { done = 0, total = ns.EXPLORER_TOTAL or 43, EK = 0, K = 0 }
  for _, a in ipairs(achs) do
    local all = Criteria(a)
    local done, unknown, miss = 0, 0, {}
    for _, it in ipairs(all) do
      if it.done then done = done + 1
      else
        miss[#miss + 1] = it.name
        if not it.x then unknown = unknown + 1 end
      end
    end
    local info = a.data and ns.ZONE_INFO and ns.ZONE_INFO[a.data.name]
    local tag, hostile = ns.Advice(info)
    local row = { ach = a, name = ns.AchLabel(a), icon = a.icon, total = #all, done = done,
      unknown = unknown, missing = miss, info = info, tag = tag, hostile = hostile }
    if info and done == #all then
      ex.done = ex.done + 1
      ex[info[1]] = ex[info[1]] + 1
    end
    rows[#rows + 1] = row
  end
  LegacyPoints(ex)
  for _, row in ipairs(rows) do row.focus = row.info and row.info[1] == ex.focus end
  table.sort(rows, function(x, y)
    local cx, cy = x.done == x.total, y.done == y.total
    if cx ~= cy then return cy end                       -- les zones finies en bas
    local tx = (TAG_RANK[x.tag] or 4) + (x.hostile and 0.5 or 0)
    local ty = (TAG_RANK[y.tag] or 4) + (y.hostile and 0.5 or 0)
    if tx ~= ty then return tx < ty end                  -- à ton niveau, puis faciles, puis trop hautes
    if x.focus ~= y.focus then return x.focus end        -- puis le continent prioritaire
    local rx, ry = x.total - x.done, y.total - y.done
    if rx ~= ry then return rx < ry end                  -- les plus proches de la fin en haut
    return x.name < y.name
  end)
  return rows, ex
end

---------------------------------------------------------------- marqueurs
local uids = {}
ns.placed = false

function ns.HasTomTom() return TomTom and TomTom.AddWaypoint and true or false end

function ns.ClearMarkers()
  if ns.HasTomTom() then
    for _, uid in ipairs(uids) do pcall(TomTom.RemoveWaypoint, TomTom, uid) end
  end
  wipe(uids)
  if C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
  ns.placed = false
end

local function AddOne(it, label)
  if not (it and it.x and it.map) then return false end
  if ns.HasTomTom() then
    local uid = TomTom:AddWaypoint(it.map, it.x / 100, it.y / 100, {
      -- sur la carte du monde, nos propres repères numérotés remplacent ceux de TomTom
      title = label, persistent = false, minimap = true, world = FogbreakerDB.mapPins == false, crazy = true,
    })
    if uid then uids[#uids + 1] = uid; return true end
  elseif C_Map.SetUserWaypoint and UiMapPoint then
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(it.map, it.x / 100, it.y / 100))
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
      C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    return true
  end
  return false
end

-- Tous les marqueurs (TomTom), ou le plus proche (repère natif)
function ns.PlaceMarkers(list)
  ns.ClearMarkers()
  local count = 0
  for i, it in ipairs(list or {}) do
    local label = it.hop and (it.name .. T(" (maître de vol de ") .. it.depName .. ")")
      or (i .. ". " .. (it.fp and (T("Vol : ") .. it.name) or it.name))
    if AddOne(it, label) then count = count + 1 end
    if count > 0 and not ns.HasTomTom() then break end
  end
  ns.placed = count > 0
  return count
end

-- Un seul marqueur, sur une sous-zone précise
local GotoRaw
function ns.Goto(it)
  ns.arrowTarget = it          -- la flèche (Arrow.lua) suit le point choisi
  if not it.nextOpt then ns.travelGoal = nil end
  local ok = GotoRaw(it)
  if ns.RefreshArrow then ns.RefreshArrow() end
  if ns.DrawMapPins then ns.DrawMapPins() end
  return ok
end
GotoRaw = function(it)
  ns.ClearMarkers()
  local ok = AddOne(it, it.name)
  ns.placed = ok
  return ok
end

---------------------------------------------------------------- corrections de position
function ns.SaveHere(it, mapID)
  local x, y = PlayerXY(mapID)
  if not x then return false end
  FogbreakerDB.pos[it.key] = { m = mapID, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
  ns.Invalidate()
  return true, math.floor(x + 0.5), math.floor(y + 0.5)
end

function ns.Forget(it) FogbreakerDB.pos[it.key] = nil; ns.Invalidate() end

-- Clic droit : imposer le prochain point à visiter (le reste du trajet est recalculé depuis lui).
-- Un second clic droit sur le même point rend la main à l'optimisation.
function ns.IsNext(it) return it and FogbreakerDB.nextKey ~= nil and FogbreakerDB.nextKey == it.key end

function ns.SetNext(it)
  if not (it and it.x) then return nil end
  if ns.IsNext(it) then FogbreakerDB.nextKey = nil; return false end
  FogbreakerDB.nextKey = it.key
  return true
end

---------------------------------------------------------------- zone de la base où se trouve le joueur
-- Les capitales n'ont pas d'exploration : pour les trajets, on part de la zone qui les entoure
local CITY_ZONE = {
  [1453] = "Elwynn Forest",    -- Hurlevent
  [1454] = "Durotar",          -- Orgrimmar
  [1455] = "Dun Morogh",       -- Forgefer
  [1456] = "Mulgore",          -- Les Pitons-du-Tonnerre
  [1457] = "Teldrassil",       -- Darnassus
  [1458] = "Tirisfal Glades",  -- Fossoyeuse
}
local CITY_NAMES = {
  stormwind = "Elwynn Forest", hurlevent = "Elwynn Forest", orgrimmar = "Durotar", ironforge = "Dun Morogh",
  forgefer = "Dun Morogh", ["thunder bluff"] = "Mulgore", ["pitons du tonnerre"] = "Mulgore",
  darnassus = "Teldrassil", undercity = "Tirisfal Glades", fossoyeuse = "Tirisfal Glades",
}
function ns.CityZone(mapID, zoneName)
  if mapID and CITY_ZONE[mapID] then return CITY_ZONE[mapID] end
  local n = zoneName and norm(zoneName)
  if not n then return nil end
  for k, z in pairs(CITY_NAMES) do if n:find(k, 1, true) then return z end end
  return nil
end

function ns.CurrentDataZone()
  local mapID, zoneName = PlayerZone()
  local a = mapID and mapToAch[mapID]
  if a and a.data then return a.data.name end
  local z = zoneName and FindDataZone(norm(zoneName))
  return (z and z.name) or ns.CityZone(mapID, zoneName)
end

---------------------------------------------------------------- trajets réels entre deux découvertes
-- On additionne la distance réellement parcourue (positions monde, chaque seconde).
-- Immobile, AFK, en train de manger : rien ne s'ajoute. Vol, mort, téléportation : trajet invalide.
-- Écarté aussi : plus de la moitié du déplacement en combat, plus de 20 min, plus de 4 fois la ligne droite.
local NowT = function() return GetTime and GetTime() or 0 end
local trail = { zone = nil }
local lastW = nil
local TELEPORT_YARDS = 60      -- au-delà, en 1 s : téléportation (pierre de foyer, portail…)

local function PlayerWorld()
  local mapID = PlayerZone()
  local x, y = PlayerXY(mapID)
  if not x then return nil end
  local cont, wx, wy = WorldPos(mapID, x, y)
  if not wx then return nil end
  return cont, wx, wy
end

local function ResetTrail(zone, key, cont, wx, wy)
  trail = { zone = zone, key = key, cont = cont, wx = wx, wy = wy, t = NowT(),
    dist = 0, combat = 0, invalid = (key == nil) }
end
ns.ResetTrail = ResetTrail

function ns.TrailTick()
  if ns.PathTick then pcall(ns.PathTick) end     -- chemins connus (Paths.lua)
  local cont, wx, wy = PlayerWorld()
  if not wx then lastW = nil; return end
  if (UnitOnTaxi and UnitOnTaxi("player")) or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
    trail.invalid = true
  end
  if lastW and lastW.cont == cont then
    local d = math.sqrt((wx - lastW.x) ^ 2 + (wy - lastW.y) ^ 2)
    if d > TELEPORT_YARDS then
      trail.invalid = true
    elseif d > 0.5 then
      trail.dist = (trail.dist or 0) + d
      if (UnitAffectingCombat and UnitAffectingCombat("player")) then trail.combat = (trail.combat or 0) + d end
    end
  elseif lastW then
    trail.invalid = true          -- changement de continent
  end
  lastW = { cont = cont, x = wx, y = wy }
  ns.RecordHistory(cont, wx, wy)
end

-- À une découverte : clôt le trajet depuis la découverte précédente, s'il est propre
function ns.CloseTrail(key, zone)
  local cont, wx, wy = PlayerWorld()
  -- zone absente de la base (zone propre à Forever…) : pas de relief à retenir. Avant, la clé nil
  -- faisait échouer la mise à jour à chaque fois, et l'addon restait bloqué dans la zone.
  local ok = zone and trail.key and not trail.invalid and trail.zone == zone and wx and trail.cont == cont
  if ok then
    local straight = math.sqrt((wx - trail.wx) ^ 2 + (wy - trail.wy) ^ 2)
    local elapsed = NowT() - trail.t
    local ratio = straight > 0 and trail.dist / straight or 0
    if straight >= 40 and elapsed <= 1200 and trail.combat <= trail.dist * 0.5 and ratio >= 0.9 and ratio <= 4 then
      local db = FogbreakerDB
      db.legs = db.legs or {}; db.rugged = db.rugged or {}
      local lk = LegKey(trail.key, key)
      db.legs[lk] = db.legs[lk] or { sum = 0, n = 0, zone = zone }
      db.legs[lk].sum = db.legs[lk].sum + ratio; db.legs[lk].n = db.legs[lk].n + 1
      db.rugged[zone] = db.rugged[zone] or { sum = 0, n = 0 }
      db.rugged[zone].sum = db.rugged[zone].sum + ratio; db.rugged[zone].n = db.rugged[zone].n + 1
      db.legs[lk].imported, db.rugged[zone].imported = nil, nil     -- devient ta mesure : elle sera exportée
      ns.lastLeg = { ratio = ratio, zone = zone }
      ns.Invalidate()
    end
  end
  ResetTrail(zone, key, cont, wx, wy)
end

---------------------------------------------------------------- raccourcis appris
-- Quand tu arrives dans une zone qui n'est pas voisine de la précédente, sans vol ni téléportation
-- (bateau puis nage, saut, chemin secret…), on retient le point de départ (là où tu as attendu)
-- et le temps réel, attente comprise. Ce trajet devient un chemin de l'itinéraire.
local history = {}               -- { t, zone, m, x, y, wx, wy, taxi, dead }
local HISTORY_MAX = 1200         -- ~20 min à un relevé par seconde
local lastTeleport = 0
local TELEPORT_SPELLS = { "pierre de foyer", "hearthstone", "teleport", "portail", "portal" }

function ns.RecordHistory(cont, wx, wy)
  local mapID = PlayerZone()
  local x, y = PlayerXY(mapID)
  history[#history + 1] = { t = NowT(), zone = ns.CurrentDataZone(), m = mapID, x = x, y = y, wx = wx, wy = wy, cont = cont,
    taxi = (UnitOnTaxi and UnitOnTaxi("player")) or nil, dead = (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) or nil,
    speed = GetUnitSpeed and GetUnitSpeed("player") or nil }
  if #history > HISTORY_MAX then table.remove(history, 1) end
end

function ns.OnSpellCast(spellName)
  local n = norm(spellName or "")
  for _, w in ipairs(TELEPORT_SPELLS) do
    if n:find(norm(w), 1, true) then lastTeleport = NowT(); return end
  end
end

local function IsNeighbor(a, b)
  for _, e in ipairs((ns.TRAVEL and ns.TRAVEL.ADJ) or {}) do
    if (e[1] == a and e[2] == b) or (e[1] == b and e[2] == a) then return true end
  end
  return false
end

function ns.CheckShortcut(zone)
  if not zone or #history < 2 then return end
  -- dernière zone de la base visitée avant celle-ci
  local i = #history
  while i > 0 and (history[i].zone == zone or history[i].zone == nil) do i = i - 1 end
  if i == 0 then return end
  local from = history[i].zone
  if IsNeighbor(from, zone) then return end
  -- départ : la dernière attente (au moins 15 s immobile) dans la zone d'origine, sinon le dernier relevé
  local depart, j = history[i], i
  while j > 1 and history[j].zone == from and history[i].t - history[j].t < 600 do
    local a, b = history[j - 1], history[j]
    if a.wx and b.wx and math.abs(a.wx - b.wx) < 1 and math.abs(a.wy - b.wy) < 1 then
      local k, still = j, 0
      while k > 1 and history[k - 1].zone == from and history[k - 1].wx
        and math.abs(history[k - 1].wx - b.wx) < 1 and math.abs(history[k - 1].wy - b.wy) < 1 do
        still = still + 1; k = k - 1
      end
      if still >= 15 then depart = history[k]; break end
      j = k
    end
    j = j - 1
  end
  -- pas de vol, de mort ni de téléportation sur le trajet
  for k = #history, 1, -1 do
    local s = history[k]
    if s.t < depart.t then break end
    if s.taxi or s.dead then return end
  end
  if lastTeleport >= depart.t then return end
  -- un saut de position (écran de chargement) n'est accepté qu'après un vrai trajet en bateau ou
  -- en zeppelin : on se déplace alors sans bouger soi-même pendant un moment. Un portail de mage,
  -- une pierre de foyer ou une invocation sautent directement.
  for k = #history, 2, -1 do
    local a, b = history[k - 1], history[k]
    if a.t < depart.t then break end            -- seulement les sauts après le départ
    local jump = (a.cont and b.cont and a.cont ~= b.cont)
      or (a.wx and b.wx and math.sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) > TELEPORT_YARDS)
    if jump then
      local riding = 0
      for q = k - 1, 2, -1 do
        local c, d = history[q - 1], history[q]
        if d.t < depart.t or b.t - d.t > 180 then break end
        if d.speed == 0 and c.wx and d.wx and (math.abs(c.wx - d.wx) > 1 or math.abs(c.wy - d.wy) > 1) then riding = riding + 1 end
      end
      if riding < 15 then return end
    end
  end
  local minutes = (NowT() - depart.t) / 60
  if minutes < 0.5 or minutes > 30 or not depart.x then return end
  local db = FogbreakerDB
  db.shortcuts = db.shortcuts or {}
  local key = from .. ">" .. zone
  local s = db.shortcuts[key] or { sum = 0, n = 0 }
  s.sum, s.n = s.sum + minutes, s.n + 1
  s.m, s.x, s.y = depart.m, math.floor(depart.x + 0.5), math.floor(depart.y + 0.5)
  -- un raccourci appris à bord (zeppelin, bateau) peut être réservé à une faction : on la note,
  -- pour ne pas le proposer à un reroll de l'autre camp
  s.f = ns.MyFaction and ns.MyFaction() or s.f
  db.shortcuts[key] = s
  ns.Invalidate()
  history = {}
  ns.Print(T("raccourci appris : %s > %s en ~%d min. Il sera proposé dans tes trajets.", ns.ZoneDisplayName(from), ns.ZoneDisplayName(zone), math.floor(minutes + 0.5)))
end

-- Zone de la base pour une carte (sous-zone, ville comprise)
function ns.ZoneOfMap(mapID)
  local a = mapID and mapToAch[mapID]
  if a and a.data then return a.data.name end
  return ns.CityZone(mapID)
end

function ns.ZoneDisplayName(zone)
  for _, a in ipairs(achs) do
    if a.data and a.data.name == zone then return ns.AchLabel(a) end
  end
  return zone
end

---------------------------------------------------------------- 1. relevé automatique des positions
-- À chaque découverte, la position du joueur devient celle de la sous-zone (pour ce critère,
-- donc pour tous tes personnages). Une correction manuelle n'est jamais écrasée.
function ns.RecordDiscovery(it, st)
  local db = FogbreakerDB
  local x, y = PlayerXY(st.mapID)
  local old = db.pos[it.key]
  if x and not (old and old.src == "manual") then
    db.pos[it.key] = { m = st.mapID, x = math.floor(x + 0.5), y = math.floor(y + 0.5), src = "auto",
      name = it.name, zone = st.ach and st.ach.data and st.ach.data.name }
  end
  if db.nextKey == it.key then db.nextKey = nil end   -- le point imposé est atteint
  if ns.arrowTarget and ns.arrowTarget.key == it.key then ns.arrowTarget = nil end   -- la flèche passe au suivant
  if x and ns.AddEntry then ns.AddEntry(it.key, st.mapID, x, y) end
  if x and ns.VerifyPosition then ns.VerifyPosition(it.key, x, y, st.mapID) end   -- crédit des joueurs
  ns.Invalidate()
  ns.CloseTrail(it.key, st.ach and st.ach.data and st.ach.data.name)
  ns.SampleDiscovery()
end

---------------------------------------------------------------- 4. temps mesurés
-- Vols (de zone à zone), traversées de zone sans rien découvrir, temps entre deux découvertes.
local function Times()
  local db = FogbreakerDB
  db.times = db.times or {}
  local tm = db.times
  tm.fly = tm.fly or {}; tm.cross = tm.cross or {}; tm.disc = tm.disc or { sum = 0, n = 0 }
  return tm
end
ns.Times = Times

local function Add(sample, minutes)
  sample.sum = (sample.sum or 0) + minutes; sample.n = (sample.n or 0) + 1
end
local function Avg(sample) return sample and sample.n and sample.n > 0 and sample.sum / sample.n or nil end

local visit = { zone = nil, start = nil, taxi = false, found = false }
local lastDisc = { t = nil, zone = nil }
local taxi = { start = nil, from = nil }
local Now = function() return GetTime and GetTime() or 0 end

function ns.SampleDiscovery()
  local zone, now = ns.CurrentDataZone(), Now()
  if lastDisc.t and lastDisc.zone == zone and now - lastDisc.t < 600 then
    Add(Times().disc, (now - lastDisc.t) / 60 * ns.SpeedFactor())
  end
  lastDisc.t, lastDisc.zone = now, zone
  visit.found = true
end

-- Passages à pied : dernière position connue dans l'ancienne zone, première dans la nouvelle
local lastPos, pendingEntry = nil, nil
local function Tick()
  ns.SampleSpeed()
  local mapID = PlayerZone()
  -- l'état ne correspond plus à la carte où tu es (évènement de zone manqué) : on le refait
  if mapID and ns.state and ns.state.mapID ~= mapID and not (UnitOnTaxi and UnitOnTaxi("player")) then
    ns.Update(ns.placed)
  end
  local x, y = PlayerXY(mapID)
  if not x then return end
  local zone = ns.CurrentDataZone()
  if pendingEntry and zone == pendingEntry.to then
    FogbreakerDB.passes = FogbreakerDB.passes or {}
    FogbreakerDB.passes[pendingEntry.to .. ">" .. pendingEntry.from] =
      { m = mapID, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
    if ns.VerifyPass then ns.VerifyPass(pendingEntry.to .. ">" .. pendingEntry.from, x, y, mapID) end
    pendingEntry = nil
    ns.Invalidate()
  end
  lastPos = { zone = zone, m = mapID, x = x, y = y }
end
ns.Tick = Tick

function ns.OnZoneEnter()
  local zone, now = ns.CurrentDataZone(), Now()
  ns.CheckShortcut(zone)
  if zone == visit.zone then return end
  ResetTrail(zone, nil)            -- un trajet ne compte qu'à l'intérieur d'une zone
  -- passage à pied entre deux zones voisines : on retient où il se trouve
  if visit.zone and zone and not visit.taxi and lastPos and lastPos.zone == visit.zone and IsNeighbor(visit.zone, zone) then
    FogbreakerDB.passes = FogbreakerDB.passes or {}
    FogbreakerDB.passes[visit.zone .. ">" .. zone] =
      { m = lastPos.m, x = math.floor(lastPos.x + 0.5), y = math.floor(lastPos.y + 0.5) }
    if ns.VerifyPass then ns.VerifyPass(visit.zone .. ">" .. zone, lastPos.x, lastPos.y, lastPos.m) end
    pendingEntry = { from = visit.zone, to = zone }
  end
  -- la visite précédente était une simple traversée ?
  if visit.zone and visit.start and not visit.taxi and not visit.found then
    local d = now - visit.start
    if d >= 20 and d <= 900 then
      local tm = Times()
      tm.cross[visit.zone] = tm.cross[visit.zone] or {}
      Add(tm.cross[visit.zone], d / 60 * ns.SpeedFactor())
    end
  end
  visit.zone, visit.start, visit.taxi, visit.found = zone, now, false, false
end

function ns.OnTaxiStart()
  taxi.start, taxi.from = Now(), ns.CurrentDataZone()
  visit.taxi = true
end

function ns.OnTaxiEnd()
  if not taxi.start then return end
  local d, from = Now() - taxi.start, taxi.from
  taxi.start = nil
  C_Timer.After(2, function()
    local to = ns.CurrentDataZone()
    if from and to and from ~= to and d > 10 and d < 1800 then
      local tm = Times()
      local key = from .. ">" .. to
      tm.fly[key] = tm.fly[key] or {}
      Add(tm.fly[key], d / 60)
    end
    visit.zone, visit.start, visit.taxi, visit.found = to, Now(), true, false
  end)
end

function ns.MeasuredFly(a, b)
  local tm = Times()
  return Avg(tm.fly[a .. ">" .. b]) or Avg(tm.fly[b .. ">" .. a])
end
function ns.MeasuredFlyAverage()
  local s, n = 0, 0
  for _, v in pairs(Times().fly) do if v.n and v.n > 0 then s, n = s + v.sum / v.n, n + 1 end end
  return n > 0 and s / n or nil
end
-- Valeurs « à pied », ramenées à ta vitesse actuelle
function ns.MeasuredCross(zone)
  local v = Avg(Times().cross[zone])
  return v and v / ns.SpeedFactor()
end
function ns.ExploreMinutes()
  local m = (Avg(Times().disc) or 2) / ns.SpeedFactor()
  if m ~= m then m = 2 end
  return math.max(0.5, math.min(10, m))    -- deux découvertes presque simultanées ne doivent pas tout fausser
end

---------------------------------------------------------------- vitesse de déplacement
-- Mesurée : on relève GetUnitSpeed toutes les 3 s en déplacement (hors vol, hors nage) et on garde
-- la plus haute vitesse vue au moins 5 fois (un Sprint de quelques secondes ne compte pas).
-- Sinon estimée d'après le niveau et la classe. 7 m/s = course à pied.
local BASE_SPEED = 7
local function CharKey()
  if ns.profile then return ns.profile.key end
  return (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
end

local function SpeedSamples()
  local db = FogbreakerDB
  db.speed = db.speed or {}
  db.speed[CharKey()] = db.speed[CharKey()] or {}
  return db.speed[CharKey()]
end

function ns.SampleSpeed()
  if not GetUnitSpeed then return end
  if UnitOnTaxi and UnitOnTaxi("player") then return end
  if IsSwimming and IsSwimming() then return end
  local s = GetUnitSpeed("player")
  if not s or s < 1 then return end
  local bucket = tostring(math.floor(s * 10 + 0.5) / 10)
  local samples = SpeedSamples()
  samples[bucket] = (samples[bucket] or 0) + 1
end

local function EstimatedFactor()
  local lvl = (ns.profile and ns.profile.level) or (UnitLevel and UnitLevel("player")) or 1
  local class = (ns.profile and ns.profile.class) or (UnitClass and select(2, UnitClass("player")))
  if lvl >= 40 then return 1.6, T("monture (estimée)") end
  if class == "DRUID" and lvl >= 30 then return 1.4, T("forme de voyage (estimée)") end
  if class == "SHAMAN" and lvl >= 20 then return 1.4, T("loup fantôme (estimé)") end
  if class == "HUNTER" and lvl >= 20 then return 1.3, T("aspect du guépard (estimé)") end
  return 1, T("à pied")
end

function ns.SpeedFactor()
  local best = 0
  for bucket, n in pairs(SpeedSamples()) do
    local v = tonumber(bucket)
    if v and n >= 5 and v > best then best = v end
  end
  local est, estLabel = EstimatedFactor()
  if best >= BASE_SPEED then
    local f = best / BASE_SPEED
    return f, string.format(T("%d %% (mesurée)"), math.floor((f - 1) * 100 + 0.5))
  end
  return est, estLabel
end

---------------------------------------------------------------- 5. pierre de foyer
local HEARTHSTONE = 6948
local hearthZone            -- zone de ta pierre de foyer, retrouvée une fois par lieu de lien
function ns.Hearth()
  if ns.profile then
    local h = ns.profile.hearth
    return h and h.zone and { zone = h.zone, name = h.name or h.zone, ready = true, remain = 0, x = h.x, y = h.y } or nil
  end
  local bind = GetBindLocation and GetBindLocation()
  if not bind or bind == "" then return nil end
  local zone
  if not (hearthZone and hearthZone.bind == bind) then
    -- l'auberge : la zone, et si possible l'endroit (sous-zone ou maître de vol du même nom)
    local n = norm(bind)
    local best, bx, by = 0, nil, nil
    for _, z in ipairs(ns.Z) do
      local zs = score(n, z.alts)
      if zs > best then zone, best, bx, by = z.name, zs, nil, nil end
      for _, p in ipairs(z.pts) do
        local s = score(n, p.alts)
        if s > best then zone, best, bx, by = z.name, s, p[2], p[3] end
      end
      for _, f in ipairs((ns.FP or {})[z.name] or {}) do
        local s = score(n, f.alts)
        if s > best then zone, best, bx, by = z.name, s, f[2], f[3] end
      end
    end
    hearthZone = { bind = bind, zone = zone, x = bx, y = by }
  end
  zone = hearthZone.zone
  if not zone then return nil end
  local getCD = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
  local remain = 0
  if getCD then
    local ok, start, dur = pcall(getCD, HEARTHSTONE)
    if ok and start and start > 0 and dur then remain = math.max(0, start + dur - Now()) end
  end
  return { zone = zone, name = bind, ready = remain <= 0, remain = math.ceil(remain / 60), x = hearthZone.x, y = hearthZone.y }
end

---------------------------------------------------------------- 7. progression de chaque personnage
-- Nom complet du personnage : sur Forever, UnitName ne donne que le prénom (« Gros »), GetUnitName
-- le nom entier (« Gros Pépère »). On retire un éventuel « -Royaume ».
local function FullName(name, realm)
  local full = GetUnitName and GetUnitName("player", true)
  if type(full) ~= "string" or full == "" then return name end
  if realm and realm ~= "" then full = full:gsub("%-" .. realm:gsub("%p", "%%%0") .. "$", "") end
  return full
end
ns.FullName = FullName

-- Temps de jeu avec l'addon, par personnage (pour reconnaître le personnage principal)
local sessionStart
function ns.SaveChar()
  if not (UnitName and ns.achs and #ns.achs > 0) then return end
  local _, ex = ns.AllProgress()
  local name = UnitName("player")
  local realm = GetRealmName and GetRealmName() or "?"
  local class = UnitClass and select(2, UnitClass("player"))
  FogbreakerDB.chars = FogbreakerDB.chars or {}
  local key = name .. "-" .. realm
  local old = FogbreakerDB.chars[key]
  local now = time and time() or 0
  sessionStart = sessionStart or now
  local played = (old and old.played or 0) + math.max(0, now - sessionStart)
  sessionStart = now
  FogbreakerDB.chars[key] = {
    name = name, full = FullName(name, realm), realm = realm, class = class, level = UnitLevel and UnitLevel("player") or 0,
    faction = MyFaction(), ek = ex.EK, k = ex.K, zones = ex.done, points = ex.points,
    t = now, played = played,
    -- pour estimer, depuis un autre personnage, le temps qu'il lui faudrait pour finir le défi
    zone = ns.CurrentDataZone and ns.CurrentDataZone() or (old and old.zone),
    hearth = (function() local h = ns.Hearth and ns.Hearth(); return h and { zone = h.zone, name = h.name, x = h.x, y = h.y } end)(),
  }
end

function ns.Chars()
  local out = {}
  for _, c in pairs(FogbreakerDB.chars or {}) do out[#out + 1] = c end
  table.sort(out, function(a, b)
    local ra = (23 - a.ek) + (20 - a.k)     -- zones qui manquent pour le point d'Héritage
    local rb = (23 - b.ek) + (20 - b.k)
    if ra ~= rb then return ra < rb end
    return a.name < b.name
  end)
  return out
end

---------------------------------------------------------------- mise à jour + détection des découvertes
local lastMissing = {}   -- clés manquantes de la zone courante, au dernier passage
local lastAchID

-- Interrupteur général : en pause, plus de marqueurs automatiques ni d'affichage sur la carte
-- du monde (trajet et vols). L'apprentissage (positions, relief, passages) continue en silence.
function ns.IsPaused() return FogbreakerDB and FogbreakerDB.paused and true or false end

function ns.SetPaused(paused)
  FogbreakerDB.paused = paused and true or nil
  if paused then
    ns.ClearMarkers()
    Print(T("exploration |cffff7f7fen pause|r : plus rien sur la carte ni de marqueurs automatiques. L'addon continue d'apprendre en silence."))
  else
    Print(T("exploration |cff7fff7factivée|r."))
    ns.Update(FogbreakerDB.auto)
  end
  if ns.DrawMapPins then ns.DrawMapPins() end
  if ns.RefreshAll then ns.RefreshAll() end
  if ns.RefreshArrow then ns.RefreshArrow() end
end

local lastSig
-- CRITERIA_UPDATE arrive pour n'importe quel critère du jeu (monstres, quêtes…) : on ne
-- recalcule que si l'exploration de la zone actuelle a vraiment avancé, ou si tu as changé de zone.
function ns.ExplorationChanged()
  local st = ns.state
  if not st then return true end
  if PlayerZone() ~= st.mapID then return true end
  -- zone sans haut fait d'exploration (capitale…) : rien à recompter. Avant, chaque
  -- CRITERIA_UPDATE (très fréquent) y relançait une mise à jour complète.
  if not st.ach then return false end
  local n, done = GetAchievementNumCriteria(st.ach.id) or 0, 0
  for i = 1, n do
    local _, _, d = GetAchievementCriteriaInfo(st.ach.id, i)
    if d then done = done + 1 end
  end
  return done ~= #st.done
end

-- Une erreur pendant la mise à jour laissait l'état figé (flèche bloquée sur une ancienne étape,
-- même en changeant de zone) sans rien dire. Elle est maintenant signalée une fois et la mise à
-- jour suivante repart de zéro.
local updateFailed
local UpdateCore
function ns.Update(autoPlace)
  local ok, st = pcall(UpdateCore, autoPlace)
  if ok then return st end
  ns.lastError = tostring(st)
  if not updateFailed then
    updateFailed = true
    Print(T("erreur pendant la mise à jour, envoie ce message au développeur : ") .. tostring(st))
  end
  if geterrorhandler then pcall(geterrorhandler(), st) end
  return ns.state or { route = {}, done = {}, missing = {}, flights = {}, total = 0 }
end

UpdateCore = function(autoPlace)
  local st = ns.ZoneState()
  ns.state = st

  -- découvertes : une clé qui manquait et qui ne manque plus, dans le même haut fait
  if st.ach and st.ach.id == lastAchID then
    local now = {}
    for _, it in ipairs(st.missing) do now[it.key] = true end
    for _, it in ipairs(st.done) do
      if lastMissing[it.key] then
        ns.RecordDiscovery(it, st)
        Fire("DISCOVERY", it, st)
      end
    end
  end
  wipe(lastMissing)
  for _, it in ipairs(st.missing) do lastMissing[it.key] = true end
  lastAchID = st.ach and st.ach.id
  -- zone changée ou nouvelle découverte : les calculs mis en cache sont à refaire
  local sig = tostring(st.ach and st.ach.id or st.zoneName) .. ":" .. #(st.done or {})
  if sig ~= lastSig then lastSig = sig; ns.Invalidate() end

  if st.ach and #st.route == 0 then
    if ns.placed then ns.ClearMarkers() end
  elseif autoPlace and st.ach and not ns.IsPaused() then
    ns.PlaceMarkers(st.route)
  end
  Fire("UPDATE", st)
  return st
end

---------------------------------------------------------------- commandes
local function ShowAll()
  local rows, ex = ns.AllProgress()
  local todo = 0
  for _, r in ipairs(rows) do if r.done < r.total then todo = todo + 1 end end
  Print(string.format(T("défi d'Héritage d'exploration : %d / 43 zones (Royaumes de l'Est %d/23, Kalimdor %d/20) — %s."),
    ex.EK + ex.K, ex.EK, ex.K, ex.points > 0 and T("point obtenu") or T("1 point à la clé")))
  if todo == 0 then Print(T("toutes les explorations sont terminées !")) return end
  Print(todo .. T(" zone(s) à finir, les plus utiles d'abord :"))
  for _, r in ipairs(rows) do
    if r.done < r.total then
      DEFAULT_CHAT_FRAME:AddMessage(string.format("  %s : %d/%d%s", r.name, r.done, r.total,
        r.unknown > 0 and (T(" |cffff7f7f(") .. r.unknown .. T(" sans position)|r")) or ""))
    end
  end
end

local function Help()
  Print(T("version ") .. ns.VERSION .. T(" — commandes :"))
  local lines = {
    T("/fog — ouvrir/fermer la fenêtre"),
    T("/fog go — poser les marqueurs dans l'ordre de parcours"),
    T("/fog stop — effacer les marqueurs"),
    T("/fog auto — marqueurs automatiques en changeant de zone (on/off)"),
    T("/fog tout — résumé de toutes les zones dans le chat"),
    T("/fog ici N — enregistrer ta position pour la sous-zone n° N"),
    T("/fog oubli N — revenir à la position par défaut de la sous-zone n° N"),
    T("/fog vols — points de vol de ta faction à récupérer (/fog vols off|on)"),
    T("/fog contribuer — tes relevés que la base n'a pas encore, à envoyer (/fog contribuer off|on : rappels)"),
    T("/fog contribuer nom <personnage> — être remercié sous le nom d'un de tes personnages · /fog contribuer anonyme — rester anonyme"),
    T("/fog carte — trajet numéroté sur la carte du monde (on/off)"),
    T("/fog pause / on — mettre l'exploration en pause (rien sur la carte) ou la réactiver"),
    T("/fog fleche — afficher/masquer la flèche vers la prochaine étape"),
    T("/fog bilan — tes derniers bilans de zone et la correction des estimations"),
    T("/fog chemins — afficher les chemins connus sur la carte (/fog chemins effacer : ceux de la zone)"),
    T("/fog suite — la prochaine zone la plus rentable depuis ta position"),
    T("/fog pourquoi — pourquoi un vol est (ou n'est pas) conseillé pour la prochaine sous-zone"),
    T("/fog export / import — partager tes relevés de positions"),
    T("/fog partage [on|off] — partage automatique avec les autres joueurs (état sans argument)"),
    T("/fog lang fr|en|de|es — langue de l'interface"),
    T("/fog diag — autodiagnostic (à copier au développeur en cas de souci)"),
    T("/fog mem — mesure 30 s la mémoire créée par l'addon (à copier au développeur)"),
    T("les commandes marchent aussi en anglais : all, here, forget, flights, map, paths, arrow, recap, next, why, share."),
    T("/fog notes — notes de version"),
    T("/fog version — version installée"),
    T("/fog minimap — afficher/masquer le bouton de la minicarte"),
  }
  for _, l in ipairs(lines) do DEFAULT_CHAT_FRAME:AddMessage("  " .. l) end
end

SLASH_FOGBREAKER1 = "/fog"
SLASH_FOGBREAKER2 = "/fogbreaker"
-- Commandes en anglais ou en français : chaque alias renvoie au nom utilisé plus bas
local ALIASES = {
  all = "tout", here = "ici", forget = "oubli", flights = "vols", fly = "vols", map = "carte",
  paths = "chemins", arrow = "fleche", ["flèche"] = "fleche", recap = "bilan", bilans = "bilan",
  resume = "on", reprise = "on", off = "pause", next = "suite", why = "pourquoi", share = "partage",
  changelog = "notes", v = "version", clear = "stop", effacer = "stop", aide = "help",
  language = "lang", langue = "lang", contribute = "contribuer", contrib = "contribuer",
}
ns.COMMAND_ALIASES = ALIASES
SlashCmdList.FOGBREAKER = function(msg)
  local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  cmd = ALIASES[cmd] or cmd
  if cmd == "" then
    if ns.ToggleUI then ns.ToggleUI() end
  elseif cmd == "go" then
    local st = ns.Update(false)
    if not st.ach then Print(T("aucun haut fait d'exploration pour cette zone.")) return end
    local n = ns.PlaceMarkers(st.route)
    if n == 0 then Print(T("aucun marqueur posé (positions inconnues ?)."))
    elseif ns.HasTomTom() then Print(n .. T(" marqueur(s) posé(s)."))
    else Print(T("TomTom absent : repère natif posé sur la sous-zone la plus proche.")) end
  elseif cmd == "stop" or cmd == "clear" then
    ns.ClearMarkers(); ns.CancelGoal(); Print(T("marqueurs effacés."))
  elseif cmd == "auto" then
    FogbreakerDB.auto = not FogbreakerDB.auto
    Print(T("marqueurs automatiques : ") .. (FogbreakerDB.auto and T("|cff7fff7factivés|r") or T("|cffff7f7fdésactivés|r")))
    Fire("UPDATE", ns.state or ns.ZoneState())
  elseif cmd == "tout" or cmd == "all" then
    ShowAll()
  elseif cmd == "ici" or cmd == "oubli" then
    ns.Invalidate()
    local n = tonumber(arg)
    local st = ns.Update(false)
    local it
    for _, x in ipairs(st.route) do if n and x.index == n and not x.hop then it = x end end
    if not it then Print(T("numéro invalide. Ouvre la fenêtre avec /fog pour voir les numéros.")) return end
    if it.fp then Print(T("c'est un point de vol : sa position ne se corrige pas.")) return end
    if cmd == "ici" then
      local ok, x, y = ns.SaveHere(it, st.mapID)
      if not ok then Print(T("position du joueur indisponible ici.")) return end
      Print(it.name .. T(" enregistré en ") .. ns.XY(x, y) .. ".")
    else
      ns.Forget(it)
      Print(it.name .. T(" : position par défaut rétablie."))
    end
    ns.Update(ns.placed)
  elseif cmd == "vols" or cmd == "fly" then
    if arg == "off" or arg == "on" then
      FogbreakerDB.flights = (arg == "on")
      Print(T("points de vol dans le trajet : ") .. (FogbreakerDB.flights and T("|cff7fff7factivés|r") or T("|cffff7f7fdésactivés|r")))
      ns.Update(ns.placed)
      return
    end
    local my = MyFaction()
    if not my then Print(T("faction inconnue.")) return end
    local total = 0
    for _, a in ipairs(achs) do
      local miss = ns.MissingFlights(a.data, a.mapID, true)
      if #miss > 0 then
        local names = {}
        for _, f in ipairs(miss) do names[#names + 1] = f.name .. (f.unsure and " (?)" or "") end
        DEFAULT_CHAT_FRAME:AddMessage("  " .. ns.AchLabel(a) .. " : " .. table.concat(names, ", "))
        total = total + #miss
      end
    end
    if total == 0 then Print(T("tous les points de vol de ta faction sont connus !"))
    else Print(total .. T(" point(s) de vol ") .. (my == "A" and T("de l'Alliance") or T("de la Horde")) .. T(" à récupérer (liste au-dessus).")) end
    if not ns.FlightsSynced() then
      Print(T("|cffff7f7f(?) = pas encore vérifié : ces vols ne sont pas ajoutés au trajet tant que tu n'as pas ouvert la carte d'un maître de vol.|r"))
    end
    local unk = ns.UnmatchedFlights()
    if #unk > 0 then
      Print(T("vols connus que je ne reconnais pas (envoie-les au développeur) : ") .. table.concat(unk, " ; "))
    end
  elseif cmd == "fleche" or cmd == "flèche" or cmd == "arrow" then
    local on = not (ns.ArrowShown and ns.ArrowShown())
    ns.SetArrow(on)
    Print(T("flèche : ") .. (on and T("|cff7fff7factivée|r") or T("|cffff7f7fdésactivée|r")))
  elseif cmd == "bilan" or cmd == "bilans" or cmd == "recap" then
    ns.PrintRecaps()
  elseif cmd == "pause" or cmd == "off" then
    ns.SetPaused(true)
  elseif cmd == "on" or cmd == "reprise" or cmd == "resume" then
    ns.SetPaused(false)
  elseif cmd == "chemins" or cmd == "paths" then
    if arg == "effacer" or arg == "clear" then
      local mapID = ns.PlayerZone()
      if mapID then ns.PathForget(mapID); Print(T("chemins de cette zone effacés.")) end
    else
      FogbreakerDB.pathLayer = not FogbreakerDB.pathLayer or nil
      local edges, zones = ns.PathStats()
      Print(T("chemins connus sur la carte : ") .. (FogbreakerDB.pathLayer and T("|cff7fff7factivé|r") or T("|cffff7f7fdésactivé|r"))
        .. string.format(T(" (%d passage(s), %d zone(s))"), edges, zones))
    end
    if ns.DrawMapPins then ns.DrawMapPins() end
    if ns.RefreshAll then ns.RefreshAll() end
  elseif cmd == "carte" or cmd == "map" then
    FogbreakerDB.mapPins = (FogbreakerDB.mapPins == false)
    Print(T("trajet sur la carte du monde : ") .. (FogbreakerDB.mapPins and T("|cff7fff7factivé|r") or T("|cffff7f7fdésactivé|r")))
    if ns.DrawMapPins then ns.DrawMapPins() end
    if ns.placed then ns.Update(true) end
  elseif cmd == "lang" or cmd == "langue" or cmd == "language" then
    if ns.LANG_NAMES[arg] then
      ns.SetLang(arg)
      Print(T("langue : %s.", ns.LANG_NAMES[arg]))
    else
      Print(T("langue actuelle : %s. /fog lang fr, en, de ou es", ns.LANG_NAMES[ns.lang] or ns.lang))
    end
  elseif cmd == "contribuer" then
    local sub, rest = arg:match("^(%S*)%s*(.-)$")
    if arg == "off" or arg == "on" then
      FogbreakerDB.contribHints = arg == "on"
      Print(arg == "on" and T("rappels de contribution activés.") or T("rappels de contribution désactivés."))
    elseif sub == "nom" or sub == "name" then
      -- seulement un de tes personnages (aucun texte libre)
      if rest ~= "" and not ns.SetCredit(true, rest) then
        local names = {}
        for _, c in ipairs(ns.CreditChars()) do names[#names + 1] = c.name end
        Print(string.format(T("« %s » n'est pas un de tes personnages. Choix possibles : %s."), rest, table.concat(names, ", ")))
      else
        if rest == "" then ns.SetCredit(true) end
        Print(string.format(T("tes contributions seront signées « %s »."), ns.CreditSettings().name))
      end
    elseif sub == "anonyme" or sub == "anonymous" then
      ns.SetCredit(false)
      Print(T("tes contributions resteront anonymes."))
    else
      ns.ShowShare("contrib")
    end
  elseif cmd == "diag" and (arg == "vols" or arg == "flights") then
    ns.DumpTaxi()
  elseif cmd == "diag" and (arg == "fleche" or arg == "flèche" or arg == "arrow") then
    ns.DumpArrow()
  elseif cmd == "mem" or cmd == "memoire" or cmd == "mémoire" then
    ns.MemProfile(tonumber(arg) or 30)
  elseif cmd == "diag" then
    ns.PrintDiagnostic(false)
  elseif cmd == "pourquoi" or cmd == "why" then
    local st = ns.Update(false)
    if st.hop then
      Print(string.format(T("vol conseillé : %s > %s (~%.1f min contre ~%.1f min à pied)."), st.hop.depName, st.hop.arrName, st.hop.flyMin, st.hop.walkMin))
    else
      Print(T("pas de vol conseillé : ") .. (ns.hopReason or T("rien à rejoindre ici")) .. ".")
    end
    local f, label = ns.SpeedFactor()
    Print(string.format(T("vitesse retenue : %s · points de vol synchronisés : %s"), label, ns.FlightsSynced() and "oui" or "non"))
  elseif cmd == "partage" or cmd == "share" then
    if arg == "off" or arg == "on" then
      ns.SetShare(arg == "on")
      Print(T("partage automatique : ") .. (arg == "on" and T("|cff7fff7factivé|r") or T("|cffff7f7fdésactivé|r")))
    else
      local s = ns.NetStatus()
      Print(string.format(T("partage %s · canal %s · %d joueur(s) entendu(s) · %d donnée(s) reçue(s) · %d paquet(s) envoyé(s)."),
        s.enabled and T("|cff7fff7factivé|r") or T("|cffff7f7fdésactivé|r"), s.joined and "rejoint" or T("en attente"),
        s.heard, s.received, s.sent))
    end
  elseif cmd == "export" then
    ns.ShowShare("export")
  elseif cmd == "import" then
    ns.ShowShare("import")
  elseif cmd == "suite" or cmd == "next" then
    ns.Update(false)
    local opts = ns.NextItems and ns.NextItems() or {}
    if #opts == 0 then Print(T("rien à proposer depuis ici (tout est fait, ou zones trop hautes pour ton niveau).")) return end
    Print(T("et ensuite ? Depuis ta position :"))
    for i, it in ipairs(opts) do
      DEFAULT_CHAT_FRAME:AddMessage(string.format(T("  %s%d. %s|r (~%d min) : %s"), i == 1 and "|cffffd100" or "", i, it.name, it.cost, it.step))
    end
  elseif cmd == "notes" or cmd == "changelog" then
    if ns.ShowNotes then ns.ShowNotes() end
  elseif cmd == "version" or cmd == "v" then
    Print(T("version ") .. ns.VERSION .. (ns.HasTomTom() and T(" — TomTom détecté.") or T(" — TomTom non détecté (repère natif).")))
  elseif cmd == "minimap" then
    FogbreakerDB.minimap.hide = not FogbreakerDB.minimap.hide
    if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
  else
    Help()
  end
end

---------------------------------------------------------------- événements du jeu
local ev = CreateFrame("Frame")
local pending = false
local function Soon()
  if pending then return end
  pending = true
  C_Timer.After(0.5, function()
    pending = false
    ns.Update(ns.placed)
  end)
end

ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("CRITERIA_UPDATE")
ev:RegisterEvent("ACHIEVEMENT_EARNED")
ev:RegisterEvent("TAXIMAP_OPENED")
ev:RegisterEvent("PLAYER_CONTROL_LOST")
ev:RegisterEvent("PLAYER_CONTROL_GAINED")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
ev:SetScript("OnEvent", function(_, event, arg1, ...)
  if event == "ADDON_LOADED" and arg1 == ADDON then
    FogbreakerDB = FogbreakerDB or {}
    -- raccourcis appris par erreur avant la 1.0.19 (portail de mage…) : un vrai raccourci entre
    -- zones non voisines prend toujours plus d'une minute et demie
    for k, v in pairs(FogbreakerDB.shortcuts or {}) do
      if type(v) == "table" and v.n and v.n > 0 and v.sum / v.n < 1.5 then FogbreakerDB.shortcuts[k] = nil end
    end
    for k, v in pairs(FogbreakerDB.fpNames or {}) do
      if type(v) == "string" and v:lower():find("^zz") then FogbreakerDB.fpNames[k] = nil end
    end
    local db = FogbreakerDB
    db.pos = db.pos or {}
    db.flags, db.resolved = nil, nil   -- anciens signalements « position erronée » (supprimés en 2.5.1)
    db.minimap = db.minimap or { angle = 200, hide = false }
    if db.auto == nil then db.auto = true end
    if ns.ApplyLang then ns.ApplyLang() end    -- langue choisie (sinon celle du jeu)
    Fire("LOADED", db)
  elseif event == "PLAYER_LOGIN" then
    BuildMapIndex()
    BuildAchievementIndex()
    local db = FogbreakerDB
    if #achs == 0 then
      Print(T("aucun haut fait d'exploration trouvé sur ce client."))
    end
    -- versioning : nouvelle installation ou mise à jour ?
    local previous = db.lastVersion
    db.lastVersion = ns.VERSION
    Fire("LOGIN", previous)
    C_Timer.After(3, function() ns.Update(db.auto); ns.OnZoneEnter(); ns.SaveChar() end)
    if C_Timer.NewTicker then
      C_Timer.NewTicker(3, function() pcall(ns.Tick) end)
      C_Timer.NewTicker(1, function() pcall(ns.TrailTick) end)
    end
  elseif event == "ZONE_CHANGED_NEW_AREA" then
    C_Timer.After(1, function() ns.Update(FogbreakerDB.auto); ns.OnZoneEnter() end)
  elseif event == "PLAYER_CONTROL_LOST" then
    C_Timer.After(0.5, function() if UnitOnTaxi and UnitOnTaxi("player") then ns.OnTaxiStart() end end)
  elseif event == "PLAYER_CONTROL_GAINED" then
    ns.OnTaxiEnd()
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    if arg1 == "player" then
      local _, spellID = ...                 -- unité, identifiant du lancer, sort
      local name = spellID and ((C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)) or (GetSpellInfo and GetSpellInfo(spellID)))
      ns.OnSpellCast(name)
    end
  elseif event == "PLAYER_LOGOUT" then
    ns.Invalidate()
    ns.SaveChar()
  elseif event == "TAXIMAP_OPENED" then
    ScanTaxi()
    -- l'état des points (découvert ou non) peut arriver un instant après l'ouverture : on relit
    if C_Timer and C_Timer.After then C_Timer.After(0.5, function() ScanTaxi(); ns.Invalidate(); Soon() end) end
    Soon()
  elseif event == "ACHIEVEMENT_EARNED" then
    ns.Invalidate()
    for _, a in ipairs(achs) do
      if a.id == arg1 then Fire("COMPLETE", a) break end
    end
    ns.SaveChar()
    Soon()
  elseif event == "CRITERIA_UPDATE" then
    if ns.ExplorationChanged() then Soon() end
  else
    Soon()
  end
end)
