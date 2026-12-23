#!/usr/bin/env python3
"""Intègre une contribution de joueur (texte « FOGBREAKER 1 CONTRIB ») à la base de l'addon.

Utilisé par .github/workflows/contribution.yml, à chaque issue « Share my records ».
Le texte de l'issue est une donnée NON FIABLE : il n'est jamais exécuté, seulement découpé en
champs, et chaque valeur est contrôlée avant d'être écrite dans les tables Lua de la base.

  python3 tools/integrate.py BODY.txt --issue 12 --author login [--review] [--out result.json]

Politique : confiance par défaut. Ce qui est bien formé et plausible est intégré et publié tout
de suite ; une donnée étrange est écartée (pas publiée) et coûte du crédit au contributeur
(data/reputation.json). Un contributeur qui a accumulé trop de données étranges passe en
vérification à la main. Raccourcis et corrections de position : mis de côté (data/pending.json).

Résultat (result.json) :
  status = "ok"         intégré, à publier automatiquement
           "review"     contributeur peu fiable, ou limite de publications : proposition (pull
                        request) à valider à la main
           "nothing"    rien de nouveau pour la base
           "invalid"    pas de texte reconnu, ou empreinte fausse
  version, added, credited, anomalies[], pending, notes[], reasons[], summary_fr, summary_en
"""
import argparse
import json
import math
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDON = ROOT / "Fogbreaker"
CREDITS_JSON = ROOT / "data" / "credits.json"
REPUTATION_JSON = ROOT / "data" / "reputation.json"
PENDING_JSON = ROOT / "data" / "pending.json"
MALUS_CAP = 3                # au plus 3 points de malus par envoi
LOW_TRUST = 3                # au-delà de 3 malus (et plus de malus que d'envois propres) : vérification

MAX_RECORDS = 400            # au-delà : vérification à la main
MAX_FROM_REF = 25            # unités de carte : un point d'entrée loin de sa sous-zone est suspect
NAME_RE = re.compile(r"^[A-Za-zÀ-ÖØ-öø-ÿ' -]{2,24}$")
BAD_WORDS = {"fuck", "shit", "bitch", "cunt", "nigg", "fag", "pute", "salope", "connard", "encul", "nazi",
             "hitler", "merde", "batard", "bâtard", "pd", "fdp", "ntm"}


# ---------------------------------------------------------------- lecture de la base (Lua)
def read(path):
    return (ADDON / path).read_text(encoding="utf-8")


def table_block(text, name):
    """Contenu du constructeur `local NAME = { ... }` (jusqu'à l'accolade fermante de niveau 0)."""
    m = re.search(r"local %s = \{\n" % re.escape(name), text)
    if not m:
        raise SystemExit(f"table {name} introuvable")
    i, depth = m.end(), 1
    while depth:
        c = text[i]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
        i += 1
    return m.end(), i - 1, text[m.end():i - 1]


def load_base():
    crit_txt = read("CritData.lua")
    crit, map_zone = {}, {}
    zone = None
    for line in crit_txt.splitlines():
        mz = re.match(r"\s*-- (.+?) \(carte (\d+)\)", line)
        if mz:
            zone = mz.group(1)
            map_zone[int(mz.group(2))] = zone
        for k, x, y, m in re.findall(r"\[(\d+)\] = \{ ([\d.]+), ([\d.]+), (\d+) \}", line):
            crit[int(k)] = (float(x), float(y), int(m))
    data_txt = read("Data.lua")
    zones = set(re.findall(r'\["([^"]+)"\] = \{ "(?:EK|K)"', data_txt))
    ent_txt = read("Entries.lua")
    _, _, seed = table_block(ent_txt, "SEED")
    entries = {int(k): (int(m), float(x), float(y)) for k, m, x, y in
               re.findall(r"\[(\d+)\] = \{ (\d+), ([\d.]+), ([\d.]+) \}", seed)}
    _, _, more = table_block(ent_txt, "SEED_MORE_LIST")
    entries_more = {}
    for k, m, x, y in re.findall(r"\{ (\d+), (\d+), ([\d.]+), ([\d.]+) \}", more):
        entries_more.setdefault(int(k), []).append((int(m), float(x), float(y)))
    core = read("Core.lua")
    legs = set(re.findall(r'\["(\d+\|\d+)"\]', table_block(core, "SEED_LEGS")[2]))
    rugged = set(re.findall(r'\["([^"]+)"\]', table_block(core, "SEED_RUGGED")[2]))
    travel = read("Travel.lua")
    passes = set(re.findall(r'\["([^"]+>[^"]+)"\] =', table_block(travel, "SEED_PASSES")[2]))
    adj = set()
    for a, b in re.findall(r'\{ "([^"]+)", "([^"]+)" \}', table_block(travel, "ADJ")[2]):
        adj.add((a, b)); adj.add((b, a))
    dangers = set()
    for m, i in re.findall(r"\{ (\d+), (\d+), \d+, \d+, \d+ \}", table_block(read("Dangers.lua"), "SEED_DANGER_LIST")[2]):
        dangers.add((int(m), int(i)))
    return dict(crit=crit, map_zone=map_zone, zones=zones, entries=entries, entries_more=entries_more,
                legs=legs, rugged=rugged, passes=passes, adj=adj, dangers=dangers)


