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
  [1309] = { 1438, 54.8, 96.7 },
  [915] = { 1412, 41.5, 24.5 },
  [916] = { 1412, 51.1, 25.8 },
  [941] = { 1413, 44.8, 88.7 },
  [1060] = { 1421, 45.7, 42.4 },
  [1062] = { 1421, 48.7, 51.8 },
  [1104] = { 1424, 56.6, 21.5 },
  [823] = { 1411, 54.7, 73.5 },
  [827] = { 1411, 52.3, 43.9 },
  [829] = { 1411, 44.7, 23.7 },
  [830] = { 1411, 49.3, 21.8 },
  [831] = { 1411, 52.8, 11.7 },
  [920] = { 1413, 49.4, 20.7 },
  [921] = { 1413, 42.6, 14.9 },
  [922] = { 1413, 45.6, 21.5 },
  [924] = { 1413, 57.4, 20.6 },
  [925] = { 1413, 62.3, 19.4 },
  [926] = { 1413, 56.3, 23.3 },
  [927] = { 1413, 52.6, 28.9 },
  [929] = { 1413, 59.8, 37 },
  [930] = { 1413, 62.8, 40.3 },
  [931] = { 1413, 62.2, 51.1 },
  [932] = { 1413, 57.3, 52.2 },
  [964] = { 1417, 20.4, 30.1 },
  [967] = { 1417, 37.9, 54.5 },
  [971] = { 1417, 53.8, 52.4 },
  [973] = { 1417, 58.3, 63.2 },
  [976] = { 1417, 72.4, 41.8 },
  [502] = { 1426, 35.3, 63.1 }, [503] = { 1426, 34.6, 54.7 }, [504] = { 1426, 40.7, 39.6 }, [505] = { 1426, 45.3, 52.9 },
  [506] = { 1426, 57.7, 46.7 }, [507] = { 1426, 65.1, 54.9 }, [508] = { 1426, 63.4, 52.9 }, [509] = { 1426, 78.4, 52.9 },
  [510] = { 1426, 70.3, 55.5 }, [511] = { 1426, 84, 32 }, [512] = { 1426, 27.4, 50.8 }, [513] = { 1426, 29.1, 42.4 },
  [514] = { 1426, 31, 73.4 }, [515] = { 1426, 41.2, 58 }, [516] = { 1426, 85.3, 50.1 }, [517] = { 1426, 39.6, 38.8 },
  [518] = { 1426, 29, 41.2 }, [519] = { 1426, 52.8, 39.4 }, [903] = { 1412, 38.9, 81.2 }, [904] = { 1412, 36.8, 64.1 },
  [905] = { 1412, 50.8, 67.4 }, [906] = { 1412, 56, 70.9 }, [907] = { 1412, 56.1, 52.6 }, [910] = { 1412, 36.2, 55.7 },
  [912] = { 1412, 55.5, 31.5 }, [913] = { 1412, 49.6, 23 }, [914] = { 1412, 46.3, 64.8 }, [949] = { 1416, 48.7, 43.7 },
  [1028] = { 1419, 51.1, 13.3 }, [1029] = { 1419, 58.2, 15.3 }, [1030] = { 1419, 54.7, 15.1 }, [1031] = { 1419, 60.9, 28.1 },
  [1032] = { 1419, 50.5, 52.5 }, [1033] = { 1419, 39.3, 34.2 }, [1034] = { 1419, 46.1, 41.6 }, [1035] = { 1419, 45.5, 57.2 },
  [1036] = { 1419, 51, 33.9 }, [1043] = { 1420, 55.9, 48.7 }, [1071] = { 1422, 50.5, 68.3 }, [1072] = { 1422, 33.2, 60.3 },
  [1073] = { 1422, 34.1, 59 }, [1074] = { 1422, 42.8, 51 }, [1075] = { 1422, 56.4, 67.2 }, [1076] = { 1422, 46.1, 39.7 },
  [1077] = { 1422, 47.6, 21 }, [1079] = { 1422, 63.7, 48.2 }, [1080] = { 1422, 68, 39.4 }, [1081] = { 1423, 8.5, 61.6 },
  [1082] = { 1423, 21.2, 66.1 }, [1084] = { 1423, 32.6, 65.1 }, [1086] = { 1423, 32.9, 70.7 }, [1087] = { 1423, 64.1, 48.1 },
  [1089] = { 1423, 53.5, 65 }, [1091] = { 1423, 69, 48.3 }, [1092] = { 1423, 42.3, 58.3 }, [1095] = { 1423, 42.3, 44.6 },
  [1101] = { 1423, 38.2, 18.2 }, [1116] = { 1425, 24.4, 43 }, [1124] = { 1425, 67.1, 39 }, [1131] = { 1427, 25.6, 75.5 },
  [1132] = { 1427, 60.1, 73.6 }, [1133] = { 1427, 61.5, 74 }, [1134] = { 1427, 60.7, 62.1 }, [1135] = { 1427, 71.5, 35 },
  [1136] = { 1428, 84, 50.6 }, [1137] = { 1428, 80.9, 65.3 }, [1138] = { 1428, 84.5, 57.5 }, [1139] = { 1428, 77.4, 68.2 },
  [1141] = { 1428, 56.8, 57 }, [1143] = { 1428, 27, 61.2 }, [1144] = { 1428, 15.6, 36.8 }, [1146] = { 1429, 45.8, 47.9 },
  [1147] = { 1429, 42.5, 68.5 }, [1148] = { 1429, 29.5, 81.8 }, [1150] = { 1429, 20.9, 79.7 }, [1151] = { 1429, 46.3, 86.6 },
  [1152] = { 1429, 62.3, 67.6 }, [1153] = { 1429, 66.4, 75 }, [1154] = { 1429, 76.9, 62.4 }, [1155] = { 1429, 83.6, 76.8 },
  [1156] = { 1429, 49.9, 59.1 }, [1157] = { 1429, 73, 61.7 }, [1158] = { 1430, 50.8, 41.6 }, [1161] = { 1431, 11.3, 43.9 },
  [1166] = { 1431, 45.2, 51.9 }, [1169] = { 1431, 60, 71.1 }, [1170] = { 1431, 75.5, 72.9 }, [1175] = { 1432, 75.5, 33 },
  [1176] = { 1432, 42.5, 51.5 }, [1178] = { 1432, 23.4, 20.8 }, [1179] = { 1432, 77, 68.4 }, [1180] = { 1432, 61.1, 65.9 },
  [1181] = { 1432, 46.8, 69.2 }, [1182] = { 1432, 33.6, 53.9 }, [1183] = { 1432, 35.9, 74.3 }, [1184] = { 1432, 25.1, 68.1 },
  [1187] = { 1433, 32.5, 71.1 }, [1190] = { 1433, 38.9, 19.6 }, [1192] = { 1433, 65.1, 49.6 }, [1193] = { 1433, 63.3, 77.8 },
  [1194] = { 1433, 72.5, 68.7 }, [1195] = { 1433, 80.1, 53.1 }, [1223] = { 1435, 16.4, 58.1 }, [1226] = { 1435, 18.1, 47.8 },
  [1248] = { 1436, 57.7, 50.2 }, [1249] = { 1436, 51.2, 36.7 }, [1250] = { 1436, 49.1, 23.1 }, [1251] = { 1436, 55.2, 19 },
  [1252] = { 1436, 47.1, 26.7 }, [1253] = { 1436, 43.4, 40.6 }, [1254] = { 1436, 32.6, 46.3 }, [1258] = { 1436, 37.5, 73.2 },
  [1259] = { 1436, 30.9, 83.5 }, [1262] = { 1437, 11.7, 53.2 }, [1263] = { 1437, 25.5, 48 }, [1264] = { 1437, 17, 43.1 },
  [1265] = { 1437, 38.8, 49.1 }, [1266] = { 1437, 24.9, 34.2 }, [1267] = { 1437, 31.6, 27 }, [1274] = { 1437, 55.8, 27.9 },
  [1275] = { 1437, 65.1, 30.6 }, [1276] = { 1437, 77.2, 44.7 }, [1299] = { 1438, 61.2, 47.4 }, [1300] = { 1438, 48.4, 55 },
  [1301] = { 1438, 55.6, 63.2 }, [1302] = { 1438, 41.3, 77 }, [1303] = { 1438, 50.5, 74.1 }, [1304] = { 1438, 38.8, 59.5 },
  [1305] = { 1438, 63.3, 58.5 }, [1306] = { 1438, 37.8, 38.4 }, [1307] = { 1438, 43.7, 45 }, [1314] = { 1439, 37.4, 45.8 },
  [1315] = { 1439, 58.5, 24.8 }, [1316] = { 1439, 55.6, 26.9 }, [1317] = { 1439, 50.7, 29.8 }, [1318] = { 1439, 44.3, 40.5 },
  [1319] = { 1439, 44, 63.6 }, [1320] = { 1439, 42.2, 79.7 }, [1321] = { 1439, 36.7, 85.5 }, [1322] = { 1439, 37.9, 88.9 },
  [1324] = { 1440, 19.1, 35 }, [1337] = { 1440, 80.7, 53.1 }, [1340] = { 1440, 79.5, 69.5 }, [1359] = { 1442, 51.6, 49.1 },
  [1369] = { 1444, 51.1, 12.2 }, [1370] = { 1444, 51.2, 20.8 }, [1385] = { 1444, 61, 50.6 }, [1386] = { 1444, 55.3, 54.9 },
  [1387] = { 1444, 54.2, 68.5 }, [1388] = { 1444, 56.2, 67.7 }, [1389] = { 1444, 73, 55 }, [1391] = { 1444, 69.6, 41.8 },
  [1392] = { 1444, 76.5, 35 }, [1393] = { 1444, 36.4, 59.2 }, [1394] = { 1444, 41.2, 62.7 }, [1395] = { 1444, 72.9, 52.7 },
  [1402] = { 1448, 62.4, 19.7 }, [1403] = { 1448, 49.9, 33.8 }, [1404] = { 1448, 47.3, 15.8 }, [1413] = { 1446, 67.5, 30.6 },
  [1414] = { 1446, 68.9, 41.6 }, [1419] = { 1446, 37.6, 57.8 }, [1420] = { 1446, 62.5, 61.7 }, [1421] = { 1446, 49.5, 74.1 },
  [1422] = { 1446, 48.8, 63.6 }, [1423] = { 1446, 63.8, 72.7 }, [1424] = { 1446, 43.4, 71.4 }, [1425] = { 1446, 38.1, 76.9 },
  [1426] = { 1446, 28.5, 61.5 }, [1428] = { 1446, 61.5, 50.2 }, [1430] = { 1447, 78, 37.2 }, [1435] = { 1447, 23.7, 53.8 },
  [1436] = { 1447, 19.3, 66.6 }, [1444] = { 1448, 44.2, 47.7 }, [1445] = { 1448, 43, 50 }, [1446] = { 1448, 41.1, 60.7 },
  [1447] = { 1448, 41.4, 70.7 }, [1448] = { 1448, 43.3, 85 }, [1449] = { 1448, 52, 82.5 }, [1450] = { 1448, 50.8, 87.7 },
  [1451] = { 1448, 53.9, 84.7 }, [1460] = { 1451, 27.6, 14.8 }, [1462] = { 1451, 83, 15.6 }, [1463] = { 1451, 55.2, 36.7 },
  [1468] = { 1451, 26.8, 43.6 }, [1469] = { 1451, 48.7, 80.6 }, [1470] = { 1451, 32.1, 91.4 }, [1473] = { 1452, 28, 34.9 },
  [1474] = { 1452, 36.1, 43 }, [1475] = { 1452, 57.4, 40 }, [1476] = { 1452, 53.3, 31.8 }, [1477] = { 1452, 59.8, 47.6 },
  [1478] = { 1452, 62.6, 34.9 }, [1479] = { 1452, 62.8, 66.8 }, [1480] = { 1452, 59.6, 74.6 }, [1481] = { 1452, 62.8, 61.5 },
  [1482] = { 1452, 64.9, 56.8 }, [1483] = { 1452, 65.1, 30 }, [1484] = { 1452, 62.3, 18.7 }, [1485] = { 1452, 52, 20.3 },
  [116889] = { 2548, 59.9, 78.2 }, [116893] = { 2548, 58.9, 64.1 }, [116895] = { 2548, 47.7, 80.8 }, [116896] = { 2548, 40.6, 64.6 },
  [116897] = { 2548, 32.3, 66.5 }, [116899] = { 2482, 72, 77.8 }, [116900] = { 2482, 69.9, 39.2 }, [116901] = { 2482, 43.9, 53.4 },
  [116902] = { 2482, 22.4, 56.7 }, [116903] = { 2482, 31.6, 76.4 }, [116904] = { 2482, 49.9, 81.1 }, [116905] = { 2482, 15.4, 56.7 },
  [116906] = { 2482, 46.7, 35 }, [116907] = { 2482, 29, 47.9 }, [116910] = { 2652, 64.5, 70.1 }, [116912] = { 2652, 35.9, 74.9 },
  [1037] = { 1420, 38.3, 55.7 }, [1038] = { 1420, 38.9, 49.6 }, [1039] = { 1420, 47.3, 43.7 }, [1040] = { 1420, 52.2, 49.2 },
  [1041] = { 1420, 40.7, 57.4 }, [1042] = { 1420, 52.0, 58.8 }, [1044] = { 1420, 60.2, 35.2 }, [1053] = { 1421, 58.7, 9.5 },
  [1055] = { 1421, 43.5, 20.8 }, [1056] = { 1421, 38.5, 16.3 }, [1059] = { 1421, 55.3, 34.0 }, [1061] = { 1421, 55.9, 45.5 },
  [1065] = { 1421, 47.3, 72.5 }, [1066] = { 1421, 48.9, 81.8 }, [1067] = { 1421, 58.3, 76.6 }, [1068] = { 1422, 62.4, 62.4 },
  [1069] = { 1422, 66.3, 70.4 }, [1083] = { 1423, 20.6, 71.1 }, [1085] = { 1423, 31.4, 49.8 }, [1090] = { 1423, 69.0, 63.9 },
  [1093] = { 1423, 70.4, 36.0 }, [1094] = { 1423, 61.9, 35.0 }, [1096] = { 1423, 61.1, 17.5 }, [1097] = { 1423, 55.4, 18.2 },
  [1098] = { 1423, 46.1, 19.2 }, [1099] = { 1423, 44.1, 17.9 }, [1100] = { 1423, 14.9, 26.5 }, [1102] = { 1423, 21.9, 17.0 },
  [1113] = { 1424, 24.2, 52.5 }, [1114] = { 1424, 22.6, 72.7 }, [1159] = { 1430, 48.5, 56.5 }, [1160] = { 1430, 44.9, 64.7 },
  [1199] = { 1434, 38.7, 5.1 }, [1200] = { 1434, 43.3, 10.3 }, [1219] = { 1434, 22.3, 16.2 }, [1222] = { 1434, 51.2, 17.6 },
  [1224] = { 1435, 19.3, 40.7 }, [1225] = { 1435, 28.5, 32.5 }, [1227] = { 1435, 53.3, 29.2 }, [1230] = { 1435, 64.7, 70.3 },
  [1232] = { 1435, 62.5, 28.3 }, [1233] = { 1435, 92.6, 50.4 },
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
-- Autres points d'entrée connus pour une même sous-zone (on y entre par plusieurs côtés)
-- (liste à plat { critère, carte, x, y } : tools/integrate.py y ajoute des lignes)
local SEED_MORE_LIST = {
  { 1300, 1438, 43.3, 54.2 },
  { 1315, 1439, 60.3, 18.5 },
  { 1322, 1439, 41.9, 80.1 },
  { 1322, 1439, 44.1, 63.5 },
  { 1069, 1422, 68.2, 81.1 }, { 1094, 1423, 62.3, 41.0 },
  { 1096, 1423, 61.8, 28.3 }, { 1098, 1423, 50.5, 19.0 },
}
local SEED_MORE = {}
for _, e in ipairs(SEED_MORE_LIST) do
  SEED_MORE[e[1]] = SEED_MORE[e[1]] or {}
  table.insert(SEED_MORE[e[1]], { e[2], e[3], e[4] })
