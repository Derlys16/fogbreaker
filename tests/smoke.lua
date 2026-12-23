-- Test de fumée : charge l'addon avec une fausse API WoW et vérifie le comportement de base.
-- Lancé par build.py (répertoire courant = racine du dépôt).
local ADDON_DIR = "Fogbreaker/"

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
    if (k == "SetText" or k == "AddLine") and CAPTURE then
      return function(_, txt) if type(txt) == "string" then CAPTURE[#CAPTURE + 1] = txt end return t end
    end
    return function() return t end
  end })
end
local scripts = {}
local eventHandlers = {}
function CreateFrame(kind, name, parent, template)
  local f = Dummy()
  rawset(f, "SetScript", function(self, ev, fn)
    if ev == "OnEvent" then
      eventHandlers[#eventHandlers + 1] = fn
      scripts.OnEvent = function(...) for _, h in ipairs(eventHandlers) do h(...) end end
    else
      scripts[ev] = fn
    end
  end)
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
GetLocale = function() return "frFR" end
C_AddOns = { GetAddOnMetadata = function() return "TEST" end }
Enum = { UIMapType = { Zone = 3 } }
UnitLevel = function() return 38 end
local faction = "Alliance"
UnitFactionGroup = function() return faction end
UnitName = function() return "Testeur" end
GetRealmName = function() return "Royaume" end
local taxi = {}
local clock = 1000
GetTime = function() return clock end
local onTaxi = false
UnitOnTaxi = function() return onTaxi end
local speed = 0
GetUnitSpeed = function() return speed end
IsSwimming = function() return false end
GetBindLocation = function() return "Comté-de-l'Or" end
GetUnitName = function() return "Testeur Complet" end
GetItemCooldown = function() return 0, 0 end
UnitClass = function() return "Guerrier", "WARRIOR" end
time = os.time
hooksecurefunc = function() end
local sentMsgs = {}
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end,
  SendAddonMessage = function(prefix, msg, kind, target) sentMsgs[#sentMsgs + 1] = { prefix = prefix, msg = msg, kind = kind, target = target } end }
JoinTemporaryChannel = function() end
GetChannelName = function(name) return 5, name end
CreateVector2D = function(x, y) return { x = x, y = y } end
local inCombat, dead = false, false
UnitAffectingCombat = function() return inCombat end
UnitIsDeadOrGhost = function() return dead end
local shownMap = 2
WorldMapFrame = Dummy()
rawset(WorldMapFrame, "GetMapID", function() return shownMap end)
rawset(WorldMapFrame, "ScrollContainer", Dummy())
rawset(WorldMapFrame.ScrollContainer, "Child", Dummy())
NumTaxiNodes = function() return #taxi end
TaxiNodeName = function(i) return taxi[i] end

local maps = { [1411] = "Durotar", [1] = "Les Carmines", [2] = "Marche de l'Ouest", [3] = "Rives-Claires", [4] = "Forêt d'Elwynn", [1418] = "Terres ingrates", [1434] = "Vallée de Strangleronce" }
local playerMap = 2
C_Map = {
  GetMapInfo = function(id) if maps[id] then return { name = maps[id], mapType = 3 } end end,
  GetBestMapForUnit = function() return playerMap end,
  GetPlayerMapPosition = function() return { GetXY = function() return ppx or 0.40, ppy or 0.65 end } end,
  -- monde : 1 unité de carte = 10 mètres
  GetWorldPosFromMapPos = function(_, v) return 0, { GetXY = function() return v.x * 1000, v.y * 1000 end } end,
}

-- Hauts faits : la Marche de l'Ouest (capture du joueur), les Carmines, Rives-Claires
local ACH = {
  { id = 101, name = "Exploration de la marche de l'Ouest", crit = {
    { "Colline des Sentinelles", true }, { "L'acre Mort", true }, { "La ferme des Molsen", false },
    { "Mine Veine-de-Jango", false }, { "Ruisselune", true }, { "Maison de Demont", false } } },
  { id = 102, name = "Exploration des Carmines", crit = { { "Canyons des Carmines", false }, { "Lac Placide", false } } },
  { id = 103, name = "Exploration des Rives-Claires", crit = { { "Collines hirsutes", false }, { "Zone inconnue", false } } },
  { id = 781, name = "Exploration de la vallée de Strangleronce", crit = { { "Campement Grom'gol", true, 1198 }, { "Ile aux jagueros", false, 1221 } } },
  { id = 765, name = "Exploration des Terres ingrates", crit = { { "Camp Boff", false, 1015 }, { "Goulet de la Bourrasque", false, 1024 },
    { "Site de fouilles de Martèlorteil", false, 1025 }, { "La Terrasse du Faiseur", false, 1026 } } },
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
  return c[1], 43, c[2], 0, 1, nil, nil, 0, "", c[3] or (id * 100 + i)
end

---------------------------------------------------------------- chargement
local ns = {}
for _, f in ipairs({ "Locale.lua", "Locale_enUS.lua", "Locale_deDE.lua", "Locale_esES.lua", "Data.lua", "CritData.lua", "Changelog.lua", "Changelog_enUS.lua", "Credits.lua", "Core.lua", "Travel.lua", "Share.lua", "Sync.lua", "Diag.lua", "Paths.lua", "Entries.lua", "Dangers.lua", "Arrow.lua", "Recap.lua", "UI.lua", "MapPins.lua" }) do
  local chunk = assert(loadfile(ADDON_DIR .. f))
  chunk("Fogbreaker", ns)
  -- texte traduit au chargement, avant que la langue choisie soit connue : il resterait dans la
  -- langue du jeu. Seul ns.TS (réappliqué au changement de langue) y a droit.
  if f == "Locale.lua" then
    local realT = ns.T
    ns.__loadT = {}
    ns.T = function(str, ...)
      local info = debug.getinfo(2, "Sl")
      if not (info.short_src or ""):find("Locale.lua", 1, true) then
        ns.__loadT[#ns.__loadT + 1] = (info.short_src or "?") .. ":" .. (info.currentline or 0) .. " " .. tostring(str)
      end
      return realT(str, ...)
    end
    ns.__realT = realT
  end
end
ns.T = ns.__realT
local earlyT = ns.__loadT
FogbreakerDB = nil
scripts.OnEvent(nil, "ADDON_LOADED", "Fogbreaker")
scripts.OnEvent(nil, "PLAYER_LOGIN")

local function check(cond, msg) if not cond then error("ÉCHEC : " .. msg, 2) end print("  ok  " .. msg) end
check(#earlyT == 0, "aucun texte traduit avant le choix de langue (sinon il resterait dans la langue du jeu)" .. (#earlyT > 0 and (" : " .. table.concat(earlyT, " ; ")) or ""))

check(#ns.achs == 5, "5 hauts faits d'exploration détectés")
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
for _, i in ipairs({ 1, 2, 3, 4, 5, 6 }) do ns.SelectTab(i) end
check(true, "les quatre onglets s'affichent sans erreur")
for _, c in ipairs({ "", "go", "stop", "auto", "tout", "notes", "version", "aide", "ici 1", "oubli 1", "minimap" }) do
  SlashCmdList.FOGBREAKER(c)
end
check(true, "toutes les commandes s'exécutent sans erreur")

-- défis d'Héritage et conseils
local rows, ex = ns.AllProgress()
check(ex.points == 0 and ex.EK == 0, "0 point d'Héritage, 0 zone terminée")
local hereInfo = ns.ZONE_INFO[ns.CurrentDataZone() or ""]
check(hereInfo and ex.focus == hereInfo[1], "continent à privilégier : celui où tu es (" .. tostring(ex.focus) .. ")")
-- un seul point d'Héritage, pour les 43 zones
do
  local saveCT = ns.CONTINENT_TOTAL
  ns.CONTINENT_TOTAL = { EK = 0, K = 20 }; ns.Invalidate()
  local _, e1 = ns.AllProgress()
  check(e1.EKdone and e1.points == 0 and e1.focus == "K", "un continent fini ne rapporte rien seul ; on passe à l'autre")
  ns.CONTINENT_TOTAL = { EK = 0, K = 0 }; ns.Invalidate()
  local _, e2 = ns.AllProgress()
  check(e2.points == 1, "les deux continents finis : le point d'Héritage")
  ns.CONTINENT_TOTAL = saveCT; ns.Invalidate()
end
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
check(#unsureList == 1 and unsureList[1].unsure, "/fog vols le liste quand même, marqué (?)")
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
SlashCmdList.FOGBREAKER("vols")
for _, i in ipairs({ 1, 2, 3, 4, 5, 6 }) do ns.SelectTab(i) end
check(true, "commande /fog vols et onglets avec vols sans erreur")

-- trajet sur la carte du monde
local route = ns.RouteForMap(2)
check(route and #route > 0, "trajet de la zone courante disponible pour la carte du monde")
ns.DrawMapPins()
local other = ns.RouteForMap(1)
local hasLakeshire = false
for _, it in ipairs(other or {}) do if it.fp and it.name == "Comté-du-Lac" then hasLakeshire = true end end
check(other and #other == 3 and hasLakeshire, "Carmines : 2 sous-zones + vol de Comté-du-Lac (Alliance), depuis le centre")
shownMap = 1; ns.DrawMapPins()
SlashCmdList.FOGBREAKER("carte"); SlashCmdList.FOGBREAKER("carte")
check(true, "repères dessinés sans erreur, commande /fog carte ok")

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
check(#plan.steps >= 4, "itinéraire Royaumes de l'Est : zones à faire")
check(plan.steps[1].zone == "Riverglades" or plan.steps[1].zone == "Westfall", "départ depuis la zone actuelle ou la plus proche")
local seen = {}
for _, s in ipairs(plan.steps) do seen[s.zone] = true; ns.HopsText(s.hops, function(z) return z end) end
check(seen["Westfall"] and seen["Redridge Mountains"] and seen["Riverglades"], "les trois zones sont dans l'itinéraire")
local kplan = ns.PlanRoute("K")
check(#kplan.steps == 0, "itinéraire Kalimdor : rien à faire dans ce test")
FogbreakerDB.azView = "route"; FogbreakerDB.azFilter = "EK"; ns.SelectTab(2)
FogbreakerDB.azView = "zones"; FogbreakerDB.azFilter = nil; ns.SelectTab(2)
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
ns.SelectTab(1); SlashCmdList.FOGBREAKER("suite")
ns.ItemClick(opts[1], "LeftButton"); ns.ItemTooltip(nil, opts[1])
check(true, "panneau « Et ensuite ? » : affichage, clic et infobulle sans erreur")
-- choix libre de la destination
local dests = ns.DestinationItems()
check(#dests >= #opts, "choix libre : au moins autant de destinations que de suggestions (" .. #dests .. ")")
local sorted = true
for k = 2, #dests do if dests[k].cost < dests[k - 1].cost then sorted = false end end
check(sorted, "choix libre : de la plus proche à la plus lointaine")
local last = dests[#dests]
ns.ItemClick(last, "LeftButton")
check(ns.travelGoal and ns.travelGoal.zone == last.zone, "choix libre : la zone choisie devient la destination")
ns.OpenPicker(); ns.SelectTab(1); ns.ItemTooltip(nil, last)
check(true, "liste des destinations : affichage sans erreur")
ns.ClosePicker(); FogbreakerDB.showDone = true; ns.SelectTab(1); FogbreakerDB.showDone = nil; ns.SelectTab(1)
check(true, "sous-zones explorées : dépliées et repliées sans erreur")
ns.travelGoal = nil

-- 6. 2-opt : un trajet qui se croise est démêlé
local pts = { { x = 10, y = 10 }, { x = 90, y = 90 }, { x = 90, y = 10 }, { x = 10, y = 90 } }
local function len(r, sx, sy) local L, cx, cy = 0, sx, sy for _, p in ipairs(r) do L = L + math.sqrt((p.x - cx) ^ 2 + (p.y - cy) ^ 2); cx, cy = p.x, p.y end return L end
local before = len(pts, 0, 0)
ns.TwoOpt(pts, 0, 0)
check(len(pts, 0, 0) < before, string.format("2-opt : trajet raccourci (%.0f -> %.0f)", before, len(pts, 0, 0)))

-- 1. relevé automatique (la découverte des Collines hirsutes a eu lieu plus haut, joueur en 40, 65)
local rec = FogbreakerDB.pos[10301]
check(rec and rec.src == "auto" and rec.x == 40 and rec.y == 65, "position relevée automatiquement à la découverte")

-- 3. fiabilité
playerMap = 1
local stR = ns.ZoneState()
local canyon
for _, it in ipairs(stR.missing) do if it.name == "Canyons des Carmines" then canyon = it end end
check(canyon and canyon.src == "verified", "Canyons des Carmines : position marquée vérifiée")
playerMap = 2
local stW = ns.ZoneState()
check(stW.missing[1].src == "estimate", "Marche de l'Ouest : positions marquées estimées (Classic)")

-- 2. export / import
local text, nExp = ns.ExportText()
check(text:find("^FOGBREAKER 1") and text:find("P;10301;", 1, true), "export : texte avec la position relevée")
FogbreakerDB.pos = { [10302] = { m = 3, x = 1, y = 1, src = "manual" } }
local np = ns.ImportText(text .. "\nP;10302;Riverglades;3;99;99;auto;Zone inconnue")
check(FogbreakerDB.pos[10301].src == "import", "import : position ajoutée, marquée importée")
check(FogbreakerDB.pos[10302].x == 1, "import : ta propre correction n'est pas écrasée")
check(ns.ImportText("n'importe quoi") == nil, "import : texte invalide refusé")
ns.ShowShare("export"); ns.ShowShare("import")

-- 5. pierre de foyer
local hs = ns.Hearth()
check(hs and hs.zone == "Elwynn Forest" and hs.ready, "pierre de foyer : auberge à Comté-de-l'Or (Forêt d'Elwynn), prête")

-- 4. temps mesurés (vol) et vitesse
clock = 2000; onTaxi = true; ns.OnTaxiStart()
playerMap = 1; clock = 2120; onTaxi = false; ns.OnTaxiEnd()
check(ns.MeasuredFly("Westfall", "Redridge Mountains") and math.abs(ns.MeasuredFly("Westfall", "Redridge Mountains") - 2) < 0.01,
  "vol chronométré : Marche de l'Ouest > Carmines en 2 min")
check(ns.SpeedFactor() == 1, "vitesse : à pied (guerrier niveau 38, aucune mesure)")
speed = 11.2
for _ = 1, 5 do ns.SampleSpeed() end
local f, lbl = ns.SpeedFactor()
check(math.abs(f - 1.6) < 0.01, "vitesse mesurée : monture +60 % (" .. lbl .. ")")
speed = 21; ns.SampleSpeed()
check(math.abs(ns.SpeedFactor() - 1.6) < 0.01, "un Sprint ponctuel ne fausse pas la vitesse")

-- passage à pied appris
FogbreakerDB.passes = { ["Riverglades>Badlands"] = { m = 3, x = 12, y = 34 } }
local wd = ns.WalkDepart("Riverglades", "Badlands", 3)
check(wd and wd.learned and wd.x == 12, "sortie à pied : passage appris utilisé pour le marqueur")

-- 7. personnages
ns.SaveChar()
local chars = ns.Chars()
check(#chars == 1 and chars[1].name == "Testeur" and chars[1].class == "WARRIOR", "tableau de bord : personnage enregistré")

-- 8. session
local p30 = ns.PlanRoute("EK", 1)
check(p30.cut == 1, "session très courte : coupée dès la première zone")
local pAll = ns.PlanRoute("EK")
check(pAll.cut == nil and #pAll.steps >= 1, "sans limite : itinéraire complet")
for _, v in ipairs({ "zones", "route", "chars" }) do FogbreakerDB.azView = v; FogbreakerDB.session = 30; ns.SelectTab(2) end
ns.SelectTab(1); ns.SelectTab(4)
check(true, "vues Zones / Itinéraire (session) / Persos et partage affichés sans erreur")

-- clic droit : imposer le prochain point à visiter
playerMap = 1
ACH[2].crit[1][2] = false
ns.Update(false)
local optimized = {}
for i, it in ipairs(ns.state.route) do optimized[i] = it.name end
local lastIt = ns.state.route[#ns.state.route]
local lastName = lastIt.name
ns.ItemClick(lastIt, "RightButton")
ns.Update(false)
check(ns.state.route[1].name == lastName and ns.state.route[1].forced, "clic droit : " .. lastName .. " devient le prochain point")
check(#ns.state.route == #optimized, "le reste du trajet est conservé (recalculé depuis ce point)")
ns.ItemTooltip(nil, ns.state.route[1])
ns.DrawMapPins()
ns.SelectTab(1)
ns.ItemClick(ns.state.route[1], "RightButton")
ns.Update(false)
check(ns.state.route[1].name == optimized[1] and not FogbreakerDB.nextKey, "second clic droit : retour au trajet optimisé")
-- le point imposé est oublié une fois découvert
local forcedIt = ns.state.route[#ns.state.route]
ns.SetNext(forcedIt)
for _, c in ipairs(ACH[2].crit) do if c[1] == forcedIt.name then c[2] = true end end
ns.Update(false)
check(not FogbreakerDB.nextKey, "point imposé découvert : l'optimisation reprend la main")
for _, c in ipairs(ACH[2].crit) do c[2] = false end
ns.Update(false)
check(not FogbreakerDB.flags, "anciens signalements supprimés")

-- positions exactes par critère (guide Forever)
playerMap = 1418
ns.Update(false)
local byName = {}
for _, it in ipairs(ns.state.missing) do byName[it.name] = it; it.x, it.y = it.cx or it.x, it.cy or it.y end   -- centres (avant points d'entrée)
check(byName["Camp Boff"].x == 61.8 and byName["Camp Boff"].y == 70 and byName["Camp Boff"].src == "guide", "Camp Boff : position exacte 61.8, 70 (guide)")
check(byName["Goulet de la Bourrasque"].x == 65.8, "nom français inconnu de la base, position trouvée par l'ID du critère")
check(byName["La Terrasse du Faiseur"].x == 47.1 and byName["Site de fouilles de Martèlorteil"].x == 53.8, "Terrasse du Faiseur et Martèlorteil placés")
check(ns.XY(61.8, 70) == "61.8, 70", "affichage lisible des coordonnées")

-- relief appris : trajets réels entre deux découvertes, avec filtres
ACH[5].crit[1][2] = false; ACH[5].crit[2][2] = false; ACH[5].crit[3][2] = false
playerMap = 1418
FogbreakerDB.legs, FogbreakerDB.rugged = nil, nil
local function at(x, y) ppx, ppy = x / 100, y / 100 end
local function walk(x1, y1, x2, y2)       -- pas de 4 unités (40 m) par seconde
  local d = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
  local n = math.max(1, math.ceil(d / 4))
  for k = 1, n do at(x1 + (x2 - x1) * k / n, y1 + (y2 - y1) * k / n); ns.TrailTick() end
end
local function discover(idx) ACH[5].crit[idx][2] = true; ns.Update(false) end
at(61.8, 70); ns.Update(false); ns.TrailTick()
discover(1)                                  -- Camp Boff : point de départ
for _ = 1, 30 do ns.TrailTick() end          -- 30 s immobile (AFK, repas) : rien ne s'ajoute
walk(61.8, 70, 80, 50); walk(80, 50, 65.8, 35.8)
discover(2)                                  -- Goulet de la Bourrasque
local straight = math.sqrt((65.8 - 61.8) ^ 2 + (35.8 - 70) ^ 2)
local real = math.sqrt((80 - 61.8) ^ 2 + (50 - 70) ^ 2) + math.sqrt((65.8 - 80) ^ 2 + (35.8 - 50) ^ 2)
local r, kind = ns.Ratio("Badlands", 1015, 1024)
check(kind == "pair" and math.abs(r - real / straight) < 0.02, string.format("trajet propre : détour appris ×%.2f (attendu ×%.2f), arrêts ignorés", r, real / straight))
check(select(2, ns.Ratio("Badlands")) == "zone", "relief moyen de la zone appris")
-- en combat : écarté
inCombat = true; walk(65.8, 35.8, 53.8, 31.8); inCombat = false
discover(3)
check(FogbreakerDB.rugged["Badlands"].n == 1, "trajet fait en combat : écarté")
-- téléportation : écartée
ACH[5].crit[4][2] = false
at(53.8, 31.8); ns.TrailTick(); at(5, 90); ns.TrailTick(); walk(5, 90, 47.1, 13.7)
discover(4)
check(FogbreakerDB.rugged["Badlands"].n == 1, "trajet avec téléportation : écarté")
-- l'ordre utilise le coût appris
FogbreakerDB.legs[ns.LegKey("a", "b")] = { sum = 10, n = 1 }
local A, B, C = { key = "a", x = 10, y = 10 }, { key = "b", x = 20, y = 10 }, { key = "c", x = 30, y = 10 }
local cost = function(p, q) return math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) * ns.Ratio("Z", p.key, q.key) end
check(cost(A, B) == 100, "coût entre deux sous-zones séparées par un obstacle : ×10")
local exp2 = ns.ExportText()
check(exp2:find("\nL;", 1, true) and exp2:find("\nR;Badlands;", 1, true), "export : relief appris inclus")
ns.SelectTab(1)

-- raccourci en vol dans la zone : Grom'gol > Baie-du-Butin pour l'île aux Jagueros
do
  local oldW = C_Map.GetWorldPosFromMapPos
  C_Map.GetWorldPosFromMapPos = function(m, v) return 0, { GetXY = function() return v.x * 3900, v.y * 3900 end } end  -- 39 m par unité, comme Strangleronce
  faction = "Horde"
  FogbreakerDB.fp = nil
  taxi = { "Camp de base de Grom'gol, Vallée de Strangleronce", "Baie-du-Butin, Vallée de Strangleronce" }
  scripts.OnEvent(nil, "TAXIMAP_OPENED")
  playerMap = 1434; ppx, ppy = 0.319, 0.286
  ns.Update(false)
  local hop = ns.state.route[1]
  check(hop and hop.hop and hop.arrName == "Baie-du-Butin" and hop.depName:find("Grom'gol", 1, true), "Strangleronce : « Vol vers Baie-du-Butin » proposé en premier")
  check(ns.state.route[2].name == "Ile aux jagueros" and ns.state.route[2].index == 1, "puis l'île aux Jagueros, toujours numérotée 1")
  check(hop.walkMin - hop.flyMin > 0.8, string.format("marge nette : vol ~%.1f min contre ~%.1f min à pied", hop.flyMin, hop.walkMin))
  ns.ItemTooltip(nil, hop); ns.ItemClick(hop, "LeftButton"); ns.DrawMapPins(); ns.SelectTab(1)
  -- arrivé à Baie-du-Butin : plus de raccourci
  ppx, ppy = 0.27, 0.77
  ns.Update(false)
  check(not ns.state.route[1].hop, "une fois à Baie-du-Butin : plus de vol proposé")
  -- trajet court : pas de vol
  ppx, ppy = 0.38, 0.75
  ns.Update(false)
  check(not ns.state.route[1].hop, "destination proche : pas de vol proposé")
  check(ns.hopReason and ns.hopReason:find("pas assez de gain", 1, true), "diagnostic : raison expliquée (" .. tostring(ns.hopReason) .. ")")
  SlashCmdList.FOGBREAKER("pourquoi")
  FogbreakerDB.fp = nil; ns.Update(false)
  check(ns.hopReason and ns.hopReason:find("Ouvre la carte d'un maître de vol", 1, true), "diagnostic : vols non synchronisés détectés")
  -- Strangleronce > Tanaris : bateau jusqu'à Cabestan puis vol, pas « saute du bateau vers Durotar » puis vol
  local oldKnown = ns.FPKnown
  local KN = { ["Orgrimmar"] = true, ["Ratchet"] = true, ["Gadgetzan"] = true, ["Booty Bay"] = true, ["Grom'gol"] = true }
  ns.FPKnown = function(f) return KN[f[1]] or false end
  playerMap = 1434; ppx, ppy = 0.319, 0.286; ns.Invalidate(); ns.Update(false)
  local h1, hs = ns.FirstHopTo("Tanaris")
  local kinds = {}
  for _, h in ipairs(hs or {}) do kinds[#kinds + 1] = h.kind .. ">" .. h.to end
  local learned = false
  for _, h in ipairs(hs or {}) do if h.kind == "learned" then learned = true end end
  check(h1 and (h1.kind == "boat" or h1.kind == "zep") and not learned and hs[#hs].kind == "fly",
    "Strangleronce > Tanaris : un transport puis le vol, sans saut du bateau (" .. table.concat(kinds, ", ") .. ")")
  local hd = ns.FirstHopTo("Durotar")
  check(hd and hd.kind ~= "learned", "Strangleronce > Durotar : plus de saut du bateau (" .. tostring(hd and hd.kind) .. ")")
  -- même avec ton propre saut appris vers Durotar : vers Féralas, zeppelin puis vol d'Orgrimmar
  KN["Camp Mojache"] = true
  FogbreakerDB.shortcuts = { ["Stranglethorn Vale>Durotar"] = { sum = 5.35, n = 1, m = 1434, x = 26, y = 73 } }
  ns.Invalidate()
  local _, hf = ns.FirstHopTo("Feralas")
  local kf = {}
  for _, h in ipairs(hf or {}) do kf[#kf + 1] = h.kind .. ">" .. h.to end
  check(hf and hf[1].kind == "zep" and hf[#hf].kind == "fly" and #hf == 2,
    "Strangleronce > Féralas : zeppelin pour Orgrimmar puis vol (" .. table.concat(kf, ", ") .. ")")
  -- flèche bloquée sur une destination abandonnée
  ns.Update(false)
  ns.SetDestination("Feralas", "Féralas")
  check(ns.travelGoal and ns.travelGoal.path and ns.travelGoal.path["Durotar"], "destination : les zones du trajet prévu sont retenues")
  playerMap = 1418; ns.Update(false)
  check(ns.travelGoal == nil, "parti dans une zone hors du trajet : destination abandonnée, la flèche reprend la zone")
  playerMap = 1434; ns.Update(false)
  ns.SetDestination("Feralas", "Féralas")
  for _ = 1, 3 do ns.Fire("DISCOVERY", {}, ns.state) end
  check(ns.travelGoal == nil, "trois découvertes en route : tu explores, destination abandonnée")
  ns.SetDestination("Feralas", "Féralas")
  local gi = ns.GoalTarget()
  ns.ItemClick(gi, "RightButton")
  check(ns.travelGoal == nil, "clic droit sur la destination : annulée")
  ns.SetDestination("Feralas", "Féralas"); SlashCmdList.FOGBREAKER("stop")
  check(ns.travelGoal == nil, "/fog stop annule aussi la destination")
  -- évènement de zone manqué : le relevé régulier remet l'état à jour
  playerMap = 1418; ns.Tick()
  check(ns.state.mapID == 1418, "état périmé (zone changée sans évènement) : refait par le relevé régulier")
  playerMap = 1434; ns.Update(false)
  -- erreur pendant la mise à jour : signalée, pas d'état figé ni d'erreur propagée
  local oldZS = ns.ZoneState
  ns.ZoneState = function() error("panne simulée") end
  local okU = pcall(ns.Update, false)
  ns.ZoneState = oldZS
  check(okU and ns.lastError and ns.lastError:find("panne simulée", 1, true), "erreur de mise à jour : signalée sans tout bloquer")
  ns.Update(false)
  ns.DumpArrow()
  check(true, "/fog diag fleche sans erreur")
  ns.SetDestination("Tanaris", "Tanaris"); local ga = ns.GoalTarget()
  ns.SetDestination("Feralas", "Féralas"); local gb = ns.GoalTarget()
  check(ga and gb and ga.name == "Tanaris" and gb.name == "Féralas", "changer de destination se voit tout de suite (cadre réduit, flèche)")
  ns.travelGoal = nil
  check(ns.FirstHopTo("Durotar").kind == "zep", "depuis Grom'gol, pour Durotar : le zeppelin juste à côté")
  ppx, ppy = 0.26, 0.73; ns.Invalidate()
  local scs = ns.Shortcuts()
  check(scs["Stranglethorn Vale>Durotar"] and scs["Stranglethorn Vale>Durotar"].own and scs["Stranglethorn Vale>Durotar#2"],
    "même paire de zones, deux départs (ton saut du quai, le zeppelin de la tour) : les deux sont gardés")
  ppx, ppy = 0.319, 0.286
  FogbreakerDB.shortcuts = nil
  -- pierre de foyer à Grom'gol, joueur dans les Terres ingrates : foyer, zeppelin (à côté de l'auberge), vol
  local oldBind = GetBindLocation
  GetBindLocation = function() return "Camp de base de Grom'gol" end
  local hh = ns.Hearth()
  check(hh and hh.zone == "Stranglethorn Vale" and hh.x, "auberge de Grom'gol : zone et position connues")
  playerMap = 1418; ppx, ppy = 0.50, 0.50; ns.Invalidate()
  local _, hg = ns.FirstHopTo("Feralas")
  local kg = {}
  for _, h in ipairs(hg or {}) do kg[#kg + 1] = h.kind .. ">" .. h.to end
  check(hg and hg[1].kind == "hearth" and hg[2] and hg[2].kind == "zep",
    "Terres ingrates > Féralas : foyer, zeppelin d'Orgrimmar, vol (" .. table.concat(kg, ", ") .. ")")
  GetBindLocation = oldBind; playerMap = 1434; ppx, ppy = 0.319, 0.286
  ns.FPKnown = oldKnown; ns.Invalidate()
  C_Map.GetWorldPosFromMapPos = oldW
  faction = "Alliance"
end

-- partage automatique entre joueurs
do
  playerMap = 3; ppx, ppy = 0.40, 0.65
  ACH[3].crit[2][2] = false                       -- « Zone inconnue » de Rives-Claires : sans position
  FogbreakerDB.pos[10302] = nil
  local function zoneInconnue()
    ns.Update(false)
    for _, it in ipairs(ns.state.missing) do if it.name == "Zone inconnue" then return it end end
  end
  check(not zoneInconnue().x, "sans partage : position inconnue")
  ns.Receive("P,10302,50.0,40.0", "Aria-Royaume")
  local z1 = zoneInconnue()
  check(z1.x == 50 and z1.netCount == 1 and math.abs(z1.netConf - 0.5) < 1e-9, "un seul joueur, rien de mieux : position utilisée (confiance 50 %)")
  ns.Receive("P,10302,51.0,41.0", "Bram-Royaume")
  check(math.abs(zoneInconnue().netConf - 0.75) < 1e-9, "deux joueurs d'accord : confiance 75 %")
  ns.Receive("P,10302,10.0,90.0", "Troll-Royaume")   -- donnée fantaisiste
  check(zoneInconnue().x == 50.5 and zoneInconnue().netCount == 2, "le fantaisiste, seul de son côté, ne l'emporte pas")
  ns.Receive("P,10302,50.5,40.5", "Cyra-Royaume")
  local z = zoneInconnue()
  check(z.x == 50.5 and z.y == 40.5 and z.src == "network" and z.netCount == 3, "3 joueurs d'accord : position retenue (médiane 50.5, 40.5), le fantaisiste est ignoré")
  ns.Receive("P,10302,99,99", "Testeur-Royaume"); ns.Receive("P,10302,99,99", "Testeur")
  check(zoneInconnue().x == 50.5, "ses propres messages sont ignorés")
  ns.Receive("P,10302,500,40;P,,1,1;X,coucou;L,a~b,99", "Dana-Royaume")
  check(zoneInconnue().x == 50.5, "données invalides rejetées (hors carte, champ vide, type inconnu, ratio absurde)")
  local stored = FogbreakerDB.net.P[10302]
  local anyName = false
  for k in pairs(stored) do if k:find("Aria") then anyName = true end end
  check(not anyName, "aucun nom de joueur conservé (empreintes seulement)")
  -- les signalements des anciennes versions (E) sont ignorés ; le guide n'est pas écrasé par le réseau
  playerMap = 1418
  for _, who in ipairs({ "A-R", "B-R", "C-R" }) do ns.Receive("E,1015,61.8,70.0", who) end
  check(not FogbreakerDB.net.E, "anciens signalements reçus ignorés")
  -- crédit des joueurs : ton jeu vérifie leurs données
  FogbreakerDB.rep = nil
  ns.Receive("P,10399,20.0,20.0", "Bon-R"); ns.Receive("P,10399,80.0,80.0", "Faux-R")
  local who = {}
  for h, v in pairs(FogbreakerDB.net.P[10399]) do who[v.x] = h end
  ns.VerifyPosition(10399, 20.4, 19.6, 1418)
  check(ns.SenderWeight(who[20]) > 0.5 and ns.SenderWeight(who[80]) < 0.5, "découverte vérifiée : le bon joueur gagne du crédit, le mauvais en perd")
  ns.VerifyPosition(10399, 20, 20, 1418)
  check(math.abs(ns.SenderWeight(who[20]) - 0.75) < 1e-9, "deux vérifications justes : crédit 75 %, ses données seules suffisent au relais")
  ns.VerifyPosition(10399, 20, 20, 1418)
  check(ns.SenderWeight(who[80]) == 0, "trois erreurs sans rien de juste : joueur écarté")
  ns.Receive("P,10398,70.0,70.0", "Faux-R")
  check(ns.NetPosition(10398) == nil, "un joueur écarté n'est plus écouté")
  ns.Receive("W,Elwynn>Westfall,1429,31.0,80.0", "P1-R"); ns.Receive("W,Elwynn>Westfall,1429,60.0,20.0", "P2-R")
  local pw = {}
  for h, v in pairs(FogbreakerDB.net.W["Elwynn>Westfall"]) do pw[v.x] = h end
  ns.VerifyPass("Elwynn>Westfall", 31.2, 80.4, 1429)
  check(ns.SenderWeight(pw[31]) > 0.5 and ns.SenderWeight(pw[60]) < 0.5, "passage franchi : le bon relevé est crédité, le faux pénalisé")
  check(ns.NetStatus().trusted == 1 and ns.NetStatus().banned == 2, "statut : 1 joueur fiable, 2 écartés")
  FogbreakerDB.rep = nil
  ACH[5].crit[1][2] = false
  FogbreakerDB.pos[1015] = nil              -- joueur qui n'y est jamais allé
  for _, who in ipairs({ "A-R", "B-R", "C-R" }) do ns.Receive("P,1015,63.0,68.0", who) end
  ns.Update(false)
  local boff
  for _, it in ipairs(ns.state.route) do if it.name == "Camp Boff" then boff = it end end
  check(boff.src == "guide" and (boff.cx or boff.x) == 61.8, "position du guide conservée face au réseau")
  -- relief et passages partagés
  for _, who in ipairs({ "A-R", "B-R", "C-R" }) do ns.Receive("R,Searing Gorge,1.5", who) end
  check(math.abs(select(1, ns.Ratio("Searing Gorge")) - 1.5) < 0.01, "relief d'une zone appris par le partage")
  for _, who in ipairs({ "A-R", "B-R" }) do ns.Receive("W,Badlands>Loch Modan,1418,40.0,10.0", who) end
  local wp = ns.WalkDepart("Badlands", "Loch Modan", 1418)
  check(wp and wp.x == 40, "passage entre zones appris par le partage")
  -- envoi
  sentMsgs = {}
  ns.SyncSend()
  check(#sentMsgs == 1 and sentMsgs[1].kind == "CHANNEL" and #sentMsgs[1].msg <= 240 and sentMsgs[1].msg:find("P,", 1, true), "envoi : un paquet de moins de 240 octets sur le canal")
  ns.SetShare(false); sentMsgs = {}; ns.SyncSend()
  check(#sentMsgs == 0 and not ns.NetPosition(10302), "partage désactivé : rien n'est envoyé ni utilisé")
  ns.SetShare(true)
  SlashCmdList.FOGBREAKER("partage"); ns.SelectTab(4)
end

-- noms de vols réels de Forever, et repli par la zone
do
  FogbreakerDB.fp = nil
  faction = "Horde"
  taxi = { "Corniches des flammes, Steppes ardentes" }
  scripts.OnEvent(nil, "TAXIMAP_OPENED")
  local flame
  for _, f in ipairs(ns.AllFlights()) do if f.zone == "Burning Steppes" then flame = f end end
  check(flame and flame.known and flame.name == "Corniches des flammes", "« Corniches des flammes » reconnu comme connu (nom officiel de Forever)")
  faction = "Alliance"
  FogbreakerDB.fp = nil
  taxi = { "Un nom que la base ignore, Les Carmines", "Inconnu, Zone fictive", "Générique, cible monde", "zzOLD Bolder'ok, Riverglades", "Reflet-de-Lune" }
  scripts.OnEvent(nil, "TAXIMAP_OPENED")
  local lake
  for _, f in ipairs(ns.AllFlights()) do if f.zone == "Redridge Mountains" then lake = f end end
  check(lake and lake.known, "repli par la zone : seul vol Alliance des Carmines, reconnu malgré un nom inconnu")
  local un = ns.UnmatchedFlights()
  check(#un == 1 and un[1] == "Inconnu, Zone fictive", "vols non reconnus : nom exact ; nœuds techniques (Générique, zzOLD) ignorés")
  local moon
  for _, f in ipairs(ns.AllFlights()) do if f.zone == "Moonglade" then moon = f end end
  check(moon and moon.known, "« Reflet-de-Lune » reconnu comme le vol de Havrenuit")
  FogbreakerDB.mapFlights = true; ns.DrawMapPins(); ns.SelectTab(3)
  check(true, "vols sur la carte et onglet Vols affichés sans erreur")
  FogbreakerDB.mapFlights = false
end

-- langue : détection, choix retenu, textes en anglais
do
  check(ns.lang == "fr", "client en français : interface en français par défaut")
  ns.SetLang("en")
  check(ns.T("Vols") == "Flights" and ns.T("%d min", 5) == "5 min", "anglais : textes traduits")
  local enRows = {}
  for _, r in ipairs((ns.AllProgress())) do enRows[r.name] = true end
  check(enRows["Riverglades"] and not enRows["Rives-Claires"], "anglais sur client français : noms de zones en anglais (base)")
  playerMap = 2; ns.Update(false)
  local enSub
  for _, it in ipairs(ns.state.missing) do if it.gameName and it.name ~= it.gameName then enSub = it end end
  for _, it in ipairs(ns.state.done) do if it.gameName and it.name ~= it.gameName then enSub = it end end
  check(enSub, "anglais sur client français : sous-zones en anglais (" .. tostring(enSub and (enSub.gameName .. " > " .. enSub.name)) .. ")")
  -- tout afficher en anglais et chercher les textes restés en français
  CAPTURE = {}
  local oldChat = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) CAPTURE[#CAPTURE + 1] = m end
  for _, i in ipairs({ 1, 2, 3, 4, 5, 6 }) do ns.SelectTab(i) end
  SlashCmdList.FOGBREAKER("aide"); SlashCmdList.FOGBREAKER("diag")
  for _, pm in ipairs({ 1, 3, 1418 }) do
    playerMap = pm; ns.Update(false); ns.SelectTab(1)
    for _, it in ipairs(ns.state.route or {}) do ns.ItemTooltip(nil, it) end
    for _, it in ipairs(ns.state.done or {}) do ns.ItemTooltip(nil, it) end
    for _, it in ipairs(ns.NextItems()) do ns.ItemTooltip(nil, it) end
    ns.OpenPicker(); ns.ClosePicker()
    FogbreakerDB.showDone = true; ns.SelectTab(1); FogbreakerDB.showDone = nil
    for _, i in ipairs({ 2, 3, 4 }) do ns.SelectTab(i) end
    ns.RefreshAll(); ns.DrawMapPins()
  end
  DEFAULT_CHAT_FRAME.AddMessage = oldChat
  local names = {}
  for _, a in ipairs(ACH) do for _, c in ipairs(a.crit) do names[#names + 1] = c[1] end end
  for _, m in pairs(maps) do names[#names + 1] = m end
  names[#names + 1] = GetBindLocation()
  for _, c in ipairs(ns.CREDITS or {}) do names[#names + 1] = c.name end   -- noms propres, pas du français
  local french = {}
  for _, txt in ipairs(CAPTURE) do
    local plain = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
    for _, nm in ipairs(names) do plain = plain:gsub(nm:gsub("%p", "%%%0"), "") end
    local low = " " .. plain:lower() .. " "
    local accent = false
    for _, ch in ipairs({ "é", "è", "ê", "à", "ù", "ç", "ô", "û" }) do if low:find(ch, 1, true) then accent = true end end
    if accent or low:find("%f[%a]le%f[%A]") or low:find("%f[%a]les%f[%A]") or low:find("%f[%a]des%f[%A]")
      or low:find("%f[%a]une%f[%A]") or low:find("%f[%a]pour%f[%A]") or low:find("%f[%a]vers%f[%A]") or low:find("%f[%a]sur%f[%A]")
      or low:find("%f[%a]dans%f[%A]") or low:find("%f[%a]tu%f[%A]") or low:find("%f[%a]et%f[%A]") then
      french[#french + 1] = plain
    end
  end
  CAPTURE = nil
  check(#french == 0, "anglais : aucun texte resté en français dans les onglets, infobulles, cadre réduit et messages"
    .. (#french > 0 and (" : " .. table.concat(french, " | ")) or ""))
  playerMap = 3; ns.Update(false)
  local o = ns.NextItems()
  check(o[1] and not o[1].step:find("pied", 1, true), "anglais : étape « Et ensuite ? » en anglais (" .. tostring(o[1] and o[1].step) .. ")")
  check(FogbreakerDB.lang == "en", "choix de langue retenu")
  FogbreakerDB.lang = nil
  GetLocale = function() return "enUS" end
  ns.ApplyLang()
  check(ns.lang == "en", "sans choix, client anglais : interface en anglais")
  GetLocale = function() return "frFR" end
  ns.SetLang("fr")
  check(ns.T("Vols") == "Vols", "retour au français")
  local probs = ns.PrintDiagnostic(true)
  check(type(probs) == "number", "autodiagnostic exécuté (" .. probs .. " problème(s) dans la fausse API)")
end

-- raccourcis appris : Strangleronce > Durotar par le bateau puis à la nage
do
  FogbreakerDB.shortcuts = nil
  local shortcut = ns.Shortcuts()["Stranglethorn Vale>Durotar"]
  check(shortcut and shortcut.x == 31 and shortcut.y == 30, "connu d'avance : le zeppelin de Grom'gol chronométré (plus de « saute du bateau »)")
  -- le joueur attend 20 s au quai de Baie-du-Butin, puis 5 min plus tard arrive à Durotar
  playerMap = 1434; ppx, ppy = 0.26, 0.73
  for _ = 1, 20 do clock = clock + 1; ns.TrailTick() end
  local oldSpeed = speed; speed = 0                                   -- à bord : on avance sans bouger soi-même
  for k = 1, 30 do clock = clock + 10; ppx = 0.26 + k * 0.004; ns.TrailTick() end
  speed = oldSpeed
  playerMap = 1411; ppx, ppy = 0.60, 0.80
  clock = clock + 1; ns.TrailTick(); ns.OnZoneEnter()
  local own = FogbreakerDB.shortcuts and FogbreakerDB.shortcuts["Stranglethorn Vale>Durotar"]
  check(own and own.x == 26 and own.y == 73, "départ du raccourci retenu au quai (là où le joueur a attendu)")
  check(own and math.abs(own.sum / own.n - 5.35) < 0.2, string.format("temps réel retenu, attente comprise (~%.1f min)", own.sum / own.n))
  -- un reroll de l'autre faction ne reçoit pas ce raccourci (zeppelin, bateau réservés à un camp)
  local fa = faction
  check(own and own.f ~= nil, "raccourci appris : faction notée (" .. tostring(own and own.f) .. ")")
  faction = (own.f == "H") and "Alliance" or "Horde"; ns.Invalidate()
  local sco = ns.Shortcuts()["Stranglethorn Vale>Durotar"]
  check(not (sco and sco.own), "raccourci d'un perso de l'autre faction : pas proposé")
  faction = fa; ns.Invalidate()
  -- avec la pierre de foyer : rien n'est appris
  FogbreakerDB.shortcuts = nil
  playerMap = 1434; ppx, ppy = 0.30, 0.50
  for _ = 1, 20 do clock = clock + 1; ns.TrailTick() end
  ns.OnSpellCast("Pierre de foyer")
  clock = clock + 30; playerMap = 1411; ns.TrailTick(); ns.OnZoneEnter()
  check(not FogbreakerDB.shortcuts, "pierre de foyer : aucun raccourci appris")
  -- le raccourci sert dans le calcul : Strangleronce > Durotar
  local plan = ns.PlanRoute("K")
  check(true, "itinéraire avec raccourcis calculé sans erreur")
end

-- optimiseur : Orneval complet (18 sous-zones, relief relevé), meilleur que l'ancien glouton + 2-opt
do
  local P = { {2.6,30.1,1323},{18.8,39.6,1324},{26.9,37.9,1325},{36.1,34.4,1326},{19.9,51.8,1327},{25.1,62.2,1328},
    {36.7,50.9,1329},{44.2,44.8,1330},{34.4,68.2,1331},{49.4,71.7,1332},{50.6,39.6,1333},{59.8,51.8,1334},
    {63.9,83.8,1335},{72.5,63.9,1336},{80.6,50.0,1337},{93.9,36.1,1338},{88.2,57.0,1339},{81.8,68.2,1340} }
  local legs = { ["1331|1335"]=1.644, ["1328|1331"]=1.129, ["1333|1338"]=2.081, ["1326|1330"]=1.261, ["1326|1327"]=1.089, ["1327|1328"]=1.220 }
  local function cost(a, b)
    local k = a.key and b.key and (math.min(a.key, b.key) .. "|" .. math.max(a.key, b.key))
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) * ((k and legs[k]) or 1.404)
  end
  local function total(nodes, r) local s, prev = 0, nodes[0]; for _, k in ipairs(r) do s = s + cost(prev, nodes[k]); prev = nodes[k] end return s end
  local cases = { { 66, 87, 340 }, { 12, 34, 350 }, { 73, 61, 359 } }
  local t0 = os.clock()
  for _, c in ipairs(cases) do
    local nodes = { [0] = { x = c[1], y = c[2] } }
    for i, p in ipairs(P) do nodes[i] = { x = p[1], y = p[2], key = p[3] } end
    local r = ns.SolvePath(nodes, #P, cost)
    local seen = {}
    for _, k in ipairs(r) do seen[k] = true end
    local all = #r == #P
    for i = 1, #P do all = all and seen[i] end
    check(all and total(nodes, r) <= c[3], string.format("Orneval depuis %d,%d : %.1f (ancien optimiseur : bien plus long)", c[1], c[2], total(nodes, r)))
  end
  local ms = (os.clock() - t0) * 1000 / #cases
  check(ms < 150, string.format("optimiseur rapide : %.0f ms par calcul (18 étapes)", ms))
end

-- interrupteur général : pause / reprise
do
  playerMap = 1
  for _, c in ipairs(ACH[2].crit) do c[2] = false end
  ns.Update(false)
  ns.placed = true                              -- marqueurs posés avant la pause
  ns.SetPaused(true)
  check(ns.IsPaused() and not ns.placed, "pause : marqueurs effacés")
  local placedCalls = 0
  local oldPlace = ns.PlaceMarkers
  ns.PlaceMarkers = function(...) placedCalls = placedCalls + 1; return oldPlace(...) end
  ns.Update(true)
  ns.PlaceMarkers = oldPlace
  check(placedCalls == 0, "pause : pas de marqueurs automatiques")
  ns.DrawMapPins(); ns.RefreshAll()
  SlashCmdList.FOGBREAKER("on")
  check(not ns.IsPaused(), "/fog on : exploration réactivée")
  SlashCmdList.FOGBREAKER("pause")
  check(ns.IsPaused(), "/fog pause")
  ns.SetPaused(false)
end

-- chemins connus : grille des passages réellement empruntés
do
  FogbreakerDB.paths = nil
  playerMap = 1418; speed = 7; onTaxi = false
  ppx, ppy = 0.500, 0.500; ns.PathTick()
  for k = 1, 10 do ppx = 0.500 + k * 0.005; ns.PathTick() end     -- 10 s vers l'est, une case par seconde
  local edges, zones = ns.PathStats()
  check(edges == 10 and zones == 1, string.format("chemins : 10 passages appris en marchant (%d)", edges))
  ppx = 0.530; ns.PathTick()                                          -- demi-tour sur 4 cases
  check(ns.PathStats() == 14, "le retour compte comme des passages dans l'autre sens")
  ppx = 0.700; ns.PathTick()                                          -- saut de 34 cases : téléportation, ignoré
  ppx = 0.705; ns.PathTick()
  check(ns.PathStats() == 15, "saut de position ignoré, la marche reprend ensuite")
  speed = 0; ppx = 0.720; ns.PathTick()                               -- à bord d'un bateau : tu ne bouges pas toi-même
  check(ns.PathStats() == 15, "passager d'un transport : ignoré")
  speed = 7; onTaxi = true; ppx = 0.725; ns.PathTick(); ppx = 0.730; ns.PathTick()
  check(ns.PathStats() == 15, "en vol : ignoré")
  onTaxi = false
  ppx, ppy = 0.300, 0.300; ns.PathTick(); ppx, ppy = 0.315, 0.315; ns.PathTick()   -- diagonale de 3 cases
  check(ns.PathStats() == 18, "diagonale reliée case par case")
  local segs = ns.PathSegments(1418)
  check(#segs == 14, string.format("segments à dessiner : chaque passage une fois (%d)", #segs))
  FogbreakerDB.pathLayer = true
  ns.DrawMapPins()
  SlashCmdList.FOGBREAKER("chemins")
  check(not FogbreakerDB.pathLayer, "/fog chemins : couche masquée")
  SlashCmdList.FOGBREAKER("chemins effacer")
  check(ns.PathStats() == 0, "/fog chemins effacer : chemins de la zone effacés")
  FogbreakerDB.pathRecord = false
  ppx = 0.50; ns.PathTick(); ppx = 0.51; ns.PathTick()
  check(ns.PathStats() == 0, "enregistrement désactivable")
  FogbreakerDB.pathRecord = nil
  speed = 0
end

-- performances : caches et événements de critères
do
  playerMap = 1; for _, c in ipairs(ACH[2].crit) do c[2] = false end
  ns.Update(false)
  check(not ns.ExplorationChanged(), "CRITERIA_UPDATE sans découverte : rien à recalculer")
  ACH[2].crit[1][2] = true
  check(ns.ExplorationChanged(), "découverte dans la zone : recalcul")
  ACH[2].crit[1][2] = false
  local p1 = ns.PlanRoute(nil, nil)
  check(ns.PlanRoute(nil, nil) == p1, "itinéraire réutilisé tant que rien ne change")
  ns.Invalidate()
  check(ns.PlanRoute(nil, nil) ~= p1, "itinéraire recalculé après un changement")
  -- export : les données confirmées par le réseau partent aussi
  for _, who in ipairs({ "X1-R", "X2-R", "X3-R" }) do ns.Receive("P,99001,12.0,34.0;R,Duskwood,1.6", who) end
  local text, _, _, nnet = ns.ExportText()
  check(text:find("\nXP;99001;12.0;34.0;", 1, true) ~= nil, "export : le brut reçu (non confirmé) part aussi, pour le développeur")
  check(nnet >= 2 and text:find("\nNP;99001;12.0;34.0;3", 1, true) and text:find("\nNR;Duskwood;1.600;3", 1, true),
    "export : données confirmées reçues des autres joueurs incluses")
  FogbreakerDB.pos[99001] = nil
  ns.ImportText("FOGBREAKER 1\nNP;99001;12.0;34.0;3")
  check(FogbreakerDB.pos[99001] and FogbreakerDB.pos[99001].src == "import", "import : données réseau reprises comme import")
end

-- 2.7 : vrai chemin et distances réelles
do
  FogbreakerDB.paths = nil
  playerMap = 1418; speed = 7; onTaxi = false
  local function walk(x1, y1, x2, y2)
    local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1)) / 0.5
    for k = 0, steps do
      ppx = (x1 + (x2 - x1) * k / steps) / 100; ppy = (y1 + (y2 - y1) * k / steps) / 100
      ns.PathTick()
    end
  end
  -- un mur entre le départ (50,50) et P1 (50,40) : on le contourne par x = 52
  walk(50, 50, 52, 50); walk(52, 50, 52, 40); walk(52, 40, 50, 40)
  walk(50, 40, 52, 40); walk(52, 40, 52, 50); walk(52, 50, 50, 50)   -- et retour
  walk(50, 50, 50, 62); walk(50, 62, 50, 50)
  local path = ns.PathBetween(1418, 50, 50, 50, 40)
  check(path and math.abs(path.len - 14) < 1.2, string.format("chemin connu autour du mur : %.1f au lieu de 10 en ligne droite", path and path.len or -1))
  local corner = false
  for _, p in ipairs(path.pts) do if p[1] > 51.9 then corner = true end end
  check(corner and #path.pts <= 8, "tracé simplifié qui passe bien par le contournement (" .. #path.pts .. " points)")
  check(not ns.PathBetween(1418, 50, 50, 90, 90), "aucun chemin connu vers une zone jamais parcourue")
  local P1 = { key = "p1", name = "P1", x = 50, y = 40, map = 1418 }
  local P2 = { key = "p2", name = "P2", x = 50, y = 62, map = 1418 }
  local order = ns.OrderItems({ P1, P2 }, 50, 50, nil)
  check(order[1] == P2, "avec les chemins réels : P2 d'abord (le mur rend P1 plus loin qu'il n'y paraît)")
  FogbreakerDB.paths = nil
  order = ns.OrderItems({ P1, P2 }, 50, 50, nil)
  check(order[1] == P1, "sans chemins connus : P1 d'abord (ligne droite)")
  -- une grande zone parcourue : calcul rapide
  for row = 0, 40 do walk(10, 10 + row, 90, 10 + row) end
  for col = 0, 16 do walk(10 + col * 5, 10, 10 + col * 5, 50) end
  local nodes, n = { [0] = { x = 12, y = 12 } }, 18
  for i = 1, n do nodes[i] = { x = 10 + (i * 37) % 80, y = 10 + (i * 13) % 40 } end
  local t0 = os.clock()
  local M = ns.PathMatrix(1418, nodes, n)
  local ms = (os.clock() - t0) * 1000
  local edges = ns.PathStats()
  check(M and M[0][1] and ms < 400, string.format("distances réelles entre 19 points sur %d passages : %.0f ms", edges, ms))
  t0 = os.clock(); ns.PathMatrix(1418, nodes, n)
  check((os.clock() - t0) * 1000 < 2, "puis réutilisées depuis le cache")
  FogbreakerDB.paths = nil
  speed = 0
end

-- 2.8 : chemins partagés et relais
do
  FogbreakerDB.paths = nil; FogbreakerDB.net = nil; FogbreakerDB.share = true
  playerMap = 1418; speed = 7; onTaxi = false
  ppx, ppy = 0.300, 0.300; ns.PathTick()
  for k = 1, 20 do ppx = 0.300 + k * 0.005; ns.PathTick() end        -- 20 pas vers l'est
  ppy = 0.305; ns.PathTick()                                           -- un pas vers le sud
  local own = ns.PathOwnRecords()
  check(#own == 1 and own[1]:match("^G,1418,") and #own[1] == #"G,1418," + 3 + 21, "tes chemins encodés en une chaîne compacte (1 lettre par pas) : " .. own[1])
  local chain = own[1]:match("^G,1418,(.+)$")
  -- un seul joueur : pas encore retenu ; deux joueurs : confirmé
  FogbreakerDB.paths = nil
  ns.Receive("G,1418," .. chain, "Una-R")
  check(select(1, ns.PathNetStats()) == 0 and #ns.PathSegments(1418) == 21, "chemin reçu d'un seul joueur : utilisable, pas encore confirmé")
  local solo = false
  clock = clock + 601
  for i = 1, 6 do local m = ns.PackForTest(); if m and m:find("G,1418,", 1, true) then solo = true end end
  check(not solo, "chemin d'un seul joueur : pas relayé")
  ns.Receive("G,1418," .. chain, "Dos-R")
  check(select(1, ns.PathNetStats()) == 21, "confirmé par 2 joueurs : 21 passages retenus")
  local path = ns.PathBetween(1418, 30, 30, 40, 30.5)
  check(path ~= nil, "les chemins des autres joueurs servent au tracé")
  check(#ns.PathSegments(1418) == 21, "et s'affichent sur la carte (en blanc)")
  ns.Receive("G,1418,@@@zz;G,abc,AAA;G,1418,AAA" .. string.rep("z", 5), "Tres-R")
  check(select(1, ns.PathNetStats()) == 21, "chaînes invalides ignorées")
  -- relais : ce qui est confirmé repart dans tes paquets
  FogbreakerDB.pos = {}; FogbreakerDB.passes = {}; FogbreakerDB.legs = {}; FogbreakerDB.rugged = {}; FogbreakerDB.shortcuts = {}
  local relayed = false
  clock = clock + 601
  for i = 1, 6 do local m = ns.PackForTest(); if m and m:find("G,1418,", 1, true) then relayed = true end end
  check(relayed, "relais : les chemins confirmés repartent sur le canal")
  for _, who in ipairs({ "A1-R", "A2-R", "A3-R" }) do ns.Receive("P,77001,22.0,33.0", who) end
  clock = clock + 601
  local packs = {}
  for i = 1, 12 do packs[#packs + 1] = ns.PackForTest() or "" end
  local all = table.concat(packs, ";")
  check(all:find("P,77001,22.0,33.0", 1, true) ~= nil, "relais : une position confirmée par 3 joueurs repart aussi")
  FogbreakerDB.net = nil
end

-- 2.9 : points d'entrée
do
  FogbreakerDB.paths = nil; FogbreakerDB.net = nil; FogbreakerDB.entries = nil; FogbreakerDB.share = true
  local A = { key = "ea", name = "A", x = 50, y = 50, map = 1418 }
  ns.AddEntry("ea", 1418, 40, 50); ns.AddEntry("ea", 1418, 60, 50); ns.AddEntry("ea", 1418, 40.5, 50.5)
  check(#FogbreakerDB.entries.ea == 2, "points d'entrée : doublons fusionnés")
  local r = ns.OrderItems({ A }, 30, 50, nil)
  check(r[1].x == 40 and r[1].entry, "en venant de l'ouest : on vise le bord ouest (40, 50), pas le centre")
  A = { key = "ea", name = "A", x = 50, y = 50, map = 1418 }
  r = ns.OrderItems({ A }, 75, 50, nil)
  check(r[1].x == 60, "en venant de l'est : le bord est (60, 50)")
  A = { key = "ea", name = "A", x = 50, y = 50, map = 1418 }
  r = ns.OrderItems({ A }, 50, 10, nil)
  check(r[1].x == 50 and not r[1].entry, "en venant du nord : le centre reste le plus proche")
  -- ordre revu avec les bords : B est sur le chemin de A grâce à son bord ouest
  local B = { key = "eb", name = "B", x = 80, y = 50, map = 1418 }
  local C = { key = "ec", name = "C", x = 50, y = 20, map = 1418 }
  ns.AddEntry("eb", 1418, 64, 50)
  r = ns.OrderItems({ { key = "ea", name = "A", x = 50, y = 50, map = 1418 }, B, C }, 75, 50, nil)
  check(r[1].key == "eb" and r[1].x == 64, "étape suivante visée au bord appris, ordre recalculé avec")
  -- réseau : un joueur suffit faute de mieux, deux confirment
  FogbreakerDB.entries = nil
  ns.Receive("T,ed,1418,33.0,70.0", "Ent1-R")
  local e1 = ns.EntryPoints("ed", 1418, 40, 70)
  check(#e1 == 1 and e1[1].x == 33, "point d'entrée d'un seul joueur : utilisé faute de mieux")
  ns.Receive("T,ed,1418,33.4,70.2", "Ent2-R")
  local e = ns.EntryPoints("ed", 1418, 40, 70)
  check(#e == 1 and math.abs(e[1].x - 33.2) < 0.01, "confirmé par 2 joueurs : point médian retenu")
  check(#ns.EntryPoints("ed", 1418, 90, 10) == 0, "point trop loin du centre de la sous-zone : ignoré")
  -- export / relais
  FogbreakerDB.entries = nil; ns.AddEntry("ef", 1418, 12, 13)
  check(ns.ExportText():find("\nT;ef;1418;12.0;13.0", 1, true) ~= nil, "export : tes points d'entrée")
  clock = clock + 601
  local all = {}
  for i = 1, 12 do all[#all + 1] = ns.PackForTest() or "" end
  check(table.concat(all, ";"):find("T,ed,1418,33.2,70.1", 1, true) ~= nil, "relais : point d'entrée confirmé renvoyé")
  FogbreakerDB.entries = nil; FogbreakerDB.net = nil
end

-- 2.10 : carte des dangers
do
  FogbreakerDB.paths = nil; FogbreakerDB.net = nil; FogbreakerDB.entries = nil; FogbreakerDB.danger = nil
  playerMap = 1418; onTaxi = false
  local A = { key = "da", name = "A", x = 50, y = 38, map = 1418 }
  local B = { key = "db", name = "B", x = 60, y = 58, map = 1418 }
  check(ns.OrderItems({ A, B }, 50, 50, nil)[1] == A, "sans danger : A d'abord (le plus proche)")
  ppx, ppy = 0.50, 0.45
  ns.DangerOnEvent("PLAYER_DEAD")
  check(ns.DangerStats() == 1, "mort enregistrée sur la carte des dangers")
  check(ns.DangerAlong(1418, 50, 50, 50, 38) > 0 and ns.DangerAlong(1418, 50, 50, 60, 58) == 0, "la ligne droite vers A traverse le danger, pas celle vers B")
  A = { key = "da", name = "A", x = 50, y = 38, map = 1418 }; B = { key = "db", name = "B", x = 60, y = 58, map = 1418 }
  check(ns.OrderItems({ A, B }, 50, 50, nil)[1] == B, "avec le danger : B d'abord, A ensuite par un autre côté")
  -- combats : seulement les combats difficiles
  local hp = 100
  UnitHealth = function() return hp end; UnitHealthMax = function() return 100 end
  ppx, ppy = 0.20, 0.20
  ns.DangerOnEvent("PLAYER_REGEN_DISABLED"); hp = 70; ns.DangerOnEvent("UNIT_HEALTH", "player"); ns.DangerOnEvent("PLAYER_REGEN_ENABLED")
  check(ns.DangerStats() == 1, "combat ordinaire : pas un danger")
  hp = 100; ns.DangerOnEvent("PLAYER_REGEN_DISABLED"); hp = 40; ns.DangerOnEvent("UNIT_HEALTH", "player"); ns.DangerOnEvent("UNIT_HEALTH", "player")
  ns.DangerOnEvent("PLAYER_REGEN_ENABLED")
  check(ns.DangerStats() == 2 and FogbreakerDB.danger[1418][10 * 50 + 10].c == 1, "combat difficile (sous 50 % de vie) : compté une fois")
  check(not next(ns.DangerCells(1418)) or not ns.DangerCells(1418)[10 * 50 + 10], "un seul combat difficile ne suffit pas à marquer l'endroit")
  -- niveau : un danger pour un niveau 20 ne concerne pas un 38
  FogbreakerDB.danger[1418][5] = { d = 3, c = 0, lv = 20 }
  check(not ns.DangerCells(1418)[5], "danger d'un joueur de bas niveau : ignoré à ton niveau")
  -- partage : 2 joueurs
  ns.Receive("D,1418,600,1,0,40", "Dg1-R")
  check(not ns.DangerCells(1418)[600], "danger signalé par un seul joueur : en attente")
  ns.Receive("D,1418,600,1,0,45", "Dg2-R")
  check(ns.DangerCells(1418)[600], "signalé par 2 joueurs : retenu")
  ns.Receive("D,1418,700,1,0,40", "Dg1-R")
  check(not ns.DangerCells(1418)[700], "un joueur inconnu seul ne suffit pas pour un danger")
  check(ns.ExportText():find("\nD;1418;", 1, true) ~= nil, "export : dangers inclus")
  FogbreakerDB.pathLayer = true; ns.DrawMapPins(); FogbreakerDB.pathLayer = nil
  FogbreakerDB.danger = nil; FogbreakerDB.net = nil
end

-- 2.11 : flèche
do
  local shown = false
  rawset(FogbreakerArrow, "Show", function() shown = true end)
  rawset(FogbreakerArrow, "Hide", function() shown = false end)
  rawset(FogbreakerArrow, "IsShown", function() return shown end)
  FogbreakerDB.entries = nil; FogbreakerDB.danger = nil
  playerMap = 1; for _, c in ipairs(ACH[2].crit) do c[2] = false end
  ppx, ppy = 0.40, 0.65
  GetPlayerFacing = function() return 0 end
  ns.Update(false)
  local it = ns.ArrowTarget()
  check(it and it == ns.state.route[1], "flèche : vise la première étape du trajet")
  local b, d = ns.ArrowVector({ x = 40, y = 55, map = 1, name = "N" })
  check(math.abs(b) < 0.01 and math.abs(d - 100) < 0.5, string.format("cible au nord : angle 0, 100 m (%.2f, %.0f)", b, d))
  b = ns.ArrowVector({ x = 50, y = 65, map = 1, name = "E" })
  check(math.abs(b + math.pi / 2) < 0.01, "cible à l'est : un quart de tour vers la droite")
  b = ns.ArrowVector({ x = 30, y = 65, map = 1, name = "O" })
  check(math.abs(b - math.pi / 2) < 0.01, "cible à l'ouest : un quart de tour vers la gauche")
  check(ns.ArrowVector({ x = 30, y = 65, map = 999, name = "ailleurs" }) == nil, "cible sur une autre carte : pas de direction")
  ns.Goto(ns.state.route[#ns.state.route])
  check(ns.ArrowTarget() == ns.state.route[#ns.state.route], "après un clic sur une étape, la flèche la suit")
  -- l'étape suivie est découverte sans toucher son marqueur : la flèche passe à la suivante
  local suivie = ns.state.route[#ns.state.route]
  for _, c in ipairs(ACH[2].crit) do c[2] = true end
  for _, c in ipairs(ACH[2].crit) do
    c[2] = false; ns.Update(false)
    local still = false
    for _, it in ipairs(ns.state.route) do if it.key == suivie.key then still = true end end
    if not still then break end
    c[2] = true
  end
  ns.arrowTarget = suivie
  local t2 = ns.ArrowTarget()
  check(t2 ~= suivie and ns.arrowTarget == nil, "étape suivie déjà découverte : la flèche l'abandonne")
  for _, c in ipairs(ACH[2].crit) do c[2] = false end
  ns.Update(false)
  ns.SetArrow(true); check(ns.ArrowShown(), "flèche affichée")
  ns.ArrowTick()
  ns.SetPaused(true); check(not ns.ArrowShown(), "en pause : flèche masquée")
  ns.SetPaused(false)
  SlashCmdList.FOGBREAKER("fleche"); check(not ns.ArrowShown() and FogbreakerDB.arrow == false, "/fog fleche : masquée")
  ns.arrowTarget = nil
end

-- 2.12 : bilans de zone et calibration
do
  FogbreakerDB.calib = nil; FogbreakerDB.recaps = nil
  playerMap = 1; for _, c in ipairs(ACH[2].crit) do c[2] = false end
  ns.Update(false)
  local st = ns.state
  ns.RecapTrack(st)
  speed = 7
  for i = 1, 600 do clock = clock + 1; ns.RecapTick() end            -- 10 min en mouvement
  speed = 0
  for i = 1, 300 do clock = clock + 1; ns.RecapTick() end            -- 5 min immobile : seules les 20 premières s comptent
  local said = {}
  local oldAdd = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said[#said + 1] = m end
  local mins, est = ns.RecapComplete(st.ach.id)
  DEFAULT_CHAT_FRAME.AddMessage = oldAdd
  check(mins and math.abs(mins - 620 / 60) < 0.05, string.format("bilan : %.1f min de déplacement, pauses exclues", mins or -1))
  check(said[1] and said[1]:find("bilan Les Carmines", 1, true), "bilan affiché dans le chat : " .. (said[1] or ""))
  check(ns.Calibration() == 1, "un seul bilan : pas encore de correction")
  -- deuxième zone : on va 2 fois moins vite que l'estimation
  ns.RecapTrack(st)
  speed = 7
  for i = 1, 900 do clock = clock + 1; ns.RecapTick() end
  ns.RecapComplete(st.ach.id)
  check(ns.Calibration() > 1, string.format("deux bilans : estimations corrigées ×%.2f", ns.Calibration()))
  local plan = ns.PlanRoute(nil, nil)
  check(plan and plan.steps, "itinéraire calculé avec la correction")
  SlashCmdList.FOGBREAKER("bilan")
  FogbreakerDB.calib = nil; FogbreakerDB.recaps = nil; speed = 0
  ns.Invalidate()
end

-- 2.13 : langues et grottes
do
  GetLocale = function() return "deDE" end
  FogbreakerDB.lang = nil; ns.ApplyLang()
  check(ns.lang == "de" and ns.T("Zone") == "Gebiet", "client allemand : interface en allemand")
  GetLocale = function() return "esMX" end
  ns.ApplyLang()
  check(ns.lang == "es" and ns.T("Données") == "Datos", "client espagnol (Mexique) : interface en espagnol")
  ns.SetLang("de"); ns.RefreshAll(); ns.SelectTab(4); ns.SelectTab(5)
  check(ns.T("Notes") == "Notizen", "choix de l'allemand retenu, onglets affichés")
  SlashCmdList.FOGBREAKER("lang es")
  check(ns.lang == "es", "/fog lang es")
  GetLocale = function() return "frFR" end
  ns.SetLang("fr")
  -- vol reconnu par sa position (client non français)
  playerMap = 1434
  local oldFaction = faction; faction = "Horde"
  C_TaxiMap = { GetTaxiNodesForMap = function() return { { name = "Lager im Dschungel", position = CreateVector2D(0.325, 0.293), isUndiscovered = false } } end }
  ns.Invalidate()
  local all = ns.AllFlights()
  local gg
  for _, f in ipairs(all) do if f.zone == "Stranglethorn Vale" and f.x and math.abs(f.x - 32.5) < 3 then gg = f end end
  check(gg and gg.known, "vol reconnu par sa position sur la carte, quel que soit son nom")
  C_TaxiMap = nil; faction = oldFaction
  -- grotte : près du but sans déclenchement
  playerMap = 1; for _, c in ipairs(ACH[2].crit) do c[2] = false end
  ns.Update(false)
  local target = ns.ArrowTarget()
  ppx, ppy = target.x / 100, (target.y + 0.1) / 100
  ns.NearTargetCheck()
  clock = clock + 31
  check(ns.NearTargetCheck() == true, "30 s près du but sans découverte : conseil grotte / hauteur")
  check(not ns.NearTargetCheck(), "conseil donné une seule fois")
end

-- commandes en anglais et en français
do
  SlashCmdList.FOGBREAKER("arrow"); local a1 = FogbreakerDB.arrow
  SlashCmdList.FOGBREAKER("fleche"); check(FogbreakerDB.arrow ~= a1, "/fog arrow et /fog fleche : même commande")
  local before = FogbreakerDB.pathLayer
  SlashCmdList.FOGBREAKER("paths"); check(FogbreakerDB.pathLayer ~= before, "/fog paths (anglais)")
  SlashCmdList.FOGBREAKER("chemins"); check(FogbreakerDB.pathLayer == before, "/fog chemins (français)")
  check(SLASH_FOGBREAKER1 == "/fog" and SLASH_FOGBREAKER2 == "/fogbreaker", "/fog et /fogbreaker")
end

-- capitale : pas d'exploration, mais « Et ensuite ? » part de la zone autour
do
  maps[1456] = "Thunder Bluff"
  playerMap = 1456
  ns.Invalidate(); ns.Update(false)
  check(not ns.state.ach, "Pitons-du-Tonnerre : pas de haut fait d'exploration")
  check(ns.CurrentDataZone() == "Mulgore" and ns.CityZone(nil, "Les Pitons-du-Tonnerre") == "Mulgore", "capitale rattachée à Mulgore")
  local opts = ns.NextOptions(3)
  check(#opts > 0, string.format("« Et ensuite ? » depuis la capitale : %d option(s)", #opts))
  ns.RefreshAll()
  maps[1456] = nil
end

-- Forever : Mulgore <> Shen'dralas <> Désolace à pied
do
  local adj = {}
  for _, e in ipairs(ns.TRAVEL.ADJ) do adj[e[1] .. ">" .. e[2]] = true; adj[e[2] .. ">" .. e[1]] = true end
  check(adj["Mulgore>Shen'dralas"] and adj["Desolace>Shen'dralas"], "passage Mulgore - Shen'dralas - Désolace connu")
end

-- passage Désolace > Serres-Rocheuses connu d'avance
do
  local w = ns.WalkDepart and ns.WalkDepart("Desolace", "Stonetalon Mountains")
  check(w and w.x == 54 and w.y == 3, "sortie de Désolace vers les Serres-Rocheuses : col de la combe de Nijel")
end

-- flèche hors trajet : suit le départ choisi dans « Et ensuite ? »
do
  playerMap = 1; for _, c in ipairs(ACH[2].crit) do c[2] = true end
  ns.Invalidate(); ns.Update(false)
  check(#ns.state.route == 0, "zone terminée : plus d'étape dans la zone")
  local opts = ns.NextItems()
  local o
  for _, x in ipairs(opts) do if x.x and x.map == 1 then o = x; break end end
  if o then
    check(ns.ArrowTarget() and ns.ArrowTarget().nextOpt, "zone terminée : la flèche montre d'elle-même le départ vers la zone suivante")
    ns.ItemClick(o, "LeftButton")
    check(ns.ArrowTarget() == o, "clic sur « Et ensuite ? » : la flèche suit ce départ")
    ns.ArrowTick()
  end
  -- départ choisi hors du trajet, zone terminée : la flèche et le trait le suivent
  ppx, ppy = 0.40, 0.40
  local dep = { nextOpt = true, x = 70, y = 20, map = 1, name = "Les Serres-Rocheuses", departName = "vers la sortie" }
  ns.Goto(dep)
  check(ns.ArrowTarget() == dep, "zone terminée : la flèche suit le départ choisi")
  ns.ArrowTick(); ns.DrawMapPins()
  ppx, ppy = 0.70, 0.20
  check(ns.ArrowTarget() ~= dep, "départ atteint : la flèche le lâche")
  for _, c in ipairs(ACH[2].crit) do c[2] = false end
  ns.arrowTarget = nil; ns.Invalidate(); ns.Update(false)
end

-- destination choisie : la flèche guide zone après zone
do
  playerMap = 1; ppx, ppy = 0.40, 0.40
  ns.Invalidate(); ns.Update(false)
  local here = ns.CurrentDataZone()
  ns.travelGoal = { zone = "Badlands", name = "Terres ingrates" }
  local oldWD = ns.WalkDepart
  ns.WalkDepart = function(a, b, m) return oldWD(a, b, m) or { x = 90, y = 50, map = m, name = "vers la sortie" } end
  local g = ns.ArrowTarget()
  check(g and g.goal and g.x and #g.hops >= 1, string.format("destination Terres ingrates depuis %s : %d étape(s), flèche vers le premier départ", tostring(here), g and #g.hops or 0))
  ns.RefreshAll(); ns.DrawMapPins()
  ns.WalkDepart = oldWD
  ns.Goto(ns.state.route[1])
  check(not ns.travelGoal, "clic sur une sous-zone : la destination est abandonnée")
  ns.travelGoal = { zone = here, name = "ici" }
  check(not ns.GoalTarget() and not ns.travelGoal, "arrivé à destination : guidage terminé")
end

-- passage peu évident : nommé dans la consigne
do
  local txt = ns.FirstStepText({ kind = "walk", from = "Stonetalon Mountains", to = "Ashenvale" }, function(z) return z end)
  check(txt:find("Sentier des Serres", 1, true) ~= nil, "consigne : " .. txt)
end

-- vols lus sur la carte sans indicateur de découverte : pas comptés comme connus
do
  playerMap = 1434
  local oldFaction = faction; faction = "Horde"
  C_TaxiMap = { GetTaxiNodesForMap = function() return {
    { name = "Baie-du-Butin", position = CreateVector2D(0.27, 0.77) },                 -- aucun indicateur
    { name = "Camp de base de Grom'gol", position = CreateVector2D(0.325, 0.293), state = 2 } } end }
  for k, v in pairs(FogbreakerDB.fp or {}) do v.known, v.knownKeys, v.mapSync = {}, {}, {} end
  ns.Invalidate()
  local bb, gg
  for _, f in ipairs(ns.AllFlights()) do
    if f.zone == "Stranglethorn Vale" and f.x then
      if math.abs(f.x - 27) < 4 and math.abs((f.y or 0) - 77) < 4 then bb = f end
      if math.abs(f.x - 32.5) < 3 then gg = f end
    end
  end
  check(bb and not bb.known and gg and not gg.known, "vols de la carte sans « découvert » explicite : pas connus")
  C_TaxiMap = nil; faction = oldFaction
end

SlashCmdList.FOGBREAKER("diag vols")
check(true, "/fog diag vols sans erreur")

-- Forever : la carte du maître de vol montre aussi les vols non découverts (state 2)
do
  local hadMap = maps[1440]
  maps[1440] = maps[1440] or "Orneval"
  playerMap = 1440
  local oldFaction = faction; faction = "Horde"
  local oldInfo = C_Map.GetMapInfo
  C_Map.GetMapInfo = function(id)
    if id == 1414 then return { name = "Kalimdor", mapType = 2 } end
    local i = oldInfo(id); if i then i.parentMapID = 1414 end
    return i
  end
  C_TaxiMap = { GetAllTaxiNodes = function(m)
    if m ~= 1414 then return {} end
    return { { name = "Poste de Bois-brisé, Ashenvale", state = 1 }, { name = "Poste de la Vénéneuse, Gangrebois", state = 2 },
             { name = "Long-guet, Berceau-de-l'Hiver", state = 2 } } end }
  for _, v in pairs(FogbreakerDB.fp or {}) do v.known, v.knownKeys, v.mapSync, v.synced = {}, {}, {}, false end
  taxi = { "Poste de Bois-brisé, Ashenvale", "Poste de la Vénéneuse, Gangrebois", "Long-guet, Berceau-de-l'Hiver" }
  scripts.OnEvent(nil, "TAXIMAP_OPENED")
  ns.Invalidate()
  local st = {}
  for _, f in ipairs(ns.AllFlights()) do st[f.key or f.name] = f.known end
  local bv, sp
  for _, f in ipairs(ns.AllFlights()) do
    if f.name:find("Vénéneuse", 1, true) or f.name:find("Bloodvenom", 1, true) then bv = f end
    if f.name:find("Bois", 1, true) or f.name:find("Splintertree", 1, true) then sp = f end
  end
  check(sp and sp.known, "vol découvert (state 1) : connu")
  check(bv and not bv.known, "vol non découvert (state 2) affiché par le maître de vol : pas connu")
  -- puis un maître de vol des Royaumes de l'Est : Kalimdor n'est pas oublié
  C_TaxiMap = { GetAllTaxiNodes = function(m) if m == 1415 then return { { name = "Pierrêche, Marais des Chagrins", state = 1 } } end return {} end,
    GetTaxiNodesForMap = function() return { { name = "Poste de la Vénéneuse, Gangrebois", state = 1, position = CreateVector2D(0.344, 0.539) } } end }
  taxi = { "Pierrêche, Marais des Chagrins" }
  scripts.OnEvent(nil, "TAXIMAP_OPENED")
  ns.Invalidate()
  bv = nil
  for _, f in ipairs(ns.AllFlights()) do
    if f.name:find("Vénéneuse", 1, true) or f.name:find("Bloodvenom", 1, true) then bv = f end
  end
  check(bv and not bv.known, "maître de vol d'un autre continent : le vol non découvert de Kalimdor le reste")
  C_Map.GetMapInfo = oldInfo; C_TaxiMap = nil; faction = oldFaction; taxi = {}; maps[1440] = hadMap
end

-- dans une capitale : le départ en vol vise le vrai maître de vol, sur la carte de la ville
do
  local d = ns.DepartOnMap({ kind = "fly", from = "Durotar", to = "Felwood",
    depart = { x = 46.4, y = 4, fp = "Orgrimmar", name = "au maître de vol de Orgrimmar" } }, 1454)
  check(d and d.map == 1454 and d.x == 45.2 and d.y == 63.8, "Orgrimmar : départ au maître de vol de la ville (45.2, 63.8)")
end

-- départ loin dans la zone : vol d'abord (Grom'gol > Baie-du-Butin, puis le quai)
do
  local oldF = ns.FlyShortcut
  ns.FlyShortcut = function(st, zone, px, py)
    return { hop = true, name = "Vol vers Baie-du-Butin", depName = "Grom'gol", arrName = "Baie-du-Butin", x = 32.5, y = 29.3, toX = 27.5, toY = 77.8 }
  end
  playerMap = 1; ppx, ppy = 0.40, 0.40
  ns.travelGoal = { zone = "Badlands", name = "Terres ingrates" }
  local oldWD = ns.WalkDepart
  ns.WalkDepart = function(a, b, m) return { x = 90, y = 50, map = m, name = "vers la sortie" } end
  clock = clock + 5
  local g = ns.GoalTarget()
  check(g and g.viaHop and g.x == 32.5 and g.final and g.final.x, "départ lointain : la flèche vise d'abord le maître de vol, puis le départ")
  ns.DrawMapPins()
  ns.FlyShortcut, ns.WalkDepart, ns.travelGoal = oldF, oldWD, nil
end

-- portail de mage : saut de position sans trajet en transport, rien n'est appris
do
  FogbreakerDB.shortcuts = nil
  playerMap = 1434; ppx, ppy = 0.30, 0.50; speed = 0
  for _ = 1, 40 do clock = clock + 1; ns.TrailTick() end      -- attente immobile devant le portail
  playerMap = 1411; ppx, ppy = 0.60, 0.80
  clock = clock + 1; ns.TrailTick(); ns.OnZoneEnter()
  check(not (FogbreakerDB.shortcuts and FogbreakerDB.shortcuts["Stranglethorn Vale>Durotar"]), "portail de mage : pas de raccourci appris")
  FogbreakerDB.shortcuts = { ["Durotar>Tirisfal Glades"] = { sum = 1, n = 1, m = 1411, x = 50, y = 10 } }
  scripts.OnEvent(nil, "ADDON_LOADED", "Fogbreaker")
  check(not FogbreakerDB.shortcuts["Durotar>Tirisfal Glades"], "raccourci d'une minute appris par erreur (portail) : retiré au chargement")
end

-- contribution : seulement ce que la base n'a pas encore
do
  local saveE, saveL, saveW = FogbreakerDB.entries, FogbreakerDB.legs, FogbreakerDB.passes
  local seedKey, sd = next(ns.BASE.entries)
  FogbreakerDB.entries = { [seedKey] = { { m = sd[1], x = sd[2] + 0.5, y = sd[3] } }, [999001] = { { m = 1418, x = 40, y = 40 } } }
  local seedLeg = next(ns.BASE.legs)
  FogbreakerDB.legs = { [seedLeg] = { sum = 1.2, n = 1, zone = "Badlands" }, ["999001|999002"] = { sum = 1.3, n = 1, zone = "Badlands" } }
  FogbreakerDB.passes = { ["Badlands>Searing Gorge"] = { m = 1418, x = 1, y = 1 }, ["Badlands>Nowhere"] = { m = 1418, x = 2, y = 2 } }
  ns.Invalidate()
  local c = ns.Contribution()
  check(c.text:find("T;999001", 1, true) and not c.text:find("T;" .. seedKey .. ";", 1, true), "contribution : point d'entrée nouveau envoyé, celui de la base non")
  check(c.text:find("L;999001|999002", 1, true) and not c.text:find("L;" .. seedLeg, 1, true), "contribution : relief nouveau seulement")
  check(c.text:find("W;Badlands>Nowhere", 1, true) and not c.text:find("W;Badlands>Searing Gorge", 1, true), "contribution : passage nouveau seulement")
  check(c.byZone["Badlands"] and c.byZone["Badlands"] >= 3, "contribution : comptée par zone (" .. tostring(c.byZone["Badlands"]) .. ")")
  check(ns.ImportText(c.text) ~= nil, "contribution : texte lisible par l'import (même format)")
  local oldNC = ns.NetConsensus
  ns.NetConsensus = function() return { W = {}, R = {}, L = { ["777001|777002"] = { r = 1.3, n = 3 } } } end
  ns.Invalidate()
  local c3 = ns.Contribution()
  check(c3.n == c.n and c3.net == 1 and c3.text:find("NL;777001|777002", 1, true),
    "données reçues des autres : jointes en bonus, mais pas comptées (le nombre ne monte pas tout seul)")
  ns.NetConsensus = oldNC; ns.Invalidate()
  ns.ShowShare("contrib"); SlashCmdList.FOGBREAKER("contribute"); ns.SelectTab(4)
  -- fin d'une zone mal connue : un seul rappel
  FogbreakerDB.contribAsked = nil
  local said = 0
  local oldChat = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(_, m) if m:find("Contribuer", 1, true) then said = said + 1 end end
  local a
  for _, r in ipairs((ns.AllProgress())) do if r.ach.data and r.ach.data.name == "Badlands" then a = r.ach end end
  ns.Fire("COMPLETE", a); ns.Fire("COMPLETE", a)
  SlashCmdList.FOGBREAKER("contribuer off"); FogbreakerDB.contribAsked = nil; ns.Fire("COMPLETE", a)
  DEFAULT_CHAT_FRAME.AddMessage = oldChat
  check(said == 1, "zone mal connue terminée : un seul rappel, et plus aucun après /fog contribuer off (" .. said .. ")")
  -- ce qui a été intégré à la base ne revient plus (second point d'entrée, danger)
  FogbreakerDB.entries = { [1069] = { { m = 1422, x = 68.2, y = 81.1 } } }
  FogbreakerDB.legs, FogbreakerDB.passes = {}, {}
  local saveD = FogbreakerDB.danger
  FogbreakerDB.danger = { [1423] = { [811] = { d = 1, c = 0, lv = 59 } } }
  ns.Invalidate()
  local c2 = ns.Contribution()
  check(not c2.text:find("T;1069", 1, true) and not c2.text:find("D;1423;811", 1, true), "relevés déjà intégrés (second point d'entrée, danger) : plus proposés")
  FogbreakerDB.danger = saveD
  -- remerciements : seulement si on le veut, sous le nom d'un de ses personnages
  local saveChars = FogbreakerDB.chars
  FogbreakerDB.chars = {
    ["Petit-R"] = { name = "Petit", level = 20, played = 90000, zones = 5 },
    ["Gros Pépère-R"] = { name = "Gros Pépère", level = 60, played = 3000, zones = 30, class = "WARRIOR" },
    ["Moyen-R"] = { name = "Moyen", level = 60, played = 1000, zones = 40 },
  }
  FogbreakerDB.credit = nil
  check(ns.MainChar() == "Gros Pépère", "personnage principal : le plus haut niveau, puis le plus joué (" .. tostring(ns.MainChar()) .. ")")
  ns.SetCredit(false)
  check(not ns.ContributionWithCredit():find("CREDIT;", 1, true), "contribution anonyme par défaut")
  SlashCmdList.FOGBREAKER("contribuer nom")
  check(ns.ContributionWithCredit():find("^FOGBREAKER[^\n]*\nCREDIT;Gros Pépère"), "remercié sous le personnage principal par défaut")
  SlashCmdList.FOGBREAKER("contribuer nom petit")
  check(ns.ContributionWithCredit():find("\nCREDIT;Petit"), "un autre de tes personnages, choisi par son nom")
  check(ns.Fingerprint("FOGBREAKER 1 CONTRIB v0\nCREDIT;Gros Pépère\n  L;1|2;Badlands;1.300;1  \n\n") == "1c7654eeb08a346f",
    "empreinte : même calcul que le script d'intégration (espaces et lignes vides ignorés)")
  check(ns.ContributionWithCredit():find("\nCHECK;%x+$"), "le texte envoyé finit par son empreinte")
  check(not ns.SetCredit(true, "Arthas") and ns.CreditSettings().name == "Petit", "un nom qui n'est pas un de tes personnages : refusé")
  FogbreakerDB.chars["Gros-R"] = { name = "Gros", full = "Gros Pépère", level = 70 }
  check(ns.MainChar() == "Gros Pépère" and ns.SetCredit(true, "gros pépère") and ns.CreditSettings().name == "Gros Pépère",
    "nom complet du personnage (Forever : prénom + nom)")
  FogbreakerDB.credit.name = "Gros"   -- choix fait avant la 1.0.43 : le seul prénom
  check(ns.CreditSettings().name == "Gros Pépère", "ancien choix (prénom seul) : remplacé par le nom complet")
  FogbreakerDB.chars["Gros-R"] = nil
  SlashCmdList.FOGBREAKER("contribute anonymous")
  check(not ns.ContributionWithCredit():find("CREDIT;", 1, true), "/fog contribute anonymous : plus de nom")
  FogbreakerDB.chars = saveChars
  ns.ShowShare("contrib"); ns.ShowShare("export")
  ns.ShowLink(ns.CONTRIB_LINK)
  check(ns.CONTRIB_LINK:find("^https://github.com/Derlys16/fogbreaker/issues/new%?template=share%-data.yml$"), "lien du formulaire prêt à copier")
  -- onglet Crédits : du plus gros contributeur au plus petit, les 5 premiers mis en valeur
  local saveCredits = ns.CREDITS
  ns.CREDITS = { { name = "B", records = 50, zones = 3 }, { name = "A", records = 900, zones = 30 }, { name = "C", records = 50, zones = 9 },
    { name = "D", records = 10 }, { name = "E", records = 5 }, { name = "F", records = 2 }, { name = "G", records = 1 } }
  local sc = ns.SortedCredits()
  check(sc[1].name == "A" and sc[2].name == "C" and sc[3].name == "B" and sc[7].name == "G", "crédits triés : relevés, puis zones")
  ns.SelectTab(6)
  check(true, "onglet Crédits affiché (top 5 + les suivants) sans erreur")
  ns.CREDITS = {}; ns.SelectTab(6); ns.CREDITS = saveCredits; ns.SelectTab(6)
  FogbreakerDB.contribHints = nil; FogbreakerDB.contribAsked = nil
  FogbreakerDB.entries, FogbreakerDB.legs, FogbreakerDB.passes = saveE, saveL, saveW
  ns.Invalidate()
end

-- vue Persos : avec qui finir le plus vite (niveau, vols, vitesse, dernière zone)
do
  local realm = GetRealmName and GetRealmName() or "?"
  local saveChars, saveFP = FogbreakerDB.chars, FogbreakerDB.fp
  FogbreakerDB.chars = {
    ["Grand-" .. realm] = { name = "Grand", full = "Grand Voyageur", realm = realm, faction = "H", level = 60, class = "WARRIOR", zone = "Durotar", t = time() - 7200 },
    ["Petit-" .. realm] = { name = "Petit", realm = realm, faction = "H", level = 8, class = "MAGE", zone = "Durotar", t = time() - 3 * 86400 },
  }
  FogbreakerDB.fp = FogbreakerDB.fp or {}
  local known = {}
  for _, list in pairs(ns.FP) do for _, f in ipairs(list) do if f[4] == "H" or f[4] == "N" then known[f[1]] = true end end end
  FogbreakerDB.fp["Grand-" .. realm] = { known = {}, knownKeys = known, synced = true, v = 3, mapSync = {} }
  local est = ns.CharEstimates()
  check(#est == 2 and est[1].char.name == "Grand" and est[1].minutes < est[2].minutes and est[1].flights > 0 and est[2].high > 0,
    "Persos : le niveau 60 avec ses vols finit avant le niveau 8 (" .. (est[1] and math.floor(est[1].minutes) or -1) .. " min contre " .. (est[2] and math.floor(est[2].minutes) or -1) .. ")")
  check(ns.profile == nil and ns.MyFaction() ~= nil, "Persos : le personnage connecté est rétabli après le calcul")
  FogbreakerDB.azView = "chars"; ns.SelectTab(2); FogbreakerDB.azView = nil
  check(true, "Persos : affichage sans erreur")
  FogbreakerDB.chars, FogbreakerDB.fp = saveChars, saveFP
  ns.Invalidate()
end

-- chemins : listes à envoyer gardées carte par carte, plafond des chemins reçus
do
  local saveP, saveNet = FogbreakerDB.paths, FogbreakerDB.net
  FogbreakerDB.paths, FogbreakerDB.net = nil, nil
  playerMap = 1418; speed = 7; onTaxi = false
  ppx, ppy = 0.200, 0.200; ns.PathTick()
  for k = 1, 10 do ppx = 0.200 + k * 0.005; ns.PathTick() end
  local a = ns.PathOwnRecords()
  check(#a == 1 and a[1]:match("^G,1418,"), "tes chemins : une chaîne pour la carte parcourue")
  check(ns.PathOwnRecords() == a, "tes chemins : liste réutilisée tant que rien ne change")
  playerMap = 1411; ppx, ppy = 0.500, 0.500; ns.PathTick()
  for k = 1, 5 do ppy = 0.500 + k * 0.005; ns.PathTick() end
  local b = ns.PathOwnRecords()
  local m1418, m1411 = 0, 0
  for _, r in ipairs(b) do if r:match("^G,1418,") then m1418 = m1418 + 1 elseif r:match("^G,1411,") then m1411 = m1411 + 1 end end
  check(b ~= a and m1418 == 1 and m1411 == 1, "tes chemins : nouvelle carte ajoutée, l'ancienne gardée")
  -- plafond : une carte trop pleine perd d'abord les passages d'un seul joueur
  local g = ns.PathNetStore(1420, true)
  local max = ns.PATH_NET_MAX
  for i = 1, max + 500 do g.e[i] = (i <= 300) and true or "abc"; if i <= 300 then g.ok = g.ok + 1 else g.n = (g.n or 0) + 1 end end
  local removed = ns.PathNetPrune()
  local total, confirmed = 0, 0
  for _, v in pairs(g.e) do total = total + 1; if v == true then confirmed = confirmed + 1 end end
  check(removed == 500 and total == max and confirmed == 300 and g.ok == 300 and g.n == max - 300,
    "chemins reçus plafonnés à " .. max .. " passages par carte, les confirmés gardés")
  FogbreakerDB.paths, FogbreakerDB.net = saveP, saveNet
  playerMap = 1418
end

-- zone sans haut fait d'exploration : CRITERIA_UPDATE ne relance plus de mise à jour
do
  playerMap = 1454
  ns.Update(false)
  check(ns.state and not ns.state.ach and ns.ExplorationChanged() == false, "capitale : un CRITERIA_UPDATE ne relance pas de mise à jour")
  playerMap = 1418
  check(ns.ExplorationChanged() == true, "changement de zone : la mise à jour est relancée")
  ns.Update(false)
end

-- /fog mem : mesure puis remet les fonctions en place
do
  local before = ns.Update
  CAPTURE = {}
  SlashCmdList.FOGBREAKER("mem 1")
  local printed = table.concat(CAPTURE, "\n")
  CAPTURE = nil
  check(ns.Update == before, "/fog mem : fonctions d'origine remises en place après la mesure")
end

-- données reçues : seuls les vrais changements relancent les calculs lourds
do
  local saveNet, saveRep, saveShare = FogbreakerDB.net, FogbreakerDB.rep, FogbreakerDB.share
  FogbreakerDB.net, FogbreakerDB.rep, FogbreakerDB.share = nil, nil, true
  ns.NetDirty()
  ns.Receive("P,88001,20.0,30.0", "V1-R"); ns.Receive("P,88001,20.0,30.0", "V2-R")
  check(ns.NetPosition(88001) == 20, "position reçue utilisée")
  local v = ns.netVersion
  ns.Receive("P,88001,20.0,30.0", "V1-R"); ns.Receive("P,88001,20.1,30.0", "V3-R")
  check(ns.netVersion == v, "donnée répétée ou qui confirme : aucun recalcul")
  for i = 4, 9 do ns.Receive("P,88001,60.0,70.0", "V" .. i .. "-R") end
  check(ns.netVersion > v and ns.NetPosition(88001) == 60, "consensus déplacé : nouveau résultat, recalcul demandé")
  ns.Receive("W,Elwynn>Westfall,1429,31.0,80.0", "V1-R")
  local w = ns.NetPass("Elwynn>Westfall")
  ns.Receive("W,Elwynn>Westfall,1429,60.0,20.0", "V2-R"); ns.Receive("W,Elwynn>Westfall,1429,60.0,20.0", "V3-R")
  check(w.x == 31 and ns.NetPass("Elwynn>Westfall").x == 60, "passage reçu : suit le consensus")
  v = ns.netVersion
  ns.Receive("D,1418,600,1,0,40", "V1-R"); check(ns.netVersion > v, "nouveau danger : recalcul demandé")
  v = ns.netVersion
  ns.Receive("D,1418,600,1,0,40", "V1-R"); check(ns.netVersion == v, "même danger : aucun recalcul")
  ns.Receive("T,88001,1418,33.0,70.0", "V1-R"); v = ns.netVersion
  ns.Receive("T,88001,1418,33.0,70.0", "V2-R"); check(ns.netVersion == v, "même point d'entrée : aucun recalcul")
  -- expiration : 60 jours sans nouvelles
  local P = FogbreakerDB.net.P
  P[88002] = { vieux = { x = 1, y = 1, t = os.time() - 61 * 86400 } }
  check(ns.NetExpire() == 1 and P[88002] == nil and P[88001] ~= nil, "donnée de plus de 60 jours oubliée, les récentes gardées")
  FogbreakerDB.net, FogbreakerDB.rep, FogbreakerDB.share = saveNet, saveRep, saveShare
  ns.NetDirty()
end

-- progression : gardée tant que rien ne change, refaite après un relevé
do
  local a = ns.AllProgress()
  clock = clock + 20
  check(ns.AllProgress() == a, "progression gardée tant que rien ne change")
  local lv = UnitLevel; UnitLevel = function() return 39 end
  check(ns.AllProgress() ~= a, "progression refaite quand le niveau change")
  UnitLevel = lv
  a = ns.AllProgress(); ns.Invalidate()
  check(ns.AllProgress() ~= a, "progression refaite après une découverte ou un relevé")
end

-- découverte dans une zone absente de la base : pas d'erreur (signalé dans l'issue #6)
do
  playerMap = 2; ppx, ppy = 0.40, 0.65; onTaxi, dead, inCombat = false, false, false
  ns.TrailTick(); ns.ResetTrail(nil, "zone-a", 0, 400, 650)   -- un relevé d'abord : sinon, saut depuis le test précédent
  for k = 0, 10 do clock = clock + 1; ppx = 0.40 + k * 0.01; ns.TrailTick() end
  local ok, err = pcall(ns.CloseTrail, "zone-b", nil)
  check(ok, "zone inconnue : la découverte se termine sans erreur" .. (ok and "" or (" (" .. tostring(err) .. ")")))
end

-- notes de version
check(ns.CHANGELOG and #ns.CHANGELOG > 0, "notes de version chargées")
print("SMOKE OK")
