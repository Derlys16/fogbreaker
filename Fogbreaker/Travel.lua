-- Fogbreaker - déplacements entre zones et itinéraire optimisé
-- Graphe des zones : voisinages à pied, transports (bateaux, zeppelins, tram), points de vol.
-- Les coûts sont des minutes approximatives : ils servent à comparer, pas à chronométrer.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end   -- traduction (Locale.lua)
local L = function(s) return s end                     -- texte à traduire plus tard, à l'usage

-- Temps par défaut (attente moyenne comprise). Les trajets mesurés en jeu les remplacent : zeppelins
-- relevés entre 2 et 3 min, bateaux entre 3 et 4,5 min, attente sur le quai comprise.
local COST = { walk = 5, fly = 7, boat = 6, zep = 5, tram = 4, hearth = 2 }
local DANGER_PENALTY = 12   -- traverser à pied une zone trop haute pour ton niveau
local ENEMY_PENALTY = 15     -- passer par une ville ou un transport de l'autre faction
local AFTER_SHORTCUT = 4     -- rejoindre le maître de vol après un raccourci appris

---------------------------------------------------------------- données
-- Zones voisines (on passe à pied de l'une à l'autre). Noms = clés de la base (Data.lua).
local ADJ = {
  -- Royaumes de l'Est
  { "Elwynn Forest", "Westfall" }, { "Elwynn Forest", "Duskwood" }, { "Elwynn Forest", "Redridge Mountains" },
  { "Westfall", "Duskwood" }, { "Duskwood", "Redridge Mountains" }, { "Duskwood", "Deadwind Pass" },
  { "Duskwood", "Stranglethorn Vale" }, { "Deadwind Pass", "Swamp of Sorrows" },
  { "Swamp of Sorrows", "Blasted Lands" }, { "Swamp of Sorrows", "Riverglades" },
  { "Redridge Mountains", "Burning Steppes" }, { "Redridge Mountains", "Riverglades" },
  { "Riverglades", "Badlands" }, { "Burning Steppes", "Searing Gorge" },
  { "Searing Gorge", "Badlands" }, { "Badlands", "Loch Modan" },
  { "Loch Modan", "Dun Morogh" }, { "Loch Modan", "Wetlands" },
  { "Wetlands", "Arathi Highlands" }, { "Arathi Highlands", "Hillsbrad Foothills" },
  { "Hillsbrad Foothills", "The Hinterlands" }, { "Hillsbrad Foothills", "Alterac Mountains" },
  { "Hillsbrad Foothills", "Silverpine Forest" }, { "Alterac Mountains", "Western Plaguelands" },
  { "Silverpine Forest", "Tirisfal Glades" }, { "Tirisfal Glades", "Western Plaguelands" },
  { "Western Plaguelands", "Eastern Plaguelands" },
  -- Kalimdor
  { "Durotar", "The Barrens" }, { "The Barrens", "Mulgore" }, { "The Barrens", "Ashenvale" },
  { "The Barrens", "Stonetalon Mountains" }, { "The Barrens", "Thousand Needles" },
  { "The Barrens", "Dustwallow Marsh" }, { "Ashenvale", "Stonetalon Mountains" },
  { "Ashenvale", "Darkshore" }, { "Ashenvale", "Felwood" }, { "Ashenvale", "Azshara" },
  { "Stonetalon Mountains", "Desolace" }, { "Desolace", "Feralas" },
  { "Feralas", "Thousand Needles" },
  -- Shen'dralas (Forever) : entre Mulgore et Désolace. On y entre par le sud de Désolace (vallée
  -- des Os) et depuis Mulgore par le plateau de Guette-ciel : c'est aussi un passage Mulgore <> Désolace.
  { "Desolace", "Shen'dralas" }, { "Mulgore", "Shen'dralas" },
  { "Thousand Needles", "Tanaris" }, { "Tanaris", "Un'Goro Crater" },
  { "Un'Goro Crater", "Silithus" }, { "Felwood", "Winterspring" }, { "Felwood", "Moonglade" },
  { "Winterspring", "Moonglade" }, { "Felwood", "Mount Hyjal" }, { "Winterspring", "Mount Hyjal" },
}

-- Transports : { zone A, zone B, type, faction (A/H/N), libellé, départ A {x, y}, départ B {x, y},
--               nom du départ A, nom du départ B }
-- Positions des quais / tours d'après Classic (approximatives) ; Tanaris - Poudremèche d'après les guides.
local TRANSPORTS = {
  { "Wetlands", "Dustwallow Marsh", "boat", "A", L("Bateau Menethil - Theramore"), { 5, 63 }, { 71, 56 }, L("au quai de Menethil"), L("au quai de Theramore") },
  { "Wetlands", "Darkshore", "boat", "A", L("Bateau Menethil - Auberdine"), { 4, 57 }, { 32, 45 }, L("au quai de Menethil"), L("au quai d'Auberdine") },
  { "Darkshore", "Teldrassil", "boat", "A", L("Bateau Auberdine - Rut'theran"), { 33, 40 }, { 55, 94 }, L("au quai d'Auberdine"), L("au quai de Rut'theran") },
  { "Stranglethorn Vale", "The Barrens", "boat", "N", L("Bateau Baie-du-Butin - Cabestan"), { 26, 73 }, { 63, 39 }, L("au quai de Baie-du-Butin"), L("au quai de Cabestan") },
  { "Tanaris", "Riverglades", "boat", "N", L("Bateau Tanaris - Port de Poudremèche"), { 67, 24 }, { 81, 55 }, L("au quai de Tanaris"), L("au quai de Port de Poudremèche") },
  { "Durotar", "Tirisfal Glades", "zep", "H", L("Zeppelin Orgrimmar - Fossoyeuse"), { 51, 13 }, { 61, 58 }, L("à la tour d'Orgrimmar"), L("à la tour de Fossoyeuse") },
  { "Durotar", "Stranglethorn Vale", "zep", "H", L("Zeppelin Orgrimmar - Grom'gol"), { 51, 13 }, { 31, 29 }, L("à la tour d'Orgrimmar"), L("à la tour de Grom'gol") },
  { "Tirisfal Glades", "Stranglethorn Vale", "zep", "H", L("Zeppelin Fossoyeuse - Grom'gol"), { 61, 58 }, { 31, 29 }, L("à la tour de Fossoyeuse"), L("à la tour de Grom'gol") },
  { "Elwynn Forest", "Dun Morogh", "tram", "A", L("Tram des profondeurs Hurlevent - Forgefer"), { 32, 50 }, { 53, 35 }, L("à Hurlevent"), L("à Forgefer") },
}

