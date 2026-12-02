# Notes de version — Fogbreaker

## v2.14.0 — Explore Forever devient Fogbreaker (2026-12-02)

- Nouveau nom : Fogbreaker (Explore Forever était déjà pris sur CurseForge). Le dossier de l'addon s'appelle maintenant Fogbreaker : supprime l'ancien dossier ExploreForever.
- Pour garder tes relevés, chemins et bilans : avant de lancer le jeu, renomme WTF\Account\<compte>\SavedVariables\ExploreForever.lua en Fogbreaker.lua. L'addon reprend les données tout seul.
- Nouvelle commande : /fog (ou /fogbreaker ; /explo marche toujours). Chaque commande marche en français ou en anglais : /fog suite ou /fog next, /fog vols ou /fog flights, /fog carte ou /fog map…
- Nouveau canal de partage : les données circulent entre joueurs de Fogbreaker.
- Description de l'addon dans la liste des addons du jeu en 4 langues.

## v2.13.0 — Deutsch, Español, grottes (2026-12-02)

- L'interface existe aussi en allemand et en espagnol. Par défaut : la langue de ton jeu (français, allemand, espagnol, anglais pour les autres). Boutons FR / EN / DE / ES dans l'onglet Données, ou /explo lang de. Les notes de version restent en anglais dans ces deux langues.
- Points de vol reconnus aussi par leur position sur la carte du maître de vol : ils sont détectés quelle que soit la langue du jeu.
- Hors français, les vols jamais vus en jeu s'affichent avec leur nom anglais plutôt que français.
- Si tu restes 30 secondes à côté d'une sous-zone sans qu'elle se déclenche, l'addon te prévient qu'elle est peut-être en hauteur, en contrebas ou dans une grotte.

## v2.12.0 — Bilans de zone (2026-12-02)

- À la fin d'une zone, un bilan dans le chat : sous-zones découvertes, temps de déplacement réel (les pauses et les vols ne comptent pas) et estimation de départ.
- Après 2 bilans, l'écart moyen corrige les estimations de temps de l'itinéraire et du planning de session (entre ×0.5 et ×2).
- /explo bilan : tes derniers bilans et la correction actuelle.
- Le temps moyen par sous-zone ne peut plus tomber à presque zéro quand deux découvertes se suivent de très près.

## v2.11.0 — Flèche intégrée (2026-12-02)

- Une flèche déplaçable indique la prochaine étape : direction, distance en mètres et temps restant à ta vitesse. Elle devient verte quand tu y es, et passe toute seule à l'étape suivante à chaque découverte.
- Un clic sur une étape (liste ou carte) : la flèche la suit.
- Affichée par défaut seulement si TomTom n'est pas installé. Case « Flèche » dans l'onglet Données, ou /explo fleche. Clic droit sur la flèche pour la masquer.

## v2.10.0 — Carte des dangers (2026-12-02)

- L'addon retient où tu meurs et où tu passes un combat difficile (descendu sous la moitié de ta vie) : camps d'élites, villes adverses, gardes. Les combats ordinaires ne comptent pas.
- Le trajet contourne ces endroits : une ligne droite qui les traverse coûte plus cher, et le vrai chemin les évite quand c'est possible. La sous-zone visée elle-même n'est jamais pénalisée.
- Un danger ne compte que s'il a touché un joueur de ton niveau ou plus : là où un niveau 20 est mort, un niveau 50 passe tranquille.
- Dangers affichés en rouge dans la couche « Chemins », partagés (2 joueurs pour être retenus), relayés et exportés.

## v2.9.0 — Viser le bord, pas le centre (2026-12-02)

- Chaque découverte enregistre l'endroit exact où elle s'est déclenchée : un point d'entrée de la sous-zone. Avec les points venus de directions différentes, le trajet vise le bord le plus proche de ton arrivée (en tenant compte de l'étape suivante), au lieu du centre.
- L'ordre de visite est recalculé avec ces points : une sous-zone dont le bord est sur ton chemin passe plus tôt.
- Les points d'entrée sont partagés (2 joueurs pour être retenus), relayés et exportés. Tes 24 premiers relevés (Terres ingrates, Orneval, Durotar, Azshara, Strangleronce) sont déjà dans la base.
- Dans la liste, l'infobulle indique quand une étape vise un point d'entrée appris.

## v2.8.0 — Chemins partagés et relais (2026-12-02)

