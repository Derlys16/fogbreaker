-- Fogbreaker - notes de version
-- La version la plus récente en premier. Le "v" doit correspondre au "## Version" des .toc
-- (le script de build le vérifie).
local _, ns = ...
ns.CHANGELOG = {
  {
    v = "1.0.59", date = "2026-12-27", title = "Vue Persos lisible",
    notes = {
      "Vue Persos : la ligne sous le nom de chaque personnage (niveau, vols connus, dernière connexion) ne déborde plus sur le nom. Un texte trop long est coupé par « … ».",
    },
  },
  {
    v = "1.0.58", date = "2026-12-25", title = "Contribution d'un joueur",
    notes = {
      "Contribution intégrée (issue #9) : 329 relevé(s) ajouté(s) à la base (Alterac Mountains, Arathi Highlands, Ashenvale, Azshara…). Merci Marnak Ashenhide !",
    },
  },
  {
    v = "1.0.57", date = "2026-12-24", title = "Contribution d'un joueur, triée à la main",
    notes = {
      "Contribution intégrée (issue #6) : 29 relevé(s) ajouté(s) à la base (Badlands, Dun Morogh, Duskwood, Elwynn Forest, Loch Modan, Redridge Mountains, Riverglades, Westfall). Merci Basir Perry !",
      "14 mesures de relief faussées par le bug corrigé en 1.0.55 (déjà publiées en 1.0.56 via le partage entre joueurs) sont retirées de la base.",
    },
  },
  {
    v = "1.0.56", date = "2026-12-23", title = "Contribution d'un joueur",
    notes = {
      "Contribution intégrée (issue #7) : 581 relevé(s) ajouté(s) à la base (Alterac Mountains, Ashenvale, Badlands, Hillsbrad Foothills…). Merci Gros Pépère !",
    },
  },
  {
    v = "1.0.55", date = "2026-12-23", title = "Correctif : zone inconnue",
    notes = {
      "Une découverte dans une zone absente de la base (zone propre à Forever…) provoquait l'erreur « Core.lua:1540: table index is nil » à chaque mise à jour, et l'addon restait bloqué dans cette zone. Corrigé (merci pour le signalement, issue #6).",
    },
  },
  {
    v = "1.0.54", date = "2026-12-21", title = "Encore moins de calculs",
    notes = {
      "Données reçues des autres joueurs : les calculs lourds ne sont relancés que si le résultat change vraiment. Avant, une donnée déjà connue suffisait.",
      "La progression des zones est gardée tant que rien ne change (découverte, relevé, niveau, continent), au lieu d'être refaite toutes les 3 secondes.",
      "Le calcul de confiance des données reçues crée beaucoup moins de mémoire, pour un résultat identique.",
      "Les positions, passages et raccourcis que plus personne n'a renvoyés depuis 60 jours sont oubliés à la connexion.",
    },
  },
  {
    v = "1.0.53", date = "2026-12-21", title = "Moins d'à-coups en jeu",
    notes = {
      "Le partage relançait tous les calculs (itinéraire, « Et ensuite ? », carte) à chaque donnée reçue : avec beaucoup de joueurs, le jeu se figeait par instants et le personnage pouvait revenir en arrière. Ces calculs suivent désormais au plus toutes les 15 secondes.",
      "Les chemins à envoyer et à relayer sont préparés carte par carte : un pas ou une donnée reçue ne fait plus tout recalculer.",
      "Le graphe des chemins d'une zone n'est plus refait à chaque pas : au plus toutes les 10 secondes, tout de suite après un gros changement.",
      "Les chemins reçus des autres joueurs sont plafonnés à 8 000 passages par zone, en oubliant d'abord ceux qu'un seul joueur a envoyés : la sauvegarde et la mémoire maigrissent.",
      "Dans une zone sans haut fait d'exploration (capitale…), chaque progression de haut fait relançait une mise à jour complète deux fois par seconde : c'est fini.",
      "La liste des données confirmées à relayer aux autres joueurs, coûteuse à préparer, est refaite au plus toutes les 10 minutes (au lieu de chaque minute).",
      "La préparation des données partagées (tes chemins, ce que les autres ont confirmé) se fait en tâche de fond, quelques millisecondes par image : elle créait plus de 30 Mo d'un coup et figeait le jeu, surtout peu après la connexion.",
      "Quand la flèche est masquée, sa vérification toutes les 5 s ne recalcule plus « Et ensuite ? » ; et « Et ensuite ? » est recalculé au plus toutes les 30 s (au lieu de 10).",
      "Nouvelle commande /fog mem : mesure pendant 30 s la mémoire créée par chaque partie de l'addon, à copier au développeur.",
    },
  },
  {
    v = "1.0.52", date = "2026-12-14", title = "Contribution d'un joueur",
    notes = {
      "Contribution intégrée (issue #5) : 20 relevé(s) ajouté(s) à la base (Darkshore, Mount Hyjal, Mulgore, Teldrassil…). Merci Basir Perry !",
    },
  },
  {
    v = "1.0.51", date = "2026-12-13", title = "Contribution d'un joueur",
    notes = {
      "Contribution intégrée (issue #4) : 226 relevé(s) ajouté(s) à la base (Arathi Highlands, Burning Steppes, Durotar, Hillsbrad Foothills…). Merci Gros Pépère !",
    },
  },
  {
    v = "1.0.50", date = "2026-12-07", title = "Persos : avec qui finir le plus vite",
    notes = {
      "Une zone explorée l'est pour tout le compte : compter les zones par personnage n'avait pas de sens. La vue Persos classe maintenant tes personnages selon le temps estimé pour finir le défi, avec les vols, le niveau, la vitesse et la dernière position de chacun. Elle signale aussi les zones trop hautes pour lui et la date de sa dernière connexion.",
      "Une fois le point d'Héritage obtenu, la vue l'indique simplement : il compte pour tout le compte.",
    },
  },
  {
    v = "1.0.49", date = "2026-12-07", title = "Fenêtre au premier plan",
    notes = {
      "La fenêtre principale et le cadre réduit passent devant les barres d'action, les cadres de personnage et les autres addons. Un clic sur l'une d'elles la remet devant les autres fenêtres.",
    },
  },
  {
    v = "1.0.48", date = "2026-12-07", title = "Contributions : confiance par défaut",
    notes = {
      "Les relevés envoyés sont intégrés et publiés tout de suite dès qu'ils sont plausibles. Une donnée étrange (hors limites, loin de sa sous-zone, passage entre zones non voisines…) est simplement écartée, et coûte du crédit à son auteur. Un contributeur qui en accumule trop voit ses envois vérifiés à la main.",
      "Les raccourcis et corrections de position sont mis de côté pour une vérification à la main, le reste de l'envoi est publié normalement.",
    },
  },
  {
    v = "1.0.47", date = "2026-12-07", title = "Empreinte des contributions",
    notes = {
      "Le texte de la fenêtre « Contribuer » finit maintenant par une empreinte (ligne CHECK). Un texte coupé au copier-coller ou modifié à la main est refusé par l'intégration automatique, avec une réponse qui explique comment le renvoyer. Le texte reste lisible : tu vois toujours exactement ce que tu envoies.",
    },
  },
  {
    v = "1.0.46", date = "2026-12-07", title = "Contributions intégrées automatiquement",
    notes = {
      "Les relevés envoyés par le formulaire GitHub sont maintenant contrôlés et intégrés automatiquement : si tout est plausible, une nouvelle version part dans la foulée et le joueur reçoit une réponse sur son envoi. Sinon, l'envoi attend une vérification à la main.",
      "Contrôles : format, valeurs dans les limites, points d'entrée proches de leur sous-zone, passages entre zones voisines, nom de remerciement correct, volume, et au plus 5 publications automatiques par jour.",
    },
  },
  {
    v = "1.0.45", date = "2026-12-07", title = "Le compteur de contribution ne monte plus tout seul",
    notes = {
      "Le nombre sur le bouton « Contribuer » et les rappels ne comptent plus que tes propres relevés. Ce que le partage automatique t'apprend des autres joueurs arrive même quand tu ne bouges pas : il est toujours joint au texte, en bonus, mais ne fait plus monter le compteur.",
      "3 mesures de relief de plus dans la base (reçues par le partage).",
    },
  },
  {
    v = "1.0.44", date = "2026-12-07", title = "Première contribution intégrée",
    notes = {
      "Première contribution reçue par le formulaire et intégrée à la base : 6 mesures de relief entre sous-zones (Durotar, Les Tarides, Mulgore…) et le relief des Tarides et du marécage d'Âprefange. Merci Gros Pépère !",
      "Correction : un choix de remerciement fait avant la 1.0.43 gardait le seul prénom (« Gros »). C'est maintenant toujours le nom complet.",
    },
  },
  {
    v = "1.0.43", date = "2026-12-07", title = "Noms complets des personnages",
    notes = {
      "Sur Forever, un personnage a un nom complet (« Gros Pépère ») mais le jeu n'en donnait que le prénom. Le sélecteur de remerciements, la vue Persos et le classement utilisent maintenant le nom complet (mis à jour à ta prochaine connexion sur chaque personnage).",
    },
  },
  {
    v = "1.0.42", date = "2026-12-07", title = "Lien du formulaire",
    notes = {
      "Fenêtre « Contribuer » : bouton « Lien du formulaire ». Le jeu ne peut pas ouvrir de page web, alors il affiche le lien du formulaire GitHub déjà sélectionné : Ctrl+C, puis colle-le dans ton navigateur.",
    },
  },
  {
    v = "1.0.41", date = "2026-12-07", title = "Noms de zones en anglais",
    notes = {
      "Addon en anglais sur un jeu dans une autre langue : les 43 zones s'affichent maintenant sous leur nom anglais partout (onglets, cadre réduit, flèche, messages). Les sous-zones aussi, quand la base connaît leur nom anglais ; sinon le nom du jeu reste affiché.",
      "Onglets un peu plus larges : « Azeroth » et les autres ne sont plus coupés. Bouton « Persos » élargi (« Characters » en anglais).",
    },
  },
  {
    v = "1.0.40", date = "2026-12-07", title = "Onglet Crédits",
    notes = {
      "Nouvel onglet Crédits (la couronne) : les contributeurs cités, du plus gros au plus petit, avec leurs relevés apportés à la base et les zones couvertes. Les 5 premiers sont mis en valeur (médailles or, argent, bronze, barre de progression), les suivants listés dessous, et les explorateurs anonymes comptés ensemble.",
      "En bas de l'onglet : ta place au classement, ou combien de relevés tu pourrais apporter, avec le bouton Contribuer.",
      "L'onglet Notes ne contient plus que les notes de version. La fenêtre principale est un peu plus large pour loger le nouvel onglet.",
    },
  },
  {
    v = "1.0.39", date = "2026-12-07", title = "Remerciements : choix parmi tes personnages",
    notes = {
      "Fenêtre « Contribuer » : plus de texte libre pour le nom, mais un sélecteur ‹ › parmi tes personnages, en couleur de classe. Ton personnage principal est proposé d'abord : le plus haut niveau, puis le plus joué avec l'addon, puis le plus avancé en exploration.",
      "/fog contribuer nom <personnage> n'accepte plus qu'un de tes personnages.",
    },
  },
  {
    v = "1.0.38", date = "2026-12-07", title = "Merci, Gros Pépère",
    notes = {
      "Les contributeurs sont cités sous leur nom de personnage : premier de la liste, Gros Pépère.",
    },
  },
  {
    v = "1.0.37", date = "2026-12-07", title = "Être remercié, ou rester anonyme",
    notes = {
      "Fenêtre « Contribuer » : case « Me remercier sous le nom » avec le nom de ton choix (celui du personnage par défaut). Cochée, ton nom est joint au texte envoyé et tu apparais dans l'onglet Notes et sur la page CurseForge. Décochée (par défaut), tu restes anonyme. Le choix est gardé.",
      "En commande : /fog contribuer nom <nom>, ou /fog contribuer anonyme.",
    },
  },
  {
    v = "1.0.36", date = "2026-12-07", title = "Fenêtre de contribution lisible",
    notes = {
      "Correction : dans la fenêtre « Contribuer » (et Exporter/Importer), l'explication ne passe plus sous le texte. La fenêtre prend aussi le style carnet.",
      "Correction : des relevés déjà envoyés revenaient dans « Contribuer ». La base garde maintenant plusieurs points d'entrée par sous-zone et les dangers relevés, et ils ne sont plus proposés une fois intégrés.",
      "Base enrichie : 4 points d'entrée de plus (Maleterres), 2 dangers (Maleterres de l'Est), 2 mesures de relief.",
    },
  },
  {
    v = "1.0.35", date = "2026-12-07", title = "Contribue à la base",
    notes = {
      "Nouveau bouton « Contribuer » (onglet Données, ou /fog contribuer) : il rassemble seulement ce que la base de l'addon n'a pas encore (points d'entrée, relief, passages, temps de transport, dangers, tes corrections). Le nombre sur le bouton indique combien de relevés tu apporterais, et son infobulle dans quelles zones.",
      "Le texte se colle sur GitHub (Issues › « Partager mes relevés ») : ce que tu envoies entre dans la prochaine version, pour tous les joueurs dès l'installation, sur tous les royaumes. On peut aussi y déposer directement son fichier Fogbreaker.lua.",
      "À la fin d'une zone encore peu connue de la base, un seul message te le propose (/fog contribuer off pour ne plus le voir).",
      "Onglet Notes : les contributeurs qui le souhaitent y sont remerciés par leur nom.",
    },
  },
  {
    v = "1.0.34", date = "2026-12-07", title = "Un seul point d'Héritage",
    notes = {
      "Correction : le défi d'Héritage d'exploration rapporte un seul point, pour les 43 zones d'Azeroth (23 dans les Royaumes de l'Est, 20 à Kalimdor), et non un par continent. L'onglet Azeroth, la vue Persos et /fog tout le comptent ainsi.",
      "Conséquence sur les trajets : l'addon ne pousse plus vers le continent « le plus proche de son point ». Il privilégie celui où tu es, pour le finir avant de traverser et éviter les allers-retours.",
    },
  },
  {
    v = "1.0.33", date = "2026-12-07", title = "Bateau de Rives-Claires chronométré",
    notes = {
      "Le bateau de Forever entre Tanaris et Rives-Claires prend son temps réel, relevé par le partage (~4,5 min attente comprise) au lieu de l'estimation.",
    },
  },
  {
    v = "1.0.32", date = "2026-12-07", title = "La flèche ne reste plus bloquée",
    notes = {
      "Une destination choisie (« Cap sur … ») gardait la flèche, même quand tu changeais de programme. Elle est maintenant abandonnée, avec un message, si tu pars dans une zone hors du trajet prévu ou si tu découvres trois sous-zones en route. Tu peux aussi l'annuler : clic droit sur « Cap sur … » (cadre réduit) ou sur la destination (onglet Zone), bouton Effacer, ou /fog stop.",
      "La flèche affiche « Cap sur … » quand elle suit une destination, pour qu'on sache pourquoi elle ne montre pas la zone.",
      "Si un changement de zone passe inaperçu, l'état est refait au relevé suivant (toutes les 3 s). Une erreur pendant la mise à jour est signalée dans le chat au lieu de tout figer.",
      "Nouveau : /fog diag fleche indique ce que suit la flèche et pourquoi.",
      "Zeppelins et bateaux chronométrés en jeu : leur vrai temps (2 à 3 min pour les zeppelins, attente comprise) remplace l'estimation, et ils gardent leur nom dans le trajet.",
      "Ton dernier export intégré à la base : 216 points d'entrée, 207 mesures de relief entre sous-zones, 22 zones de plus pour le relief, 60 passages entre zones.",
    },
  },
  {
    v = "1.0.31", date = "2026-12-02", title = "Traductions complètes",
    notes = {
      "Correction : avec une langue choisie dans l'addon (et non celle du jeu), quelques libellés restaient dans la langue du jeu, même après /reload : « Poser les marqueurs », « Itinéraire », « Cacher finies ». Ils suivent maintenant la langue choisie, tout de suite.",
      "Derniers textes traduits : « Connu. » sur la carte, faction et continents dans la vue Persos, diagnostic des vols.",
      "Un test vérifie désormais à chaque version que toute l'interface (onglets, infobulles, cadre réduit, messages) s'affiche en anglais sans un mot de français.",
      "Les noms de zones et de sous-zones restent ceux du jeu, comme sur ta carte. Les notes de version sont en français et en anglais (en anglais pour l'allemand et l'espagnol).",
    },
  },
  {
    v = "1.0.30", date = "2026-12-02", title = "Le cadre réduit en carnet",
    notes = {
      "Le cadre réduit prend le style carnet de voyage : page vieillie, titre gravé souligné d'un filet doré, étapes numérotées dans des pastilles, icônes des zones et des vols.",
      "Rerolls : tes relevés (positions, passages, relief, chemins) servent à tous tes personnages, mais un raccourci appris à bord d'un transport n'est plus proposé à un personnage de l'autre faction. La progression reste celle de chaque personnage.",
      "Le texte « repère natif » sous le titre disparaît : seul « TomTom » s'affiche, quand les marqueurs passent par cet addon.",
    },
  },
  {
    v = "1.0.29", date = "2026-12-02", title = "Retouches du carnet",
    notes = {
      "Correction : certaines lignes de l'onglet Zone prenaient la police des titres. Seuls les titres de section sont gravés.",
      "Correction : choisir une autre destination met à jour tout de suite le cadre réduit et la flèche.",
    },
  },
  {
    v = "1.0.28", date = "2026-12-02", title = "Le départ le plus proche compte",
    notes = {
      "Les trajets comptent maintenant le temps pour rejoindre le départ de la première étape depuis ta position (tour du zeppelin, quai, maître de vol, sortie de zone), et depuis l'auberge après la pierre de foyer.",
      "Exemple : pierre de foyer à Grom'gol pour aller à Féralas, c'est maintenant foyer, zeppelin pour Orgrimmar (juste à côté de l'auberge), puis vol. Avant, le bateau de Baie-du-Butin, à l'autre bout de la zone, comptait autant.",
      "Ton saut du bateau vers Durotar, s'il est appris, ne sert plus que pour aller à Durotar depuis le quai.",
    },
  },
  {
    v = "1.0.27", date = "2026-12-02", title = "Le carnet de voyage",
    notes = {
      "Nouvelle apparence de la fenêtre principale, façon carnet de voyage : page vieillie, ornements dorés aux angles, rose des vents en filigrane, onglets de cuir avec icônes, titres de section gravés soulignés d'un filet d'encre.",
      "Onglet Zone : étapes numérotées dans des pastilles, coches à l'encre pour les sous-zones explorées, icône de chaque zone dans « Et ensuite ? ».",
      "Le raccourci « saute du bateau vers Durotar » est retiré de la base : le bateau jusqu'à Cabestan (ou le zeppelin) fait mieux.",
    },
  },
  {
    v = "1.0.26", date = "2026-12-02", title = "Trajets plus logiques après un raccourci",
    notes = {
      "Correction : pour aller vers Tanaris depuis Strangleronce, l'addon proposait de sauter du bateau vers Durotar puis de prendre un vol. Il propose maintenant le bateau jusqu'à Cabestan puis le vol. Un raccourci appris (saut du bateau, tunnel…) arrive rarement au maître de vol : un vol juste après compte désormais le trajet pour le rejoindre.",
    },
  },
  {
    v = "1.0.25", date = "2026-12-02", title = "Choisis ta destination",
    notes = {
      "« Et ensuite ? » : nouvelle ligne « Choisir une autre destination… ». Elle liste toutes les zones qui te restent, de la plus proche à la plus lointaine, par continent, avec le temps de trajet et les niveaux. Un clic et la flèche t'y guide zone après zone.",
      "Onglet Azeroth : un clic sur une zone en fait aussi ta destination.",
      "Onglet Zone plus clair : sections « À explorer », « Avant de partir », « Et ensuite ? », et les sous-zones déjà explorées repliées dans leur propre section (clic pour déplier).",
    },
  },
  {
    v = "1.0.24", date = "2026-12-02", title = "Onglet Données lisible, nouvelles zones dans la base",
    notes = {
      "Onglet Données : les textes du partage ne se chevauchent plus. L'explication détaillée est dans l'infobulle de la case « Activé ».",
      "Tes relevés et ceux de ton ami ajoutés à la base : Forêt des Pins-Argentés, Clairières de Tirisfal, Maleterres de l'Ouest et de l'Est, Contreforts de Hautebrande, Défilé de Deuillevent, Strangleronce, Marais des Chagrins (points d'entrée, relief, passages entre zones).",
      "Nouveau raccourci connu : le zeppelin de Grom'gol vers Fossoyeuse.",
    },
  },
  {
    v = "1.0.23", date = "2026-12-02", title = "La flèche suit la bonne étape",
    notes = {
      "Correction : après avoir découvert l'étape suivie par la flèche (sans passer sur son marqueur exact), la flèche continuait de la montrer au lieu de passer à l'étape suivante du trajet.",
    },
  },
  {
    v = "1.0.22", date = "2026-12-02", title = "Confiance pondérée entre joueurs",
    notes = {
      "Fini le seuil fixe de 3 joueurs : chaque donnée reçue a une confiance. Un seul joueur suffit quand on n'a rien de mieux (ton relevé et le guide passent toujours avant), deux joueurs d'accord la confirment.",
      "Ton jeu vérifie les autres : quand tu découvres une sous-zone ou franchis un passage, les joueurs qui l'avaient bien placé gagnent du crédit, ceux qui s'étaient trompés en perdent. Trois erreurs sans rien de juste : le joueur est écarté.",
      "L'infobulle indique la confiance (« Relevée par un joueur (confiance 50 %) », « Confirmée par 4 joueurs (confiance 94 %) »). L'onglet Données compte les joueurs fiables et écartés.",
      "Les dangers restent plus exigeants (deux joueurs, ou un joueur déjà vérifié), et seul ce qui est assez sûr est relayé.",
    },
  },
  {
    v = "1.0.21", date = "2026-12-02", title = "Export complet des données reçues",
    notes = {
      "L'export contient maintenant aussi tout ce que les autres joueurs t'ont envoyé, même ce qui n'est pas encore confirmé (avec un seul ami, rien ne l'est jamais : il faut 2 ou 3 joueurs). Le développeur fait le tri avant de l'ajouter à la base. Aucun nom, seulement une empreinte par joueur.",
      "Tes relevés des Serres-Rocheuses et de Tirisfal (points d'entrée, relief) ajoutés à la base.",
    },
  },
  {
    v = "1.0.20", date = "2026-12-02", title = "L'icône de Fogbreaker",
    notes = {
      "Fogbreaker a son icône (la boussole sur la carte dans le brouillard) : dans la liste des addons, en haut de la fenêtre et sur le bouton de la minicarte.",
    },
  },
  {
    v = "1.0.19", date = "2026-12-02", title = "Portails et Côte de Vaguerouage",
    notes = {
      "Un portail de mage (ou une invocation) n'est plus appris comme un « raccourci » : un saut de position n'est accepté qu'après un vrai trajet en bateau ou en zeppelin. Le faux raccourci Durotar > Clairières de Tirisfal en 1 min est effacé.",
      "Côte de Vaguerouage (Dun Morogh) passe en Alliance seulement : le jeu ne la montre pas à la Horde. La liste des vols de la Horde est maintenant vérifiée en jeu sur les deux continents.",
    },
  },
  {
    v = "1.0.18", date = "2026-12-02", title = "Liste des vols vérifiée en jeu",
    notes = {
      "Liste des vols de la Horde en Kalimdor vérifiée avec le jeu : elle correspond.",
      "Port de Poudremèche retiré des points de vol : le jeu n'y garde qu'un ancien point abandonné, impossible à découvrir. On y arrive toujours par le bateau de Tanaris.",
      "Le vol de Reflet-de-Lune s'affiche sous son nom du jeu (et non plus Havrenuit).",
    },
  },
  {
    v = "1.0.17", date = "2026-12-02", title = "Vol d'abord vers un départ lointain",
    notes = {
      "Quand le départ vers la zone suivante est loin dans ta zone (le quai de Baie-du-Butin depuis Grom'gol, par exemple), l'addon regarde si un vol interne t'y mène plus vite. Si oui, la flèche et le marqueur visent d'abord le maître de vol, et la carte montre le vol en bleu puis le reste du trajet. Fini le trait droit à travers la mer.",
    },
  },
  {
    v = "1.0.16", date = "2026-12-02", title = "Vols : un continent n'efface plus l'autre",
    notes = {
      "Ouvrir un maître de vol des Royaumes de l'Est faisait oublier les vols non découverts de Kalimdor, qui redevenaient « connus » (35/36). L'état de chaque vol est maintenant gardé continent par continent, et lu sur les deux continents à chaque visite.",
    },
  },
  {
    v = "1.0.15", date = "2026-12-02", title = "Noms de vols techniques",
    notes = {
      "Les noms techniques que le jeu laisse traîner (« zzOLDPowderfuse Port ») ne sont plus utilisés pour afficher un vol : Port de Poudremèche reprend son nom.",
      "/fog diag vols liste maintenant les points de vol des deux continents avec leur état, sans avoir besoin d'être chez un maître de vol.",
    },
  },
  {
    v = "1.0.14", date = "2026-12-02", title = "Vols connus, suite",
    notes = {
      "Un vol que le jeu marque « non découvert » n'est plus jamais compté comme connu, quelle que soit la source (carte du maître de vol, carte du monde, nom reconnu).",
      "La carte du maître de vol est relue une demi-seconde après son ouverture : l'état des points de vol peut arriver un instant plus tard.",
      "/fog diag vols indique aussi combien de vols le jeu déclare non découverts.",
    },
  },
  {
    v = "1.0.13", date = "2026-12-02", title = "Départs dans les capitales",
    notes = {
      "Dans une capitale (Orgrimmar, Pitons-du-Tonnerre, Fossoyeuse, Hurlevent, Forgefer), le marqueur, la flèche et le trait visent le vrai maître de vol de la ville. Avant, ils utilisaient les coordonnées de la zone autour et tombaient au mauvais endroit.",
      "Plus généralement, un départ (quai, tour, passage) est converti sur la carte où tu te trouves.",
      "L'infobulle d'un départ en vol, en bateau ou en zeppelin n'affiche plus « Sortie estimée ».",
    },
  },
  {
    v = "1.0.12", date = "2026-12-02", title = "Vols connus : la vraie correction",
    notes = {
      "Sur WoW Forever, la carte du maître de vol affiche aussi les vols que tu n'as pas encore découverts. L'addon les lisait comme connus (Poste de la Vénéneuse, Long-guet…). Il se fie maintenant à l'état que le jeu donne à chaque vol (non découvert = ignoré). Merci pour le diagnostic !",
      "Tes vols connus repartent de zéro une dernière fois : ouvre la carte d'un maître de vol pour les resynchroniser.",
    },
  },
  {
    v = "1.0.11", date = "2026-12-02", title = "Infobulle des départs",
    notes = {
      "Sur la carte du monde, le point de départ vers la zone suivante a sa propre infobulle : « Départ vers Gangrebois », le passage à prendre, ses coordonnées, et s'il a été relevé en jeu ou seulement estimé. Fini le « ». au passage » avec une fiabilité sans rapport.",
    },
  },
  {
    v = "1.0.10", date = "2026-12-02", title = "Diagnostic des vols",
    notes = {
      "Nouvelle commande /fog diag vols, à taper avec la carte d'un maître de vol ouverte : elle liste ce que le jeu dit de chaque point de vol, pour corriger la détection des vols connus sur WoW Forever.",
    },
  },
  {
    v = "1.0.9", date = "2026-12-02", title = "Vols connus fiables",
    notes = {
      "Correctif : des points de vol jamais pris (Poste de la Vénéneuse, Long-guet…) apparaissaient « connus ». La carte du monde renvoie tous les points de vol de la zone, et sans indication claire l'addon les croyait découverts. Seuls les vols que le jeu marque explicitement comme découverts comptent maintenant.",
      "Tes vols connus repartent de zéro une fois : ouvre la carte d'un maître de vol pour les resynchroniser (les vols à vérifier sont marqués « ? » en attendant).",
    },
  },
  {
    v = "1.0.8", date = "2026-12-02", title = "Passages nommés",
    notes = {
      "Quand le passage vers la zone suivante n'est pas évident, la consigne le nomme : « À pied vers Orneval, par le tunnel du Sentier des Serres (grotte au nord-est de la combe des Cisailles) », « par le col au nord de la combe de Nijel », « par la piste au sud-ouest du Val calciné ». Fini le marqueur qui a l'air d'un bug.",
      "L'infobulle de « Et ensuite ? » détaille la première étape, et le petit cadre rappelle le passage à prendre pendant le guidage.",
      "« Vol », « Bateau », « Zeppelin » et « Tram » sont maintenant traduits dans les consignes.",
    },
  },
  {
    v = "1.0.7", date = "2026-12-02", title = "Guidage zone après zone",
    notes = {
      "Choisir une zone dans « Et ensuite ? » en fait ta destination : la flèche, le trait et le marqueur te mènent de zone en zone (par exemple Serres-Rocheuses > Orneval > Gangrebois). À chaque nouvelle zone, le marqueur passe tout seul au départ suivant.",
      "Le petit cadre affiche la destination et les étapes qui restent. « Et ensuite ? » montre toutes les zones à traverser, pas seulement la première.",
      "Cliquer sur une sous-zone abandonne la destination, et le guidage s'arrête une fois arrivé.",
      "Passage Serres-Rocheuses <> Orneval : le marqueur vise maintenant le tunnel du Sentier des Serres, au nord-est de la combe des Cisailles, et plus le coin de la carte.",
    },
  },
  {
    v = "1.0.6", date = "2026-12-02", title = "Relevés de Désolace et des Serres-Rocheuses",
    notes = {
      "Passage Désolace - Serres-Rocheuses recalé sur le vrai trajet : 54, 3 côté Désolace, 30, 78 côté Serres-Rocheuses (à la sortie du Val calciné).",
      "Raccourci appris : de Mulgore (nord-ouest) à Désolace en ~2 min par Shen'dralas et le plateau de Guette-ciel. Les itinéraires le proposent.",
      "Points d'entrée de Tethris Aran, de la combe de Nijel et du ravin de Brèche-de-l'Ombre, et relief de Désolace, ajoutés à la base.",
    },
  },
  {
    v = "1.0.5", date = "2026-12-02", title = "Flèche et trait vers la zone suivante",
    notes = {
      "Quand ta zone est terminée, la flèche montre d'elle-même le départ vers la meilleure zone suivante (sortie à pied, quai, maître de vol).",
      "Un clic sur une option de « Et ensuite ? » : la flèche et un trait sur la carte du monde mènent jusqu'au marqueur. Ils s'effacent une fois le départ atteint ou quand tu changes de zone.",
    },
  },
  {
    v = "1.0.4", date = "2026-12-02", title = "Passage Désolace - Serres-Rocheuses",
    notes = {
      "Le marqueur « À pied vers les Serres-Rocheuses » vise maintenant le vrai passage : le col de la combe de Nijel au nord de Désolace, qui débouche au sud-ouest du Val calciné. Il visait avant un point au hasard dans les montagnes.",
    },
  },
  {
    v = "1.0.3", date = "2026-12-02", title = "Passage par Shen'dralas",
    notes = {
      "Le nouveau passage de Forever est pris en compte : Shen'dralas relie Mulgore (par le plateau de Guette-ciel) et Désolace (par la vallée des Os). Les itinéraires et « Et ensuite ? » peuvent maintenant passer à pied de Mulgore à Désolace par là.",
      "Le lien supposé entre Féralas et Shen'dralas est retiré : aucune source ne le confirme.",
    },
  },
  {
    v = "1.0.2", date = "2026-12-02", title = "Et ensuite ? depuis les capitales",
    notes = {
      "Dans une capitale (Orgrimmar, Pitons-du-Tonnerre, Fossoyeuse, Hurlevent, Forgefer, Darnassus), le petit cadre propose maintenant la zone suivante la plus rentable, en partant de la zone qui entoure la ville.",
    },
  },
  {
    v = "1.0.1", date = "2026-12-02", title = "Correctif de la flèche",
    notes = {
      "Une erreur de la flèche pouvait se répéter des centaines de fois : elle est maintenant arrêtée net, la flèche se masque et le message d'erreur s'affiche une seule fois dans le chat.",
    },
  },
  {
    v = "1.0.0", date = "2026-12-02", title = "Première version",
    notes = {
      "Les sous-zones qu'il te reste à découvrir, dans l'ordre le plus court, avec la distance et le temps estimé à ta vitesse (monture, formes de voyage, mesures réelles).",
      "Positions exactes de chaque sous-zone d'après le guide Forever de Wowhead, et points d'entrée appris : le trajet vise le bord de la sous-zone le plus proche de ton arrivée.",
      "Onglet Azeroth : progression vers les 3 points d'Héritage d'exploration, itinéraire optimisé par continent (à pied, vols, bateaux, zeppelins, tram, pierre de foyer) et sessions de 30 min, 1 h ou 2 h.",
      "« Et ensuite ? » : la zone suivante la plus rentable depuis ta position, en comparant marche, bateau et vol.",
      "Points de vol de ta faction : ceux qui te manquent, affichés sur la carte (rouge = inconnu), et le vol conseillé dans une zone quand il fait gagner du temps.",
      "Trajet numéroté sur la carte du monde, marqueurs TomTom ou flèche intégrée (direction, distance, temps restant).",
      "L'addon apprend le terrain : chemins réellement parcourus, détours autour des montagnes, raccourcis (bateau puis nage…), endroits dangereux (morts, combats difficiles) que le trajet contourne.",
      "Partage automatique et anonyme entre joueurs de Fogbreaker (même royaume et faction), avec relais : une donnée ne sert que si plusieurs joueurs la confirment. Désactivable dans l'onglet Données.",
      "Clic droit sur une sous-zone : elle devient le prochain point à visiter. Bouton ON/OFF pour tout masquer de la carte.",
      "Bilans de zone et estimations de temps calibrées sur ton rythme.",
      "Interface en français, anglais, allemand et espagnol ; commandes /fog en français ou en anglais (/fog suite ou /fog next…). /fog diag pour l'autodiagnostic.",
    },
  },
}
