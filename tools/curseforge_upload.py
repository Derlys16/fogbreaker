#!/usr/bin/env python3
"""Envoie dist/ExploreForever-vX.Y.Z.zip sur CurseForge (API d'envoi de fichiers).

Variables d'environnement :
  CF_API_KEY       jeton d'API CurseForge (secret du dépôt GitHub, jamais dans le code)
  CF_GAME_VERSION  version du jeu sur CurseForge (défaut : déduite de ## Interface, 16001 -> 1.60.1)
  CF_RELEASE_TYPE  release | beta | alpha (défaut : release)
L'identifiant du projet est lu dans ExploreForever.toc (## X-Curse-Project-ID).
"""
import json
import os
import pathlib
import re
import sys
import urllib.request
import uuid

ROOT = pathlib.Path(__file__).resolve().parent.parent
API = os.environ.get("CF_API_URL", "https://wow.curseforge.com/api")   # surchargeable pour les tests


def fail(msg):
    print(f"ERREUR : {msg}")
    sys.exit(1)


def toc_field(name):
    txt = (ROOT / "ExploreForever" / "ExploreForever.toc").read_text(encoding="utf-8")
    m = re.search(rf"^## {re.escape(name)}: (.+)$", txt, re.M)
    return m.group(1).strip() if m else None


def get(path, token):
    req = urllib.request.Request(API + path, headers={"X-Api-Token": token})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def interface_to_version(interface):
    # 16001 -> 1.60.1 ; 11507 -> 1.15.7
    i = int(interface)
    return f"{i // 10000}.{(i // 100) % 100}.{i % 100}"


def game_version_ids(token, wanted):
    versions = get("/game/versions", token)
    matches = [v for v in versions if v.get("name") == wanted]
    if not matches:
        fail(f"version de jeu « {wanted} » introuvable sur CurseForge. Versions proches : "
             + ", ".join(sorted({v['name'] for v in versions if v.get('name', '').startswith(wanted.split('.')[0] + '.')})[-15:]))
    if len(matches) > 1:
        # plusieurs saveurs portent ce numéro : on garde celle de Forever si on la reconnaît
        try:
            types = {t["id"]: (t.get("name", "") + " " + t.get("slug", "")).lower() for t in get("/game/version-types", token)}
            forever = [v for v in matches if "forever" in types.get(v.get("gameVersionTypeID"), "")]
            if forever:
                matches = forever
        except Exception as e:  # noqa: BLE001
            print(f"(types de versions illisibles : {e})")
    return [v["id"] for v in matches]


def multipart(fields, file_field, file_path):
    boundary = uuid.uuid4().hex
    body = bytearray()
    for k, v in fields.items():
        body += f"--{boundary}\r\nContent-Disposition: form-data; name=\"{k}\"\r\n\r\n{v}\r\n".encode()
    body += (f"--{boundary}\r\nContent-Disposition: form-data; name=\"{file_field}\"; filename=\"{file_path.name}\"\r\n"
             "Content-Type: application/zip\r\n\r\n").encode()
    body += file_path.read_bytes() + b"\r\n"
    body += f"--{boundary}--\r\n".encode()
    return bytes(body), f"multipart/form-data; boundary={boundary}"


def main():
    token = os.environ.get("CF_API_KEY")
    if not token:
        fail("CF_API_KEY manquant (à mettre dans les secrets du dépôt GitHub).")
    project = toc_field("X-Curse-Project-ID")
    if not project or project == "0":
        fail("## X-Curse-Project-ID n'est pas renseigné dans ExploreForever.toc.")
    version = toc_field("Version")
    zip_path = ROOT / "dist" / f"ExploreForever-v{version}.zip"
    if not zip_path.exists():
        fail(f"{zip_path.name} introuvable : lance d'abord python3 build.py")
    notes_path = ROOT / "dist" / "RELEASE_NOTES.md"
    notes = notes_path.read_text(encoding="utf-8") if notes_path.exists() else f"v{version}"

    wanted = os.environ.get("CF_GAME_VERSION") or interface_to_version(toc_field("Interface"))
    ids = game_version_ids(token, wanted)
    print(f"Projet {project} · v{version} · jeu {wanted} (ids {ids})")

    metadata = {
        "changelog": notes,
        "changelogType": "markdown",
        "displayName": f"Explore Forever v{version}",
        "gameVersions": ids,
        "releaseType": os.environ.get("CF_RELEASE_TYPE", "release"),
    }
    body, ctype = multipart({"metadata": json.dumps(metadata)}, "file", zip_path)
    req = urllib.request.Request(f"{API}/projects/{project}/upload-file", data=body, method="POST",
                                 headers={"X-Api-Token": token, "Content-Type": ctype})
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            print("Envoyé sur CurseForge :", r.read().decode())
    except urllib.error.HTTPError as e:
        fail(f"CurseForge a refusé l'envoi ({e.code}) : {e.read().decode(errors='replace')}")


if __name__ == "__main__":
    main()