-- Raccourcis connus d'avance (vérifiés par des joueurs) : à sens unique
-- passages à pied relevés sur le terrain (premiers relevés de joueurs) : point de sortie d'une zone vers sa voisine
local SEED_PASSES = {
  ["Mulgore>Shen'dralas"] = { m = 1412, x = 34, y = 61 },
  ["Shen'dralas>Mulgore"] = { m = 2652, x = 76, y = 23 },
  ["Badlands>Riverglades"] = { m = 1418, x = 55, y = 87 },
  ["Duskwood>Westfall"] = { m = 1431, x = 3, y = 28 },
  ["Hillsbrad Foothills>The Hinterlands"] = { m = 1424, x = 90, y = 26 },
  ["Riverglades>Badlands"] = { m = 2548, x = 32, y = 30 },
  ["Silithus>Un'Goro Crater"] = { m = 1451, x = 85.5, y = 13 },
  ["The Hinterlands>Hillsbrad Foothills"] = { m = 1425, x = 6, y = 61 },
  ["Un'Goro Crater>Silithus"] = { m = 1449, x = 28.5, y = 10 },
  ["Westfall>Duskwood"] = { m = 1436, x = 64, y = 31 },
  ["Alterac Mountains>Hillsbrad Foothills"] = { m = 1416, x = 72, y = 68 },
  ["Alterac Mountains>Western Plaguelands"] = { m = 1416, x = 90, y = 48 },
  ["Arathi Highlands>Hillsbrad Foothills"] = { m = 1417, x = 15, y = 76 },
  ["Arathi Highlands>Wetlands"] = { m = 1417, x = 44, y = 91 },
  ["Ashenvale>Azshara"] = { m = 1440, x = 94, y = 56 },
  ["Ashenvale>Felwood"] = { m = 1440, x = 56, y = 30 },
  ["Azshara>Ashenvale"] = { m = 1447, x = 8, y = 99 },
  ["Badlands>Loch Modan"] = { m = 1418, x = 49, y = 8 },
  ["Badlands>Searing Gorge"] = { m = 1418, x = 3, y = 62 },
  ["Blasted Lands>Swamp of Sorrows"] = { m = 1419, x = 53, y = 5 },
  ["Burning Steppes>Redridge Mountains"] = { m = 1428, x = 79, y = 81 },
  ["Burning Steppes>Searing Gorge"] = { m = 1428, x = 47, y = 25 },
  ["Deadwind Pass>Swamp of Sorrows"] = { m = 1430, x = 59, y = 41 },
  ["Desolace>Feralas"] = { m = 1443, x = 42, y = 97 },
  ["Desolace>Shen'dralas"] = { m = 1443, x = 58, y = 88 },
  ["Dun Morogh>Loch Modan"] = { m = 1426, x = 84, y = 31 },
  ["Duskwood>Elwynn Forest"] = { m = 1431, x = 90, y = 10 },
  ["Duskwood>Redridge Mountains"] = { m = 1431, x = 91, y = 10 },
  ["Duskwood>Stranglethorn Vale"] = { m = 1431, x = 47, y = 87 },
  ["Dustwallow Marsh>The Barrens"] = { m = 1445, x = 30, y = 48 },
  ["Elwynn Forest>Duskwood"] = { m = 1429, x = 88, y = 86 },
  ["Elwynn Forest>Redridge Mountains"] = { m = 1429, x = 93, y = 84 },
  ["Elwynn Forest>Westfall"] = { m = 1429, x = 21, y = 80 },
  ["Felwood>Ashenvale"] = { m = 1448, x = 54, y = 92 },
  ["Felwood>Winterspring"] = { m = 1448, x = 68, y = 6 },
  ["Feralas>Desolace"] = { m = 1444, x = 45, y = 2 },
  ["Feralas>Thousand Needles"] = { m = 1444, x = 89, y = 46 },
  ["Hillsbrad Foothills>Alterac Mountains"] = { m = 1424, x = 70, y = 11 },
  ["Hillsbrad Foothills>Arathi Highlands"] = { m = 1424, x = 68, y = 96 },
  ["Loch Modan>Badlands"] = { m = 1432, x = 47, y = 79 },
  ["Loch Modan>Dun Morogh"] = { m = 1432, x = 14, y = 22 },
  ["Loch Modan>Wetlands"] = { m = 1432, x = 49, y = 11 },
  ["Moonglade>Winterspring"] = { m = 1450, x = 40, y = 90 },
  ["Mount Hyjal>Winterspring"] = { m = 2482, x = 83, y = 72 },
  ["Redridge Mountains>Burning Steppes"] = { m = 1433, x = 41, y = 9 },
  ["Redridge Mountains>Duskwood"] = { m = 1433, x = 1, y = 90 },
  ["Redridge Mountains>Elwynn Forest"] = { m = 1433, x = 4, y = 87 },
  ["Redridge Mountains>Riverglades"] = { m = 1433, x = 44, y = 9 },
  ["Riverglades>Redridge Mountains"] = { m = 2548, x = 16, y = 69 },
  ["Searing Gorge>Badlands"] = { m = 1427, x = 78, y = 57 },
  ["Searing Gorge>Burning Steppes"] = { m = 1427, x = 58, y = 86 },
  ["Shen'dralas>Desolace"] = { m = 2652, x = 22, y = 23 },
  ["Stranglethorn Vale>Duskwood"] = { m = 1434, x = 40, y = 4 },
  ["Swamp of Sorrows>Blasted Lands"] = { m = 1435, x = 33, y = 67 },
  ["Swamp of Sorrows>Deadwind Pass"] = { m = 1435, x = 8, y = 63 },
  ["Tanaris>Thousand Needles"] = { m = 1446, x = 51, y = 22 },
  ["Tanaris>Un'Goro Crater"] = { m = 1446, x = 30, y = 48 },
  ["The Barrens>Dustwallow Marsh"] = { m = 1413, x = 50, y = 79 },
  ["The Barrens>Thousand Needles"] = { m = 1413, x = 44, y = 92 },
  ["Thousand Needles>Feralas"] = { m = 1441, x = 9, y = 19 },
  ["Thousand Needles>Tanaris"] = { m = 1441, x = 75, y = 97 },
  ["Thousand Needles>The Barrens"] = { m = 1441, x = 31, y = 24 },
  ["Un'Goro Crater>Tanaris"] = { m = 1449, x = 74, y = 86 },
  ["Western Plaguelands>Alterac Mountains"] = { m = 1422, x = 52, y = 95 },
  ["Westfall>Elwynn Forest"] = { m = 1436, x = 62, y = 18 },
  ["Wetlands>Arathi Highlands"] = { m = 1437, x = 50, y = 10 },
  ["Wetlands>Loch Modan"] = { m = 1437, x = 71, y = 90 },
  ["Winterspring>Felwood"] = { m = 1452, x = 28, y = 35 },
  ["Winterspring>Moonglade"] = { m = 1452, x = 28, y = 32 },
  ["Winterspring>Mount Hyjal"] = { m = 1452, x = 51, y = 82 },
  ["Deadwind Pass>Duskwood"] = { m = 1430, x = 35, y = 36 },
  ["Duskwood>Deadwind Pass"] = { m = 1431, x = 91, y = 42 },
  ["Eastern Plaguelands>Western Plaguelands"] = { m = 1423, x = 8, y = 62 },
  ["Hillsbrad Foothills>Silverpine Forest"] = { m = 1424, x = 14, y = 46 },
  ["Silverpine Forest>Hillsbrad Foothills"] = { m = 1421, x = 67, y = 80 },
  ["Silverpine Forest>Tirisfal Glades"] = { m = 1421, x = 67, y = 6 },
  ["Tirisfal Glades>Silverpine Forest"] = { m = 1420, x = 54, y = 76 },
  ["Tirisfal Glades>Western Plaguelands"] = { m = 1420, x = 85, y = 70 },
  ["Western Plaguelands>Eastern Plaguelands"] = { m = 1422, x = 69, y = 50 },
  ["Western Plaguelands>Tirisfal Glades"] = { m = 1422, x = 29, y = 57 },
  ["Ashenvale>Darkshore"] = { m = 1440, x = 7, y = 13 },
  ["Ashenvale>The Barrens"] = { m = 1440, x = 66, y = 87 },
  ["Darkshore>Ashenvale"] = { m = 1439, x = 26, y = 93 },
  ["Durotar>The Barrens"] = { m = 1411, x = 51, y = 91 },
  ["Mulgore>The Barrens"] = { m = 1412, x = 60, y = 26 },
  ["Stonetalon Mountains>The Barrens"] = { m = 1442, x = 83, y = 97 },
  ["The Barrens>Ashenvale"] = { m = 1413, x = 47, y = 5 },
  ["The Barrens>Durotar"] = { m = 1413, x = 72, y = 45 },
  ["The Barrens>Mulgore"] = { m = 1413, x = 38, y = 35 },
  ["The Barrens>Stonetalon Mountains"] = { m = 1413, x = 35, y = 28 },
  -- Désolace <> Serres-Rocheuses : la piste au sud-ouest du Val calciné, col de la combe de Nijel
  -- (relevé en jeu)
  -- Serres-Rocheuses <> Orneval : le tunnel du Sentier des Serres (Talondeep Path), au nord-est
  -- de la combe des Cisailles
  ["Stonetalon Mountains>Ashenvale"] = { m = 1442, x = 78, y = 42,
    via = L("par le tunnel du Sentier des Serres (grotte au nord-est de la combe des Cisailles)") },
  ["Ashenvale>Stonetalon Mountains"] = { m = 1440, x = 42, y = 71, via = L("par le tunnel du Sentier des Serres") },
  ["Desolace>Stonetalon Mountains"] = { m = 1443, x = 54, y = 3, via = L("par le col au nord de la combe de Nijel") },
  ["Stonetalon Mountains>Desolace"] = { m = 1442, x = 30, y = 78, via = L("par la piste au sud-ouest du Val calciné") },
}

