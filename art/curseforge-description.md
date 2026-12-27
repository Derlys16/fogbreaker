# Fogbreaker

*Exploration guide and GPS for WoW Forever: unexplored zones and subzones, fastest route, flight paths, arrow and map path.*

**Finish the exploration Legacy challenge (Explore Azeroth) of WoW Forever as fast as possible.**
Looking for an exploration addon, an explorer achievement helper or a GPS to find your unexplored areas? That is what Fogbreaker does, from your first missing subzone to the last one.

One Legacy point for exploring all 43 zones of Azeroth (23 in the Eastern Kingdoms, 20 in Kalimdor). Fogbreaker tells you which subzones you're missing, in which order to visit them, and how to get there: on foot, by flight path, boat, zeppelin or tram — for your faction, at your speed.

## What it does

- **Optimized route inside each zone**: numbered steps based on real distances, terrain and dangerous spots, with distance and time to each one.
- **"What next?"** when a zone is done: compares walking, flights, boats and zeppelins (with their real, in-game timed durations), counts the walk to the dock, the tower or the flight master, and suggests the fastest options. It favours finishing your continent before crossing, to avoid trips back and forth.
- **Choose any destination**: every zone you still have to explore, nearest first, with travel time and levels. One click and the arrow guides you there zone by zone. You can also click a zone in the *Azeroth* tab.
- **Built-in arrow** (distance, time left), **numbered route on the world map**, or TomTom waypoints if you use it.
- **Flight paths** of your faction: which ones you're missing, shown on the world map, and in-zone flight shortcuts when they save time.
- **Learns the real ground**: paths you actually walk, detours around mountains, the exact spot where each subzone triggers, passes between zones, places where players die. Routes get better the more people play.
- **Your characters at a glance**: exploration counts for the whole account, so Fogbreaker tells you which of your characters would finish the challenge fastest (level, known flight paths, speed, last position), and which zones are still too high for each one. What you learn on one character helps all your alts.
- **Travel journal look**: aged page, leather tabs, gold ornaments, and a matching compact frame to keep your next steps in view.
- **Zone recaps** and time estimates calibrated on your own pace.
- Right-click a subzone to make it your next stop. ON/OFF switch to hide everything from the map.
- **English, Français, Deutsch, Español**, whatever your game language.

## Automatic sharing — what is sent

To learn faster, the addon exchanges anonymous exploration data with other players who have it, on a hidden chat channel (same realm and faction): discovery points, walked paths, terrain ratios, passes between zones, transport times, dangerous spots.
- No player names are stored (only a hash, to count distinct players).
- Every piece of received data carries a confidence score: a single player is enough when nothing better exists, and your own game checks other players' data as you play (correct data earns them trust, wrong data gets them ignored).
- Only data that is reliable enough is passed on to others.
- You can turn it off at any time: *Data* tab or `/fog share off`.

## Contribute your records

Automatic sharing helps the players you meet on your realm. Your **Contribute** button does more: it gathers only what the addon's base doesn't know yet (entry points, terrain, passes, transport times, dangerous spots) and the number tells you how much you'd add. Paste it on GitHub (*Issues → Share my records*) and it goes into the next version — **for every player, from install, on every realm and both factions**. Contributors who wish are thanked by name in the addon and here.

In game: *Data* tab → **Contribute**, or `/fog contribute`. Tick *Credit me as* in that window to be thanked by name (unticked, you stay anonymous).

**Thanks to the contributors:** Gros Pépère, Basir Perry

## Commands

`/fog` opens the window, `/fog help` lists every command: `go`, `stop`, `next`, `why`, `all`, `flights`, `map`, `paths`, `arrow`, `recap`, `pause`, `share`, `lang`, `diag`… Every command also works in French (`suite`, `pourquoi`, `tout`, `vols`, `carte`, `chemins`, `fleche`, `bilan`…).

If the arrow ever seems stuck, `/fog diag arrow` tells what it follows and why.

## Credits

Exact subzone positions come from the coordinates published in Wowhead's *Explore Azeroth Legacy Challenge* guide for WoW Forever. Flight path list based on the official Forever list.
World of Warcraft is a trademark of Blizzard Entertainment; this addon is not affiliated with Blizzard.

---

## Français

**Termine le défi d'Héritage d'exploration (Explorer Azeroth) de WoW Forever au plus vite.**
Tu cherches un addon d'exploration, une aide pour le haut fait d'explorateur ou un GPS pour trouver les zones qu'il te manque ? C'est ce que fait Fogbreaker, de la première sous-zone manquante à la dernière.

Un point d'Héritage pour explorer les 43 zones d'Azeroth (23 dans les Royaumes de l'Est, 20 à Kalimdor). Fogbreaker te dit quelles sous-zones il te manque, dans quel ordre les faire et comment t'y rendre : à pied, en vol, en bateau, en zeppelin ou en tram, selon ta faction et ta vitesse.

- **Trajet optimisé dans chaque zone** : étapes numérotées selon les distances réelles, le relief et les endroits dangereux, avec distance et temps.
- **« Et ensuite ? »** quand une zone est finie : compare la marche, les vols, les bateaux et les zeppelins (avec leurs temps réels, mesurés en jeu), compte la marche jusqu'au quai, à la tour ou au maître de vol, et propose le plus rapide. Il privilégie la fin de ton continent avant de traverser.
- **Choisis ta destination** : toutes les zones qui te restent, de la plus proche à la plus lointaine. Un clic et la flèche t'y guide zone après zone.
- **Flèche intégrée**, trajet numéroté sur la carte du monde, ou marqueurs TomTom.
- **Points de vol** de ta faction affichés sur la carte, et raccourcis en vol quand ils font gagner du temps.
- **Apprend le vrai terrain** : chemins parcourus, détours, points de déclenchement exacts, passages entre zones, endroits dangereux.
- **Tes personnages** : l'exploration compte pour tout le compte, donc Fogbreaker te dit avec lequel de tes personnages finir le plus vite (niveau, vols connus, vitesse, dernière position), et quelles zones sont encore trop hautes pour chacun. Ce que tu apprends sur l'un sert à tous tes rerolls.
- **Style carnet de voyage**, avec un cadre réduit assorti pour garder tes prochaines étapes sous les yeux.
- Bilans de zone et estimations calibrées sur ton rythme.
- Commandes : `/fog`, en français ou en anglais (ex. `/fog suite` ou `/fog next`).
- **Partage automatique** anonyme entre joueurs (canal discret, même royaume et faction, aucun nom conservé). Chaque donnée reçue est pondérée par la fiabilité de ses auteurs, vérifiée par ton propre jeu. Désactivable : onglet *Données* ou `/fog partage off`.
- Interface en français, anglais, allemand et espagnol.

**Contribue à la base.** Le partage automatique aide les joueurs que tu croises. Le bouton **Contribuer** (onglet *Données*, ou `/fog contribuer`) rassemble seulement ce que la base de l'addon n'a pas encore, et le nombre affiché te dit ce que tu apporterais. Colle-le sur GitHub (*Issues → Partager mes relevés*) : il entre dans la prochaine version, **pour tous les joueurs dès l'installation, sur tous les royaumes et dans les deux factions**. Coche *Me remercier sous le nom* dans cette fenêtre pour être cité (décoché, tu restes anonyme).

**Merci aux contributeurs :** Gros Pépère, Basir Perry
