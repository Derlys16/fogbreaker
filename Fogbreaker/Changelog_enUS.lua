-- Fogbreaker - patch notes in English (one entry per version of Changelog.lua; checked by the build)
local _, ns = ...
ns.CHANGELOG_EN = {
  ["1.0.59"] = { title = "Readable Characters view", notes = {
    "Characters view: the line under each character's name (level, known flight paths, last login) no longer overlaps the name. Text that is too long is cut with “…”.",
  } },
  ["1.0.58"] = { title = "A player's contribution", notes = {
    "Contribution integrated (issue #9): 329 record(s) added to the base (Alterac Mountains, Arathi Highlands, Ashenvale, Azshara…). Thank you Marnak Ashenhide!",
  } },
  ["1.0.57"] = { title = "A player's contribution, sorted by hand", notes = {
    "Contribution integrated (issue #6): 29 record(s) added to the base (Badlands, Dun Morogh, Duskwood, Elwynn Forest, Loch Modan, Redridge Mountains, Riverglades, Westfall). Thank you Basir Perry!",
    "14 terrain measurements distorted by the bug fixed in 1.0.55 (already released in 1.0.56 through sharing between players) are removed from the base.",
  } },
  ["1.0.56"] = { title = "A player's contribution", notes = {
    "Contribution integrated (issue #7): 581 record(s) added to the base (Alterac Mountains, Ashenvale, Badlands, Hillsbrad Foothills…). Thank you Gros Pépère!",
  } },
  ["1.0.55"] = { title = "Fix: unknown zone", notes = {
    "A discovery in a zone missing from the base (a Forever-only zone…) caused the error \"Core.lua:1540: table index is nil\" on every update, and the addon stayed stuck in that zone. Fixed (thanks for the report, issue #6).",
  } },
  ["1.0.54"] = { title = "Even fewer calculations", notes = {
    "Data received from other players: heavy calculations only restart when the result really changes. Before, already known data was enough.",
    "Zone progress is kept as long as nothing changes (discovery, record, level, continent), instead of being recomputed every 3 seconds.",
    "Weighing the trust of received data creates much less memory, with identical results.",
    "Positions, crossings and shortcuts that nobody has sent again for 60 days are forgotten at login.",
  } },
  ["1.0.53"] = { title = "Smoother in game", notes = {
    "Sharing restarted every heavy calculation (route, \"What next?\", map) on each piece of data received: with many players, the game froze for an instant and your character could snap back. These calculations now follow at most every 15 seconds.",
    "Paths to send and relay are prepared map by map: a step or a received record no longer recomputes everything.",
    "A zone's path graph is no longer rebuilt at every step: at most every 10 seconds, right away after a big change.",
    "Paths received from other players are capped at 8,000 passages per zone, dropping first those sent by a single player: smaller saved data and less memory.",
    "In a zone without an exploration achievement (capital city…), every achievement progress restarted a full update twice a second: fixed.",
    "The list of confirmed data relayed to other players, costly to prepare, is rebuilt at most every 10 minutes (instead of every minute).",
    "Shared data (your paths, what others confirmed) is now prepared in the background, a few milliseconds per frame: it created over 30 MB at once and froze the game, especially shortly after login.",
    "When the arrow is hidden, its check every 5 s no longer recomputes \"What next?\"; and \"What next?\" is recomputed at most every 30 s (instead of 10).",
    "New /fog mem command: measures for 30 s the memory each part of the addon creates, to copy to the developer.",
  } },
  ["1.0.52"] = { title = "A player's contribution", notes = {
    "Contribution integrated (issue #5): 20 record(s) added to the base (Darkshore, Mount Hyjal, Mulgore, Teldrassil…). Thank you Basir Perry!",
  } },
  ["1.0.51"] = { title = "A player's contribution", notes = {
    "Contribution integrated (issue #4): 226 record(s) added to the base (Arathi Highlands, Burning Steppes, Durotar, Hillsbrad Foothills…). Thank you Gros Pépère!",
  } },
  ["1.0.50"] = { title = "Characters: who finishes fastest", notes = {
    "An explored zone counts for the whole account, so counting zones per character made no sense. The Characters view now ranks your characters by the estimated time to finish the challenge, with each one's flights, level, speed and last position. It also flags zones too high for them and when they last logged in.",
    "Once the Legacy point is earned, the view simply says so: it counts for the whole account.",
  } },
  ["1.0.49"] = { title = "Window in front", notes = {
    "The main window and the compact frame now show above action bars, unit frames and other addons. Clicking one brings it in front of the other windows.",
  } },
  ["1.0.48"] = { title = "Contributions: trust by default", notes = {
    "Records you send are integrated and released right away as long as they are plausible. An odd record (out of limits, far from its subzone, pass between non-neighbouring zones…) is simply left out and costs its author some trust. A contributor who piles up too many has their submissions reviewed by hand.",
    "Shortcuts and position fixes are kept aside for a manual check; the rest of the submission is released as usual.",
  } },
  ["1.0.47"] = { title = "Contribution fingerprint", notes = {
    "The text in the \"Contribute\" window now ends with a fingerprint (CHECK line). A text cut off while copying or edited by hand is refused by the automatic integration, with an answer explaining how to resend it. The text stays readable: you still see exactly what you send.",
  } },
  ["1.0.46"] = { title = "Contributions integrated automatically", notes = {
    "Records sent through the GitHub form are now checked and integrated automatically: if everything is plausible, a new version goes out right away and the player gets an answer on their submission. Otherwise, it waits for a manual review.",
    "Checks: format, values within limits, entry points close to their subzone, passes between neighbouring zones, proper credit name, size, and at most 5 automatic releases per day.",
  } },
  ["1.0.45"] = { title = "The contribution counter no longer climbs on its own", notes = {
    "The number on the \"Contribute\" button and the reminders now only count your own records. What automatic sharing teaches you from other players arrives even when you stand still: it is still attached to the text as a bonus, but no longer raises the counter.",
    "3 more terrain measurements in the base (received through sharing).",
  } },
  ["1.0.44"] = { title = "First contribution integrated", notes = {
    "First contribution received through the form and added to the base: 6 terrain measurements between subzones (Durotar, The Barrens, Mulgore…) and the terrain of The Barrens and Dustwallow Marsh. Thank you Gros Pépère!",
    "Fix: a credit choice made before 1.0.43 kept only the first name (\"Gros\"). It is now always the full name.",
  } },
  ["1.0.43"] = { title = "Full character names", notes = {
    "On Forever, a character has a full name (\"Gros Pépère\") but the game only gave the first name. The credits selector, the Characters view and the ranking now use the full name (updated the next time you log in on each character).",
  } },
  ["1.0.42"] = { title = "Form link", notes = {
    "\"Contribute\" window: a \"Form link\" button. The game cannot open web pages, so it shows the GitHub form link already selected: Ctrl+C, then paste it into your browser.",
  } },
  ["1.0.41"] = { title = "Zone names in English", notes = {
    "Addon in English on a game in another language: the 43 zones now show their English name everywhere (tabs, compact frame, arrow, messages). Subzones too, when the base knows their English name; otherwise the game's name is kept.",
    "Slightly wider tabs: \"Azeroth\" and the others are no longer cut off. Wider \"Characters\" button.",
  } },
  ["1.0.40"] = { title = "Credits tab", notes = {
    "New Credits tab (the crown): credited contributors from biggest to smallest, with the records they added to the base and the zones they covered. The top 5 stand out (gold, silver and bronze medals, progress bar), the others are listed below, and anonymous explorers are counted together.",
    "At the bottom of the tab: your place in the ranking, or how many records you could add, with the Contribute button.",
    "The Notes tab now only holds the patch notes. The main window is slightly wider to fit the new tab.",
  } },
  ["1.0.39"] = { title = "Credits: pick one of your characters", notes = {
    "\"Contribute\" window: no more free text for the name, but a ‹ › selector among your characters, in class colour. Your main character comes first: highest level, then most played with the addon, then furthest in exploration.",
    "/fog contribute name <character> now only accepts one of your characters.",
  } },
  ["1.0.38"] = { title = "Thank you, Gros Pépère", notes = {
    "Contributors are credited by their character name: first on the list, Gros Pépère.",
  } },
  ["1.0.37"] = { title = "Get credited, or stay anonymous", notes = {
    "\"Contribute\" window: a \"Credit me as\" checkbox with the name of your choice (your character's by default). Ticked, your name is attached to the text you send and you appear in the Notes tab and on the CurseForge page. Unticked (the default), you stay anonymous. Your choice is remembered.",
    "As a command: /fog contribute name <name>, or /fog contribute anonymous.",
  } },
  ["1.0.36"] = { title = "Readable contribution window", notes = {
    "Fix: in the \"Contribute\" window (and Export/Import), the explanation no longer runs under the text. The window also gets the journal style.",
    "Fix: records you had already sent came back in \"Contribute\". The base now keeps several entry points per subzone and recorded dangers, and they are no longer offered once integrated.",
    "Richer base: 4 more entry points (Plaguelands), 2 dangers (Eastern Plaguelands), 2 terrain measurements.",
  } },
  ["1.0.35"] = { title = "Contribute to the base", notes = {
    "New \"Contribute\" button (Data tab, or /fog contribute): it gathers only what the addon's base doesn't have yet (entry points, terrain, passes, transport times, dangers, your corrections). The number on the button tells how many records you would add, and its tooltip in which zones.",
    "Paste the text on GitHub (Issues › \"Share my records\"): what you send goes into the next version, for every player from install, on every realm. You can also drop your Fogbreaker.lua file there directly.",
    "When you finish a zone the base barely knows, a single message suggests it (/fog contribute off to hide it).",
    "Notes tab: contributors who wish are thanked there by name.",
  } },
  ["1.0.34"] = { title = "A single Legacy point", notes = {
    "Fix: the exploration Legacy challenge gives a single point, for all 43 zones of Azeroth (23 in the Eastern Kingdoms, 20 in Kalimdor), not one per continent. The Azeroth tab, the Characters view and /fog all now count it that way.",
    "Effect on routes: the addon no longer pushes you toward the continent \"closest to its point\". It favours the one you are on, to finish it before crossing and avoid trips back and forth.",
  } },
  ["1.0.33"] = { title = "Riverglades boat timed", notes = {
    "Forever's boat between Tanaris and Riverglades uses its real time, recorded through sharing (~4.5 min, waiting included), instead of the estimate.",
  } },
  ["1.0.32"] = { title = "The arrow no longer gets stuck", notes = {
    "A chosen destination (\"Heading to …\") kept the arrow even when you changed plans. It is now dropped, with a message, if you head into a zone off the planned route or discover three subzones on the way. You can also cancel it: right-click \"Heading to …\" (compact frame) or the destination (Zone tab), the Clear button, or /fog stop.",
    "The arrow shows \"Heading to …\" when it follows a destination, so you know why it is not showing the zone.",
    "If a zone change goes unnoticed, the state is rebuilt at the next check (every 3 s). An error during the update is reported in chat instead of freezing everything.",
    "New: /fog diag arrow tells what the arrow follows and why.",
    "Zeppelins and boats timed in game: their real time (2 to 3 min for zeppelins, waiting included) replaces the estimate, and they keep their name in the route.",
    "Your latest export added to the base: 216 entry points, 207 terrain measurements between subzones, 22 more zones for terrain, 60 passes between zones.",
  } },
  ["1.0.31"] = { title = "Complete translations", notes = {
    "Fix: with a language chosen in the addon (rather than the game's), a few labels stayed in the game's language, even after /reload: \"Place markers\", \"Route\", \"Hide done\". They now follow the chosen language right away.",
    "Last texts translated: \"Known.\" on the map, faction and continents in the Characters view, flight diagnostics.",
    "A test now checks with every version that the whole interface (tabs, tooltips, compact frame, messages) shows in English without a single French word.",
    "Zone and subzone names stay the game's, as on your map. Patch notes are in French and English (English for German and Spanish).",
  } },
  ["1.0.30"] = { title = "The compact frame as a journal", notes = {
    "The compact frame gets the travel journal style: aged page, engraved title underlined with a gold flourish, numbered steps in seals, zone and flight icons.",
    "Alts: your records (positions, passes, terrain, paths) serve all your characters, but a shortcut learned aboard a transport is no longer suggested to a character of the other faction. Progress stays per character.",
    "The \"native marker\" text under the title is gone: only \"TomTom\" is shown, when markers go through that addon.",
  } },
  ["1.0.29"] = { title = "Journal touch-ups", notes = {
    "Fix: some lines of the Zone tab used the title font. Only section titles are engraved now.",
    "Fix: choosing another destination immediately updates the compact frame and the arrow.",
  } },
  ["1.0.28"] = { title = "The nearest departure counts", notes = {
    "Routes now count the time to reach the first step's departure from where you are (zeppelin tower, dock, flight master, zone exit), and from the inn after using your hearthstone.",
    "Example: hearthstone set in Grom'gol, heading to Feralas: it is now hearth, zeppelin to Orgrimmar (right next to the inn), then flight. Before, the Booty Bay boat, at the other end of the zone, counted just as much.",
    "Your jump off the boat toward Durotar, if learned, is now only used to reach Durotar from the dock.",
  } },
  ["1.0.27"] = { title = "The travel journal", notes = {
    "New look for the main window, like a travel journal: aged page, gold corner ornaments, a faint compass rose, leather tabs with icons, engraved section titles underlined with an ink flourish.",
    "Zone tab: numbered steps in seals, ink ticks for explored subzones, each zone's icon in \"What next?\".",
    "The \"jump off the boat toward Durotar\" shortcut is removed from the base: the boat to Ratchet (or the zeppelin) does better.",
  } },
  ["1.0.26"] = { title = "More sensible routes after a shortcut", notes = {
    "Fix: to reach Tanaris from Stranglethorn, the addon suggested jumping off the boat toward Durotar and then taking a flight. It now suggests the boat to Ratchet, then the flight. A learned shortcut (jumping off a boat, a tunnel…) rarely ends at a flight master: a flight right after it now counts the walk to reach one.",
  } },
  ["1.0.25"] = { title = "Choose your destination", notes = {
    "\"What next?\": new \"Choose another destination…\" line. It lists every zone you have left, nearest first, by continent, with travel time and levels. One click and the arrow guides you there zone by zone.",
    "Azeroth tab: clicking a zone also makes it your destination.",
    "Clearer Zone tab: \"To explore\", \"Before leaving\" and \"What next?\" sections, with already explored subzones collapsed in their own section (click to expand).",
  } },
  ["1.0.24"] = { title = "Readable Data tab, new zones in the base", notes = {
    "Data tab: the sharing texts no longer overlap. The detailed explanation is in the tooltip of the \"Enabled\" checkbox.",
    "Your records and your friend's added to the base: Silverpine Forest, Tirisfal Glades, Western and Eastern Plaguelands, Hillsbrad Foothills, Deadwind Pass, Stranglethorn Vale, Swamp of Sorrows (entry points, terrain, passes between zones).",
    "New known shortcut: the Grom'gol zeppelin to Undercity.",
  } },
  ["1.0.23"] = { title = "The arrow follows the right step", notes = {
    "Fix: after discovering the step the arrow was following (without reaching its exact marker), the arrow kept pointing at it instead of moving on to the next step of the route.",
  } },
  ["1.0.22"] = { title = "Weighted trust between players", notes = {
    "No more fixed 3-player threshold: each piece of received data has a confidence score. A single player is enough when nothing better exists (your own records and the guide still come first); two players agreeing confirm it.",
    "Your game checks the others: when you discover a subzone or cross a pass, players who had it right earn trust, those who were wrong lose it. Three mistakes with nothing correct and the player is ignored.",
    "The tooltip shows the confidence (\"Recorded by one player (confidence 50 %)\", \"Confirmed by 4 players (confidence 94 %)\"). The Data tab counts trusted and ignored players.",
    "Dangers stay stricter (two players, or one already verified), and only data that is sure enough is relayed.",
  } },
  ["1.0.21"] = { title = "Full export of received data", notes = {
    "The export now also contains everything other players sent you, even what isn't confirmed yet (with a single friend, nothing ever is: it takes 2 or 3 players). The developer sorts it before adding it to the base. No names, only a fingerprint per player.",
    "Stonetalon and Tirisfal records (entry points, terrain) added to the base.",
  } },
  ["1.0.20"] = { title = "The Fogbreaker icon", notes = {
    "Fogbreaker has its own icon (the compass on a fogged map): in the addon list, at the top of the window and on the minimap button.",
  } },
  ["1.0.19"] = { title = "Portals and Wavestrider Coast", notes = {
    "A mage portal (or a summon) is no longer learned as a \"shortcut\": a position jump is only accepted after a real boat or zeppelin ride. The false Durotar > Tirisfal Glades 1-min shortcut is erased.",
    "Wavestrider Coast (Dun Morogh) is now Alliance only: the game doesn't show it to the Horde. The Horde flight list is now checked in game on both continents.",
  } },
  ["1.0.18"] = { title = "Flight list checked in game", notes = {
    "Horde flight list for Kalimdor checked against the game: it matches.",
    "Powderfuse Port removed from flight paths: the game only keeps an old, abandoned point there that can't be discovered. You still get there by the boat from Tanaris.",
    "The Moonglade flight shows its in-game French name.",
  } },
  ["1.0.17"] = { title = "Fly first to a far departure", notes = {
    "When the departure toward the next zone is far away in your zone (the Booty Bay dock from Grom'gol, for example), the addon checks whether an in-zone flight gets you there faster. If so, the arrow and waypoint aim at the flight master first, and the map shows the flight in blue, then the rest of the way. No more straight line across the sea.",
  } },
  ["1.0.16"] = { title = "Flights: one continent no longer erases the other", notes = {
    "Opening an Eastern Kingdoms flight master made the addon forget Kalimdor's undiscovered flights, which showed as \"known\" again (35/36). Each flight's state is now kept per continent, and read on both continents at every visit.",
  } },
  ["1.0.15"] = { title = "Technical flight names", notes = {
    "Technical names the game leaves behind (\"zzOLDPowderfuse Port\") are no longer used to display a flight: Powderfuse Port gets its name back.",
    "/fog diag flights now lists both continents' flight paths with their state, without needing to be at a flight master.",
  } },
  ["1.0.14"] = { title = "Known flights, continued", notes = {
    "A flight the game marks as undiscovered is never counted as known anymore, whatever the source (flight master map, world map, recognized name).",
    "The flight master's map is read again half a second after it opens: flight path states can arrive a moment later.",
    "/fog diag flights also shows how many flights the game reports as undiscovered.",
  } },
  ["1.0.13"] = { title = "Departures in capital cities", notes = {
    "In a capital city (Orgrimmar, Thunder Bluff, Undercity, Stormwind, Ironforge), the waypoint, arrow and line aim at the city's real flight master. They used to take the surrounding zone's coordinates and land in the wrong place.",
    "More generally, a departure (dock, tower, pass) is converted onto the map you're on.",
    "The tooltip of a flight, boat or zeppelin departure no longer says \"Estimated exit\".",
  } },
  ["1.0.12"] = { title = "Known flights: the real fix", notes = {
    "On WoW Forever, the flight master's map also shows flights you haven't discovered yet. The addon read them as known (Bloodvenom Post, Everlook…). It now relies on the state the game gives each flight (undiscovered = ignored). Thanks for the diagnostic!",
    "Your known flights reset one last time: open a flight master's map to sync them again.",
  } },
  ["1.0.11"] = { title = "Departure tooltip", notes = {
    "On the world map, the departure point toward the next zone has its own tooltip: \"Departure to Felwood\", the pass to take, its coordinates, and whether it was recorded in game or only estimated. No more \"». at the pass\" with an unrelated reliability line.",
  } },
  ["1.0.10"] = { title = "Flight diagnostic", notes = {
    "New command /fog diag flights, to type with a flight master's map open: it lists what the game says about each flight path, to fix known-flight detection on WoW Forever.",
  } },
  ["1.0.9"] = { title = "Reliable known flights", notes = {
    "Fix: flight paths you never took (Bloodvenom Post, Everlook…) showed as \"known\". The world map returns every flight path of the zone, and without a clear flag the addon thought they were discovered. Only flights the game explicitly marks as discovered count now.",
    "Your known flights reset once: open a flight master's map to sync them again (flights to check are marked \"?\" meanwhile).",
  } },
  ["1.0.8"] = { title = "Named passes", notes = {
    "When the way into the next zone isn't obvious, the instruction names it: \"On foot to Ashenvale, through the Talondeep Path tunnel (cave northeast of Windshear Crag)\", \"through the pass north of Nijel's Point\", \"by the trail southwest of the Charred Vale\". No more waypoint that looks like a bug.",
    "The \"What's next?\" tooltip details the first step, and the small frame reminds you of the pass to take while guiding.",
    "\"Flight\", \"Boat\", \"Zeppelin\" and \"Tram\" are now translated in instructions.",
  } },
  ["1.0.7"] = { title = "Zone-by-zone guidance", notes = {
    "Picking a zone in \"What's next?\" makes it your destination: the arrow, the line and the waypoint lead you zone by zone (e.g. Stonetalon > Ashenvale > Felwood). In each new zone, the waypoint moves to the next departure by itself.",
    "The small frame shows the destination and the remaining steps. \"What's next?\" lists every zone to cross, not only the first one.",
    "Clicking a subzone drops the destination, and guidance stops once you arrive.",
    "Stonetalon <> Ashenvale pass: the waypoint now aims at the Talondeep Path tunnel, northeast of Windshear Crag, instead of the map corner.",
  } },
  ["1.0.6"] = { title = "Desolace and Stonetalon records", notes = {
    "Desolace - Stonetalon pass moved onto the real path: 54, 3 on the Desolace side, 30, 78 on the Stonetalon side (at the exit of the Charred Vale).",
    "Learned shortcut: from Mulgore (northwest) to Desolace in ~2 min through Shen'dralas and Skywatch Plateau. Routes suggest it.",
    "Entry points for Tethris Aran, Nijel's Point and Shadowbreak Ravine, plus Desolace terrain, added to the base.",
  } },
  ["1.0.5"] = { title = "Arrow and line to the next zone", notes = {
    "When your zone is done, the arrow points by itself to the departure toward the best next zone (exit on foot, dock, flight master).",
    "Click a \"What's next?\" option: the arrow and a line on the world map lead to the waypoint. They go away once you reach it or change zones.",
  } },
  ["1.0.4"] = { title = "Desolace - Stonetalon pass", notes = {
    "The \"On foot to Stonetalon Mountains\" waypoint now aims at the real pass: Nijel's Point pass north of Desolace, which comes out southwest of the Charred Vale. It used to aim at a random spot in the mountains.",
  } },
  ["1.0.3"] = { title = "Path through Shen'dralas", notes = {
    "Forever's new path is now known: Shen'dralas links Mulgore (through Skywatch Plateau) and Desolace (through the Valley of Bones). Routes and \"What's next?\" can now go on foot from Mulgore to Desolace that way.",
    "The assumed link between Feralas and Shen'dralas is removed: no source confirms it.",
  } },
  ["1.0.2"] = { title = "What's next? from capitals", notes = {
    "In a capital city (Orgrimmar, Thunder Bluff, Undercity, Stormwind, Ironforge, Darnassus), the small frame now suggests the most worthwhile next zone, starting from the zone around the city.",
  } },
  ["1.0.1"] = { title = "Arrow fix", notes = {
    "An arrow error could repeat hundreds of times: it is now stopped right away, the arrow hides itself and the error message is shown once in chat.",
  } },
  ["1.0.0"] = { title = "First release", notes = {
    "The subzones you still have to discover, in the shortest order, with distance and estimated time at your speed (mount, travel forms, real measurements).",
    "Exact position of every subzone from Wowhead's Forever guide, plus learned entry points: the route aims at the edge of the subzone nearest to where you arrive.",
    "Azeroth tab: progress toward the 3 exploration Legacy points, optimized route per continent (on foot, flights, boats, zeppelins, tram, hearthstone) and 30 min, 1 h or 2 h sessions.",
    "\"What's next?\": the most worthwhile next zone from where you stand, comparing walking, boats and flights.",
    "Your faction's flight paths: the ones you're missing, shown on the map (red = unknown), and the in-zone flight to take when it saves time.",
    "Numbered route on the world map, TomTom waypoints or a built-in arrow (direction, distance, time left).",
    "The addon learns the terrain: paths actually walked, detours around mountains, shortcuts (boat then swim…), dangerous spots (deaths, hard fights) the route avoids.",
    "Automatic, anonymous sharing between Fogbreaker players (same realm and faction), with relaying: data is only used once several players confirm it. Can be turned off in the Data tab.",
    "Right-click a subzone to make it your next stop. ON/OFF button to hide everything from the map.",
    "Zone recaps and time estimates calibrated on your own pace.",
    "Interface in English, French, German and Spanish; /fog commands in English or French (/fog next or /fog suite…). /fog diag for a self-diagnostic.",
  } },
}
