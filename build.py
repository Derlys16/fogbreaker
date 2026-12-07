#!/usr/bin/env python3
"""Build de Fogbreaker .

  python3 build.py            vérifie, teste et produit dist/Fogbreaker-vX.Y.Z.zip
  python3 build.py bump 1.4.0 change la version dans les deux .toc (pense à ajouter
                              l'entrée correspondante dans Changelog.lua)

Vérifications :
  - les deux .toc ont la même version ;
  - la première entrée de Changelog.lua porte cette version ;
  - tous les .lua compilent ;
  - le test de fumée (tests/smoke.lua, fausse API WoW) passe.
Puis : CHANGELOG.md régénéré depuis Changelog.lua, zip numéroté dans dist/.
"""
import ctypes
import ctypes.util
import pathlib
import re
import subprocess
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent
ADDON = ROOT / "Fogbreaker"
TOCS = [ADDON / "Fogbreaker.toc", ADDON / "Fogbreaker_Forever.toc"]


def fail(msg):
    print(f"ERREUR : {msg}")
    sys.exit(1)


def toc_version(path):
    m = re.search(r"^## Version: (.+)$", path.read_text(encoding="utf-8"), re.M)
    return m.group(1).strip() if m else None


def bump(new):
    if not re.fullmatch(r"\d+\.\d+\.\d+", new):
        fail("version attendue au format X.Y.Z")
    for toc in TOCS:
        txt = re.sub(r"^## Version: .+$", f"## Version: {new}", toc.read_text(encoding="utf-8"), flags=re.M)
        toc.write_text(txt, encoding="utf-8")
    print(f"Version passée à {new}. Ajoute maintenant l'entrée v = \"{new}\" en tête de Changelog.lua.")


class Lua:
    """Mini-pont vers liblua 5.4 pour compiler et exécuter du Lua."""

    def __init__(self):
        name = ctypes.util.find_library("lua5.4") or "liblua5.4.so.0"
        self.L = ctypes.CDLL(name)
        self.L.luaL_newstate.restype = ctypes.c_void_p
        self.L.luaL_openlibs.argtypes = [ctypes.c_void_p]
        self.L.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
        self.L.lua_pcallk.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p]
        self.L.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
        self.L.lua_tolstring.restype = ctypes.c_char_p

    def state(self):
        s = self.L.luaL_newstate()
        self.L.luaL_openlibs(s)
        return s

    def err(self, s):
        return (self.L.lua_tolstring(s, -1, None) or b"?").decode("utf-8", "replace")

    def compile(self, code):
        s = self.state()
        return None if self.L.luaL_loadstring(s, code) == 0 else self.err(s)

    def run(self, code):
        s = self.state()
        if self.L.luaL_loadstring(s, code) != 0 or self.L.lua_pcallk(s, 0, 0, 0, None, None) != 0:
            return self.err(s)
        return None


