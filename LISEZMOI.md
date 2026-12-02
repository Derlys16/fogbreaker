# Fogbreaker

Addon pour **World of Warcraft: Forever** : il liste les sous-zones qu'il te reste à découvrir pour les hauts faits d'exploration, et pose les marqueurs dans l'ordre de parcours le plus court.

## Installation

Tu avais la version « Explore Forever » ? Avant de lancer le jeu, renomme `WTF\Account\<TON COMPTE>\SavedVariables\ExploreForever.lua` en `Fogbreaker.lua` pour garder tes relevés, puis supprime l'ancien dossier `ExploreForever` des addons.


1. Dézippe le dossier `Fogbreaker` dans `World of Warcraft\_forever_\Interface\AddOns\` (le dossier où se trouvent tes autres addons).
2. Optionnel : **TomTom** pour les marqueurs multiples. Sans TomTom, l'addon affiche sa propre flèche et un repère natif.

## Utilisation

- **Bouton de la minicarte** : clic gauche pour afficher/masquer, clic droit pour poser les marqueurs, glisser pour le déplacer.
- **Petit cadre** (par défaut) : les sous-zones manquantes de ta zone, avec la distance. Le bouton **+** ouvre la fenêtre complète, le bouton **-** la réduit. Le mode choisi est mémorisé.
- **Points de vol** : ceux de ta faction que ton personnage ne connaît pas s'ajoutent au trajet (icône de vol). L'addon apprend ceux que tu connais quand tu ouvres la carte d'un maître de vol.
- **Onglet Zone** : progression, sous-zones manquantes dans l'ordre de parcours avec la distance.
  - Clic gauche sur une ligne : un seul marqueur, vers cette sous-zone.
  - Clic droit : en fait le prochain point à visiter, le reste du trajet est recalculé depuis lui (second clic droit : retour au trajet optimisé).
  - Maj + clic droit : revient à la position de la base après une correction.
- **Et ensuite ?** : quand ta zone est finie, la prochaine zone la plus rentable depuis ta position (bateau, vol ou à pied), avec deux alternatives. Clic : marqueur vers le point de départ.
- **Onglet Azeroth** : une carte par continent (clic pour filtrer), la liste des zones, et la vue **Itinéraire** : l'ordre le plus court pour finir un continent, selon ta faction, ton niveau et tes vols.
- **Onglet Vols** : tous les points de vol de ta faction, connus ou à récupérer.
- **Vue Persos** (onglet Azeroth) : la progression de chacun de tes personnages ; **sessions** de 30 min, 1 h ou 2 h pour l'itinéraire.
- **Partage automatique** : les relevés circulent entre les joueurs qui ont l'addon (même royaume et faction). Une donnée reçue ne sert que si au moins 3 joueurs la confirment. Désactivable dans l'onglet Données ou avec `/fog partage off`.
- **Raccourcis appris** : un trajet entre zones non voisines sans vol (bateau puis nage, saut…) est retenu avec son point de départ et son temps réel, puis proposé dans les itinéraires.
- **Langue** : celle du jeu (français, allemand, espagnol ; anglais pour les autres) ; ton choix (onglet Données ou `/fog lang`) est retenu.
- **L'addon apprend en jouant** : positions des sous-zones à chaque découverte, passages réels entre zones, durée des vols et des traversées, ta vitesse de déplacement, et le relief (détour réel entre deux sous-zones, mesuré hors arrêts, combats, vols et téléportations). Chaque position affiche sa fiabilité (pastille verte, jaune ou grise).
- **Onglet Données** : le partage automatique, tes relevés (export / import) et ce qui vient des autres joueurs.
- **Onglet Notes** : notes de version. Après une mise à jour, un message dans le chat les signale.

### Commandes

`/fog` (ou `/fogbreaker`, `/explo`). Chaque commande marche en français ou en anglais.

| Français | Anglais | Effet |
|---|---|---|
| `/fog` | `/fog` | ouvrir/fermer la fenêtre |
| `go` / `stop` | `go` / `stop` | poser / effacer les marqueurs |
| `auto` | `auto` | marqueurs automatiques en changeant de zone |
| `tout` | `all` | résumé de toutes les zones dans le chat |
| `suite` | `next` | la prochaine zone la plus rentable depuis ta position |
| `pourquoi` | `why` | pourquoi un vol est (ou n'est pas) conseillé |
| `vols` [`on`/`off`] | `flights` [`on`/`off`] | points de vol de ta faction à récupérer (`off` : les retirer du trajet) |
| `ici N` / `oubli N` | `here N` / `forget N` | corriger / rétablir la position de la sous-zone N |
| `carte` | `map` | trajet numéroté sur la carte du monde |
| `chemins` [`effacer`] | `paths` [`clear`] | chemins réellement parcourus sur la carte / oublier ceux de la zone |
| `fleche` | `arrow` | flèche vers la prochaine étape (par défaut sans TomTom) |
| `bilan` | `recap` | derniers bilans de zone et correction des estimations |
| `pause` / `on` | `pause` / `on` | tout mettre en pause / réactiver (aussi le bouton ON/OFF) |
| `partage` [`on`/`off`] | `share` [`on`/`off`] | partage automatique avec les autres joueurs |
| `export` / `import` | `export` / `import` | partager tes relevés |
| `lang fr/en/de/es` | `lang fr/en/de/es` | langue de l'addon |
| `diag` | `diag` | autodiagnostic |
| `notes` / `version` / `minimap` | `notes` / `version` / `minimap` | notes de version / version / bouton de la minicarte |

Exemple : `/fog suite` ou `/fog next`.

## Données

Les noms des sous-zones viennent du jeu. Les positions, par ordre de priorité :
1. tes relevés automatiques et tes corrections ;
2. `CritData.lua` : 549 positions exactes, une par critère de haut fait, d'après le guide Forever de Wowhead (indépendantes de la langue) ;
3. les positions importées ;
4. `Data.lua` : estimations d'après Classic, en dernier recours.

Les points de vol, les liaisons entre zones et les transports sont dans `Data.lua` et `Travel.lua`.

## Développement

- Version : `## Version` des deux `.toc`, au format X.Y.Z.
- Notes de version : `Fogbreaker/Changelog.lua` (la plus récente en tête). `CHANGELOG.md` en est généré.
- `python3 build.py bump X.Y.Z` change la version ; `python3 build.py` vérifie tout, lance le test de fumée et produit `dist/Fogbreaker-vX.Y.Z.zip`.
- Chaque version publiée est un tag git `vX.Y.Z`.