local SEED_SHORTCUTS = {
  -- relevé en jeu : ~2 min de Mulgore (nord-ouest) à Désolace par Shen'dralas
  ["Mulgore>Desolace"] = { min = 2.2, m = 1412, x = 40, y = 18,
    label = L("Par Shen'dralas, le plateau de Guette-ciel, jusqu'à Désolace") },
  -- relevé en jeu : zeppelin de Grom'gol vers Fossoyeuse (~2 min)
  ["Stranglethorn Vale>Tirisfal Glades"] = { min = 2.0, m = 1434, x = 32, y = 29,
    label = L("Zeppelin de Grom'gol vers Fossoyeuse") },
  -- relevés en jeu (décembre 2026) : temps réels des zeppelins et bateaux, attente comprise.
  -- Pris depuis le départ du transport, ils lui donnent son vrai temps (voir Edges).
  ["Stranglethorn Vale>Durotar"] = { min = 1.9, m = 1434, x = 31, y = 30 },
  ["Durotar>Tirisfal Glades"] = { min = 3.0, m = 1411, x = 51, y = 14 },
  ["Tirisfal Glades>Durotar"] = { min = 2.1, m = 1420, x = 61, y = 58 },
  ["Stranglethorn Vale>The Barrens"] = { min = 2.8, m = 1434, x = 28, y = 76 },
  ["Darkshore>Teldrassil"] = { min = 3.2, m = 1439, x = 33, y = 40 },
  -- bateau de Forever Tanaris > Rives-Claires : ~4,5 min relevés par le partage (le joueur attendait
  -- à Gadgetzan) ; rattaché au départ du bateau pour lui donner son temps
  ["Tanaris>Riverglades"] = { min = 4.4, m = 1446, x = 67, y = 24 },
  -- et le chemin inverse par Shen'dralas, ~3 min
  ["Desolace>Mulgore"] = { min = 3.1, m = 1443, x = 66, y = 17,
    label = L("Par Shen'dralas, le plateau de Guette-ciel, jusqu'à Mulgore") },
}

