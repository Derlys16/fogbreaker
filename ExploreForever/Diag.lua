-- Explore Forever - autodiagnostic
-- Vérifie dans le vrai client ce qui ne peut pas être testé ailleurs.
-- Au chargement : silencieux si tout va bien, une ligne s'il y a un problème.
local ADDON, ns = ...
local T = function(s, ...) return ns.T(s, ...) end

local OK, BAD, INFO = "ok", "bad", "info"

function ns.Diagnose()
  local r = {}
  local function add(status, label, detail) r[#r + 1] = { status = status, label = label, detail = detail } end

  -- position du joueur
  local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
  local x = pos and pos.GetXY and pos:GetXY()
  if x then add(OK, T("Position du joueur"), T("carte %s", tostring(mapID)))
  else add(INFO, T("Position du joueur"), T("indisponible ici (instance, bateau ?)")) end

  -- coordonnées du monde (distances, relief, raccourcis en vol)
  local worldOk = false
  if mapID and C_Map.GetWorldPosFromMapPos and CreateVector2D then
    local ok, _, wp = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0.5, 0.5))
    worldOk = ok and wp ~= nil
  end
  add(worldOk and OK or BAD, T("Coordonnées du monde"),
    worldOk and T("distances, relief et conseils de vol actifs") or T("indisponibles : distances et conseils de vol désactivés"))

  -- hauts faits d'exploration et leurs positions
  local achs, linked, crit, total = ns.achs or {}, 0, 0, 0
  for _, a in ipairs(achs) do
    if a.mapID then linked = linked + 1 end
    local n = GetAchievementNumCriteria(a.id) or 0
    for i = 1, n do
      local _, _, _, _, _, _, _, _, _, critID = GetAchievementCriteriaInfo(a.id, i)
      total = total + 1
      if critID and ns.CRIT and ns.CRIT[critID] then crit = crit + 1 end
    end
  end
  add(#achs > 0 and OK or BAD, T("Hauts faits d'exploration"), T("%d trouvés, %d reliés à leur carte", #achs, linked))
  if #achs > 0 then
    add(crit > 0 and OK or BAD, T("Positions exactes"), T("%d sous-zones sur %d reconnues par leur identifiant", crit, total))
  end

  -- points de vol
  local taxiApi = NumTaxiNodes and TaxiNodeName and true or false
  add(taxiApi and OK or BAD, T("Carte des maîtres de vol"), taxiApi and T("lisible") or T("illisible"))
  local mapTaxi = false
  if mapID and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap then
    local ok, nodes = pcall(C_TaxiMap.GetTaxiNodesForMap, mapID)
    mapTaxi = ok and type(nodes) == "table"
  end
  add(INFO, T("Vols lus sur la carte du monde"), mapTaxi and T("oui") or T("non (il faut ouvrir un maître de vol)"))
  add(ns.FlightsSynced() and OK or INFO, T("Vols synchronisés"),
    ns.FlightsSynced() and T("oui") or T("pas encore : ouvre la carte d'un maître de vol"))
  local unmatched = ns.UnmatchedFlights and ns.UnmatchedFlights() or {}
  if #unmatched > 0 then add(BAD, T("Vols non reconnus"), table.concat(unmatched, " ; ")) end

  -- partage automatique
  local s = ns.NetStatus and ns.NetStatus()
  if s then
    if not s.enabled then add(INFO, T("Partage automatique"), T("désactivé"))
    elseif s.joined then add(OK, T("Partage automatique"), T("canal rejoint, %d joueur(s) entendu(s)", s.heard))
    else add(BAD, T("Partage automatique"), T("canal non rejoint")) end
  end

  -- marqueurs et carte
  add(INFO, "TomTom", (TomTom and TomTom.AddWaypoint) and T("détecté") or T("absent : un seul repère natif à la fois"))
  local child = WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
  local canDraw = child and child.CreateLine and true or false
  add(canDraw and OK or BAD, T("Trajet sur la carte du monde"), canDraw and T("disponible") or T("indisponible"))

  -- pierre de foyer et vitesse
  local h = ns.Hearth and ns.Hearth()
  local bind = GetBindLocation and GetBindLocation()
  if h then add(OK, T("Pierre de foyer"), T("%s (%s)", h.name, h.ready and T("prête") or T("%d min", h.remain)))
  else add(INFO, T("Pierre de foyer"), bind and T("auberge « %s » non reconnue", bind) or T("aucune auberge")) end
  local _, label = ns.SpeedFactor()
  add(GetUnitSpeed and OK or BAD, T("Vitesse de déplacement"), label)
  return r
end

function ns.PrintDiagnostic(onlyProblems)
  local r = ns.Diagnose()
  local bad = 0
  for _, c in ipairs(r) do if c.status == BAD then bad = bad + 1 end end
  if onlyProblems then
    if bad > 0 then ns.Print(T("diagnostic : %d problème(s) détecté(s). Tape |cffffd100/explo diag|r pour le détail.", bad)) end
    return bad
  end
  ns.Print(T("diagnostic (v%s) :", ns.VERSION))
  for _, c in ipairs(r) do
    local tag = c.status == OK and "|cff7fff7fOK|r" or (c.status == BAD and "|cffff5f5f" .. T("PROBLÈME") .. "|r" or "|cff9d9d9d" .. T("info") .. "|r")
    DEFAULT_CHAT_FRAME:AddMessage(string.format("  [%s] %s : %s", tag, c.label, c.detail or ""))
  end
  if bad > 0 then ns.Print(T("copie ces lignes au développeur, elles l'aideront à corriger.")) end
  return bad
end

ns.On("LOGIN", function()
  C_Timer.After(25, function() pcall(ns.PrintDiagnostic, true) end)
end)
