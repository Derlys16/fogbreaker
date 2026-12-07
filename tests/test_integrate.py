"""Contrôle de tools/integrate.py sur une copie du dépôt (lancé par build.py)."""
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def run(tmp, body, *extra):
    b = tmp / "body.txt"; b.write_text(body, encoding="utf-8")
    out = tmp / "r.json"
    subprocess.run([sys.executable, str(tmp / "repo" / "tools" / "integrate.py"), str(b), "--issue", "9", "--out", str(out), *extra],
                   check=True, cwd=tmp / "repo", stdout=subprocess.DEVNULL)
    return json.loads(out.read_text(encoding="utf-8"))


def main():
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d)
        shutil.copytree(ROOT, tmp / "repo", ignore=shutil.ignore_patterns("dist", ".git", "__pycache__"))
        (tmp / "repo" / "dist").mkdir()
        assert run(tmp, "bonjour")["status"] == "invalid", "texte non reconnu"
        r = run(tmp, "FOGBREAKER 1 CONTRIB v0\nCREDIT;Testeur\nL;990001|990002;Badlands;1.300;1\nNL;990003|990004;1.2;3\n")
        assert r["status"] == "ok" and r["added"] == 2 and r["credited"] == "Testeur", r
        cr = (tmp / "repo" / "Fogbreaker" / "Credits.lua").read_text(encoding="utf-8")
        assert 'name = "Testeur", records = 1' in cr, "crédit : seulement ses propres relevés"
        assert run(tmp, "FOGBREAKER 1 CONTRIB v0\nL;990001|990002;Badlands;1.300;1\n")["status"] == "nothing", "déjà dans la base"
        r = run(tmp, 'FOGBREAKER 1 CONTRIB v0\nCREDIT;Gros Connard\nW;Elwynn Forest>Tanaris;1429;5;5\nL;990005|990006;Badlands;9;1\nL;990007|990008;Badlands;1.2;1\nT;$(rm -rf /);1;1;1\n')
        assert r["status"] == "review" and r["credited"] is None and len(r["reasons"]) >= 4, r
        r = run(tmp, "FOGBREAKER 1 CONTRIB v0\nL;990009|990010;Badlands;1.2;1\n", "--review")
        assert r["status"] == "review", "limite de publications : vérification à la main"
        # la base modifiée reste du Lua valide et l'addon passe ses tests
        subprocess.run([sys.executable, "build.py", "--no-integrate-test"], check=True, cwd=tmp / "repo", stdout=subprocess.DEVNULL)
    print("Intégration des contributions : ok")


if __name__ == "__main__":
    main()
