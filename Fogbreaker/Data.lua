-- Fogbreaker - base de coordonnées (d'après la carte Classic, approximatives)
-- Format d'un point : { "Nom anglais", x, y, "mots-clés", source }
-- Source : "v" = vérifié en jeu, "c" = cartes communautaires, absent = estimé d'après Classic.
-- Mots-clés : alternatives séparées par "|", "a+b" = les deux doivent être présents.
-- Les mots-clés sont comparés au nom du critère tel que le jeu l'affiche (FR ou EN),
-- en minuscules, sans accents ni apostrophes. Le plus long mot-clé trouvé l'emporte.
local _, ns = ...
ns.Z = {}
local function Z(name, kw, pts) ns.Z[#ns.Z + 1] = { name = name, kw = kw, pts = pts } end

---------------------------------------------------------------- ROYAUMES DE L'EST
Z("Elwynn Forest", "elwynn", {
  { "Northshire Valley", 48, 42, "northshire|comte du nord" },
  { "Goldshire", 42, 65, "goldshire|comte de l or" },
  { "Stormwind City", 32, 50, "stormwind|hurlevent" },
  { "Fargodeep Mine", 39, 82, "fargodeep|fondugouffre" },
  { "Jasperlode Mine", 61, 53, "jasperlode|jaspe" },
  { "Westbrook Garrison", 24, 73, "westbrook|lisiere" },
  { "Crystal Lake", 52, 66, "crystal lake|lac de cristal" },
  { "Jerod's Landing", 47, 86, "jerod" },
  { "Tower of Azora", 64, 69, "azora" },
  { "Brackwell Pumpkin Patch", 69, 79, "brackwell|saumepuits" },
  { "Ridgepoint Tower", 85, 80, "ridgepoint|tour de la crete" },
  { "Eastvale Logging Camp", 82, 66, "eastvale|val d est" },
  { "Stone Cairn Lake", 74, 51, "stone cairn|lac du cairn" },
})

Z("Westfall", "westfall|marche de l ouest", {
  { "Sentinel Hill", 56, 48, "sentinel|sentinelles" },
  { "The Dead Acre", 62, 58, "dead acre|acre mort" },
  { "The Molsen Farm", 45, 35, "molsen" },
  { "Jangolode Mine", 43, 22, "jangolode|jango" },
  { "The Dagger Hills", 46, 76, "dagger|dague" },
  { "Moonbrook", 42, 66, "moonbrook|ruisselune" },
  { "Furlbrow's Pumpkin Farm", 49, 19, "furlbrow|froncebouille" },
  { "Alexston Farmstead", 37, 50, "alexston" },
  { "Saldean's Farm", 55, 31, "saldean" },
  { "Westfall Lighthouse", 30, 86, "lighthouse|phare" },
  { "The Dust Plains", 63, 73, "dust plains|poussiere" },
  { "The Jansen Stead", 58, 17, "jansen" },
  { "Gold Coast Quarry", 31, 45, "gold coast|cote de l or" },
  { "Demont's Place", 33, 73, "demont" },
})

Z("Duskwood", "duskwood|bois de la penombre", {
  { "Darkshire", 75, 48, "darkshire|sombre comte" },
  { "Addle's Stead", 22, 70, "addle" },
  { "Brightwood Grove", 64, 38, "brightwood|bois clair|clairbois" },
  { "Manor Mistmantle", 77, 36, "mistmantle|manoir" },
  { "Raven Hill", 18, 57, "raven hill|corbeau" },
  { "Raven Hill Cemetery", 20, 46, "raven hill cemetery|cimetiere+corbeau" },
  { "The Darkened Bank", 55, 22, "darkened|rive sombre|berge" },
  { "The Hushed Bank", 10, 40, "hushed|silencieu" },
  { "The Rotting Orchard", 64, 72, "rotting|verger" },
  { "The Twilight Grove", 46, 40, "twilight|crepuscul" },
  { "The Vice", 80, 68, "the vice|etau" },
  { "Tranquil Gardens Cemetery", 79, 65, "tranquil|paisible|jardins" },
  { "The Yorgen Farmstead", 50, 75, "yorgen" },
  { "Vul'Gol Ogre Mound", 34, 76, "vul gol|vulgol" },
})

Z("Redridge Mountains", "redridge|carmines", {
  { "Lakeshire", 28, 47, "lakeshire|comte du lac" },
  { "Three Corners", 17, 64, "three corners|trois chemins|carrefour" },
  { "Lake Everstill", 40, 58, "everstill|placide|immobile" },
  { "Redridge Canyons", 34, 31, "canyon", "v" }, -- vérifié en jeu (Forever)
  { "Render's Camp", 37, 13, "render s camp|camp+render|camp+etripeur" },
  { "Render's Valley", 64, 74, "render s valley|vallee+render|vallee+etripeur" },
  { "Lakeridge Highway", 33, 70, "lakeridge|grand route|crete du lac" },
  { "Galardell Valley", 67, 46, "galardell" },
  { "Alther's Mill", 51, 40, "alther" },
  { "Stonewatch Keep", 63, 49, "stonewatch|guet de pierre|garde de pierre" },
  { "Stonewatch Falls", 74, 68, "stonewatch falls|chutes+guet de pierre|chutes" },
  { "Tower of Ilgalar", 78, 64, "ilgalar" },
})

Z("Loch Modan", "loch modan", {
  { "Thelsamar", 35, 47, "thelsamar" },
  { "Stonesplinter Valley", 31, 72, "stonesplinter|eclat" },
  { "Valley of Kings", 21, 68, "valley of kings|vallee des rois" },
  { "Grizzlepaw Ridge", 33, 27, "grizzlepaw|grisepatte" },
  { "Stonewrought Dam", 48, 13, "stonewrought|barrage" },
  { "Silver Stream Mine", 37, 17, "silver stream|ruisseau d argent" },
  { "Mo'grosh Stronghold", 72, 22, "mo grosh|mogrosh" },
  { "The Farstrider Lodge", 82, 63, "farstrider|pavillon" },
  { "Ironband's Excavation Site", 63, 68, "ironband|excavation|fouille" },
  { "The Loch", 50, 40, "the loch|le loch" },
  { "North Gate Pass", 20, 17, "north gate|porte nord" },
  { "Algaz Station", 25, 10, "algaz" },
})

Z("Dun Morogh", "dun morogh", {
  { "Coldridge Valley", 30, 72, "coldridge|frigiderive|crete froide" },
  { "Kharanos", 47, 52, "kharanos" },
  { "Ironforge", 53, 35, "ironforge|forgefer" },
  { "Gnomeregan", 24, 38, "gnomeregan" },
  { "Brewnall Village", 31, 44, "brewnall" },
  { "Frostmane Hold", 25, 51, "frostmane|givrecrin" },
  { "Chill Breeze Valley", 34, 55, "chill breeze|brise" },
  { "Iceflow Lake", 34, 47, "iceflow" },
  { "Shimmer Ridge", 41, 38, "shimmer|miroit" },
  { "Misty Pine Refuge", 69, 57, "misty pine|pins" },
  { "Helm's Bed Lake", 76, 51, "helm" },
  { "Gol'Bolar Quarry", 68, 56, "gol bolar|golbolar" },
  { "Amberstill Ranch", 63, 52, "amberstill|ambre" },
  { "The Grizzled Den", 41, 62, "grizzled|taniere" },
  { "The Tundrid Hills", 59, 65, "tundrid" },
  { "North Gate Outpost", 82, 40, "outpost|avant poste" },
})

Z("Wetlands", "wetlands|paluns", {
  { "Menethil Harbor", 10, 59, "menethil" },
  { "Black Channel Marsh", 18, 40, "black channel|chenal noir" },
  { "Bluegill Marsh", 18, 30, "bluegill|branchie" },
  { "Sundown Marsh", 30, 25, "sundown|couchant" },
  { "Saltspray Glen", 33, 17, "saltspray|embrun" },
  { "Ironbeard's Tomb", 44, 25, "ironbeard|barbe de fer" },
  { "Whelgar's Excavation Site", 37, 45, "whelgar" },
  { "Angerfang Encampment", 51, 46, "angerfang|croc de rage" },
  { "Thelgen Rock", 54, 35, "thelgen" },
  { "Dun Modr", 49, 16, "dun modr" },
  { "Grim Batol", 75, 70, "grim batol" },
  { "Direforge Hill", 63, 27, "direforge" },
  { "Raptor Ridge", 70, 30, "raptor" },
  { "Mosshide Fen", 61, 57, "mosshide|peau de mousse" },
  { "Dun Algaz", 53, 70, "dun algaz" },
})

Z("Tirisfal Glades", "tirisfal", {
  { "Deathknell", 32, 63, "deathknell|glas" },
  { "Nightmare Vale", 46, 52, "nightmare|cauchemar" },
  { "Solliden Farmstead", 37, 49, "solliden" },
  { "Agamand Mills", 47, 34, "agamand" },
  { "Brill", 61, 52, "brill" },
  { "Garren's Haunt", 58, 35, "garren" },
  { "Cold Hearth Manor", 53, 58, "cold hearth|atre froid" },
  { "Brightwater Lake", 69, 45, "brightwater|eau claire" },
  { "Balnir Farmstead", 76, 60, "balnir" },
  { "Crusader Outpost", 79, 55, "crusader|croise" },
  { "Venomweb Vale", 83, 45, "venomweb|venin" },
  { "Scarlet Monastery", 84, 32, "scarlet monastery|monastere" },
  { "The Bulwark", 82, 72, "bulwark|rempart" },
  { "Ruins of Lordaeron", 61, 70, "lordaeron|undercity|fossoyeuse" },
  { "Faol's Rest", 67, 25, "faol" },
})

Z("Silverpine Forest", "silverpine|pins argentes", {
  { "The Sepulcher", 43, 41, "sepulcher|sepulcre" },
  { "Fenris Isle", 65, 25, "fenris" },
  { "Malden's Orchard", 50, 20, "malden" },
  { "The Skittering Dark", 33, 17, "skittering|grouill" },
  { "North Tide's Hollow", 40, 25, "north tide|maree" },
  { "The Dead Field", 46, 20, "dead field|champ mort" },
  { "Pyrewood Village", 46, 73, "pyrewood|bucher" },
  { "Shadowfang Keep", 45, 68, "shadowfang|ombrecroc" },
  { "Ambermill", 63, 63, "ambermill|moulin" },
  { "Beren's Peril", 57, 72, "beren" },
  { "Deep Elem Mine", 56, 46, "elem" },
  { "The Greymane Wall", 40, 80, "greymane|grisetete" },
  { "Olsen's Farthing", 46, 34, "olsen" },
  { "The Decrepit Ferry", 59, 41, "decrepit|bac" },
})

Z("Hillsbrad Foothills", "hillsbrad|hautebrande", {
  { "Hillsbrad Fields", 34, 46, "hillsbrad fields|champs" },
  { "Southshore", 50, 57, "southshore|austrivage" },
  { "Tarren Mill", 61, 20, "tarren" },
  { "Durnholde Keep", 77, 45, "durnholde" },
  { "Purgation Isle", 18, 86, "purgation" },
  { "Darrow Hill", 39, 26, "darrow" },
  { "Dun Garok", 75, 77, "dun garok" },
  { "Eastern Strand", 59, 69, "eastern strand|rivage+est" },
  { "Western Strand", 30, 63, "western strand|rivage+ouest" },
  { "Azurelode Mine", 26, 62, "azurelode|azur" },
  { "Nethander Stead", 54, 63, "nethander" },
})

Z("Alterac Mountains", "alterac", {
  { "Strahnbrad", 60, 44, "strahnbrad" },
  { "Corrahn's Dagger", 50, 60, "corrahn" },
  { "Ruins of Alterac", 38, 48, "ruins of alterac|ruines" },
  { "Crushridge Hold", 48, 40, "crushridge|brisecrete" },
  { "Dalaran", 18, 70, "dalaran" },
  { "Lordamere Internment Camp", 25, 63, "lordamere" },
  { "Misty Shore", 33, 23, "misty shore|rivage brumeux" },
  { "Gallows' Corner", 58, 67, "gallows|potence" },
  { "Growless Cave", 45, 63, "growless" },
  { "Sofera's Naze", 76, 47, "sofera" },
  { "Chillwind Point", 80, 30, "chillwind|vent glacial" },
  { "The Uplands", 70, 25, "uplands|hautes terres" },
})

Z("Arathi Highlands", "arathi", {
  { "Refuge Pointe", 46, 47, "refuge" },
  { "Hammerfall", 73, 33, "hammerfall|orgrim" },
  { "Stromgarde Keep", 25, 66, "stromgarde" },
  { "Circle of West Binding", 25, 30, "west binding|cercle+ouest" },
  { "Circle of East Binding", 62, 33, "east binding|cercle+est" },
  { "Circle of Inner Binding", 52, 50, "inner|interieur" },
  { "Circle of Outer Binding", 52, 60, "outer|exterieur" },
  { "Northfold Manor", 33, 28, "northfold" },
  { "Go'Shek Farm", 59, 58, "go shek|goshek" },
  { "Dabyrie's Farmstead", 56, 40, "dabyrie" },
  { "Boulderfist Hall", 51, 77, "boulderfist|rochepoing" },
  { "Witherbark Village", 66, 70, "witherbark|fanecorce" },
  { "Thandol Span", 47, 88, "thandol" },
  { "Boulder'gor", 33, 44, "boulder gor|bouldergor" },
  { "Faldir's Cove", 30, 85, "faldir" },
  { "Drywhisker Gorge", 82, 40, "drywhisker" },
  { "Thoradin's Wall", 21, 32, "thoradin" },
})

Z("The Hinterlands", "hinterlands", {
  { "Aerie Peak", 14, 46, "aerie|nid de l aigle" },
  { "Shadra'Alor", 35, 72, "shadra" },
  { "Valorwind Lake", 40, 60, "valorwind" },
  { "Agol'watha", 47, 40, "agol" },
  { "Hiri'watha", 32, 55, "hiri" },
  { "The Creeping Ruin", 48, 51, "creeping" },
  { "Skulk Rock", 57, 43, "skulk" },
  { "Seradane", 63, 24, "seradane" },
  { "Jintha'Alor", 63, 75, "jintha" },
  { "The Overlook Cliffs", 81, 58, "overlook" },
  { "Shaol'watha", 74, 34, "shaol" },
  { "Quel'Danil Lodge", 32, 46, "quel danil" },
  { "Plaguemist Ravine", 23, 57, "plaguemist" },
  { "Revantusk Village", 79, 79, "revantusk|vengebroche" },
  { "The Altar of Zul", 49, 68, "altar of zul|autel de zul" },
})

Z("Stranglethorn Vale", "stranglethorn|strangleronce", {
  { "Booty Bay", 28, 76, "booty bay|baie du butin" },
  { "Grom'gol Base Camp", 32, 29, "grom gol|gromgol" },
  { "Nesingwary's Expedition", 35, 11, "nesingwary" },
  { "Rebel Camp", 38, 3, "rebel" },
  { "Kurzen's Compound", 44, 9, "kurzen" },
  { "Zul'Gurub", 53, 17, "zul gurub" },
  { "Zuuldaia Ruins", 21, 12, "zuuldaia" },
  { "Bal'lal Ruins", 29, 19, "bal lal" },
  { "Kal'ai Ruins", 30, 20, "kal ai" },
  { "Mizjah Ruins", 38, 30, "mizjah" },
  { "Balia'mah Ruins", 46, 26, "balia" },
  { "Ziata'jai Ruins", 43, 38, "ziata" },
  { "Venture Co. Base Camp", 43, 20, "venture" },
  { "Lake Nazferiti", 41, 12, "nazferiti" },
  { "The Vile Reef", 25, 25, "vile reef|recif" },
  { "Ruins of Zul'Kunda", 25, 8, "zul kunda" },
  { "Mosh'Ogg Ogre Mound", 49, 32, "mosh ogg" },
  { "Bloodsail Compound", 28, 70, "bloodsail|voile sanglante" },
  { "Ruins of Jubuwal", 35, 52, "jubuwal" },
  { "Ruins of Aboraz", 42, 58, "aboraz" },
  { "Jaguero Isle", 40, 80, "jaguero" },
  { "Crystalvein Mine", 41, 43, "crystalvein|veine de cristal" },
  { "Wild Shore", 33, 82, "wild shore|rivage sauvage" },
  { "Mistvale Valley", 33, 65, "mistvale" },
  { "Nek'mani Wellspring", 28, 62, "nek mani" },
  { "Gurubashi Arena", 30, 48, "gurubashi" },
})

Z("Badlands", "badlands|terres ingrates", {
  { "Kargath", 4, 46, "kargath" },
  { "Angor Fortress", 42, 30, "angor" },
  { "Apocryphan's Rest", 20, 62, "apocryphan" },
  { "Camp Boff", 51, 76, "boff" },
  { "Camp Cagg", 25, 83, "cagg" },
  { "Camp Kosh", 61, 22, "kosh" },
  { "Dustwind Gulch", 61, 50, "dustwind" },
  { "Hammertoe's Digsite", 50, 36, "hammertoe" },
  { "Uldaman", 42, 13, "uldaman" },
  { "Bloodwatcher Point", 21, 59, "bloodwatcher" },
  { "Lethlor Ravine", 70, 65, "lethlor" },
  { "Agmond's End", 51, 60, "agmond" },
  { "Mirage Flats", 42, 76, "mirage" },
  { "The Dustbowl", 33, 47, "dustbowl" },
  { "Valley of Fangs", 47, 48, "fangs|crocs" },
})

Z("Searing Gorge", "searing gorge|vents brulants", {
  { "Thorium Point", 38, 26, "thorium" },
  { "Firewatch Ridge", 25, 35, "firewatch" },
  { "The Cauldron", 52, 50, "cauldron|chaudron" },
  { "Grimesilt Dig Site", 63, 63, "grimesilt" },
  { "Dustfire Valley", 68, 25, "dustfire" },
  { "Blackchar Cave", 22, 82, "blackchar" },
  { "The Sea of Cinders", 50, 77, "cinders|cendres" },
  { "Tanner Camp", 66, 72, "tanner" },
  { "Blackrock Mountain", 35, 85, "blackrock|rochenoire" },
})

Z("Burning Steppes", "burning steppes|steppes ardentes", {
  { "Morgan's Vigil", 85, 68, "morgan" },
  { "Terror Wing Path", 89, 40, "terror wing" },
  { "Blackrock Stronghold", 40, 35, "stronghold|bastion" },
  { "Blackrock Pass", 63, 70, "blackrock pass|col" },
  { "Blackrock Mountain", 29, 38, "blackrock mountain|mont rochenoire" },
  { "Dreadmaul Rock", 79, 45, "dreadmaul" },
  { "Ruins of Thaurissan", 64, 38, "thaurissan" },
  { "Draco'dar", 9, 55, "draco" },
  { "Flame Crest", 69, 33, "flame crest|crete de flammes" },
  { "Pillar of Ash", 47, 59, "pillar|pilier" },
})

Z("Swamp of Sorrows", "swamp of sorrows|marais des chagrins", {
  { "Stonard", 46, 55, "stonard|pierreche" },
  { "The Harborage", 26, 31, "harborage|havre" },
  { "Itharius's Cave", 13, 72, "itharius" },
  { "Splinterspear Junction", 22, 48, "splinterspear" },
  { "Fallow Sanctuary", 64, 22, "fallow" },
  { "Pool of Tears", 66, 72, "pool of tears|larmes" },
  { "Temple of Atal'Hakkar", 70, 50, "atal hakkar" },
  { "Stagalbog", 82, 80, "stagalbog" },
  { "Misty Valley", 6, 35, "misty valley|vallee brumeuse" },
  { "Sorrowmurk", 86, 35, "sorrowmurk" },
  { "Misty Reed Strand", 87, 60, "misty reed|mistyreed" },
})

Z("Deadwind Pass", "deadwind|deuillevent", {
  { "Deadman's Crossing", 46, 40, "deadman" },
  { "Karazhan", 47, 75, "karazhan" },
  { "The Vice", 58, 70, "the vice|etau" },
  { "Ariden's Camp", 40, 74, "ariden" },
  { "Grosh'gok Compound", 41, 29, "grosh" },
  { "Sleeping Gorge", 48, 25, "sleeping|endormi" },
  { "Morgan's Plot", 44, 70, "morgan" },
})

Z("Blasted Lands", "blasted lands|terres foudroyees", {
  { "Nethergarde Keep", 66, 19, "nethergarde" },
  { "Dreadmaul Hold", 41, 13, "dreadmaul hold|bastion+dreadmaul" },
  { "Garrison Armory", 50, 14, "armory|armurerie" },
  { "Rise of the Defiler", 46, 35, "defiler|profanateur" },
  { "Dreadmaul Post", 47, 43, "dreadmaul post|poste" },
  { "Serpent's Coil", 62, 32, "serpent" },
  { "Altar of Storms", 39, 32, "altar of storms|tempetes" },
  { "The Dark Portal", 58, 57, "dark portal|porte des tenebres" },
  { "The Tainted Scar", 37, 57, "tainted|balafre" },
})

Z("Western Plaguelands", "western plaguelands|maleterres de l ouest", {
  { "Chillwind Camp", 43, 84, "chillwind|vent glacial" },
  { "Andorhal", 42, 67, "andorhal" },
  { "Sorrow Hill", 51, 80, "sorrow hill|chagrin" },
  { "Caer Darrow", 70, 73, "caer darrow" },
  { "Felstone Field", 37, 55, "felstone" },
  { "Dalson's Tears", 47, 51, "dalson" },
  { "The Writhing Haunt", 53, 65, "writhing" },
  { "Gahrron's Withering", 63, 57, "gahrron" },
  { "Hearthglen", 45, 17, "hearthglen|atreval" },
  { "Northridge Lumber Camp", 48, 34, "northridge" },
  { "The Bulwark", 27, 57, "bulwark|rempart" },
  { "The Weeping Cave", 65, 40, "weeping" },
  { "Thondroril River", 67, 30, "thondroril" },
  { "Darrowmere Lake", 63, 77, "darrowmere" },
})

Z("Eastern Plaguelands", "eastern plaguelands|maleterres de l est", {
  { "Light's Hope Chapel", 81, 58, "light s hope|espoir de la lumiere" },
  { "Tyr's Hand", 77, 73, "tyr" },
  { "Corin's Crossing", 59, 70, "corin" },
  { "Stratholme", 30, 15, "stratholme" },
  { "Darrowshire", 36, 83, "darrowshire" },
  { "The Marris Stead", 26, 76, "marris" },
  { "Crown Guard Tower", 37, 62, "crown guard|couronne" },
  { "Eastwall Tower", 61, 42, "eastwall" },
  { "Northdale", 70, 20, "northdale" },
  { "Northpass Tower", 52, 22, "northpass" },
  { "Plaguewood", 32, 30, "plaguewood|bois de la peste" },
  { "Terrordale", 13, 30, "terrordale" },
  { "The Pestilent Scar", 45, 47, "pestilent" },
  { "The Infectis Scar", 55, 64, "infectis" },
  { "Lake Mereldar", 70, 82, "mereldar" },
  { "Quel'Lithien Lodge", 47, 14, "quel lithien" },
  { "Zul'Mashar", 72, 13, "zul mashar" },
  { "Blackwood Lake", 49, 40, "blackwood" },
  { "The Fungal Vale", 37, 43, "fungal" },
  { "The Noxious Glade", 80, 35, "noxious" },
})

---------------------------------------------------------------- KALIMDOR
Z("Durotar", "durotar", {
  { "Valley of Trials", 43, 67, "valley of trials|vallee des epreuves" },
  { "Sen'jin Village", 55, 74, "sen jin" },
  { "Razor Hill", 52, 43, "razor hill|tranchecolline" },
  { "Echo Isles", 62, 82, "echo" },
  { "Tiragarde Keep", 58, 57, "tiragarde" },
  { "Drygulch Ravine", 54, 27, "drygulch" },
  { "Skull Rock", 55, 11, "skull rock|crane" },
  { "Razormane Grounds", 40, 40, "razormane|tranchecrin" },
  { "Thunder Ridge", 39, 26, "thunder ridge|crete du tonnerre" },
  { "Orgrimmar", 45, 8, "orgrimmar" },
  { "Kolkar Crag", 47, 79, "kolkar" },
  { "Burning Blade Coven", 45, 57, "burning blade|lame ardente" },
})

Z("Mulgore", "mulgore", {
  { "Red Cloud Mesa", 44, 77, "red cloud|nuage rouge" },
  { "Bloodhoof Village", 47, 58, "bloodhoof|sabot de sang" },
  { "Thunder Bluff", 38, 30, "thunder bluff|pitons du tonnerre" },
  { "Palemane Rock", 35, 60, "palemane|crin pale" },
  { "Winterhoof Water Well", 53, 66, "winterhoof" },
  { "Thunderhorn Water Well", 44, 45, "thunderhorn" },
  { "Wildmane Water Well", 42, 15, "wildmane" },
  { "Red Rocks", 61, 21, "red rocks|roches rouges" },
  { "The Golden Plains", 48, 30, "golden plains|plaines dorees" },
  { "The Rolling Plains", 60, 52, "rolling" },
  { "The Venture Co. Mine", 61, 46, "venture" },
  { "Ravaged Caravan", 53, 47, "caravan" },
  { "Bael'dun Digsite", 32, 49, "bael dun" },
  { "Windfury Ridge", 46, 10, "windfury" },
})

Z("The Barrens", "barrens|tarides", {
  { "The Crossroads", 52, 30, "crossroads|croisee" },
  { "Ratchet", 62, 38, "ratchet|cabestan" },
  { "Camp Taurajo", 45, 58, "taurajo" },
  { "Far Watch Post", 61, 21, "far watch" },
  { "The Mor'shan Rampart", 48, 7, "mor shan" },
  { "Lushwater Oasis", 46, 38, "lushwater" },
  { "The Stagnant Oasis", 55, 42, "stagnant" },
  { "The Forgotten Pools", 45, 22, "forgotten pools|bassins oublies" },
  { "Dreadmist Peak", 48, 19, "dreadmist" },
  { "The Sludge Fen", 56, 8, "sludge" },
  { "Boulder Lode Mine", 62, 5, "boulder lode" },
  { "Thorn Hill", 59, 25, "thorn hill|epines" },
  { "Grol'dom Farm", 54, 23, "grol dom" },
  { "The Merchant Coast", 63, 45, "merchant coast" },
  { "Honor's Stand", 38, 13, "honor|honneur" },
  { "Agama'gor", 44, 79, "agama gor" },
  { "Bramblescar", 48, 63, "bramblescar" },
  { "Blackthorn Ridge", 42, 84, "blackthorn" },
  { "Raptor Grounds", 57, 56, "raptor" },
  { "Field of Giants", 46, 72, "field of giants|geants" },
  { "Razorfen Kraul", 42, 88, "kraul|kraal" },
  { "Razorfen Downs", 49, 95, "razorfen downs|souilles" },
  { "Bael Modan", 47, 85, "bael modan" },
  { "Wailing Caverns", 46, 36, "wailing|lamentations" },
  { "Northwatch Hold", 61, 55, "northwatch" },
})

Z("Teldrassil", "teldrassil", {
  { "Shadowglen", 58, 40, "shadowglen|sombrevallon" },
  { "Dolanaar", 56, 59, "dolanaar" },
  { "Darnassus", 30, 55, "darnassus" },
  { "Rut'theran Village", 55, 90, "rut theran" },
  { "Starbreeze Village", 66, 56, "starbreeze|brise etoilee" },
  { "Ban'ethil Hollow", 44, 58, "ban ethil" },
  { "Lake Al'Ameth", 52, 64, "al ameth" },
  { "Wellspring Lake", 43, 33, "wellspring" },
  { "The Oracle Glade", 38, 30, "oracle" },
  { "Pools of Arlithrien", 40, 70, "arlithrien" },
  { "Gnarlpine Hold", 44, 82, "gnarlpine" },
  { "Fel Rock", 47, 52, "fel rock|gangrene" },
})

Z("Darkshore", "darkshore|sombrivage", {
  { "Auberdine", 36, 45, "auberdine" },
  { "Bashal'Aran", 44, 37, "bashal" },
  { "Ameth'Aran", 43, 60, "ameth aran" },
  { "Tower of Althalaxx", 55, 25, "althalaxx" },
  { "Cliffspring River", 50, 25, "cliffspring" },
  { "Ruins of Mathystra", 60, 20, "mathystra" },
  { "Grove of the Ancients", 43, 78, "grove of the ancients|bosquet des anciens" },
  { "Remtravel's Excavation", 36, 85, "remtravel" },
  { "Mist's Edge", 52, 32, "mist s edge|brumes" },
  { "The Master's Glaive", 39, 88, "glaive" },
  { "Blackwood Den", 50, 35, "blackwood" },
})

Z("Ashenvale", "ashenvale|orneval", {
  { "Astranaar", 36, 50, "astranaar" },
  { "Splintertree Post", 73, 62, "splintertree|bois brise" },
  { "Zoram'gar Outpost", 12, 34, "zoram gar|zoramgar" },
  { "Maestra's Post", 26, 37, "maestra" },
  { "The Zoram Strand", 14, 20, "zoram strand|rivage de zoram|greve de zoram" },
  { "Lake Falathim", 20, 42, "falathim" },
  { "Shrine of Aessina", 20, 38, "aessina" },
  { "Thistlefur Village", 33, 33, "thistlefur" },
  { "The Ruins of Stardust", 34, 67, "stardust|poussiere d etoiles" },
  { "Fire Scar Shrine", 25, 62, "fire scar" },
  { "Iris Lake", 47, 50, "iris" },
  { "The Howling Vale", 53, 35, "howling|hurlant" },
  { "Silverwind Refuge", 50, 67, "silverwind|vent argente" },
  { "Mystral Lake", 49, 72, "mystral" },
  { "Fallen Sky Lake", 66, 82, "fallen sky|ciel tombe" },
  { "Raynewood Retreat", 60, 51, "raynewood" },
  { "Night Run", 68, 52, "night run" },
  { "Satyrnaar", 80, 49, "satyrnaar" },
  { "Felfire Hill", 82, 66, "felfire" },
  { "Warsong Lumber Camp", 88, 55, "warsong|chanteguerre" },
  { "Bough Shadow", 93, 40, "bough shadow" },
  { "Forest Song", 86, 43, "forest song|chant de la foret" },
  { "Dor'Danil Barrow Den", 56, 25, "dor danil" },
  { "Bathran's Haunt", 31, 22, "bathran" },
})

Z("Stonetalon Mountains", "stonetalon|serres rocheuses", {
  { "Sun Rock Retreat", 47, 61, "sun rock|roc du soleil" },
  { "Stonetalon Peak", 37, 10, "stonetalon peak|pic" },
  { "Windshear Crag", 62, 40, "windshear" },
  { "Mirkfallon Lake", 51, 45, "mirkfallon" },
  { "The Charred Vale", 33, 67, "charred|carbonise" },
  { "Webwinder Path", 58, 65, "webwinder" },
  { "Camp Aparaje", 77, 90, "aparaje" },
  { "Malaka'jin", 72, 92, "malaka" },
  { "Greatwood Vale", 77, 85, "greatwood" },
  { "Grimtotem Post", 74, 86, "grimtotem" },
  { "Boulderslide Ravine", 61, 90, "boulderslide" },
  { "Sishir Canyon", 53, 73, "sishir" },
  { "The Talon Den", 38, 30, "talon den" },
})

Z("Desolace", "desolace", {
  { "Nijel's Point", 66, 8, "nijel" },
  { "Shadowprey Village", 24, 70, "shadowprey" },
  { "Ghost Walker Post", 56, 56, "ghost walker" },
  { "Thunder Axe Fortress", 55, 28, "thunder axe" },
  { "Sargeron", 77, 20, "sargeron" },
  { "Tethris Aran", 52, 10, "tethris" },
  { "Kolkar Village", 72, 45, "kolkar" },
  { "Magram Village", 72, 74, "magram" },
  { "Gelkis Village", 36, 80, "gelkis" },
  { "Mannoroc Coven", 51, 79, "mannoroc" },
  { "Valley of Spears", 35, 30, "valley of spears|lances" },
  { "Kodo Graveyard", 50, 59, "kodo" },
  { "Shadowbreak Ravine", 78, 78, "shadowbreak" },
  { "Ranazjar Isle", 30, 8, "ranazjar" },
  { "Maraudon", 30, 62, "maraudon" },
  { "Ethel Rethor", 38, 27, "ethel rethor" },
  { "Sar'theris Strand", 28, 94, "sar theris" },
})

Z("Thousand Needles", "thousand needles|mille pointes", {
  { "The Great Lift", 32, 22, "great lift|grand elevateur" },
  { "Freewind Post", 46, 50, "freewind|librevent" },
  { "Camp E'thok", 18, 40, "e thok" },
  { "Darkcloud Pinnacle", 34, 37, "darkcloud" },
  { "Splithoof Crag", 45, 40, "splithoof" },
  { "Highperch", 14, 30, "highperch" },
  { "Windbreak Canyon", 49, 40, "windbreak" },
  { "The Screeching Canyon", 30, 55, "screeching" },
  { "Roguefeather Den", 46, 55, "roguefeather" },
  { "Mirage Raceway", 80, 77, "mirage" },
  { "The Shimmering Flats", 72, 60, "shimmering|miroitant" },
  { "Tahonda Ruins", 75, 90, "tahonda" },
  { "Weazel's Crater", 60, 90, "weazel" },
})

Z("Dustwallow Marsh", "dustwallow|aprefange", {
  { "Theramore Isle", 66, 49, "theramore" },
  { "Brackenwall Village", 36, 30, "brackenwall" },
  { "Witch Hill", 55, 26, "witch hill|sorcieres" },
  { "Alcaz Island", 77, 18, "alcaz" },
  { "Onyxia's Lair", 52, 75, "onyxia" },
  { "Wyrmbog", 47, 70, "wyrmbog" },
  { "Sentry Point", 59, 40, "sentry point" },
  { "North Point Tower", 46, 23, "north point" },
  { "Shady Rest Inn", 30, 47, "shady rest" },
  { "Lost Point", 46, 57, "lost point" },
  { "Bluefen", 33, 22, "bluefen" },
  { "The Den of Flame", 38, 65, "den of flame" },
  { "Beezil's Wreck", 54, 55, "beezil" },
  { "Dreadmurk Shore", 62, 30, "dreadmurk" },
  { "Stonemaul Ruins", 44, 65, "stonemaul" },
})

Z("Feralas", "feralas", {
  { "Feathermoon Stronghold", 30, 45, "feathermoon|plumelune" },
  { "Camp Mojache", 75, 43, "mojache" },
  { "Dire Maul", 59, 44, "dire maul|hache tripes" },
  { "The Twin Colossals", 47, 15, "twin colossals|colosses" },
  { "Ruins of Isildien", 61, 68, "isildien" },
  { "Grimtotem Compound", 66, 40, "grimtotem" },
  { "Gordunni Outpost", 76, 32, "gordunni" },
  { "The Writhing Deep", 72, 60, "writhing" },
  { "Frayfeather Highlands", 56, 63, "frayfeather" },
  { "Lower Wilds", 82, 44, "lower wilds" },
  { "Ruins of Ravenwind", 45, 10, "ravenwind" },
  { "Sardor Isle", 30, 48, "sardor" },
  { "Isle of Dread", 30, 80, "isle of dread|effroi" },
  { "The Forgotten Coast", 45, 40, "forgotten coast|cote oubliee" },
  { "Dream Bough", 49, 10, "dream bough" },
  { "Oneiros", 50, 15, "oneiros" },
  { "Feral Scar Vale", 55, 60, "feral scar" },
  { "Woodpaw Hills", 72, 56, "woodpaw" },
  { "High Wilderness", 69, 58, "high wilderness" },
  { "Thalanaar", 89, 46, "thalanaar" },
})

Z("Tanaris", "tanaris", {
  { "Gadgetzan", 52, 28, "gadgetzan" },
  { "Steamwheedle Port", 67, 23, "steamwheedle|gentepression" },
  { "Zalashji's Den", 66, 42, "zalashji" },
  { "Lost Rigger Cove", 72, 46, "lost rigger|crique" },
  { "Noonshade Ruins", 61, 30, "noonshade" },
  { "Zul'Farrak", 38, 15, "zul farrak" },
  { "Sandsorrow Watch", 40, 27, "sandsorrow" },
  { "Broken Pillar", 52, 46, "broken pillar|pilier brise" },
  { "Abyssal Sands", 45, 40, "abyssal" },
  { "Caverns of Time", 65, 50, "caverns of time|grottes du temps" },
  { "Thistleshrub Valley", 30, 60, "thistleshrub" },
  { "The Gaping Chasm", 55, 70, "gaping" },
  { "Southmoon Ruins", 41, 70, "southmoon" },
  { "Eastmoon Ruins", 47, 65, "eastmoon" },
  { "Valley of the Watchers", 37, 80, "watchers|guetteurs" },
  { "Land's End Beach", 52, 92, "land s end" },
  { "Southbreak Shore", 68, 55, "southbreak" },
  { "Dunemaul Compound", 42, 58, "dunemaul" },
  { "The Noxious Lair", 35, 45, "noxious" },
  { "Waterspring Field", 60, 40, "waterspring" },
})

Z("Un'Goro Crater", "un goro", {
  { "Marshal's Refuge", 43, 9, "marshal" },
  { "Fire Plume Ridge", 51, 49, "fire plume" },
  { "The Slithering Scar", 54, 70, "slithering" },
  { "Golakka Hot Springs", 31, 50, "golakka" },
  { "Terror Run", 38, 66, "terror run" },
  { "The Marshlands", 74, 52, "marshlands|marecages" },
  { "Lakkari Tar Pits", 52, 23, "lakkari" },
  { "Ironstone Plateau", 79, 25, "ironstone" },
  { "Fungal Rock", 63, 17, "fungal" },
  { "The Screaming Reaches", 30, 25, "screaming" },
})

Z("Silithus", "silithus", {
  { "Cenarion Hold", 51, 38, "cenarion hold|fort cenarien" },
  { "Hive'Ashi", 40, 20, "ashi" },
  { "Hive'Zora", 30, 50, "zora" },
  { "Hive'Regal", 59, 73, "regal" },
  { "Southwind Village", 49, 36, "southwind" },
  { "The Crystal Vale", 25, 15, "crystal vale" },
  { "The Scarab Wall", 30, 88, "scarab wall|scarabee" },
  { "Staghelm Point", 67, 68, "staghelm" },
  { "Twilight Base Camp", 40, 45, "twilight base" },
  { "Valor's Rest", 81, 18, "valor|vaillance" },
  { "Bronzebeard Encampment", 81, 87, "bronzebeard" },
})

Z("Azshara", "azshara", {
  { "Talrendis Point", 12, 77, "talrendis" },
  { "Valormok", 21, 52, "valormok" },
  { "Haldarr Encampment", 21, 60, "haldarr" },
  { "Ruins of Eldarath", 39, 52, "eldarath" },
  { "Bear's Head", 30, 36, "bear s head|tete d ours" },
  { "Shadowsong Shrine", 18, 70, "shadowsong" },
  { "Lake Mennar", 47, 77, "mennar" },
  { "Legash Encampment", 56, 30, "legash" },
  { "Thalassian Base Camp", 54, 27, "thalassian" },
  { "Bitter Reaches", 72, 23, "bitter reaches" },
  { "Temple of Arkkoran", 77, 40, "arkkoran" },
  { "Tower of Eldara", 92, 30, "eldara" },
  { "Forlorn Ridge", 51, 68, "forlorn" },
  { "The Ruined Reaches", 59, 82, "ruined reaches" },
  { "Southridge Beach", 60, 62, "southridge" },
  { "Jagged Reef", 75, 10, "jagged reef" },
  { "The Shattered Strand", 50, 60, "shattered strand" },
  { "Ursolan", 40, 45, "ursolan" },
  { "Timbermaw Hold", 13, 30, "timbermaw|grumegueules" },
})

Z("Felwood", "felwood|gangrebois", {
  { "Bloodvenom Falls", 40, 40, "bloodvenom falls|chutes" },
  { "Bloodvenom Post", 34, 53, "bloodvenom post|poste" },
  { "Emerald Sanctuary", 51, 82, "emerald|emeraude" },
  { "Jadefire Glen", 38, 67, "jadefire glen" },
  { "Jadefire Run", 40, 20, "jadefire run" },
  { "Deadwood Village", 48, 90, "deadwood village" },
  { "Felpaw Village", 63, 10, "felpaw" },
  { "Irontree Woods", 50, 20, "irontree" },
  { "Talonbranch Glade", 63, 23, "talonbranch" },
  { "Morlos'Aran", 54, 86, "morlos" },
  { "Shatter Scar Vale", 40, 58, "shatter scar" },
  { "Ruins of Constellas", 37, 60, "constellas" },
  { "Jaedenar", 38, 57, "jaedenar" },
})

Z("Winterspring", "winterspring|berceau de l hiver", {
  { "Everlook", 61, 38, "everlook|long guet" },
  { "Starfall Village", 50, 18, "starfall" },
  { "Timbermaw Post", 39, 42, "timbermaw" },
  { "Frostfire Hot Springs", 33, 50, "frostfire" },
  { "Lake Kel'Theril", 51, 30, "kel theril" },
  { "Mazthoril", 60, 55, "mazthoril" },
  { "Frostsaber Rock", 50, 10, "frostsaber" },
  { "Winterfall Village", 68, 37, "winterfall" },
  { "Owl Wing Thicket", 64, 72, "owl wing" },
  { "Frostwhisper Gorge", 60, 85, "frostwhisper" },
  { "Darkwhisper Gorge", 60, 75, "darkwhisper" },
  { "Ice Thistle Hills", 67, 45, "ice thistle" },
  { "The Hidden Grove", 62, 10, "hidden grove" },
  { "Dun Mandarr", 33, 45, "dun mandarr" },
})

Z("Moonglade", "moonglade|reflet de lune", {
  { "Nighthaven", 51, 35, "nighthaven" },
  { "Lake Elune'ara", 48, 55, "elune ara" },
  { "Shrine of Remulos", 36, 40, "remulos" },
  { "Stormrage Barrow Dens", 63, 70, "stormrage" },
})

---------------------------------------------------------------- ZONES NOUVELLES DE FOREVER
-- Rives-Claires (Riverglades) : côte est, entre les Carmines, le Marais des Chagrins et les Terres ingrates.
-- Positions : "vérifié" = relevé en jeu ; sinon tiré des cartes communautaires (points de vol, entrées de grottes).
Z("Riverglades", "riverglades|rives clair", {
  -- vérifié = relevé en jeu ; les autres : centres de sous-zones du wiki communautaire,
  -- recoupés avec les positions des PNJ.
  { "Bristle Hills", 18, 67, "bristle|hirsute", "v" },                        -- vérifié (Collines Hirsutes)
  { "Southern Watch", 36, 73, "southern watch|garde du sud", "v" },           -- vérifié (pas un critère)
  { "Rog'mar", 60, 45, "rog mar|rogmar", "c" },                                -- exploré
  { "Powderfuse Port", 79, 54, "powderfuse|poudremeche", "c" },                -- exploré (Port de Poudremèche)
  { "Twilight's Shroud", 29, 44, "twilight s shroud|suaire", "c" },            -- exploré (Suaire du Crépuscule)
  { "Farholde Keep", 63, 81, "farholde|fort lointain", "c" },                  -- Donjon de Fort-Lointain
  { "Bolder'ok", 65, 18, "bolder ok|bolderok", "c" },
  { "Elbrim's Farm", 53, 44, "elbrim", "c" },
  { "Meadowsbrook", 44, 81, "meadowsbrook|ruissepre", "c" },                   -- Ruissepré
  { "Sunnyglade", 47, 49, "sunnyglade|clairsoleil", "c" },                     -- Clairsoleil
  { "Terral's Watch", 60, 64, "terral", "c" },                                 -- Guet de Terral
  { "Turner's Logging Camp", 39, 61, "turner", "c" },                          -- Camp de bûcherons de Turner
  { "Wheeler's Grange", 54, 76, "wheeler|charron", "c" },                      -- Grange des Charron
  { "Windstead", 76, 37, "windstead|venteuse", "c" },                          -- Venteuse
})

-- Mont Hyjal et Shen'dralas : zones reconnues, positions à relever en jeu
Z("Mount Hyjal", "hyjal", {})
Z("Shen'dralas", "shen dralas|shendralas", {})

---------------------------------------------------------------- INFOS DE ZONE (défi d'Héritage « Explorateur »)
-- Les 43 zones des hauts faits d'exploration de continent : continent, niveaux, faction (A/H/C = contestée).
-- Défis d'Héritage : 1 point pour les Royaumes de l'Est (23 zones), 1 pour Kalimdor (20),
-- 1 pour Explorer Azeroth (les deux continents). Soit 3 points en tout.
-- Niveaux d'après Classic, et pour les zones nouvelles d'après les guides de Forever.
ns.EXPLORER_TOTAL = 43
ns.CONTINENT_TOTAL = { EK = 23, K = 20 }
ns.ZONE_INFO = {
  -- Royaumes de l'Est (23)
  ["Elwynn Forest"] = { "EK", 1, 10, "A" },        ["Dun Morogh"] = { "EK", 1, 10, "A" },
  ["Tirisfal Glades"] = { "EK", 1, 10, "H" },      ["Westfall"] = { "EK", 10, 20, "A" },
  ["Loch Modan"] = { "EK", 10, 20, "A" },          ["Silverpine Forest"] = { "EK", 10, 20, "H" },
  ["Redridge Mountains"] = { "EK", 15, 25, "C" },  ["Duskwood"] = { "EK", 18, 30, "C" },
  ["Wetlands"] = { "EK", 20, 30, "C" },            ["Hillsbrad Foothills"] = { "EK", 20, 30, "C" },
  ["Alterac Mountains"] = { "EK", 30, 40, "C" },   ["Arathi Highlands"] = { "EK", 30, 40, "C" },
  ["Stranglethorn Vale"] = { "EK", 30, 45, "C" },  ["Badlands"] = { "EK", 35, 45, "C" },
  ["Swamp of Sorrows"] = { "EK", 35, 45, "C" },    ["Riverglades"] = { "EK", 36, 44, "C" },
  ["The Hinterlands"] = { "EK", 40, 50, "C" },     ["Searing Gorge"] = { "EK", 43, 50, "C" },
  ["Blasted Lands"] = { "EK", 45, 55, "C" },       ["Burning Steppes"] = { "EK", 50, 58, "C" },
  ["Western Plaguelands"] = { "EK", 51, 58, "C" }, ["Eastern Plaguelands"] = { "EK", 53, 60, "C" },
  ["Deadwind Pass"] = { "EK", 55, 60, "C" },
  -- Kalimdor (20)
  ["Durotar"] = { "K", 1, 10, "H" },               ["Mulgore"] = { "K", 1, 10, "H" },
  ["Teldrassil"] = { "K", 1, 10, "A" },            ["The Barrens"] = { "K", 10, 25, "H" },
  ["Darkshore"] = { "K", 10, 20, "A" },            ["Stonetalon Mountains"] = { "K", 15, 27, "C" },
  ["Ashenvale"] = { "K", 18, 30, "C" },            ["Thousand Needles"] = { "K", 25, 35, "C" },
  ["Desolace"] = { "K", 30, 40, "C" },             ["Dustwallow Marsh"] = { "K", 35, 45, "C" },
  ["Tanaris"] = { "K", 40, 50, "C" },              ["Feralas"] = { "K", 40, 50, "C" },
  ["Shen'dralas"] = { "K", 42, 50, "C" },          ["Azshara"] = { "K", 45, 55, "C" },
  ["Felwood"] = { "K", 48, 55, "C" },              ["Un'Goro Crater"] = { "K", 48, 55, "C" },
  ["Silithus"] = { "K", 55, 60, "C" },             ["Winterspring"] = { "K", 55, 60, "C" },
  ["Moonglade"] = { "K", 1, 60, "C" },             ["Mount Hyjal"] = { "K", 60, 60, "C" },
}

---------------------------------------------------------------- POINTS DE VOL
-- Les 67 maîtres de vol de WoW Forever : noms français officiels, factions et coordonnées
-- d'après metabot.gg (liste Forever). Les capitales sont placées sur la carte de la zone voisine.
-- { "Clé anglaise", x, y, faction (A / H / N = les deux), "mots-clés", "Nom français" }
-- Le nom français officiel sert aussi à la reconnaissance ; le nom vu en jeu le remplace à l'affichage.
ns.FP = {
  ["Elwynn Forest"] = {
    { "Stormwind", 23.6, 30.7, "A", "stormwind", "Hurlevent" },
  },
  ["Dun Morogh"] = {
    { "Ironforge", 52.5, 36.7, "A", "ironforge", "Forgefer" },
    -- Alliance : absent des points de vol que le jeu montre à la Horde (vérifié en jeu)
    { "Wavestrider Coast", 19, 15.2, "A", "wavestrider", "Côte de Vaguerouage" },
  },
  ["Tirisfal Glades"] = {
    { "Undercity", 61.9, 72.3, "H", "undercity", "Fossoyeuse" },
  },
  ["Westfall"] = {
    { "Sentinel Hill", 56.6, 52.7, "A", "sentinel", "Colline des sentinelles" },
  },
  ["Loch Modan"] = {
    { "Thelsamar", 33.9, 50.8, "A", "thelsamar", "Thelsamar" },
  },
  ["Silverpine Forest"] = {
    { "The Sepulcher", 45.6, 42.4, "H", "sepulcher", "Le Sépulcre" },
  },
  ["Redridge Mountains"] = {
    { "Lakeshire", 25.3, 59, "A", "lakeshire", "Comté-du-Lac" },
  },
  ["Duskwood"] = {
    { "Darkshire", 77.6, 44.4, "A", "darkshire|sombre comte", "Darkshire" },
  },
  ["Wetlands"] = {
    { "Menethil Harbor", 9.5, 59.7, "A", "menethil", "Port de Menethil" },
  },
  ["Hillsbrad Foothills"] = {
    { "Southshore", 49.4, 52.1, "A", "southshore", "Austrivage" },
    { "Tarren Mill", 60.2, 18.8, "H", "tarren", "Moulin-de-Tarren" },
  },
  ["Arathi Highlands"] = {
    { "Refuge Pointe", 45.8, 46.1, "A", "refuge pointe", "Refuge de l'Ornière" },
    { "Hammerfall", 73.1, 32.6, "H", "hammerfall", "Trépas-d'Orgrim" },
  },
  ["The Hinterlands"] = {
    { "Aerie Peak", 11.1, 46.1, "A", "aerie", "Nid-de-l'Aigle" },
    { "Revantusk Village", 81.7, 81.9, "H", "revantusk|vengebroche", "Village des Revantusk" },
  },
  ["Stranglethorn Vale"] = {
    { "Booty Bay", 27.5, 77.7, "A", "booty bay", "Baie-du-Butin" },
    { "Booty Bay", 26.8, 77, "H", "booty bay", "Baie-du-Butin" },
    { "Grom'gol", 32.5, 29.3, "H", "grom gol|gromgol", "Grom'gol" },
  },
  ["Badlands"] = {
    { "Kargath", 4.1, 44.9, "H", "kargath", "Kargath" },
  },
  ["Swamp of Sorrows"] = {
    { "Stonard", 46.1, 54.7, "H", "stonard", "Pierrêche" },
  },
  ["Riverglades"] = {
    { "Farholde Keep", 60.6, 81.6, "A", "farholde", "Donjon de Fort-Lointain" },
    { "Rog'mar", 59.6, 45.1, "H", "rog mar|rogmar", "Rog'mar" },
    -- Port de Poudremèche : plus de maître de vol (le jeu ne garde qu'un point « zzOLDPowderfuse Port »
    -- non découvrable) ; on y arrive par le bateau de Tanaris
  },
  ["Searing Gorge"] = {
    { "Thorium Point", 37.9, 30.4, "A", "thorium", "Halte du Thorium" },
    { "Thorium Point", 34.8, 30.6, "H", "thorium", "Halte du Thorium" },
  },
  ["Burning Steppes"] = {
    { "Morgan's Vigil", 84.4, 68.3, "A", "morgan", "Veille de Morgan" },
    { "Flame Crest", 65.6, 24.2, "H", "flame crest", "Corniches des flammes" },
  },
  ["Blasted Lands"] = {
    { "Nethergarde Keep", 65.5, 24.4, "A", "nethergarde", "Rempart-du-Néant" },
  },
  ["Western Plaguelands"] = {
    { "Chillwind Camp", 42.9, 85, "A", "chillwind", "Camp du Noroît" },
  },
  ["Eastern Plaguelands"] = {
    { "Light's Hope Chapel", 71.7, 49.6, "A", "light s hope", "Chapelle de l'Espoir de Lumière" },
    { "Light's Hope Chapel", 70.4, 47.6, "H", "light s hope", "Chapelle de l'Espoir de Lumière" },
  },
  ["Durotar"] = {
    { "Orgrimmar", 46.4, 4, "H", "orgrimmar", "Orgrimmar" },
  },
  ["Mulgore"] = {
    { "Thunder Bluff", 40, 35.4, "H", "thunder bluff|pitons du tonnerre", "Thunder Bluff" },
  },
  ["Teldrassil"] = {
    { "Rut'theran Village", 58.4, 93.9, "A", "rut theran", "Rut'theran" },
  },
  ["Darkshore"] = {
    { "Auberdine", 36.4, 45.6, "A", "auberdine", "Auberdine" },
  },
  ["The Barrens"] = {
    { "The Crossroads", 51.5, 30.4, "H", "crossroads", "La Croisée" },
    { "Ratchet", 63.1, 37.1, "N", "ratchet|cabestan", "Ratchet" },
    { "Camp Taurajo", 44.5, 59.1, "H", "taurajo", "Camp Taurajo" },
  },
  ["Ashenvale"] = {
    { "Astranaar", 34.5, 48, "A", "astranaar", "Astranaar" },
    { "Splintertree Post", 73.3, 61.7, "H", "splintertree", "Poste de Bois-brisé" },
    { "Zoram'gar Outpost", 12.2, 33.8, "H", "zoram", "Avant-poste de Zoram'gar" },
  },
  ["Stonetalon Mountains"] = {
    { "Stonetalon Peak", 36.5, 7.2, "A", "stonetalon peak", "Pic des Serres-Rocheuses" },
    { "Sun Rock Retreat", 45.2, 59.9, "H", "sun rock", "Retraite de Roche-Soleil" },
  },
  ["Thousand Needles"] = {
    { "Freewind Post", 45, 49.1, "H", "freewind", "Poste de Librevent" },
  },
  ["Desolace"] = {
    { "Nijel's Point", 64.7, 10.4, "A", "nijel", "Combe de Nijel" },
    { "Shadowprey Village", 21.6, 74, "H", "shadowprey", "Proie-de-l'Ombre" },
  },
  ["Dustwallow Marsh"] = {
    { "Theramore", 67.5, 51.2, "A", "theramore", "Theramore" },
    { "Brackenwall Village", 35.6, 31.8, "H", "brackenwall", "Mur-de-Fougères" },
  },
  ["Feralas"] = {
    { "Feathermoon Stronghold", 30.3, 43.3, "A", "feathermoon|plumelune", "Feathermoon" },
    { "Thalanaar", 89.5, 45.9, "A", "thalanaar", "Thalanaar" },
    { "Camp Mojache", 75.4, 44.3, "H", "mojache", "Camp Mojache" },
  },
  ["Tanaris"] = {
    { "Gadgetzan", 51, 29.3, "A", "gadgetzan", "Gadgetzan" },
    { "Gadgetzan", 51.6, 25.5, "H", "gadgetzan", "Gadgetzan" },
  },
  ["Azshara"] = {
    { "Talrendis Point", 11.9, 77.5, "A", "talrendis", "Halte de Talrendis" },
    { "Valormok", 22, 49.7, "H", "valormok", "Valormok" },
  },
  ["Felwood"] = {
    { "Talonbranch Glade", 62.5, 24.2, "A", "talonbranch", "Clairière de Griffebranche" },
    { "Bloodvenom Post", 34.4, 53.9, "H", "bloodvenom", "Poste de la Vénéneuse" },
  },
  ["Un'Goro Crater"] = {
    { "Marshal's Refuge", 45.3, 6, "N", "marshal", "Refuge des Marshal" },
  },
  ["Silithus"] = {
    { "Cenarion Hold", 50.7, 34.6, "A", "cenarion hold", "Fort cénarien" },
    { "Cenarion Hold", 48.8, 36.7, "H", "cenarion hold", "Fort cénarien" },
  },
  ["Winterspring"] = {
    { "Everlook", 62.3, 36.6, "A", "everlook", "Long-guet" },
    { "Everlook", 60.5, 36.3, "H", "everlook", "Long-guet" },
  },
  ["Moonglade"] = {
    { "Nighthaven", 44.3, 45.3, "A", "nighthaven|reflet de lune|moonglade", "Reflet-de-Lune" },
    { "Nighthaven", 44.3, 45.7, "H", "nighthaven|reflet de lune|moonglade", "Reflet-de-Lune" },
  },
  ["Mount Hyjal"] = {
    { "Summit of Eternity", 68.6, 44.1, "N", "summit of eternity", "Sommet d'Éternité" },
    { "Tainted Foothills", 55.1, 82.5, "N", "tainted foothills", "Contreforts Souillés" },
  },
}
