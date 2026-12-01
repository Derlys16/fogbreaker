-- Explore Forever - déplacements entre zones et itinéraire optimisé
-- Graphe des zones : voisinages à pied, transports (bateaux, zeppelins, tram), points de vol.
-- Les coûts sont des minutes approximatives : ils servent à comparer, pas à chronométrer.
local ADDON, ns = ...

local COST = { walk = 5, fly = 7, boat = 8, zep = 8, tram = 4, hearth = 2 }
local DANGER_PENALTY = 12   -- traverser à pied une zone trop haute pour ton niveau
local ENEMY_PENALTY = 15     -- passer par une ville ou un transport de l'autre faction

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
  { "Feralas", "Thousand Needles" }, { "Feralas", "Shen'dralas" },
  { "Thousand Needles", "Tanaris" }, { "Tanaris", "Un'Goro Crater" },
  { "Un'Goro Crater", "Silithus" }, { "Felwood", "Winterspring" }, { "Felwood", "Moonglade" },
  { "Winterspring", "Moonglade" }, { "Felwood", "Mount Hyjal" }, { "Winterspring", "Mount Hyjal" },
}

-- Transports : { zone A, zone B, type, faction (A/H/N), libellé, départ A {x, y}, départ B {x, y},
--               nom du départ A, nom du départ B }
-- Positions des quais / tours d'après Classic (approximatives) ; Tanaris - Poudremèche d'après les guides.
local TRANSPORTS = {
  { "Wetlands", "Dustwallow Marsh", "boat", "A", "Bateau Menethil - Theramore", { 5, 63 }, { 71, 56 }, "au quai de Menethil", "au quai de Theramore" },
  { "Wetlands", "Darkshore", "boat", "A", "Bateau Menethil - Auberdine", { 4, 57 }, { 32, 45 }, "au quai de Menethil", "au quai d'Auberdine" },
  { "Darkshore", "Teldrassil", "boat", "A", "Bateau Auberdine - Rut'theran", { 33, 40 }, { 55, 94 }, "au quai d'Auberdine", "au quai de Rut'theran" },
  { "Stranglethorn Vale", "The Barrens", "boat", "N", "Bateau Baie-du-Butin - Cabestan", { 26, 73 }, { 63, 39 }, "au quai de Baie-du-Butin", "au quai de Cabestan" },
  { "Tanaris", "Riverglades", "boat", "N", "Bateau Tanaris - Port de Poudremèche", { 67, 24 }, { 81, 55 }, "au quai de Tanaris", "au quai de Port de Poudremèche" },
  { "Durotar", "Tirisfal Glades", "zep", "H", "Zeppelin Orgrimmar - Fossoyeuse", { 51, 13 }, { 61, 58 }, "à la tour d'Orgrimmar", "à la tour de Fossoyeuse" },
  { "Durotar", "Stranglethorn Vale", "zep", "H", "Zeppelin Orgrimmar - Grom'gol", { 51, 13 }, { 31, 29 }, "à la tour d'Orgrimmar", "à la tour de Grom'gol" },
  { "Tirisfal Glades", "Stranglethorn Vale", "zep", "H", "Zeppelin Fossoyeuse - Grom'gol", { 61, 58 }, { 31, 29 }, "à la tour de Fossoyeuse", "à la tour de Grom'gol" },
  { "Elwynn Forest", "Dun Morogh", "tram", "A", "Tram des profondeurs Hurlevent - Forgefer", { 32, 50 }, { 53, 35 }, "à Hurlevent", "à Forgefer" },
}

ns.TRAVEL = { ADJ = ADJ, TRANSPORTS = TRANSPORTS }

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
      return { x = f[2], y = f[3], name = "au maître de vol de " .. ns.FPName(f) }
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

local function WalkCost(zone)
  local tag = ns.Advice(ns.ZONE_INFO and ns.ZONE_INFO[zone])
  local measured = ns.MeasuredCross and ns.MeasuredCross(zone)
  local speed = ns.SpeedFactor and ns.SpeedFactor() or 1
  local rugged = ns.Ratio and select(1, ns.Ratio(zone)) or 1
  local base = measured and Clamp(measured, 1, 15) or (COST.walk * rugged / speed)
  return base + (tag == "high" and DANGER_PENALTY or 0)
end

local function FlyCost(a, b)
  local m = ns.MeasuredFly and (ns.MeasuredFly(a, b) or ns.MeasuredFlyAverage())
  -- un vol = attente + trajet ; on ajoute une minute pour descendre et repartir
  return m and Clamp(m + 1, 2, 20) or COST.fly
end