ns.TRAVEL = { ADJ = ADJ, TRANSPORTS = TRANSPORTS }
ns.BASE = ns.BASE or {}
ns.BASE.passes, ns.BASE.shortcuts = SEED_PASSES, SEED_SHORTCUTS

-- Raccourcis : les tiens d'abord, puis ceux reçus assez crédibles, puis ceux connus d'avance
function ns.Shortcuts()
  local out = {}
  for k, s in pairs(SEED_SHORTCUTS) do out[k] = s end
  if ns.NetShortcuts then for k, s in pairs(ns.NetShortcuts()) do out[k] = s end end
  local my = ns.MyFaction and ns.MyFaction()
  for k, s in pairs(FogbreakerDB.shortcuts or {}) do
    if s.n and s.n > 0 and (not s.f or not my or s.f == my) then
      local prev = out[k]
      -- même paire de zones mais autre départ (saut du bateau sur le quai, zeppelin à la tour) :
      -- deux chemins différents, on garde les deux
      if prev and prev.x and s.x and (math.abs(prev.x - s.x) > 8 or math.abs(prev.y - s.y) > 8) then
        out[k .. "#2"] = prev; prev = nil
      end
      out[k] = { min = s.sum / s.n, m = s.m, x = s.x, y = s.y, label = prev and prev.label, own = true }
    end
  end
  return out
end

---------------------------------------------------------------- graphe
local function Continent(name)
  local info = ns.ZONE_INFO and ns.ZONE_INFO[name]
  return info and info[1]
end

-- Zones où le personnage peut prendre un vol de sa faction (vol connu)
local function KnownFlightZones()
  local my = ns.MyFaction()
  local out = {}
  if not my then return out end
  for zone, list in pairs(ns.FP or {}) do
    for _, f in ipairs(list) do
      if (f[4] == my or f[4] == "N") and ns.FPKnown(f) then out[zone] = true end
    end
  end
  return out
end

-- Le maître de vol de ta faction (connu) dans une zone : point de départ d'un vol
function ns.FlightDepart(zone, my)
  for _, f in ipairs((ns.FP or {})[zone] or {}) do
    if (f[4] == my or f[4] == "N") and ns.FPKnown(f) then
      return { x = f[2], y = f[3], fp = f[1], name = T("au maître de vol de ") .. ns.FPName(f) }
    end
  end
end

local function HasFactionFP(zone, my)
  for _, f in ipairs((ns.FP or {})[zone] or {}) do
    if f[4] == my or f[4] == "N" then return true end
  end
  return false
end

-- Entrer à pied dans une zone trop haute coûte plus cher (on la contourne si possible).
-- Les vols et bateaux arrivent en ville : pas de pénalité.
-- Temps mesurés en jeu quand on en a (traversée de la zone, vol entre deux zones).
local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- Mémo le temps d'un calcul d'itinéraire : les arêtes sont reconstruites à chaque étape,
-- mais leurs coûts ne changent pas entre deux étapes
local planMemo
local function Memo(tag, key, fn)
  if not planMemo then return fn() end
  local k = tag .. "|" .. key
  local v = planMemo[k]
  if v == nil then v = fn() or false; planMemo[k] = v end
  return v or nil
end

local WalkCostRaw
local function WalkCost(zone) return Memo("w", zone, function() return WalkCostRaw(zone) end) end
WalkCostRaw = function(zone)
  local tag = ns.Advice(ns.ZONE_INFO and ns.ZONE_INFO[zone])
  local measured = ns.MeasuredCross and ns.MeasuredCross(zone)
  local speed = ns.SpeedFactor and ns.SpeedFactor() or 1
  local rugged = ns.Ratio and select(1, ns.Ratio(zone)) or 1
  local base = measured and Clamp(measured, 1, 15) or (COST.walk * rugged / speed)
  return base + (tag == "high" and DANGER_PENALTY or 0)
end

local FlyCostRaw
local function FlyCost(a, b) return Memo("f", a .. ">" .. b, function() return FlyCostRaw(a, b) end) end
FlyCostRaw = function(a, b)
  local m = ns.MeasuredFly and (ns.MeasuredFly(a, b) or ns.MeasuredFlyAverage())
  -- un vol = attente + trajet ; on ajoute une minute pour descendre et repartir
  return m and Clamp(m + 1, 2, 20) or COST.fly
end

