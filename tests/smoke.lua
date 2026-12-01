-- Test de fumée : charge l'addon avec une fausse API WoW et vérifie le comportement de base.
-- Lancé par build.py (répertoire courant = racine du dépôt).
local ADDON_DIR = "ExploreForever/"

---------------------------------------------------------------- fausse API WoW
local function Dummy()
  local obj = {}
  return setmetatable(obj, { __index = function(t, k)
    if k == "GetChecked" then return function() return false end end
    if k == "IsShown" then return function() return true end end
    if k == "GetWidth" or k == "GetHeight" or k == "GetStringHeight" or k == "GetEffectiveScale" then return function() return 100 end end
    if k == "GetFrameLevel" or k == "GetCanvasScale" then return function() return 1 end end
    if k == "GetVerticalScrollRange" or k == "GetVerticalScroll" then return function() return 0 end end
    if k == "GetCenter" then return function() return 50, 50 end end
    if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
    if k == "CreateTexture" or k == "CreateFontString" then return function() return Dummy() end end
    return function() return t end
  end })
end
local scripts = {}
function CreateFrame(kind, name, parent, template)
  local f = Dummy()
  rawset(f, "SetScript", function(self, ev, fn) scripts[ev] = fn end)
  if name then _G[name] = f end
  return f
end
UIParent, Minimap, GameTooltip, RaidWarningFrame = Dummy(), Dummy(), Dummy(), Dummy()
UISpecialFrames, SlashCmdList, SOUNDKIT = {}, {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("  [chat] " .. m) end }
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
tinsert = table.insert
GameTooltip_Hide = function() end
geterrorhandler = function() return function(e) error(e) end end
IsShiftKeyDown = function() return false end
GetCursorPosition = function() return 0, 0 end
C_Timer = { After = function(_, fn) fn() end }
C_AddOns = { GetAddOnMetadata = function() return "TEST" end }
Enum = { UIMapType = { Zone = 3 } }
UnitLevel = function() return 38 end
local faction = "Alliance"
UnitFactionGroup = function() return faction end
UnitName = function() return "Testeur" end
GetRealmName = function() return "Royaume" end
local taxi = {}
hooksecurefunc = function() end
local shownMap = 2
WorldMapFrame = Dummy()
rawset(WorldMapFrame, "GetMapID", function() return shownMap end)
rawset(WorldMapFrame, "ScrollContainer", Dummy())
rawset(WorldMapFrame.ScrollContainer, "Child", Dummy())
NumTaxiNodes = function() return #taxi end
TaxiNodeName = function(i) return taxi[i] end

local maps = { [1] = "Les Carmines", [2] = "Marche de l'Ouest", [3] = "Rives-Claires", [4] = "Forêt d'Elwynn" }
local playerMap = 2
C_Map = {
  GetMapInfo = function(id) if maps[id] then return { name = maps[id], mapType = 3 } end end,
  GetBestMapForUnit = function() return playerMap end,
  GetPlayerMapPosition = function() return { GetXY = function() return 0.40, 0.65 end } end,
}

-- Hauts faits : la Marche de l'Ouest (capture du joueur), les Carmines, Rives-Claires
local ACH = {
  { id = 101, name = "Exploration de la marche de l'Ouest", crit = {
    { "Colline des Sentinelles", true }, { "L'acre Mort", true }, { "La ferme des Molsen", false },
    { "Mine Veine-de-Jango", false }, { "Ruisselune", true }, { "Maison de Demont", false } } },
  { id = 102, name = "Exploration des Carmines", crit = { { "Canyons des Carmines", false }, { "Lac Placide", false } } },
  { id = 103, name = "Exploration des Rives-Claires", crit = { { "Collines hirsutes", false }, { "Zone inconnue", false } } },
}
GetCategoryList = function() return { 1 } end
GetCategoryNumAchievements = function() return #ACH end
GetAchievementInfo = function(cat, i)
  if i then local a = ACH[i]; return a.id, a.name, 10, false, nil, nil, nil, nil, nil, 1234 end
  for _, a in ipairs(ACH) do if a.id == cat then return a.id, a.name, 10, false end end
end
local function byId(id) for _, a in ipairs(ACH) do if a.id == id then return a end end end
GetAchievementNumCriteria = function(id) return #byId(id).crit end
GetAchievementCriteriaInfo = function(id, i)
  local c = byId(id).crit[i]
  return c[1], 43, c[2], 0, 1, nil, nil, 0, "", id * 100 + i
end

---------------------------------------------------------------- chargement
local ns = {}
for _, f in ipairs({ "Data.lua", "Changelog.lua", "Core.lua", "Travel.lua", "UI.lua", "MapPins.lua" }) do
  local chunk = assert(loadfile(ADDON_DIR .. f))
  chunk("ExploreForever", ns)