end
ns.BASE = ns.BASE or {}
ns.BASE.entries, ns.BASE.entriesMore = SEED, SEED_MORE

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
  local old = bucket[sender]
  if old and old.m == m and old.x == x and old.y == y then return true, false end   -- déjà connu
  local before = ns.TrustCluster and ns.TrustCluster(bucket, 3)
  bucket[sender] = { m = m, x = x, y = y }
  local n = 0
  for s in pairs(bucket) do n = n + 1; if n > 8 then bucket[s] = nil end end
  -- le point retenu pour ce secteur a-t-il bougé ? (sinon, rien à recalculer)
  local after = ns.TrustCluster and ns.TrustCluster(bucket, 3)
  local use = ns.TRUST_USE or 0.5
  local a, b = before and before.conf >= use and before, after and after.conf >= use and after
  if a and b then return true, a.m ~= b.m or math.abs(a.x - b.x) > 0.3 or math.abs(a.y - b.y) > 0.3 end
  return true, (a and true or false) ~= (b and true or false)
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
  for _, p in ipairs(SEED_MORE[key] or {}) do add({ m = p[1], x = p[2], y = p[3] }) end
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
  local out, keys = {}, {}
  for key in pairs(NetT() or {}) do keys[#keys + 1] = key end    -- les clés d'abord : pauses possibles (ns.Slice)
  for i, key in ipairs(keys) do
    for _, e in ipairs(NetEntries(key)) do if (e.conf or 0) >= (ns.TRUST_RELAY or 0.75) then out[#out + 1] = string.format("T,%s,%s,%.1f,%.1f", tostring(key), tostring(e.m), e.x, e.y) end end
    if i % 10 == 0 and ns.Slice then ns.Slice() end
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
