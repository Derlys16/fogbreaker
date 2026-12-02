# Explore Forever

Addon pour **World of Warcraft: Forever** : il liste les sous-zones qu'il te reste à découvrir pour les hauts faits d'exploration, et pose les marqueurs dans l'ordre de parcours le plus court.

## Installation

1. Dézippe le dossier `ExploreForever` dans `World of Warcraft\_forever_\Interface\AddOns\` (le dossier où se trouvent tes autres addons).
2. Recommandé : installe **TomTom** pour la flèche et les marqueurs multiples. Sans TomTom, l'addon pose un seul repère natif.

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
- **Partage automatique** : les relevés circulent entre les joueurs qui ont l'addon (même royaume et faction). Une donnée reçue ne sert que si au moins 3 joueurs la confirment. Désactivable dans l'onglet Données ou avec `/explo partage off`.
- **Raccourcis appris** : un trajet entre zones non voisines sans vol (bateau puis nage, saut…) est retenu avec son point de départ et son temps réel, puis proposé dans les itinéraires.
- **Langue** : celle du jeu (français, allemand, espagnol ; anglais pour les autres) ; ton choix (onglet Données ou `/explo lang`) est retenu.
- **L'addon apprend en jouant** : positions des sous-zones à chaque découverte, passages réels entre zones, durée des vols et des traversées, ta vitesse de déplacement, et le relief (détour réel entre deux sous-zones, mesuré hors arrêts, combats, vols et téléportations). Chaque position affiche sa fiabilité (pastille verte, jaune ou grise).
- **Onglet Données** : le partage automatique, tes relevés (export / import) et ce qui vient des autres joueurs.
- **Onglet Notes** : notes de version. Après une mise à jour, un message dans le chat les signale.

### Commandes

| Commande | Effet |
|---|---|
| `/explo` | ouvrir/fermer la fenêtre |
| `/explo go` / `/explo stop` | poser / effacer les marqueurs |
| `/explo auto` | marqueurs automatiques en changeant de zone |
| `/explo tout` | résumé de toutes les zones dans le chat |
| `/explo partage` [`on`/`off`] | état du partage automatique, ou l'activer / le couper |
| `/explo export` / `/explo import` | partager tes relevés de positions |
| `/explo pourquoi` | pourquoi un vol est (ou n'est pas) conseillé |
| `/explo suite` | la prochaine zone la plus rentable depuis ta position |
| `/explo vols` | points de vol de ta faction à récupérer (`off`/`on` pour les retirer du trajet) |
| `/explo ici N` / `/explo oubli N` | corriger / rétablir la position de la sous-zone N |
| `/explo notes` / `/explo version` | notes de version / version installée |
| `/explo carte` | trajet numéroté sur la carte du monde (activer/désactiver) |
| `/explo chemins` [`effacer`] | chemins réellement parcourus sur la carte (vert, bleu à la nage) / oublier ceux de la zone |
| `/explo fleche` | flèche vers la prochaine étape (affichée par défaut sans TomTom) |
| `/explo bilan` | derniers bilans de zone et correction des estimations |
| `/explo pause` / `/explo on` | tout mettre en pause (rien sur la carte, pas de marqueurs) / réactiver ; aussi le bouton ON/OFF |
| `/explo minimap` | afficher/masquer le bouton de la minicarte |
| `/explo lang` [`fr`/`en`/`de`/`es`] | langue de l'addon |
| `/explo diag` | autodiagnostic : ce qui marche ou non dans ton jeu |

## Données

Les noms des sous-zones viennent du jeu. Les positions, par ordre de priorité :
1. tes relevés automatiques et tes corrections ;
2. `CritData.lua` : 549 positions exactes, une par critère de haut fait, d'après le guide Forever de Wowhead (indépendantes de la langue) ;
3. les positions importées ;
4. `Data.lua` : estimations d'après Classic, en dernier recours.

Les points de vol, les liaisons entre zones et les transports sont dans `Data.lua` et `Travel.lua`.

## Développement

- Version : `## Version` des deux `.toc`, au format X.Y.Z.
- Notes de version : `ExploreForever/Changelog.lua` (la plus récente en tête). `CHANGELOG.md` en est généré.
- `python3 build.py bump X.Y.Z` change la version ; `python3 build.py` vérifie tout, lance le test de fumée et produit `dist/ExploreForever-vX.Y.Z.zip`.
- Chaque version publiée est un tag git `vX.Y.Z`.
