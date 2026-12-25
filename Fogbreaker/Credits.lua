-- Fogbreaker - contributeurs
-- Joueurs dont les relevés sont intégrés à la base de l'addon, et qui ont accepté d'être cités
-- (case « Me remercier sous le nom », ou formulaire GitHub). Mis à jour à chaque intégration :
--   records = relevés apportés à la base · zones = zones couvertes · first/last = versions
local ADDON, ns = ...

ns.CREDITS = {
  { name = "Gros Pépère", records = 732, zones = 53, first = "1.0.0", last = "1.0.56" },
  { name = "Marnak Ashenhide", records = 136, zones = 31, first = "1.0.58", last = "1.0.58" },
  { name = "Basir Perry", records = 44, zones = 13, first = "1.0.52", last = "1.0.57" },
}

-- Ceux qui partagent sans être cités : comptés ensemble, jamais nommés
ns.CREDITS_ANON = { players = 11, records = 3697 }