- Tes chemins partent sur le canal de partage, sous une forme très compacte (une lettre par pas). Un chemin reçu sert dès que 2 joueurs différents l'ont parcouru.
- Les chemins des autres joueurs s'affichent en blanc dans la couche « Chemins », et servent au tracé et au calcul de l'itinéraire comme les tiens.
- Relais : chaque joueur renvoie aussi ce que le réseau a déjà confirmé (positions, passages, relief, raccourcis, chemins). Les données se propagent de proche en proche sur tout le serveur, même entre joueurs jamais connectés en même temps.

## v2.7.0 — Le vrai chemin (2026-12-02)

- Sur la carte du monde, le trajet suit les chemins réellement parcourus (routes, cols, contournements) au lieu de la ligne droite, dès qu'un chemin connu relie deux étapes.
- Dans une zone où des chemins sont connus, les tronçons encore estimés (ligne droite) sont plus fins et plus pâles : tu vois d'un coup d'œil ce qui est sûr.
- L'ordre de visite utilise les distances réelles des chemins connus : une sous-zone proche à vol d'oiseau mais derrière une montagne passe après.
- Un chemin connu qui fait un énorme détour n'est pas imposé : la ligne droite reste proposée tant que personne n'a trouvé mieux.

## v2.6.1 — Plus fluide (2026-12-02)

- Fini les ralentissements de l'onglet Azeroth : l'itinéraire est calculé 3 fois plus vite, puis réutilisé tant que rien ne change (découverte, vol appris, réglage, donnée reçue).
- L'addon ne recalcule plus rien à chaque monstre tué ou quête avancée : seulement quand l'exploration de ta zone progresse ou que tu changes de zone.
- La progression de toutes les zones, l'auberge et les données des autres joueurs sont mises en cache ; la couche « Chemins » de la carte n'est redessinée que si elle a changé.
- L'export contient aussi ce que les autres joueurs t'ont transmis (seulement les données confirmées) : en l'envoyant au développeur, tu fais profiter tout le monde des relevés des joueurs croisés sur le canal.

## v2.6.0 — Chemins connus (2026-12-02)

