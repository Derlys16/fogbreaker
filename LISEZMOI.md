# Explore Forever

Addon pour **World of Warcraft: Forever** : il liste les sous-zones qu'il te reste à découvrir pour les hauts faits d'exploration, et pose les marqueurs dans l'ordre de parcours le plus court.

## Installation

1. Dézippe le dossier `ExploreForever` dans `World of Warcraft\_forever_\Interface\AddOns\` (le dossier où se trouvent tes autres addons).
2. Recommandé : installe **TomTom** pour la flèche et les marqueurs multiples. Sans TomTom, l'addon pose un seul repère natif.

## Utilisation

- **Bouton de la minicarte** : clic gauche pour la fenêtre, clic droit pour poser les marqueurs, glisser pour le déplacer.
- **Onglet Zone** : progression, sous-zones manquantes dans l'ordre de parcours avec la distance.
  - Clic gauche sur une ligne : un seul marqueur, vers cette sous-zone.
  - Clic droit : enregistre ta position actuelle comme coordonnées de cette sous-zone.
  - Maj + clic droit : oublie ta correction.
- **Onglet Azeroth** : progression de chaque zone ; survole une ligne pour voir ce qu'il manque.
- **Onglet Nouveautés** : notes de version. Elles s'ouvrent toutes seules après une mise à jour.

### Commandes

| Commande | Effet |
|---|---|
| `/explo` | ouvrir/fermer la fenêtre |
| `/explo go` / `/explo stop` | poser / effacer les marqueurs |
| `/explo auto` | marqueurs automatiques en changeant de zone |
| `/explo tout` | résumé de toutes les zones dans le chat |
| `/explo ici N` / `/explo oubli N` | corriger / rétablir la position de la sous-zone N |
| `/explo notes` / `/explo version` | notes de version / version installée |
| `/explo minimap` | afficher/masquer le bouton de la minicarte |

## Données

Les noms des sous-zones viennent du jeu, la liste est donc toujours exacte. Les coordonnées viennent de `Data.lua` : d'après la carte Classic pour les zones d'origine (approximatives), et relevées en jeu ou sur les cartes communautaires pour les zones nouvelles de Forever. Les points marqués « vérifié en jeu » ont été confirmés.

## Développement

- Version : `## Version` des deux `.toc`, au format X.Y.Z.
- Notes de version : `ExploreForever/Changelog.lua` (la plus récente en tête). `CHANGELOG.md` en est généré.
- `python3 build.py bump X.Y.Z` change la version ; `python3 build.py` vérifie tout, lance le test de fumée et produit `dist/ExploreForever-vX.Y.Z.zip`.
- Chaque version publiée est un tag git `vX.Y.Z`.