local function Edges(knownFP, my, hearth)
  local E = {}
  local function add(a, b, kind, cost, label, costBack, departA, departB, extra)
    E[a] = E[a] or {}; E[b] = E[b] or {}
    table.insert(E[a], { to = b, kind = kind, cost = cost, label = label, depart = departA, extra = extra })
    table.insert(E[b], { to = a, kind = kind, cost = costBack or cost, label = label, depart = departB, extra = extra })
  end
  for _, e in ipairs(ADJ) do add(e[1], e[2], "walk", WalkCost(e[2]), nil, WalkCost(e[1])) end
  for _, t in ipairs(TRANSPORTS) do
    local enemy = t[4] ~= "N" and my and t[4] ~= my
    local pen = enemy and ENEMY_PENALTY or 0
    add(t[1], t[2], t[3], COST[t[3]] + pen, T(t[5]) .. (enemy and T(" (faction adverse)") or ""), nil,
      t[6] and { x = t[6][1], y = t[6][2], name = T(t[8]) }, t[7] and { x = t[7][1], y = t[7][2], name = T(t[9]) }, pen)
  end
  -- raccourcis appris (à sens unique). Un « raccourci » pris depuis le départ d'un transport connu
  -- (zeppelin, bateau) est ce transport, chronométré : il lui donne son vrai temps, avec son nom.
  for key, s in pairs(ns.Shortcuts()) do
    local from, to = key:match("^(.-)>([^#]+)")
    local matched = false
    if from and to and s.min and s.x then
      for _, e in ipairs(E[from] or {}) do
        if e.to == to and (e.kind == "boat" or e.kind == "zep" or e.kind == "tram") and e.depart
          and math.abs(e.depart.x - s.x) <= 8 and math.abs(e.depart.y - s.y) <= 8 then
          e.cost = math.max(0.5, s.min) + (e.extra or 0); e.measured = true; matched = true
        end
      end
    end
    if from and to and s.min and not matched then
      E[from] = E[from] or {}; E[to] = E[to] or {}
      table.insert(E[from], { to = to, kind = "learned", cost = math.max(0.5, s.min),
        label = s.label and T(s.label) or T("Raccourci appris"),
        depart = s.x and { x = s.x, y = s.y, map = s.m, name = T("au point de départ du raccourci") } })
    end
  end
  -- vols : entre deux zones du même continent où tu connais un point de vol
  local fz = {}
  for z in pairs(knownFP) do fz[#fz + 1] = z end
  for i = 1, #fz do
    for j = i + 1, #fz do
      if Continent(fz[i]) and Continent(fz[i]) == Continent(fz[j]) then
        add(fz[i], fz[j], "fly", FlyCost(fz[i], fz[j]), nil, FlyCost(fz[j], fz[i]),
          Memo("d", fz[i], function() return ns.FlightDepart(fz[i], my) end),
          Memo("d", fz[j], function() return ns.FlightDepart(fz[j], my) end))
      end
    end
  end
  -- 5. pierre de foyer : de n'importe où vers ton auberge, si elle est rechargée
  if hearth and hearth.ready then
    for zone in pairs(ns.ZONE_INFO or {}) do
      if zone ~= hearth.zone then
        E[zone] = E[zone] or {}
        table.insert(E[zone], { to = hearth.zone, kind = "hearth", cost = COST.hearth, at = hearth.x and { x = hearth.x, y = hearth.y },
          label = T("Pierre de foyer (") .. hearth.name .. ")" })
      end
    end
  end
  return E
end

-- Depuis ta position : le temps pour rejoindre le départ de chaque première étape (tour du zeppelin,
-- quai, maître de vol, sortie de zone). Sans ça, depuis Grom'gol, le bateau de Baie-du-Butin
-- (à l'autre bout de la zone) valait le zeppelin qui est juste à côté.
local MapOfZone   -- plus bas
local function WalkFrom(E, start, mapID, px, py)
  if not (mapID and px and ns.WorldPos and ns.DepartOnMap) then return nil end
  local _, ax, ay = ns.WorldPos(mapID, px, py)
  if not ax then return nil end
  local speed = 7 * (ns.SpeedFactor and ns.SpeedFactor() or 1)
  local rugged = ns.Ratio and select(1, ns.Ratio(start)) or 1
  local extra = {}
  for _, e in ipairs(E[start] or {}) do
    if e.kind ~= "hearth" then
      local d = ns.DepartOnMap({ from = start, to = e.to, kind = e.kind, label = e.label, depart = e.depart }, mapID)
      if d and d.x and d.map == mapID then
        local _, bx, by = ns.WorldPos(mapID, d.x, d.y)
        if bx then extra[e] = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) * rugged / speed / 60 end
      end
    end
  end
  return extra
end
local function StartWalk(E, start)
  if ns.profile then return nil end     -- autre personnage : on ne connaît pas sa position exacte
  local mapID = ns.PlayerZone and ns.PlayerZone()
  if not (mapID and ns.PlayerXY) then return nil end
  if ns.CurrentDataZone and ns.CurrentDataZone() ~= start then return nil end
  local px, py = ns.PlayerXY(mapID)
  return WalkFrom(E, start, mapID, px, py)
end

local function Dijkstra(E, start, fromHere)
  local dist, prev, done = { [start] = 0 }, {}, {}
  local extra = fromHere and StartWalk(E, start) or nil
  local hearthExtra   -- après la pierre de foyer : on repart de l'auberge
  while true do
    local u, best = nil, math.huge
    for n, d in pairs(dist) do
      if not done[n] and d < best then u, best = n, d end
    end
    if not u then break end
    done[u] = true
    for _, e in ipairs(E[u] or {}) do
      local add = 0
      if u == start then add = extra and extra[e] or 0
      elseif prev[u] and prev[u].edge.kind == "hearth" and prev[u].edge.at then
        if hearthExtra == nil then
          local m = MapOfZone(u)
          hearthExtra = (m and WalkFrom(E, u, m, prev[u].edge.at.x, prev[u].edge.at.y)) or false
        end
        add = hearthExtra and hearthExtra[e] or 0
      end
      local nd = best + e.cost + add
      -- un raccourci appris arrive rarement au maître de vol (saut du bateau sur la côte, sortie de
      -- tunnel…) : un vol juste après compte le trajet jusqu'à lui
      if e.kind == "fly" and prev[u] and prev[u].edge.kind == "learned" then nd = nd + AFTER_SHORTCUT end
      if not dist[e.to] or nd < dist[e.to] then dist[e.to] = nd; prev[e.to] = { from = u, edge = e } end
    end
  end
  return dist, prev
end

local function PathTo(prev, target)
  local hops = {}
  local cur = target
  while prev[cur] do
    table.insert(hops, 1, { from = prev[cur].from, to = cur, kind = prev[cur].edge.kind, label = prev[cur].edge.label,
      depart = prev[cur].edge.depart })
    cur = prev[cur].from
  end
  return hops
end

---------------------------------------------------------------- itinéraire
-- filter : "EK", "K" ou nil (les deux). budget : minutes de session (nil = tout).
-- Renvoie { steps, later, unreachable, total, start, flightsKnown, cut, sessionMinutes }
-- Cap sur une zone choisie : le prochain départ depuis ta zone actuelle (à pied, bateau, vol…)
-- et la suite des étapes. Utilisé par la flèche pour guider zone après zone.
function ns.FirstHopTo(goal)
  local here = ns.CurrentDataZone and ns.CurrentDataZone()
  if not (here and goal) or here == goal then return nil end
  local E = Edges(KnownFlightZones(), ns.MyFaction(), ns.Hearth and ns.Hearth())
  local dist, prev = Dijkstra(E, here, true)
  if not dist[goal] then return nil end
  local hops = PathTo(prev, goal)
  return hops[1], hops, dist[goal]
end

local PlanRouteRaw, NextOptionsRaw
local function HereKey()
  local st = ns.state
  return tostring(st and (st.ach and st.ach.id or st.zoneName))
end
-- Mis en cache (Core : ns.Cached) : recalculé à chaque découverte, vol appris ou réglage, sinon toutes les 20 s
function ns.PlanRoute(filter, budget)
  return ns.Cached("plan", tostring(filter) .. "|" .. tostring(budget) .. "|" .. HereKey(), 20,
    function() return PlanRouteRaw(filter, budget) end)
end
function ns.NextOptions(max)
  return ns.Cached("next", tostring(max) .. "|" .. HereKey(), 30, function() return NextOptionsRaw(max) end)   -- coûteux (~2 Mo) : 30 s
end

local PlanRouteCore
PlanRouteRaw = function(filter, budget)
  planMemo = {}
  local ok, res = pcall(PlanRouteCore, filter, budget)
  planMemo = nil
  if not ok then error(res, 0) end
  return res
end
PlanRouteCore = function(filter, budget)
  local my = ns.MyFaction()
  local rows = ns.AllProgress()

  -- zones à faire, par nom de la base
  local targets, later, rowByZone = {}, {}, {}
  for _, r in ipairs(rows) do
    local zone = r.ach.data and r.ach.data.name
    if zone and r.info and r.done < r.total and (not filter or r.info[1] == filter) then
      rowByZone[zone] = r
      if r.tag == "high" then later[#later + 1] = r else targets[zone] = r end
    end
  end

  -- point de départ : la zone où tu es (ou ta capitale) ; pour un autre personnage, sa dernière zone
  local start = ns.profile and ns.profile.zone
  local st = ns.state
  if start then -- rien
  elseif st and st.ach and st.ach.data then start = st.ach.data.name
  elseif st and st.zoneName then
    local z = ns.FindDataZone(ns.norm(st.zoneName)); start = z and z.name
  end
  start = start or (my == "H" and "Durotar" or "Elwynn Forest")

  local knownFP = KnownFlightZones()
  local flightsKnown = next(knownFP) ~= nil
  local hearth = ns.Hearth and ns.Hearth()
  local steps, total, cur = {}, 0, start
  local perSub = ns.ExploreMinutes and ns.ExploreMinutes() or 2
  local elapsed, cut = 0, nil
  while next(targets) do
    local E = Edges(knownFP, my, hearth)
    local dist, prev = Dijkstra(E, cur, cur == start)
    local pick, pd = nil, math.huge
    for zone, r in pairs(targets) do
      local d = dist[zone]
      if d then
        -- à égalité de distance : la zone à ton niveau, puis la plus proche de la fin
        local key = d + (r.tag == "easy" and 0.5 or 0) + (r.total - r.done) * 0.01
        if key < pd then pick, pd = zone, key end
      end
    end
    if not pick then break end
    local hops = PathTo(prev, pick)
    total = total + dist[pick]
    local r = targets[pick]
    local explore = (r.total - r.done) * perSub * (ns.Calibration and ns.Calibration() or 1)
    elapsed = elapsed + dist[pick] + explore
    steps[#steps + 1] = { row = r, zone = pick, hops = hops, cost = dist[pick], explore = explore, elapsed = elapsed }
    if budget and not cut and elapsed > budget then cut = #steps end
    targets[pick] = nil
    -- la pierre de foyer ne sert qu'une fois
    for _, h in ipairs(hops) do if h.kind == "hearth" then hearth = nil end end
    -- tu récupères le point de vol de la zone en passant
    if my and HasFactionFP(pick, my) then knownFP[pick] = true end
    cur = pick
  end

  local unreachable = {}
  for _, r in pairs(targets) do unreachable[#unreachable + 1] = r end
  return { steps = steps, later = later, unreachable = unreachable, total = total, start = start,
    flightsKnown = flightsKnown, cut = cut, perSub = perSub, elapsed = elapsed }
end

-- Avec qui finir le plus vite ? Pour chaque personnage connu (même royaume), le temps estimé pour
-- finir le défi avec SES vols, SON niveau, SA vitesse, depuis SA dernière zone. La progression des
-- zones est celle du compte (une zone finie l'est pour tous). Calcul refait au plus toutes les 60 s.
local estCache = { t = nil, list = nil }
function ns.CharEstimates()
  local now = GetTime and GetTime() or 0
  if estCache.t and now - estCache.t < 60 and estCache.list then return estCache.list end
  local out = {}
  local realm = GetRealmName and GetRealmName() or "?"
  for key, c in pairs(FogbreakerDB.chars or {}) do
    if c.realm == realm and c.faction then
      ns.profile = { key = key, faction = c.faction, level = c.level or 1, class = c.class, zone = c.zone, hearth = c.hearth }
      if ns.Invalidate then ns.Invalidate() end
      local ok, plan = pcall(PlanRouteRaw, nil, nil)
      local flights = 0
      for _, list in pairs(ns.FP or {}) do
        for _, f in ipairs(list) do if (f[4] == c.faction or f[4] == "N") and ns.FPKnown(f) then flights = flights + 1 end end
      end
      local speed = ns.SpeedFactor and select(1, ns.SpeedFactor()) or 1
      ns.profile = nil
      if ok and plan then
        local high = 0
        for _, r in ipairs(plan.later or {}) do high = high + 1 end
        -- les zones trop hautes pour lui comptent, en plus lent (prudence, détours, morts)
        local extra = 0
        for _, r in ipairs(plan.later or {}) do extra = extra + (r.total - r.done) * (plan.perSub or 2) * 2 + 10 end
        out[#out + 1] = { char = c, key = key, minutes = (plan.elapsed or 0) + extra, high = high,
          flights = flights, speed = speed, unreachable = #(plan.unreachable or {}) }
      end
    end
  end
  ns.profile = nil
  if ns.Invalidate then ns.Invalidate() end
  table.sort(out, function(a, b) if a.minutes ~= b.minutes then return a.minutes < b.minutes end return (a.char.name or "") < (b.char.name or "") end)
  estCache.t, estCache.list = now, out
  return out
end

-- Texte d'un trajet entre deux zones : « à pied > Duskwood · vol > Comté-du-Lac »
function ns.HopsText(hops, nameOf)
  if #hops == 0 then return T("Tu y es.") end
  local parts = {}
  local walk = {}
  local function flushWalk()
    if #walk > 0 then parts[#parts + 1] = T("à pied > ") .. table.concat(walk, " > "); walk = {} end
  end
  for _, h in ipairs(hops) do
    if h.kind == "walk" then
      walk[#walk + 1] = nameOf(h.to)
    else
      flushWalk()
      if h.kind == "fly" then parts[#parts + 1] = T("vol > ") .. nameOf(h.to)
      elseif h.kind == "hearth" then parts[#parts + 1] = T("pierre de foyer > ") .. nameOf(h.to)
      else parts[#parts + 1] = h.label end
    end
  end
  flushWalk()
  return table.concat(parts, "  ·  ")
end

---------------------------------------------------------------- et ensuite ?
-- Depuis ta position : les meilleures prochaines zones, avec la façon d'y aller.
-- Critères : temps de trajet, zone à ton niveau, et finir ton continent avant de traverser.
local NOT_FOCUS_PENALTY = 10
local NextOptionsCore
NextOptionsRaw = function(max)
  planMemo = {}
  local ok, res = pcall(NextOptionsCore, max)
  planMemo = nil
  if not ok then error(res, 0) end
  return res
end
NextOptionsCore = function(max)
  max = max or 3
  local my = ns.MyFaction()
  local rows, ex = ns.AllProgress()
  local st = ns.state
  local here
  if st and st.ach and st.ach.data then here = st.ach.data.name
  elseif st and st.zoneName then local z = ns.FindDataZone(ns.norm(st.zoneName)); here = z and z.name end
  here = here or (st and ns.CityZone(st.mapID, st.zoneName))     -- dans une capitale : sa zone
  if not here then return {} end
  local filter = FogbreakerDB.azFilter
  local E = Edges(KnownFlightZones(), my, ns.Hearth and ns.Hearth())
  local dist, prev = Dijkstra(E, here, true)
  local cands = {}
  for _, r in ipairs(rows) do
    local zone = r.ach.data and r.ach.data.name
    if zone and zone ~= here and r.info and r.done < r.total and r.tag ~= "high"
      and (not filter or r.info[1] == filter) and dist[zone] then
      local score = dist[zone] + (r.info[1] ~= ex.focus and NOT_FOCUS_PENALTY or 0) + (r.tag == "easy" and 1 or 0)
      cands[#cands + 1] = { zone = zone, row = r, cost = dist[zone], score = score, hops = PathTo(prev, zone),
        focus = r.info[1] == ex.focus }
    end
  end
  table.sort(cands, function(a, b) return a.score < b.score end)
  -- une option par « première étape » différente : bateau, vol, à pied…
  local out, seenFirst = {}, {}
  for _, c in ipairs(cands) do
    local h = c.hops[1]
    local firstKey = h and (h.kind .. ":" .. (h.label or h.to)) or "here"
    if not seenFirst[firstKey] then
      seenFirst[firstKey] = true
      c.first = h
      c.mapID = st.mapID
      out[#out + 1] = c
      if #out >= max then break end
    end
  end
  return out
end

-- Toutes les zones encore à explorer, du plus proche au plus loin (choix libre de la destination,
-- même hors des suggestions : zone d'un niveau plus élevé, autre continent…)
local function AllDestinationsCore()
  local my = ns.MyFaction()
  local rows = ns.AllProgress()
  local here = ns.CurrentDataZone and ns.CurrentDataZone()
  local st = ns.state
  if not here and st then here = ns.CityZone(st.mapID, st.zoneName) end
  if not here then return {} end
  local E = Edges(KnownFlightZones(), my, ns.Hearth and ns.Hearth())
  local dist, prev = Dijkstra(E, here, true)
  local out = {}
  for _, r in ipairs(rows) do
    local zone = r.ach.data and r.ach.data.name
    if zone and zone ~= here and r.info and r.done < r.total and dist[zone] then
      local hops = PathTo(prev, zone)
      out[#out + 1] = { zone = zone, row = r, cost = dist[zone], hops = hops, first = hops[1],
        focus = r.info[1] == (st and st.focus), mapID = st and st.mapID }
    end
  end
  table.sort(out, function(a, b) return a.cost < b.cost end)
  return out
end
function ns.AllDestinations()
  return ns.Cached("dest", HereKey(), 10, function()
    planMemo = {}
    local ok, res = pcall(AllDestinationsCore)
    planMemo = nil
    if not ok then error(res, 0) end
    return res
  end)
end

-- Phrase pour la première étape : « Prends le bateau au quai de Port de Poudremèche »
-- Un passage qui n'est pas évident (tunnel, col, piste) : on le nomme dans les consignes
function ns.PassVia(from, to)
  local s = from and to and SEED_PASSES[from .. ">" .. to]
  return s and s.via and T(s.via) or nil
end

function ns.FirstStepText(h, nameOf)
  if not h then return T("Tu y es.") end
  if h.kind == "walk" then
    local via = ns.PassVia(h.from, h.to)
    return T("À pied vers ") .. nameOf(h.to) .. (via and (", " .. via) or "")
  end
  if h.kind == "hearth" then return T("Pierre de foyer vers ") .. nameOf(h.to) end
  if h.kind == "learned" then return T("Raccourci : %s", h.label or "") end
  if h.kind == "fly" then
    return T("Vol") .. (h.depart and (" " .. h.depart.name) or "") .. T(" vers ") .. nameOf(h.to)
  end
  local verb = h.kind == "boat" and T("Bateau") or (h.kind == "zep" and T("Zeppelin") or T("Tram"))
  return verb .. (h.depart and (" " .. h.depart.name) or "") .. T(" vers ") .. nameOf(h.to)
end

---------------------------------------------------------------- passage à pied vers une zone voisine
-- 1) le passage appris en jeu (là où tu as réellement changé de zone) ;
-- 2) sinon le bord de la carte en direction de la zone visée (coordonnées du monde).
MapOfZone = function(zone)
  for _, a in ipairs(ns.achs or {}) do
    if a.data and a.data.name == zone and a.mapID then return a.mapID end
  end
end

-- Le point de départ d'une étape, exprimé sur la carte où tu te trouves. Les départs de la base
-- (maîtres de vol, quais, passages) sont en coordonnées de leur zone : dans une capitale (carte à
-- part, comme Orgrimmar), il faut les convertir, sinon le marqueur tombe n'importe où.
local function ConvertPos(fromMap, x, y, toMap)
  if fromMap == toMap then return x, y end
  if not (C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
  local ok, cont, wp = pcall(C_Map.GetWorldPosFromMapPos, fromMap, CreateVector2D(x / 100, y / 100))
  if not (ok and wp) then return nil end
  local ok2, _, pos = pcall(C_Map.GetMapPosFromWorldPos, cont, wp, toMap)
  if not (ok2 and pos) then return nil end
  local px, py = pos:GetXY()
  if not px then return nil end
  return px * 100, py * 100
end

-- Maîtres de vol des capitales, en coordonnées de la carte de la ville (guides Classic)
local CITY_FP = {
  ["Orgrimmar"] = { 1454, 45.2, 63.8 }, ["Thunder Bluff"] = { 1456, 47.0, 49.8 },
  ["Undercity"] = { 1458, 63.2, 48.6 }, ["Stormwind"] = { 1453, 66.3, 62.1 }, ["Ironforge"] = { 1455, 55.5, 47.7 },
}

function ns.DepartOnMap(hop, curMap)
  if not hop then return nil end
  local cf = hop.depart and hop.depart.fp and CITY_FP[hop.depart.fp]
  if cf and cf[1] == curMap then
    return { x = cf[2], y = cf[3], map = curMap, name = hop.depart.name, kind = hop.kind }
  end
  local zoneMap = MapOfZone(hop.from)
  local d = hop.depart
  if hop.kind == "walk" then d = ns.WalkDepart(hop.from, hop.to, zoneMap or curMap) end
  if not (d and d.x) then return nil end
  local src = d.map or zoneMap or curMap
  local out = { name = d.name, learned = d.learned, kind = hop.kind, map = curMap }
  local x, y = ConvertPos(src, d.x, d.y, curMap)
  if x then out.x, out.y = math.floor(x * 10 + 0.5) / 10, math.floor(y * 10 + 0.5) / 10
  else out.x, out.y, out.map = d.x, d.y, src end      -- conversion impossible : on garde sa carte
  return out
end

function ns.WalkDepart(fromZone, toZone, fromMap)
  local learned = (FogbreakerDB.passes and FogbreakerDB.passes[fromZone .. ">" .. toZone])
    or (ns.NetPass and ns.NetPass(fromZone .. ">" .. toZone))
    or SEED_PASSES[fromZone .. ">" .. toZone]
  if learned then return { x = learned.x, y = learned.y, map = learned.m, name = T("au passage"), learned = true } end
  local toMap = MapOfZone(toZone)
  if not (fromMap and toMap and C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
  local ok, cont, wp = pcall(C_Map.GetWorldPosFromMapPos, toMap, CreateVector2D(0.5, 0.5))
  if not (ok and wp) then return nil end
  local ok2, _, pos = pcall(C_Map.GetMapPosFromWorldPos, cont, wp, fromMap)
  if not (ok2 and pos) then return nil end
  local tx, ty = pos:GetXY()
  local dx, dy = tx - 0.5, ty - 0.5
  if math.abs(dx) < 1e-6 and math.abs(dy) < 1e-6 then return nil end
  -- intersection avec le bord de la carte (marge de 3 %)
  local k = math.min(dx ~= 0 and 0.47 / math.abs(dx) or math.huge, dy ~= 0 and 0.47 / math.abs(dy) or math.huge)
  return { x = math.floor((0.5 + dx * k) * 100 + 0.5), y = math.floor((0.5 + dy * k) * 100 + 0.5), map = fromMap,
    name = T("vers la sortie"), learned = false }
end
