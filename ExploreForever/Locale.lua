-- Explore Forever - langue de l'interface
-- Les textes sont écrits en français dans le code et passent par ns.T() ; la traduction
-- anglaise est dans Locale_enUS.lua (le build refuse un texte sans traduction).
-- Langue : celle choisie par le joueur (retenue), sinon celle du jeu (français si le
-- client est en français, anglais pour tous les autres).
local ADDON, ns = ...
ns.EN = ns.EN or {}

local function Detect()
  local gl = GetLocale and GetLocale() or "enUS"
  return gl == "frFR" and "fr" or "en"
end
ns.lang = Detect()          -- en attendant les réglages sauvegardés

function ns.T(s, ...)
  local out = s
  if ns.lang == "en" and s then out = ns.EN[s] or s end
  if select("#", ...) > 0 then return string.format(out, ...) end
  return out
end

-- Libellés posés à la création des cadres : réappliqués quand la langue change
local statics = {}
function ns.TS(obj, s)
  obj:SetText(ns.T(s))
  statics[#statics + 1] = { obj, s }
  return obj
end

function ns.ApplyLang()
  local db = ExploreForeverDB
  ns.lang = (db and (db.lang == "fr" or db.lang == "en") and db.lang) or Detect()
  for _, e in ipairs(statics) do e[1]:SetText(ns.T(e[2])) end
end

function ns.SetLang(lang)
  ExploreForeverDB.lang = lang
  ns.ApplyLang()
  if ns.RefreshAll then ns.RefreshAll() end
end

function ns.DetectedLang() return Detect() end