end
ExploreForeverDB = nil
scripts.OnEvent(nil, "ADDON_LOADED", "ExploreForever")
scripts.OnEvent(nil, "PLAYER_LOGIN")

local function check(cond, msg) if not cond then error("ÉCHEC : " .. msg, 2) end print("  ok  " .. msg) end

check(#ns.achs == 3, "3 hauts faits d'exploration détectés")
for _, a in ipairs(ns.achs) do check(a.mapID ~= nil, a.name .. " relié à sa carte") end

local st = ns.ZoneState()
check(st.ach and st.ach.id == 101, "zone courante = Marche de l'Ouest")
check(#st.missing == 3 and #st.done == 3, "3 manquantes / 3 explorées")
for _, it in ipairs(st.missing) do check(it.x ~= nil, it.name .. " a des coordonnées") end
check(st.missing[1].name == "Maison de Demont", "ordre : la plus proche (Demont) en premier")

playerMap = 3
st = ns.ZoneState()
check(st.ach and st.ach.id == 103, "Rives-Claires reconnue")
local hills
for _, it in ipairs(st.missing) do if it.name == "Collines hirsutes" then hills = it end end
check(hills and hills.x == 18 and hills.y == 67, "Collines hirsutes en 18, 67")

-- découverte : on coche une sous-zone et on vérifie l'événement
local discovered
ns.On("DISCOVERY", function(it) discovered = it.name end)
ns.Update(false)
ACH[3].crit[1][2] = true
ns.Update(false)
check(discovered == "Collines hirsutes", "découverte détectée")

-- commandes
for _, i in ipairs({ 1, 2, 3, 4 }) do ns.SelectTab(i) end
check(true, "les quatre onglets s'affichent sans erreur")
for _, c in ipairs({ "", "go", "stop", "auto", "tout", "notes", "version", "aide", "ici 1", "oubli 1", "minimap" }) do
  SlashCmdList.EXPLOREFOREVER(c)
end
check(true, "toutes les commandes s'exécutent sans erreur")

-- défis d'Héritage et conseils
local rows, ex = ns.AllProgress()
check(ex.points == 0 and ex.EK == 0, "0 point d'Héritage, 0 zone terminée")
check(ex.focus == "K", "sans zone finie, Kalimdor (20 zones) est prioritaire sur l'Est (23)")
local byName = {}
for _, r in ipairs(rows) do byName[r.name] = r end
check(byName["Rives-Claires"].tag == "level", "niveau 38 : Rives-Claires (36-44) est à ton niveau")
check(byName["Marche de l'Ouest"].tag == "easy", "niveau 38 : Marche de l'Ouest (10-20) est facile")
check(rows[1].name == "Rives-Claires", "la zone à ton niveau passe en premier")

-- points de vol (faction et synchronisation)
playerMap = 2
local function flights() local st = ns.ZoneState(); local o = {} for _, f in ipairs(st.flights) do o[#o + 1] = f.name end return table.concat(o, ","), st end
local fl, st2 = flights()
check(fl == "", "rien de vérifié : aucun vol proposé (on ne suppose pas qu'il manque)")
local unsureList = ns.MissingFlights({ name = "Westfall" }, 2, true)
check(#unsureList == 1 and unsureList[1].unsure, "/explo vols le liste quand même, marqué (?)")
-- la carte du monde signale le vol comme non découvert
local mapNodes = { { name = "Colline des Sentinelles", isUndiscovered = true } }
C_TaxiMap = { GetTaxiNodesForMap = function(m) if m == 2 then return mapNodes end return nil end }
fl, st2 = flights()
check(fl == "Colline des Sentinelles", "carte du monde : vol non découvert proposé")
local inRoute = false
for _, it in ipairs(st2.route) do if it.fp then inRoute = true end end
check(inRoute and #st2.route == #st2.missing + 1, "le vol est ajouté au trajet")
mapNodes[1].isUndiscovered = false
fl = flights()
check(fl == "", "carte du monde : vol découvert, plus proposé")
C_TaxiMap = nil
taxi = { "Hurlevent, Forêt d'Elwynn", "Colline des Sentinelles, Marche de l'Ouest" }
scripts.OnEvent(nil, "TAXIMAP_OPENED")
fl = flights()
check(fl == "", "après la carte du maître de vol : toujours connu")
faction = "Horde"
fl = flights()
check(fl == "", "Horde : aucun vol proposé en Marche de l'Ouest (pas de maître de vol Horde)")
local horde = {}
for _, f in ipairs(ns.MissingFlights({ name = "Hillsbrad Foothills" }, 1)) do horde[#horde + 1] = f.name end
check(table.concat(horde, ",") == "Moulin-de-Tarren", "Horde, Hautebrande : Moulin-de-Tarren seulement, pas Austrivage")
faction = "Alliance"
local ally = {}
for _, f in ipairs(ns.MissingFlights({ name = "Hillsbrad Foothills" }, 1)) do ally[#ally + 1] = f.name end
check(table.concat(ally, ",") == "Austrivage", "Alliance, Hautebrande : Austrivage seulement")
local both = {}
for _, f in ipairs(ns.MissingFlights({ name = "Tanaris" }, 1)) do both[#both + 1] = f.name end
check(table.concat(both, ",") == "Gadgetzan", "vol neutre (Gadgetzan) proposé aux deux factions")
SlashCmdList.EXPLOREFOREVER("vols")
for _, i in ipairs({ 1, 2, 3, 4 }) do ns.SelectTab(i) end
check(true, "commande /explo vols et onglets avec vols sans erreur")

-- trajet sur la carte du monde
local route = ns.RouteForMap(2)
check(route and #route > 0, "trajet de la zone courante disponible pour la carte du monde")
ns.DrawMapPins()
local other = ns.RouteForMap(1)
local hasLakeshire = false
for _, it in ipairs(other or {}) do if it.fp and it.name == "Comté-du-Lac" then hasLakeshire = true end end
check(other and #other == 3 and hasLakeshire, "Carmines : 2 sous-zones + vol de Comté-du-Lac (Alliance), depuis le centre")
shownMap = 1; ns.DrawMapPins()
SlashCmdList.EXPLOREFOREVER("carte"); SlashCmdList.EXPLOREFOREVER("carte")
check(true, "repères dessinés sans erreur, commande /explo carte ok")

-- noms des vols : français, puis nom exact du jeu
local sh
for _, f in ipairs(ns.AllFlights()) do if f.zone == "Westfall" then sh = f end end
check(sh and sh.known and sh.name == "Colline des Sentinelles", "vol connu, affiché en français")
taxi = { "Hurlevent, Forêt d'Elwynn", "Colline des Sentinelles, Marche de l'Ouest", "Comté-du-Lac (version Forever), Les Carmines" }
scripts.OnEvent(nil, "TAXIMAP_OPENED")
local lk
for _, f in ipairs(ns.AllFlights()) do if f.zone == "Redridge Mountains" then lk = f end end
check(lk and lk.known and lk.name == "Comté-du-Lac (version Forever)", "nom exact appris depuis le jeu")
local allFl = ns.AllFlights()
check(#allFl > 20 and allFl[1].cont == "EK", "onglet Vols : liste complète, Royaumes de l'Est d'abord")
for _, f in ipairs(allFl) do
  if f.zone == "Hillsbrad Foothills" then check(f.name == "Austrivage", "Alliance : Austrivage, pas Moulin-de-Tarren") end
end

-- itinéraire optimisé
local plan = ns.PlanRoute("EK")
check(#plan.steps == 3, "itinéraire Royaumes de l'Est : 3 zones à faire")
check(plan.steps[1].zone == "Riverglades" or plan.steps[1].zone == "Westfall", "départ depuis la zone actuelle ou la plus proche")
local seen = {}
for _, s in ipairs(plan.steps) do seen[s.zone] = true; ns.HopsText(s.hops, function(z) return z end) end
check(seen["Westfall"] and seen["Redridge Mountains"] and seen["Riverglades"], "les trois zones sont dans l'itinéraire")
local kplan = ns.PlanRoute("K")
check(#kplan.steps == 0, "itinéraire Kalimdor : rien à faire dans ce test")
ExploreForeverDB.azView = "route"; ExploreForeverDB.azFilter = "EK"; ns.SelectTab(2)
ExploreForeverDB.azView = "zones"; ExploreForeverDB.azFilter = nil; ns.SelectTab(2)
ns.SelectTab(3)
check(true, "onglets Azeroth (zones, itinéraire, filtre) et Vols affichés sans erreur")

-- « Et ensuite ? » : Rives-Claires terminée, que faire ?
ACH[3].crit[2][2] = true          -- les deux critères de Rives-Claires sont faits
playerMap = 3
ns.Update(false)
local opts = ns.NextItems()
check(#opts >= 1 and opts[1].best and opts[1].step ~= "", "Rives-Claires finie : une option recommandée avec sa première étape")
local zonesOk = true
for _, o in ipairs(opts) do if o.zone == "Riverglades" then zonesOk = false end end
check(zonesOk, "la zone actuelle (terminée) n'est pas proposée")
print("    > " .. opts[1].name .. " : " .. opts[1].step .. " (~" .. opts[1].cost .. " min)")
ns.SelectTab(1); SlashCmdList.EXPLOREFOREVER("suite")
ns.ItemClick(opts[1], "LeftButton"); ns.ItemTooltip(nil, opts[1])
check(true, "panneau « Et ensuite ? » : affichage, clic et infobulle sans erreur")

-- notes de version
check(ns.CHANGELOG and #ns.CHANGELOG > 0, "notes de version chargées")
print("SMOKE OK")