CHANGELOG_TO_MD = r'''
local ns = {}
assert(loadfile("Fogbreaker/Changelog.lua"))("Fogbreaker", ns)
local out = { "# Notes de version — Fogbreaker", "" }
for _, e in ipairs(ns.CHANGELOG) do
  out[#out + 1] = string.format("## v%s — %s (%s)", e.v, e.title or "", e.date or "")
  out[#out + 1] = ""
  for _, n in ipairs(e.notes) do out[#out + 1] = "- " .. n end
  out[#out + 1] = ""
end
local f = assert(io.open("CHANGELOG.md", "w")); f:write(table.concat(out, "\n")); f:close()
assert(loadfile("Fogbreaker/Changelog_enUS.lua"))("Fogbreaker", ns)
for _, e in ipairs(ns.CHANGELOG) do
  assert(ns.CHANGELOG_EN[e.v], "notes de version sans traduction anglaise : v" .. e.v)
end
local first = ns.CHANGELOG[1].v
local g = assert(io.open("dist/.changelog_head", "w")); g:write(first); g:close()
-- notes de la version courante pour CurseForge / GitHub (anglais puis français)
local cur, en = ns.CHANGELOG[1], ns.CHANGELOG_EN[ns.CHANGELOG[1].v]
local r = { "## " .. (en.title or ""), "" }
for _, n in ipairs(en.notes) do r[#r + 1] = "- " .. n end
r[#r + 1] = ""; r[#r + 1] = "### Français — " .. (cur.title or ""); r[#r + 1] = ""
for _, n in ipairs(cur.notes) do r[#r + 1] = "- " .. n end
local h = assert(io.open("dist/RELEASE_NOTES.md", "w")); h:write(table.concat(r, "\n") .. "\n"); h:close()
'''


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "bump":
        return bump(sys.argv[2])

    import os
    os.chdir(ROOT)
    (ROOT / "dist").mkdir(exist_ok=True)

    versions = {toc.name: toc_version(toc) for toc in TOCS}
    if len(set(versions.values())) != 1 or None in versions.values():
        fail(f"versions des .toc incohérentes : {versions}")
    version = versions[TOCS[0].name]
    print(f"Version : {version}")

    lua = Lua()
    for f in sorted(ADDON.glob("*.lua")) + sorted((ROOT / "tests").glob("*.lua")):
        e = lua.compile(f.read_bytes())
        if e:
            fail(f"{f.relative_to(ROOT)} ne compile pas : {e}")
    print("Compilation Lua : ok")

    # garde-fou : une section ou une fonction de premier niveau ne doit exister qu'une fois
    for f in sorted(ADDON.glob("*.lua")):
        seen = {}
        for i, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            key = None
            if line.startswith("-" * 60 + " "):
                key = "section « " + line.strip("- ") + " »"
            elif line.startswith("local function ") or line.startswith("function "):
                key = "fonction " + line.split("(")[0].replace("local function ", "").replace("function ", "")
            if key:
                if key in seen:
                    fail(f"{f.name} : {key} en double (lignes {seen[key]} et {i})")
                seen[key] = i
    print("Doublons : aucun")

    # garde-fou : chaque texte affiché (T, L, ns.TS) doit avoir sa traduction anglaise
    en = (ADDON / "Locale_enUS.lua").read_text(encoding="utf-8")
    known = set(re.findall(r'^E\["((?:[^"\\]|\\.)*)"\]', en, re.M))
    pat = re.compile(r'(?:\bT|\bL)\("((?:[^"\\]|\\.)*)"|ns\.TS\([^,]+,\s*"((?:[^"\\]|\\.)*)"')
    missing = []
    for f in sorted(ADDON.glob("*.lua")):
        if f.name.startswith("Locale"):
            continue
        for m in pat.finditer(f.read_text(encoding="utf-8")):
            k = m.group(1) if m.group(1) is not None else m.group(2)
            if k not in known:
                missing.append(f"{f.name} : {k}")
    if missing:
        fail("textes sans traduction anglaise :\n  " + "\n  ".join(sorted(set(missing))))
    # allemand et espagnol : mêmes clés que l'anglais pour tout texte utilisé
    used = set()
    for f in sorted(ADDON.glob("*.lua")):
        if not f.name.startswith("Locale"):
            for m in pat.finditer(f.read_text(encoding="utf-8")):
                used.add(m.group(1) if m.group(1) is not None else m.group(2))
    for loc, var in (("Locale_deDE.lua", "X"), ("Locale_esES.lua", "X")):
        txt = (ADDON / loc).read_text(encoding="utf-8")
        have = set(re.findall(r'^X\["((?:[^"\\]|\\.)*)"\]', txt, re.M))
        miss = sorted(used - have)
        if miss:
            fail(f"textes sans traduction dans {loc} :\n  " + "\n  ".join(miss))
    print(f"Traductions : ok ({len(used)} textes × en, de, es)")

    e = lua.run(CHANGELOG_TO_MD.encode())
    if e:
        fail(f"Changelog.lua : {e}")
    head = (ROOT / "dist" / ".changelog_head").read_text()
    (ROOT / "dist" / ".changelog_head").unlink()
    if head != version:
        fail(f"la première entrée de Changelog.lua est v{head}, le .toc dit v{version}")
    print("Notes de version : ok (CHANGELOG.md régénéré)")

    print("Test de fumée :")
    e = lua.run((ROOT / "tests" / "smoke.lua").read_bytes())
    if e:
        fail(f"test de fumée : {e}")

    # contributions des joueurs : le script d'intégration, sur une copie du dépôt
    if "--no-integrate-test" not in sys.argv:
        r = subprocess.run([sys.executable, str(ROOT / "tests" / "test_integrate.py")], capture_output=True, text=True)
        if r.returncode:
            fail("intégration des contributions :\n" + (r.stderr or r.stdout)[-1500:])
        print(r.stdout.strip())

    out = ROOT / "dist" / f"Fogbreaker-v{version}.zip"
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(ADDON.rglob("*")):
            if f.is_file():
                z.write(f, f.relative_to(ROOT))
        z.write(ROOT / "LISEZMOI.md", "Fogbreaker/LISEZMOI.md")
        z.write(ROOT / "CHANGELOG.md", "Fogbreaker/CHANGELOG.md")
    print(f"Paquet : {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