- L'addon enregistre les chemins que tu empruntes vraiment : chaque zone est découpée en petites cases (quelques mètres), et chaque passage d'une case à sa voisine est retenu, dans son sens (on saute d'une falaise sans pouvoir la remonter).
- Ignorés : vols, mort et fantôme, bateaux, zeppelins et tram (tu ne bouges pas toi-même), téléportations. La nage est repérée à part.
- Nouvelle couche « Chemins » sur la carte du monde (case à cocher dans l'onglet Données, ou /explo chemins) : en vert ce que tu as parcouru, en bleu à la nage. /explo chemins effacer oublie ceux de la zone actuelle.
- Première étape vers le tracé du vrai chemin (routes, cols) à la place de la ligne droite, puis vers un trajet calculé sur ces distances réelles.

## v2.5.1 — Prochain point au clic droit, trajets plus courts, interrupteur (2026-12-02)

- Clic droit sur une sous-zone : elle devient le prochain point à visiter, et le reste du trajet est recalculé depuis elle. Second clic droit : retour au trajet optimisé. Le choix s'efface une fois le point découvert.
- Le signalement « position erronée » est supprimé (clic droit, export, partage).
- Optimiseur de trajet renforcé : plusieurs points de départ essayés, et les étapes peuvent être déplacées par blocs. Sur Orneval complet, le trajet est 3 à 6 % plus court.
- Relief relevé en Orneval, Durotar et Azshara intégré à la base (par exemple le Val Hurlant > L'Ombrage, 2 fois plus long que la ligne droite).
- Bouton ON/OFF (fenêtre et petit cadre, ou /explo pause et /explo on) : en pause, plus rien sur la carte du monde ni de marqueurs automatiques. L'addon continue d'apprendre en silence.

## v2.5.0 — English, autodiagnostic et raccourcis appris (2026-12-02)

- L'addon existe en anglais et en français. Par défaut : français si ton jeu est en français, anglais sinon. Ton choix (onglet Données ou /explo lang) est retenu.
- Autodiagnostic : /explo diag (ou le bouton de l'onglet Données) vérifie ce qui fonctionne dans ton jeu. Au chargement, une ligne ne s'affiche que s'il y a un problème.
- Raccourcis appris : quand tu passes entre deux zones non voisines sans vol (bateau puis nage, saut…), l'addon retient le point de départ et le temps réel, et propose ce trajet ensuite. Partagés automatiquement aussi.
- Raccourci connu ajouté : bateau de Baie-du-Butin, puis saut à l'eau vers Durotar.
- Les nœuds techniques du jeu (« Générique, cible monde », anciens nœuds « zzOLD ») ne sont plus affichés comme vols non reconnus ; Reflet-de-Lune est reconnu.
- Les étapes « point de vol » sont numérotées comme les autres, sur la carte et dans les listes.
- Temps de trajet arrondis (fini les ~10.94117 min).
- 10 passages à pied relevés en Kalimdor (Durotar, Tarides, Mulgore, Orneval, Sombrivage, Serres-Rocheuses) intégrés à la base : la sortie de zone pointe le vrai passage dès la première fois.

## v2.4.1 — Conseil de vol moins frileux (2026-12-02)

- Le vol dans une zone est conseillé dès qu'il fait gagner 30 secondes (la règle des 20 % le bloquait de justesse, par exemple Grom'gol > Baie-du-Butin pour l'île aux Jagueros).
- Estimation du vol plus réaliste : 30 s d'attente au lieu d'une minute, et des routes aériennes 15 % plus longues que la ligne droite.

## v2.4.0 — Les vrais vols de Forever (2026-12-02)

- Base des points de vol refaite d'après la liste officielle de Forever : 67 maîtres de vol, noms français exacts (Corniches des flammes, Darkshire, Feathermoon…), factions et coordonnées corrigées.
- Nouveaux vols : Côte de Vaguerouage (Dun Morogh), Sommet d'Éternité et Contreforts Souillés (Mont Hyjal), Port de Poudremèche (Rives Claires).
- Reconnaissance plus sûre : le nom français officiel compte, et en secours la zone indiquée par le maître de vol, quand ta faction n'a qu'un vol dans cette zone.
- Onglet Vols : case « Sur la carte » pour afficher les vols de ta faction sur la carte du monde (rouges si inconnus), et section « Vols connus non reconnus » pour repérer un nom qui ne correspond pas.
- Correctif : l'onglet Données affichait par-dessus l'ancien contenu des Notes, et l'onglet Notes était vide.

## v2.3.0 — Onglet Données (2026-12-02)

- Nouvel onglet Données : le partage automatique (interrupteur et état), tes relevés (compteurs, export, import) et ce qui vient des autres joueurs (reçu et retenu), avec un bouton pour effacer les données reçues.
- L'onglet Notes ne contient plus que les notes de version.
- /explo pourquoi : explique pourquoi un vol est, ou n'est pas, conseillé pour la prochaine sous-zone (vols non synchronisés, gain insuffisant…).
- Astuce dans le petit cadre quand la prochaine sous-zone est loin et que tes vols ne sont pas encore connus de l'addon.

## v2.2.0 — Partage automatique (2026-12-02)

- Les relevés circulent tout seuls entre les joueurs qui ont l'addon (même royaume, même faction), sur un canal discret et masqué : positions relevées, signalements, relief, passages entre zones.
- Anti-pollution : une donnée reçue ne sert que si au moins 3 joueurs différents sont d'accord, et la valeur retenue ne vient que de ce groupe d'accord. Un joueur seul, maladroit ou malveillant, ne peut rien fausser.
- Une position du guide signalée erronée par au moins 3 joueurs sort du trajet, puis est remplacée par la position confirmée par les joueurs.
- Discrétion : petits paquets espacés, aucun nom de joueur conservé (seulement une empreinte pour compter), données vérifiées à la réception.
- Interrupteur et état dans l'onglet Notes, ou /explo partage [on|off].

## v2.1.1 — Prends le vol ! (2026-12-02)

- Dans une zone, si un vol est nettement plus rapide pour rejoindre la prochaine sous-zone, l'étape « Vol vers … » apparaît en tête, avec le marqueur sur ton maître de vol (exemple : Grom'gol > Baie-du-Butin pour l'île aux Jagueros).
- Comparaison : à pied (distance × relief, à ta vitesse) contre rejoindre le maître de vol + vol + trajet depuis l'arrivée. Proposé s'il fait gagner au moins 20 %.
- Sur la carte du monde, le tronçon en vol est tracé en bleu.
- Sans relief appris, un chemin à pied compte un détour de ×1.3 : les trajets réels ne sont jamais droits.

## v2.1.0 — Le relief appris (2026-12-02)

- L'addon apprend le relief : entre deux découvertes, il mesure la distance réellement parcourue et la compare à la ligne droite (coefficient de détour).
- Il retient ce coefficient pour chaque paire de sous-zones, et en moyenne pour chaque zone. Quand il le connaît, l'ordre du trajet en tient compte : une montagne entre deux points les éloigne.
- Mesures propres : immobile, AFK ou en train de manger, rien ne compte. Vol, mort, téléportation ou trajet surtout en combat : écarté. Trajet de plus de 20 min ou plus de 4 fois la ligne droite (détour de quête) : écarté.
- Le relief appris corrige aussi le temps de traversée des zones dans l'itinéraire, et s'affiche dans l'onglet Zone (« relief ×1.4 »).
- Le relief appris part dans l'export, pour en faire profiter tout le monde.

## v2.0.0 — Positions exactes partout (2026-12-02)

- 549 positions exactes pour les 43 zones des défis d'Héritage (dont Rives-Claires, Mont Hyjal et Shen'dralas), d'après le guide Forever de Wowhead.
- Les positions sont reliées à l'identifiant de chaque critère : elles fonctionnent quelle que soit la langue du jeu. Fini les « position ? » dus à un nom français inconnu.
- Priorité : tes relevés et corrections, puis la position exacte du guide, puis les imports, puis les anciennes estimations.
- Si une mise à jour corrige une position que tu avais signalée, ton signalement est levé et tu es prévenu dans le chat.
- Coordonnées affichées au dixième près.

## v1.9.2 — Correctif signalements (2026-12-02)

- Une position signalée erronée ne guide plus le trajet : elle passe en fin de liste, sans marqueur, et l'ordre est recalculé sans elle.
- Sur la carte du monde, elle reste visible en rouge, détachée du tracé.

## v1.9.1 — Signaler une erreur (2026-12-02)

- Clic droit sur une sous-zone ou un point de vol : la position est signalée erronée (pastille rouge). Un second clic droit annule.
- Quand tu découvres ensuite la sous-zone, la vraie position est jointe au signalement automatiquement.
- Les signalements partent dans l'export, pour corriger la base.
- Maj + clic droit : revenir à la position de la base (après une correction).

## v1.9.0 — L'addon apprend en jouant (2026-12-02)

- Relevé automatique : à chaque découverte, ta position exacte devient celle de la sous-zone. Elle sert ensuite à tous tes personnages.
- Passages à pied appris : l'addon retient où tu changes réellement de zone. « Et ensuite ? » pose désormais un marqueur même pour une sortie à pied (passage appris, sinon bord de la carte vers la zone visée).
- Fiabilité affichée pour chaque position : pastille verte (vérifiée, relevée ou corrigée), jaune (communautaire ou importée), grise (estimée d'après Classic).
- Export / import de tes relevés (onglet Notes, ou /explo export et /explo import), pour les partager ou enrichir la base.
- Temps mesurés : vols chronométrés, traversées de zone et temps par découverte remplacent peu à peu les estimations.
- Vitesse de déplacement prise en compte : mesurée (monture, forme de voyage, loup fantôme, aspect du guépard, talents), sinon estimée d'après ton niveau et ta classe.
- Pierre de foyer proposée quand elle est rechargée, avec ton auberge.
- Trajet dans la zone optimisé : plus de croisements inutiles.
- Vue « Persos » : la progression de chacun de tes personnages, et celui qui est le plus proche d'un point d'Héritage.
- Sessions : choisis 30 min, 1 h ou 2 h, l'itinéraire s'arrête là où le temps est écoulé.

## v1.8.0 — Où aller ensuite ? (2026-12-02)

- « Et ensuite ? » : une fois ta zone finie, l'addon compare depuis ta position le bateau, le vol et la route à pied, et recommande la prochaine zone la plus rentable (plus deux alternatives). Clic : marqueur vers le quai ou le maître de vol.
- Onglet Azeroth repensé : une carte par continent (clic pour filtrer), option « Masquer finies ».
- Vue « Itinéraire » : l'ordre des zones le plus court pour finir un continent, à pied, en vol, en bateau, en zeppelin ou en tram, selon ta faction. Les vols sont récupérés en route ; les zones trop hautes sont évitées et gardées pour plus tard.
- Nouvel onglet Vols : tous les points de vol de ta faction, connus ou à récupérer, par continent.
- Points de vol en français, et remplacés par le nom exact du jeu dès que l'addon le voit.
- Nouvelle commande /explo suite.

## v1.7.1 — Correctif points de vol (2026-12-02)

- Les points de vol ne sont plus proposés tant que l'addon ne sait pas lesquels tu connais : il ne suppose plus qu'ils te manquent.
- Quand le jeu le permet, les vols découverts sont lus directement sur la carte du monde, sans passer par un maître de vol.
- /explo vols liste aussi les vols pas encore vérifiés, marqués (?), et signale les noms de vols que la base ne reconnaît pas.

## v1.7.0 — Le trajet sur la carte (2026-12-02)

- Carte du monde : les sous-zones manquantes et les points de vol à prendre s'affichent d'un coup, numérotés et reliés dans l'ordre du trajet proposé.
- Le premier tronçon, depuis ta position, est en vert. Clic sur un repère : un seul marqueur vers ce point.
- Fonctionne pour n'importe quelle zone affichée sur la carte, pas seulement celle où tu te trouves.
- Avec TomTom, ses repères de carte sont remplacés par ces repères numérotés (la flèche et la minicarte ne changent pas).
- Nouvelle commande /explo carte pour activer ou désactiver le trajet sur la carte.

## v1.6.0 — Plus léger, et les points de vol (2026-12-01)

- Retour du petit cadre minimaliste, désormais affiché par défaut. Le bouton + l'agrandit en fenêtre complète, le bouton - la réduit.
- Les notes de version ne s'ouvrent plus toutes seules : un message dans le chat les signale (/explo notes).
- Points de vol : ceux de ta faction que ton personnage ne connaît pas encore s'ajoutent au trajet, avec une icône dédiée.
- Les points de vol connus sont lus quand tu ouvres la carte d'un maître de vol. Jusque-là, ils sont marqués « à vérifier ».
- Onglet Azeroth : les zones où un point de vol reste à prendre sont signalées.
- Nouvelle commande /explo vols : liste des points de vol à récupérer (/explo vols off pour les retirer du trajet).

## v1.5.0 — Défis d'Héritage (2026-12-01)

- Onglet Azeroth : progression des défis d'Héritage d'exploration, sur 3 points (Royaumes de l'Est, Kalimdor, Azeroth).
- Chaque zone indique si elle est à ton niveau, facile ou trop haute, et si c'est un territoire ennemi. Niveau et faction sont lus sur ton personnage.
- Les zones sont triées par utilité : à ton niveau d'abord, puis le continent le plus proche de son point.
- Mont Hyjal et Shen'dralas reconnus (positions à relever en jeu).
- /explo tout affiche les points d'Héritage obtenus.

## v1.4.0 — Rives-Claires complète (2026-12-01)

- Garde du sud : position ajoutée en 36, 73 (vérifiée en jeu).
- Rives-Claires complète : les 12 sous-zones du haut fait ont une position et leur nom français.

## v1.3.0 — La grande refonte (2026-12-01)

- Nouvelle fenêtre avec trois onglets : Zone, Azeroth et Nouveautés.
- Onglet Zone : barre de progression, distance jusqu'à chaque sous-zone, bouton pour y aller directement.
- Onglet Azeroth : progression de chaque zone, avec le détail des sous-zones manquantes au survol.
- Bouton sur la minicarte : clic gauche pour la fenêtre, clic droit pour poser les marqueurs. Il se déplace en le faisant glisser.
- Petites célébrations à chaque découverte et à chaque zone terminée.
- Les notes de version s'affichent en jeu après chaque mise à jour (commande /explo notes).
- Nouvelle commande /explo version.
- Nouvelle zone de Forever : Rives-Claires (Collines hirsutes vérifiée en jeu, 4 autres positions d'après les cartes communautaires).

## v1.2.1 — Correctif (2026-12-01)

- Canyons des Carmines : position corrigée en 34, 31 (vérifiée en jeu).

## v1.2.0 — Les zones avec article (2026-12-01)

- Les zones dont le nom commence par un article (Les Carmines, Les Tarides, Les Paluns…) sont maintenant reconnues.
- Noms français des Carmines ajoutés : Étripeurs, Lac Placide, Grand-route de la crête du Lac, Chutes de Guet-de-Pierre.

## v1.1.0 — Compatibilité Forever (2026-12-01)

- Numéro d'interface 16001 : l'addon n'est plus marqué « Incompatible ».

## v1.0.0 — Première version (2026-12-01)

- Liste des sous-zones manquantes, lue en jeu et en français.
- Marqueurs TomTom posés dans l'ordre de parcours le plus court.
- Base de coordonnées pour 40 zones des Royaumes de l'Est et de Kalimdor.
- Corrections enregistrables en jeu avec /explo ici N.