# ---------------------------------------------------------------- lecture de la contribution
def fingerprint(lines):
    """Même calcul que ns.Fingerprint (Share.lua) : deux hachages 32 bits sur les octets."""
    s = ("FB1\n" + "\n".join(lines)).encode("utf-8")
    h1, h2 = 5381, 52711
    for b in s:
        h1 = (h1 * 33 + b) % 4294967296
        h2 = (h2 * 31 + b * 7 + 1) % 4294967296
    return "%08x%08x" % (h1, h2)


def extract(body):
    """Les lignes de la contribution : à partir de « FOGBREAKER 1 », jusqu'au titre suivant.
    Renvoie (lignes de données, empreinte : True = juste, False = fausse, None = absente)."""
    lines, on, header, check = [], False, None, None
    for raw in body.replace("\r", "").split("\n"):
        line = raw.strip().strip("`").strip()
        if line.startswith("FOGBREAKER 1"):
            on, header = True, line
            continue
        if on and line.startswith("CHECK;"):
            check = line[6:].strip().lower()
            continue
        if on and (line.startswith("###") or line.startswith("```")):
            if line.startswith("###"):
                break
            continue
        if on and line:
            lines.append(line)
    if not on:
        return None, None
    return lines, (None if check is None else check == fingerprint([header] + lines))


def num(s, lo, hi, integer=False):
    try:
        v = int(s) if integer else float(s)
    except (TypeError, ValueError):
        return None
    if isinstance(v, float) and (math.isnan(v) or math.isinf(v)):
        return None
    return v if lo <= v <= hi else None


def check(lines, base):
    """Renvoie (enregistrements à intégrer, anomalies écartées, lignes mises de côté, nom de crédit).
    Une anomalie = une donnée mal formée ou peu plausible : elle n'est pas intégrée."""
    recs, reasons, pending, credit = [], [], [], None
    if len(lines) > MAX_RECORDS:
        reasons.append(f"envoi volumineux ({len(lines)} lignes)")
    for line in lines:
        f = line.split(";")
        kind = f[0]
        try:
            if kind == "CREDIT":
                name = ";".join(f[1:]).strip()
                low = name.lower()
                if NAME_RE.match(name) and not any(w in low.replace(" ", "") for w in BAD_WORDS):
                    credit = name
                else:
                    reasons.append("nom de remerciement refusé (caractères ou mot interdits)")
            elif kind == "T":
                k, m = num(f[1], 1, 10**7, True), num(f[2], 1, 10**5, True)
                x, y = num(f[3], 0, 100), num(f[4], 0, 100)
                if None in (k, m, x, y):
                    reasons.append(f"point d'entrée mal formé : {line[:60]}"); continue
                refs = []
                if k in base["crit"] and base["crit"][k][2] == m:
                    refs.append(base["crit"][k][:2])
                if k in base["entries"] and base["entries"][k][0] == m:
                    refs.append(base["entries"][k][1:])
                refs += [p[1:] for p in base["entries_more"].get(k, []) if p[0] == m]
                if not refs and m not in base["map_zone"]:
                    reasons.append(f"point d'entrée sur une carte inconnue ({k}, carte {m})"); continue
                if refs and min(max(abs(rx - x), abs(ry - y)) for rx, ry in refs) > MAX_FROM_REF:
                    reasons.append(f"point d'entrée loin de sa sous-zone ({k} : {x}, {y})"); continue
                recs.append(("T", k, m, x, y))   # sous-zone pas encore dans la base : on fait confiance
            elif kind in ("L", "NL"):
                key = f[1]
                r = num(f[3] if kind == "L" else f[2], 1.0, 4.0)
                if not re.fullmatch(r"\d+\|\d+", key or "") or r is None:
                    reasons.append(f"relief mal formé ou hors limites : {line[:60]}"); continue
                a, b = key.split("|")
                if not (a < b):
                    reasons.append(f"relief : clé non triée ({key})"); continue
                zone = f[2] if kind == "L" and f[2] in base["zones"] else None
                recs.append(("L", key, r, kind == "NL", zone))
            elif kind in ("R", "NR"):
                z, r = f[1], num(f[2], 1.0, 3.0)
                if z not in base["zones"] or r is None:
                    reasons.append(f"relief de zone inconnu ou hors limites : {line[:60]}"); continue
                recs.append(("R", z, r, kind == "NR"))
            elif kind in ("W", "NW"):
                key, m = f[1], num(f[2], 1, 10**5, True)
                x, y = num(f[3], 0, 100), num(f[4], 0, 100)
                parts = (key or "").split(">")
                if len(parts) != 2 or None in (m, x, y):
                    reasons.append(f"passage mal formé : {line[:60]}"); continue
                if tuple(parts) not in base["adj"]:
                    reasons.append(f"passage entre zones non voisines ({key})"); continue
                recs.append(("W", key, m, x, y, kind == "NW"))
            elif kind == "D":
                m, i = num(f[1], 1, 10**5, True), num(f[2], 0, 2499, True)
                d, c, lv = num(f[3], 0, 20, True), num(f[4], 0, 50, True), num(f[5], 1, 60, True)
                if None in (m, i, d, c, lv):
                    reasons.append(f"danger mal formé : {line[:60]}"); continue
                recs.append(("D", m, i, d, c, lv))
            elif kind in ("C", "P"):
                # raccourcis et corrections de position : trop d'effet sur les trajets, mis de côté
                pending.append(line[:200])
            # autres lignes (F, X…) : ignorées
        except IndexError:
            reasons.append(f"ligne incomplète : {line[:60]}")
    return recs, reasons, pending, credit


