-- Fogbreaker - langue de l'interface
-- Les textes sont écrits en français dans le code et passent par ns.T() ; les traductions
-- sont dans Locale_enUS.lua, Locale_deDE.lua et Locale_esES.lua (le build refuse un texte
-- sans traduction). Langue : celle choisie par le joueur (retenue), sinon celle du jeu
-- (français, allemand, espagnol ; anglais pour tous les autres).
local ADDON, ns = ...
ns.EN = ns.EN or {}
ns.DE = ns.DE or {}
ns.ES = ns.ES or {}
ns.LANGS = { "fr", "en", "de", "es" }
ns.LANG_NAMES = { fr = "Français", en = "English", de = "Deutsch", es = "Español" }
local TABLES = { en = ns.EN, de = ns.DE, es = ns.ES }
local VALID = { fr = true, en = true, de = true, es = true }

local function Detect()
  local gl = GetLocale and GetLocale() or "enUS"
  if gl == "frFR" then return "fr" end
  if gl == "deDE" then return "de" end
  if gl == "esES" or gl == "esMX" then return "es" end
  return "en"
end
ns.lang = Detect()          -- en attendant les réglages sauvegardés

function ns.T(s, ...)
  local out = s
  if ns.lang ~= "fr" and s then
    local t = TABLES[ns.lang]
    out = (t and t[s]) or ns.EN[s] or s      -- à défaut : l'anglais
  end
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
  local db = FogbreakerDB
  ns.lang = (db and VALID[db.lang] and db.lang) or Detect()
  for _, e in ipairs(statics) do e[1]:SetText(ns.T(e[2])) end
end

function ns.SetLang(lang)
  FogbreakerDB.lang = lang
  ns.ApplyLang()
  -- les noms de zones et de sous-zones affichés peuvent changer (anglais sur client non anglais)
  if ns.Invalidate then ns.Invalidate() end
  if ns.Update and ns.state then ns.Update(ns.placed) end
  if ns.RefreshAll then ns.RefreshAll() end
end

function ns.DetectedLang() return Detect() end