local function Edges(knownFP, my, hearth)
  local E = {}
  local function add(a, b, kind, cost, label, costBack, departA, departB)
    E[a] = E[a] or {}; E[b] = E[b] or {}
    table.insert(E[a], { to = b, kind = kind, cost = cost, label = label, depart = departA })
    table.insert(E[b], { to = a, kind = kind, cost = costBack or cost, label = label, depart = departB })
  end
  for _, e in ipairs(ADJ) do add(e[1], e[2], "walk", WalkCost(e[2]), nil, WalkCost(e[1])) end
  for _, t in ipairs(TRANSPORTS) do
    local enemy = t[4] ~= "N" and my and t[4] ~= my
    add(t[1], t[2], t[3], COST[t[3]] + (enemy and ENEMY_PENALTY or 0), t[5] .. (enemy and " (faction adverse)" or ""), nil,
      t[6] and { x = t[6][1], y = t[6][2], name = t[8] }, t[7] and { x = t[7][1], y = t[7][2], name = t[9] })
  end
  -- vols : entre deux zones du même continent où tu connais un point de vol
  local fz = {}
  for z in pairs(knownFP) do fz[#fz + 1] = z end
  for i = 1, #fz do
    for j = i + 1, #fz do
      if Continent(fz[i]) and Continent(fz[i]) == Continent(fz[j]) then
        add(fz[i], fz[j], "fly", FlyCost(fz[i], fz[j]), nil, FlyCost(fz[j], fz[i]),
          ns.FlightDepart(fz[i], my), ns.FlightDepart(fz[j], my))
      end
    end
  end
  -- 5. pierre de foyer : de n'importe où vers ton auberge, si elle est rechargée
  if hearth and hearth.ready then
    for zone in pairs(ns.ZONE_INFO or {}) do
      if zone ~= hearth.zone then
        E[zone] = E[zone] or {}
        table.insert(E[zone], { to = hearth.zone, kind = "hearth", cost = COST.hearth,
          label = "Pierre de foyer (" .. hearth.name .. ")" })
      end
    end
  end
  return E
end

local function Dijkstra(E, start)
  local dist, prev, done = { [start] = 0 }, {}, {}
  while true do
    local u, best = nil, math.huge
    for n, d in pairs(dist) do
      if not done[n] and d < best then u, best = n, d end
    end
    if not u then break end
    done[u] = true
    for _, e in ipairs(E[u] or {}) do
      local nd = best + e.cost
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
function ns.PlanRoute(filter, budget)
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

  -- point de départ : la zone où tu es (ou ta capitale)
  local start
  local st = ns.state
  if st and st.ach and st.ach.data then start = st.ach.data.name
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
    local dist, prev = Dijkstra(E, cur)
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
    local explore = (r.total - r.done) * perSub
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

-- Texte d'un trajet entre deux zones : « à pied > Duskwood · vol > Comté-du-Lac »
function ns.HopsText(hops, nameOf)
  if #hops == 0 then return "Tu y es." end
  local parts = {}
  local walk = {}
  local function flushWalk()
    if #walk > 0 then parts[#parts + 1] = "à pied > " .. table.concat(walk, " > "); walk = {} end
  end
  for _, h in ipairs(hops) do
    if h.kind == "walk" then
      walk[#walk + 1] = nameOf(h.to)
    else
      flushWalk()
      if h.kind == "fly" then parts[#parts + 1] = "vol > " .. nameOf(h.to)
      elseif h.kind == "hearth" then parts[#parts + 1] = "pierre de foyer > " .. nameOf(h.to)
      else parts[#parts + 1] = h.label end
    end
  end
  flushWalk()
  return table.concat(parts, "  ·  ")
end

---------------------------------------------------------------- et ensuite ?
-- Depuis ta position : les meilleures prochaines zones, avec la façon d'y aller.
-- Critères : temps de trajet, zone à ton niveau, continent le plus proche de son point d'Héritage.
local NOT_FOCUS_PENALTY = 10
function ns.NextOptions(max)
  max = max or 3
  local my = ns.MyFaction()
  local rows, ex = ns.AllProgress()
  local st = ns.state
  local here
  if st and st.ach and st.ach.data then here = st.ach.data.name
  elseif st and st.zoneName then local z = ns.FindDataZone(ns.norm(st.zoneName)); here = z and z.name end
  if not here then return {} end
  local filter = ExploreForeverDB.azFilter
  local E = Edges(KnownFlightZones(), my, ns.Hearth and ns.Hearth())
  local dist, prev = Dijkstra(E, here)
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

-- Phrase pour la première étape : « Prends le bateau au quai de Port de Poudremèche »
function ns.FirstStepText(h, nameOf)
  if not h then return "Tu y es." end
  if h.kind == "walk" then return "À pied vers " .. nameOf(h.to) end
  if h.kind == "hearth" then return "Pierre de foyer vers " .. nameOf(h.to) end
  if h.kind == "fly" then
    return "Vol" .. (h.depart and (" " .. h.depart.name) or "") .. " vers " .. nameOf(h.to)
  end
  local verb = h.kind == "boat" and "Bateau" or (h.kind == "zep" and "Zeppelin" or "Tram")
  return verb .. (h.depart and (" " .. h.depart.name) or "") .. " vers " .. nameOf(h.to)
end

---------------------------------------------------------------- passage à pied vers une zone voisine
-- 1) le passage appris en jeu (là où tu as réellement changé de zone) ;
-- 2) sinon le bord de la carte en direction de la zone visée (coordonnées du monde).
local function MapOfZone(zone)
  for _, a in ipairs(ns.achs or {}) do
    if a.data and a.data.name == zone and a.mapID then return a.mapID end
  end
end

function ns.WalkDepart(fromZone, toZone, fromMap)
  local learned = (ExploreForeverDB.passes and ExploreForeverDB.passes[fromZone .. ">" .. toZone])
    or (ns.NetPass and ns.NetPass(fromZone .. ">" .. toZone))
  if learned then return { x = learned.x, y = learned.y, map = learned.m, name = "au passage", learned = true } end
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
    name = "vers la sortie", learned = false }
end