# ---------------------------------------------------------------- écriture dans la base
def insert_lines(path, table, new_lines, indent="  "):
    if not new_lines:
        return
    p = ADDON / path
    text = p.read_text(encoding="utf-8")
    start, _, _ = table_block(text, table)
    text = text[:start] + "".join(indent + l + "\n" for l in new_lines) + text[start:]
    p.write_text(text, encoding="utf-8")


def fmt(v):
    return ("%.3f" % v) if isinstance(v, float) else str(v)


def integrate(recs, base):
    """Écrit ce qui est nouveau. Renvoie (nombre ajouté, compté pour le joueur, zones)."""
    ent, more, legs, rug, pas, dan = [], [], [], [], [], []
    added, own, zones = 0, 0, set()
    seen = set()
    for r in recs:
        kind = r[0]
        if kind == "T":
            _, k, m, x, y = r
            known = []
            if k in base["entries"]:
                known.append(base["entries"][k])
            known += base["entries_more"].get(k, [])
            if any(p[0] == m and abs(p[1] - x) <= 4 and abs(p[2] - y) <= 4 for p in known) or ("T", k, m, round(x), round(y)) in seen:
                continue
            seen.add(("T", k, m, round(x), round(y)))
            if k not in base["entries"]:
                ent.append(f"[{k}] = {{ {m}, {x:g}, {y:g} }},"); base["entries"][k] = (m, x, y)
            else:
                more.append(f"{{ {k}, {m}, {x:g}, {y:g} }},"); base["entries_more"].setdefault(k, []).append((m, x, y))
            added += 1; own += 1
            if m in base["map_zone"]:
                zones.add(base["map_zone"][m])
        elif kind == "L":
            _, key, v, net, zone = r
            if key in base["legs"]:
                continue
            base["legs"].add(key); legs.append(f'["{key}"] = {v:.3f},'); added += 1
            if not net:
                own += 1
                if zone:
                    zones.add(zone)
        elif kind == "R":
            _, z, v, net = r
            if z in base["rugged"]:
                continue
            base["rugged"].add(z); rug.append(f'["{z}"] = {v:.3f},'); added += 1
            if not net:
                own += 1; zones.add(z)
        elif kind == "W":
            _, key, m, x, y, net = r
            if key in base["passes"]:
                continue
            base["passes"].add(key); pas.append(f'["{key}"] = {{ m = {m}, x = {x:g}, y = {y:g} }},'); added += 1
            if not net:
                own += 1; zones.add(key.split(">")[0])
        elif kind == "D":
            _, m, i, d, c, lv = r
            if (m, i) in base["dangers"]:
                continue
            base["dangers"].add((m, i)); dan.append(f"{{ {m}, {i}, {d}, {c}, {lv} }},"); added += 1; own += 1
            if m in base["map_zone"]:
                zones.add(base["map_zone"][m])
    insert_lines("Entries.lua", "SEED", ent)
    insert_lines("Entries.lua", "SEED_MORE_LIST", more)
    insert_lines("Core.lua", "SEED_LEGS", legs)
    insert_lines("Core.lua", "SEED_RUGGED", rug)
    insert_lines("Travel.lua", "SEED_PASSES", pas)
    insert_lines("Dangers.lua", "SEED_DANGER_LIST", dan)
    return added, own, sorted(zones)


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_credits(credits):
    """data/credits.json est la référence ; Credits.lua en est généré (table ns.CREDITS)."""
    CREDITS_JSON.write_text(json.dumps(credits, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    p = ADDON / "Credits.lua"
    text = p.read_text(encoding="utf-8")
    rows = sorted(credits["players"].items(), key=lambda kv: (-kv[1]["records"], kv[0]))
    body = "".join(
        f'  {{ name = {lua_str(n)}, records = {c["records"]}, zones = {c["zones"]}, first = {lua_str(c["first"])}, last = {lua_str(c["last"])} }},\n'
        for n, c in rows)
    m = re.search(r"ns\.CREDITS = \{\n.*?\n\}\n", text, re.S)
    text = text[:m.start()] + "ns.CREDITS = {\n" + body + "}\n" + text[m.end():]
    anon = credits.get("anonymous", {})
    text = re.sub(r"ns\.CREDITS_ANON = \{[^}]*\}", "ns.CREDITS_ANON = { players = %d, records = %d }" % (
        anon.get("players", 0), anon.get("records", 0)), text)
    p.write_text(text, encoding="utf-8")


def version():
    toc = (ADDON / "Fogbreaker.toc").read_text(encoding="utf-8")
    return re.search(r"^## Version: (.+)$", toc, re.M).group(1).strip()


def bump_and_changelog(issue, credit, own, added, zones):
    major, minor, patch = version().split(".")
    new = f"{major}.{minor}.{int(patch) + 1}"
    subprocess.run([sys.executable, str(ROOT / "build.py"), "bump", new], check=True, cwd=ROOT,
                   stdout=subprocess.DEVNULL)
    who_fr = f"Merci {credit} !" if credit else "Merci à ce joueur anonyme !"
    who_en = f"Thank you {credit}!" if credit else "Thank you, anonymous player!"
    zl = ", ".join(zones[:4]) + ("…" if len(zones) > 4 else "")
    zfr = f" ({zl})" if zl else ""
    import datetime
    date = datetime.date.today().isoformat()
    note_fr = f"Contribution intégrée (issue #{issue}) : {added} relevé(s) ajouté(s) à la base{zfr}. {who_fr}"
    note_en = f"Contribution integrated (issue #{issue}): {added} record(s) added to the base{zfr}. {who_en}"
    p = ADDON / "Changelog.lua"
    t = p.read_text(encoding="utf-8")
    t = t.replace("ns.CHANGELOG = {\n", "ns.CHANGELOG = {\n  {\n    v = %s, date = %s, title = %s,\n    notes = {\n      %s,\n    },\n  },\n" % (
        lua_str(new), lua_str(date), lua_str("Contribution d'un joueur"), lua_str(note_fr)), 1)
    p.write_text(t, encoding="utf-8")
    p = ADDON / "Changelog_enUS.lua"
    t = p.read_text(encoding="utf-8")
    t = t.replace("ns.CHANGELOG_EN = {\n", "ns.CHANGELOG_EN = {\n  [%s] = { title = %s, notes = {\n    %s,\n  } },\n" % (
        lua_str(new), lua_str("A player's contribution"), lua_str(note_en)), 1)
    p.write_text(t, encoding="utf-8")
    return new, note_fr, note_en


# ---------------------------------------------------------------- principal
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("body")
    ap.add_argument("--issue", type=int, default=0)
    ap.add_argument("--author", default="")
    ap.add_argument("--review", action="store_true", help="forcer la vérification à la main")
    ap.add_argument("--owner", default="", help="propriétaire du dépôt : ses envois ne passent pas en vérification pour leur crédit")
    ap.add_argument("--out", default="result.json")
    a = ap.parse_args()
    body = Path(a.body).read_text(encoding="utf-8", errors="replace")[:200_000]
    res = {"status": "invalid", "added": 0, "credited": None, "reasons": [], "version": None,
           "summary_fr": "", "summary_en": ""}
    lines, check_ok = extract(body)
    if check_ok is False:
        res["summary_fr"] = "Le texte ne correspond pas à son empreinte (ligne CHECK) : il a été coupé ou modifié. Recopie-le en entier depuis la fenêtre « Contribuer », sans le retoucher, puis modifie ce message pour le remplacer."
        res["summary_en"] = "The text doesn't match its fingerprint (CHECK line): it was cut or edited. Copy it again in full from the \"Contribute\" window, without changes, then edit this message to replace it."
        Path(a.out).write_text(json.dumps(res, ensure_ascii=False, indent=2), encoding="utf-8")
        return
    if lines is None:
        res["summary_fr"] = "Je n'ai pas trouvé de texte de contribution (il commence par « FOGBREAKER 1 »). Colle le texte de la fenêtre « Contribuer » (en jeu : onglet Données, bouton Contribuer)."
        res["summary_en"] = "I couldn't find a contribution text (it starts with \"FOGBREAKER 1\"). Paste the text from the \"Contribute\" window (in game: Data tab, Contribute button)."
        Path(a.out).write_text(json.dumps(res, ensure_ascii=False, indent=2), encoding="utf-8")
        return
    base = load_base()
    recs, anomalies, pending, credit = check(lines, base)
    anomalies = sorted(set(anomalies))
    notes, reasons = [], []
    if check_ok is None:
        notes.append("pas d'empreinte (ligne CHECK) : version de l'addon antérieure à la 1.0.47")
    # crédit du contributeur (compte GitHub) : malus pour chaque donnée étrange
    rep_all = json.loads(REPUTATION_JSON.read_text(encoding="utf-8")) if REPUTATION_JSON.exists() else {}
    who = (a.author or "?").lower()
    rep = rep_all.setdefault(who, {"ok": 0, "bad": 0})
    rep["bad"] += min(len(anomalies), MALUS_CAP)
    # le propriétaire du dépôt garde ses malus (statistiques) mais n'est jamais « peu fiable »
    if who != (a.owner or "").lower() and rep["bad"] > LOW_TRUST and rep["bad"] > rep["ok"]:
        reasons.append(f"contributeur peu fiable ({rep['bad']} donnée(s) étrange(s) pour {rep['ok']} envoi(s) propre(s))")
    if a.review:
        reasons.append("plusieurs publications automatiques dans les dernières 24 h")
    if pending:
        pend = json.loads(PENDING_JSON.read_text(encoding="utf-8")) if PENDING_JSON.exists() else {}
        pend[str(a.issue)] = {"author": who, "lines": pending}
        PENDING_JSON.write_text(json.dumps(pend, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    added, own, zones = integrate(recs, base)
    if added > 0 and not anomalies:
        rep["ok"] += 1
    REPUTATION_JSON.write_text(json.dumps(rep_all, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    res.update(anomalies=anomalies, pending=len(pending), notes=notes, reasons=sorted(set(reasons)))
    if added == 0:
        res["status"] = "nothing"
        res["summary_fr"] = "Merci ! Tout ce que contient ton envoi est déjà dans la base de l'addon."
        res["summary_en"] = "Thanks! Everything in your contribution is already in the addon's base."
        Path(a.out).write_text(json.dumps(res, ensure_ascii=False, indent=2), encoding="utf-8")
        return
    credits = json.loads(CREDITS_JSON.read_text(encoding="utf-8"))
    new_version = None
    if credit and own > 0:
        c = credits["players"].setdefault(credit, {"records": 0, "zones": 0, "zoneList": [], "first": "", "last": ""})
        fresh = [z for z in zones if z not in c.get("zoneList", [])]
        c["zoneList"] = sorted(set(c.get("zoneList", [])) | set(zones))
        c["records"] += own
        c["zones"] += len(fresh)
        res["credited"] = credit
    elif own > 0:
        anon = credits.setdefault("anonymous", {"players": 0, "records": 0})
        anon["records"] += own
    new_version, note_fr, note_en = bump_and_changelog(a.issue, res["credited"], own, added, zones)
    if res["credited"]:
        c = credits["players"][res["credited"]]
        c["last"] = new_version
        c["first"] = c["first"] or new_version
    write_credits(credits)
    res.update(status="review" if reasons else "ok", added=added, version=new_version,
               summary_fr=note_fr, summary_en=note_en)
    Path(a.out).write_text(json.dumps(res, ensure_ascii=False, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
