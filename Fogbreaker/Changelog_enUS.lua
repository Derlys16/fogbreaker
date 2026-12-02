-- Fogbreaker - patch notes in English (one entry per version of Changelog.lua; checked by the build)
local _, ns = ...
ns.CHANGELOG_EN = {
  ["2.14.0"] = { title = "Explore Forever is now Fogbreaker", notes = {
    "New name: Fogbreaker (Explore Forever was already taken on CurseForge). The addon folder is now called Fogbreaker: delete the old ExploreForever folder.",
    "To keep your records, paths and recaps: before starting the game, rename WTF\\Account\\<account>\\SavedVariables\\ExploreForever.lua to Fogbreaker.lua. The addon picks the data up by itself.",
    "New command: /fog (or /fogbreaker; /explo still works). Every command works in English or French: /fog next or /fog suite, /fog flights or /fog vols, /fog map or /fog carte…",
    "New sharing channel: data flows between Fogbreaker players.",
    "Addon description in the in-game addon list in 4 languages.",
  } },
  ["2.13.0"] = { title = "Deutsch, Español, caves", notes = {
    "The interface is now also available in German and Spanish. Default: your game's language (French, German, Spanish, English for the others). FR / EN / DE / ES buttons in the Data tab, or /explo lang de. Patch notes stay in English in those two languages.",
    "Flight paths are also recognized by their position on the flight master's map: they are detected whatever the game's language.",
    "Outside French, flights never seen in game are shown with their English name instead of the French one.",
    "If you stay 30 seconds next to a subzone without it triggering, the addon tells you it may be up high, down below or in a cave.",
  } },
  ["2.12.0"] = { title = "Zone recaps", notes = {
    "When you finish a zone, a recap in chat: subzones discovered, real travel time (breaks and flights don't count) and the starting estimate.",
    "After 2 recaps, the average gap adjusts the time estimates of the route and session planning (between ×0.5 and ×2).",
    "/explo bilan: your latest recaps and the current adjustment.",
    "The average time per subzone can no longer drop to almost zero when two discoveries happen very close together.",
  } },
  ["2.11.0"] = { title = "Built-in arrow", notes = {
    "A movable arrow points to the next step: direction, distance in yards and time left at your speed. It turns green when you're there, and moves on to the next step by itself after each discovery.",
    "Click a step (list or map): the arrow follows it.",
    "Shown by default only if TomTom isn't installed. \"Arrow\" checkbox in the Data tab, or /explo fleche. Right-click the arrow to hide it.",
  } },
  ["2.10.0"] = { title = "Danger map", notes = {
    "The addon remembers where you die and where you go through a hard fight (below half health): elite camps, enemy towns, guards. Ordinary fights don't count.",
    "The route avoids these spots: a straight line through them costs more, and the real path avoids them when possible. The target subzone itself is never penalized.",
    "A danger only counts if it hit a player of your level or higher: where a level 20 died, a level 50 walks through safely.",
    "Dangers shown in red in the \"Paths\" layer, shared (2 players to be kept), relayed and exported.",
  } },
  ["2.9.0"] = { title = "Aim for the edge, not the center", notes = {
    "Each discovery records the exact spot where it triggered: an entry point of the subzone. With points coming from different directions, the route aims at the edge nearest to where you arrive (taking the next step into account), instead of the center.",
    "The visit order is recomputed with these points: a subzone whose edge lies on your way comes earlier.",
    "Entry points are shared (2 players to be kept), relayed and exported. The first 24 recorded points (Badlands, Ashenvale, Durotar, Azshara, Stranglethorn) are already in the base.",
    "In the list, the tooltip shows when a step aims at a learned entry point.",
  } },
  ["2.8.0"] = { title = "Shared paths and relay", notes = {
    "Your paths are sent on the sharing channel in a very compact form (one letter per step). A received path is used as soon as 2 different players walked it.",
    "Other players' paths show in white in the \"Paths\" layer, and are used for drawing and route planning just like yours.",
    "Relay: every player also forwards what the network already confirmed (positions, passes, terrain, shortcuts, paths). Data spreads across the whole server, even between players who are never online at the same time.",
  } },
  ["2.7.0"] = { title = "The real path", notes = {
    "On the world map, the route follows paths actually walked (roads, passes, detours) instead of a straight line, as soon as a known path links two steps.",
    "In a zone with known paths, legs that are still estimated (straight line) are thinner and paler: you can see at a glance what is certain.",
    "The visit order uses real distances along known paths: a subzone that is close as the crow flies but behind a mountain comes later.",
    "A known path that makes a huge detour isn't forced on you: the straight line is still suggested until someone finds better.",
  } },
  ["2.6.1"] = { title = "Smoother", notes = {
    "No more slowdowns on the Azeroth tab: the route is computed 3 times faster, then reused as long as nothing changes (discovery, new flight path, setting, data received).",
    "The addon no longer recomputes everything on every kill or quest progress: only when your zone's exploration progresses or you change zones.",
    "Progress for all zones, your inn and other players' data are cached; the map's \"Paths\" layer is only redrawn when it changed.",
    "The export now also contains what other players sent you (confirmed data only): send it to the developer and everyone benefits from the players you met on the channel.",
  } },
  ["2.6.0"] = { title = "Known paths", notes = {
    "The addon records the paths you actually take: each zone is split into small cells (a few yards), and every step from one cell to the next is remembered, with its direction (you can jump off a cliff without being able to climb back).",
    "Ignored: flights, death and ghost, boats, zeppelins and the tram (you're not moving yourself), teleports. Swimming is tracked separately.",
    "New \"Paths\" layer on the world map (checkbox in the Data tab, or /explo chemins): green where you walked, blue where you swam. /explo chemins effacer forgets the current zone's paths.",
    "First step toward drawing the real path (roads, passes) instead of a straight line, then a route computed on these real distances.",
  } },
  ["2.5.1"] = { title = "Next point on right-click, shorter routes, on/off switch", notes = {
    "Right-click a subzone: it becomes the next point to visit, and the rest of the route is recomputed from it. Right-click again: back to the optimized route. The choice is cleared once the point is discovered.",
    "The \"wrong position\" report is removed (right-click, export, sharing).",
    "Stronger route optimizer: several starting points are tried, and steps can be moved in blocks. On a full Ashenvale run, the route is 3 to 6% shorter.",
    "Terrain measured in Ashenvale, Durotar and Azshara added to the base (e.g. Howling Vale > Bough Shadow, twice as long as a straight line).",
    "ON/OFF button (window and small frame, or /explo pause and /explo on): when paused, nothing on the world map and no automatic waypoints. The addon keeps learning silently.",
  } },
  ["2.5.0"] = { title = "English, self-diagnostic and learned shortcuts", notes = {
    "The addon is now available in English and French. Default: French if your game is in French, English otherwise. Your choice (Data tab or /explo lang) is remembered.",
    "Self-diagnostic: /explo diag (or the Data tab button) checks what works in your game. At login, a line warns you only if something is wrong.",
    "Learned shortcuts: when you travel between two non-adjacent zones without a flight (boat then swimming, a jump…), the addon remembers the departure point and the real time, and suggests this route later. Shared automatically too.",
    "Known shortcut added: Booty Bay boat, then jump into the water toward Durotar.",
    "Technical nodes returned by the game (\"Generic, world target\", old \"zzOLD\" nodes) are no longer shown as unrecognized flights; Moonglade is recognized.",
    "Flight-path steps are numbered like the others, on the map and in the lists.",
    "Travel times are rounded (no more ~10.94117 min).",
    "10 walking passes recorded in Kalimdor (Durotar, Barrens, Mulgore, Ashenvale, Darkshore, Stonetalon) added to the base: the zone exit points to the real pass from the first time.",
  } },
  ["2.4.1"] = { title = "Less timid flight suggestion", notes = {
    "An in-zone flight is suggested as soon as it saves 30 seconds.",
    "More realistic flight estimate: 30 s of waiting, and air routes 15% longer than a straight line.",
  } },
  ["2.4.0"] = { title = "Forever's real flight paths", notes = {
    "Flight path database rebuilt from Forever's official list: 67 flight masters, exact French names, factions and coordinates.",
    "New flights: Wavestrider Coast (Dun Morogh), Summit of Eternity and Tainted Foothills (Mount Hyjal), Powderfuse Port (Riverglades).",
    "Safer recognition: the official name counts, and as a fallback the zone given by the flight master.",
    "Flights tab: \"On the map\" box and a \"Known flights not recognized\" section.",
    "Fix: the Data tab displayed the old Notes content, and the Notes tab was empty.",
  } },
  ["2.3.0"] = { title = "Data tab", notes = {
    "New Data tab: automatic sharing, your records (counters, export, import) and data from other players.",
    "/explo pourquoi explains why a flight is, or isn't, suggested.",
    "Tip in the small frame when the next subzone is far and your flights aren't known yet.",
  } },
  ["2.2.0"] = { title = "Automatic sharing", notes = {
    "Records travel automatically between players who have the addon (same realm and faction), on a discreet hidden channel.",
    "Anti-pollution: received data is only used if at least 3 different players agree.",
    "A guide position reported wrong by 3 players leaves the route, then is replaced by the players' confirmed position.",
    "No player names kept; data checked on reception; toggle in the Data tab or /explo partage.",
  } },
  ["2.1.1"] = { title = "Take the flight!", notes = {
    "In a zone, if a flight is clearly faster to reach the next subzone, a \"Fly to…\" step appears first, with a marker on your flight master.",
    "On the world map, the flight segment is drawn in blue.",
  } },
  ["2.1.0"] = { title = "Learned terrain", notes = {
    "The addon learns the terrain: between two discoveries it measures the distance really travelled and compares it to a straight line.",
    "Clean measurements: stops, AFK, flights, deaths, teleports and mostly-combat trips are ignored.",
    "Learned terrain improves route order and crossing times, and is exported.",
  } },
  ["2.0.0"] = { title = "Exact positions everywhere", notes = {
    "549 exact positions for the 43 zones of the Legacy challenges, from Wowhead's Forever guide.",
    "Positions are linked to each criterion's ID: they work whatever the game language.",
    "If an update fixes a position you reported, your report is cleared and you're told in chat.",
  } },
  ["1.9.2"] = { title = "Report fix", notes = {
    "A position reported as wrong no longer drives the route: it moves to the end of the list, without a marker.",
  } },
  ["1.9.1"] = { title = "Report an error", notes = {
    "Right-click a subzone or flight path to report its position as wrong; the real position is attached when you discover it, and included in the export.",
  } },
  ["1.9.0"] = { title = "The addon learns as you play", notes = {
    "Automatic recording of positions at each discovery, real passes between zones, flight and crossing times, movement speed.",
    "Reliability shown for each position; export/import; hearthstone; untangled in-zone route.",
    "Characters view and 30 min / 1 h / 2 h sessions.",
  } },
  ["1.8.0"] = { title = "Where to go next?", notes = {
    "\"What's next?\": once your zone is done, the most worthwhile next zone from your position (boat, flight or on foot).",
    "Redesigned Azeroth tab with continent filters and an optimized Route view.",
    "New Flights tab.",
  } },
  ["1.7.1"] = { title = "Flight path fix", notes = {
    "Flight paths are no longer suggested until the addon knows which ones you have.",
  } },
  ["1.7.0"] = { title = "The route on the map", notes = {
    "World map: missing subzones and flights to pick up are shown, numbered and linked in route order.",
  } },
  ["1.6.0"] = { title = "Lighter, and flight paths", notes = {
    "Small minimalist frame by default, with + / - to expand or collapse.",
    "Your faction's unknown flight paths are added to the route.",
  } },
  ["1.5.0"] = { title = "Legacy challenges", notes = {
    "Progress of the exploration Legacy challenges, and per-zone advice based on your level and faction.",
  } },
  ["1.4.0"] = { title = "Riverglades complete", notes = { "All 12 Riverglades subzones have a position." } },
  ["1.3.0"] = { title = "The big redesign", notes = {
    "Window with tabs, minimap button, celebrations and in-game patch notes.",
  } },
  ["1.2.1"] = { title = "Fix", notes = { "Redridge Canyons position fixed." } },
  ["1.2.0"] = { title = "Zones with an article", notes = { "Zones whose French name starts with an article are recognized." } },
  ["1.1.0"] = { title = "Forever compatibility", notes = { "Interface number 16001: the addon is no longer marked incompatible." } },
  ["1.0.0"] = { title = "First version", notes = {
    "List of missing subzones, TomTom markers in the shortest order, coordinates for 40 zones.",
  } },
}
