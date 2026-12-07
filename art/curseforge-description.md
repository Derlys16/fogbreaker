# Fogbreaker

*Exploration Legacy route planner for WoW Forever.*

**Finish the exploration Legacy challenge of WoW Forever as fast as possible.**
Fogbreaker tells you which subzones you're missing, in which order to visit them, and how to get there: on foot, by flight path, boat, zeppelin or tram — for your faction, at your speed.

## What it does

- **Optimized route** inside each zone (real distances, terrain, dangers) and across Azeroth to earn the exploration Legacy point (all 43 zones: 23 in the Eastern Kingdoms, 20 in Kalimdor).
- **"What's next?"**: compares walking to the next zone, taking a boat or a flight, and suggests the fastest.
- **Flight paths** of your faction: which ones you're missing, shown on the world map (red = unknown), in-zone flight shortcuts when they save time.
- **Numbered route on the world map**, TomTom waypoints or a **built-in arrow** (distance, time left).
- **Learns the real ground**: paths you actually walk, detours around mountains, the exact spot where each subzone triggers, places where players die. The route gets better the more people play.
- **Zone recaps** and time estimates calibrated on your own pace.
- Right-click a subzone to make it your next stop. ON/OFF switch to hide everything from the map.
- English, Français, Deutsch, Español.

## Automatic sharing — what is sent

To learn faster, the addon exchanges anonymous exploration data with other players who have it, on a hidden chat channel (same realm and faction): discovery points, walked paths, terrain ratios, passes between zones, dangerous spots.
- No player names are stored (only a hash, to count distinct players).
- Received data carries a confidence score: a single player is enough when nothing better exists, and your own game checks other players' data (correct data earns them trust, wrong data gets them ignored).
- You can turn it off at any time: *Data* tab or `/fog share off`.

## Commands

`/fog` opens the window, `/fog help` lists every command: `go`, `stop`, `next`, `why`, `flights`, `map`, `paths`, `arrow`, `recap`, `pause`, `share`, `lang`, `diag`… Every command also works in French (`suite`, `vols`, `carte`, `chemins`, `fleche`, `bilan`…).

## Credits

Exact subzone positions come from the coordinates published in Wowhead's *Explore Azeroth Legacy Challenge* guide for WoW Forever. Flight path list based on the official Forever list.
World of Warcraft is a trademark of Blizzard Entertainment; this addon is not affiliated with Blizzard.

---

## Français

**Termine les défis d'Héritage d'exploration de WoW Forever au plus vite.**
Fogbreaker te dit quelles sous-zones il te manque, dans quel ordre les faire et comment t'y rendre : à pied, en vol, en bateau, en zeppelin ou en tram, selon ta faction et ta vitesse.

- Trajet optimisé dans chaque zone (distances réelles, relief, dangers) et sur tout Azeroth pour le point d'Héritage d'exploration (les 43 zones : 23 dans les Royaumes de l'Est, 20 à Kalimdor).
- « Et ensuite ? » : compare la marche, le bateau et le vol pour la zone suivante.
- Points de vol de ta faction, affichés sur la carte (rouge = inconnu), raccourcis en vol quand ils font gagner du temps.
- Trajet numéroté sur la carte du monde, marqueurs TomTom ou flèche intégrée.
- Apprend le vrai terrain : chemins parcourus, détours, points de déclenchement exacts, endroits dangereux.
- Bilans de zone et estimations calibrées sur ton rythme.
- Commandes : `/fog` (en français ou en anglais, ex. `/fog suite` ou `/fog next`).
- **Partage automatique** anonyme entre joueurs (canal discret, même royaume et faction, aucun nom conservé, chaque donnée reçue pondérée par la fiabilité de ses auteurs, vérifiée par ton propre jeu), désactivable : onglet *Données* ou `/fog partage off`.
