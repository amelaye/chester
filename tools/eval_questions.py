#!/usr/bin/env python3
"""Évalue la recherche de Chester sur tests/questions.txt, dans le serveur de dev headless (faux Groq).

Pour chaque question : l'envoie par tools/chester_dev (un joueur différent par question, pour l'anti-spam), attend
la réponse de Chester, puis lit la DERNIÈRE requête reçue par le faux Groq et vérifie :
  - contexte : chaque élément attendu figure dans le prompt système (sans casse ni accents ; « a / b » = l'un ou
    l'autre) ;
  - langue : le prompt demande une réponse dans la langue attendue (« English » / « français »).
Les questions dont les mods requis ne sont pas chargés sont ignorées.

Prérequis : make server-start (CHESTER_GROQ=fake). Usage :
  python3 -I tools/eval_questions.py [--file tests/questions.txt] [--only fr|en] [--grep texte] [-v] [--json out]
C'est une MESURE, pas un test bloquant : code de sortie 0, sauf avec --min-score N (pourcentage de contextes OK).
"""
import argparse
import json
import os
import sys
import time
import unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, ".run", "user", "worlds", "dev")


def norm(s):
    s = unicodedata.normalize("NFD", s.lower())
    return "".join(c for c in s if unicodedata.category(c) != "Mn")


def parse(path):
    items, section = [], ""
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        line = line.rstrip("\n")
        if line.startswith("# ──"):
            section = line.strip("# ─").strip()
            continue
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        parts = [p.strip() for p in line.split("|", 3)]
        if len(parts) != 4:
            sys.exit(f"{path}:{n} : 4 champs attendus (langue | mods | attendu | question)")
        lang, mods, expected, question = parts
        items.append({
            "line": n, "section": section, "lang": lang, "question": question,
            "mods": [] if mods == "-" else [m.strip() for m in mods.split(",")],
            "expected": [[alt.strip() for alt in e.split("/")] for e in expected.split(",") if e.strip()],
        })
    return items


def count_lines(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return sum(1 for _ in f)
    except FileNotFoundError:
        return 0


def read_from(path, start):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read().splitlines()[start:]
    except FileNotFoundError:
        return []


def server_running():
    try:
        pid = int(open(os.path.join(ROOT, ".run", "server.pid")).read())
        os.kill(pid, 0)
        return True
    except (OSError, ValueError):
        return False


def loaded_mods():
    mods = set()
    for line in read_from(os.path.join(WORLD, "registered_items.txt"), 0):
        name = line.split("\t", 1)[0]
        if ":" in name:
            mods.add(name.split(":", 1)[0])
    return mods


def ask(question, player, timeout):
    outbox = os.path.join(WORLD, "chester_outbox.txt")
    groq_log = os.path.join(ROOT, ".run", "fake_groq.jsonl")
    out0, groq0 = count_lines(outbox), count_lines(groq_log)
    with open(os.path.join(WORLD, "chester_inbox.txt"), "a", encoding="utf-8") as f:
        f.write(f"{player}\t{question}\n")
    deadline = time.time() + timeout
    answer = None
    while time.time() < deadline:
        for line in read_from(outbox, out0):
            text = line.split("\t", 2)[-1]
            if "trop de questions" in text:
                sys.exit("limite globale de questions atteinte : chester_max_questions_per_minute trop bas "
                         "(tools/server.sh le règle à 600 en dev ; make server-restart)")
            if "[Chester]" in text and "Un instant" not in text and "Attends un peu" not in text:
                answer = text
        if answer:
            time.sleep(0.3)  # laisser le journal du faux Groq s'écrire
            break
        time.sleep(0.2)
    requests = [json.loads(l) for l in read_from(groq_log, groq0) if l.strip()]
    system = ""
    if requests:
        msgs = requests[-1].get("messages") or []
        system = "\n".join(m.get("content", "") for m in msgs if m.get("role") == "system")
    return answer, system, len(requests)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--file", default=os.path.join(ROOT, "tests", "questions.txt"))
    p.add_argument("--only", choices=["fr", "en"])
    p.add_argument("--grep", help="seulement les questions contenant ce texte")
    p.add_argument("--timeout", type=float, default=10)
    p.add_argument("--json", help="écrit le détail des résultats dans ce fichier")
    p.add_argument("--min-score", type=float, help="code 1 si le score de contexte est inférieur (en %%)")
    p.add_argument("-v", "--verbose", action="store_true", help="affiche aussi les questions réussies")
    a = p.parse_args()

    if not server_running():
        sys.exit("serveur de dev non démarré : make server-start")
    mods = loaded_mods()
    if not mods:
        sys.exit("registered_items.txt absent : redémarrer le serveur (make server-restart)")

    items = parse(a.file)
    if a.only:
        items = [i for i in items if i["lang"] == a.only]
    if a.grep:
        items = [i for i in items if a.grep.lower() in i["question"].lower()]

    results, run_id = [], int(time.time()) % 100000
    for k, it in enumerate(items):
        missing_mods = [m for m in it["mods"] if m not in mods]
        if missing_mods:
            it.update(status="IGNORÉ", reason="mods absents : " + ", ".join(missing_mods))
            results.append(it)
            continue
        q = it["question"]
        if not q.lower().startswith(("chester", "/")):
            q = "chester " + q   # comme tools/server.sh ask : le joueur s'adresse à Chester
        answer, system, nreq = ask(q, f"eval{run_id}_{k}", a.timeout)
        ctx = norm(system)
        missing = [" / ".join(alts) for alts in it["expected"] if not any(norm(x) in ctx for x in alts)]
        lang_word = "english" if it["lang"] == "en" else "francais"
        it.update(
            status="OK" if (answer and not missing) else "ÉCHEC",
            lang_ok=lang_word in ctx,
            missing=missing,
            answered=answer is not None,
            groq_requests=nreq,
            prompt_chars=len(system),
        )
        results.append(it)
        if it["status"] != "OK" or a.verbose:
            why = "pas de réponse" if not answer else ("manque : " + ", ".join(missing) if missing else "")
            print(f"{it['status']:6} {'L' if it['lang_ok'] else '-'} l.{it['line']:<3} {it['question'][:60]:60} {why}")

    done = [r for r in results if r["status"] != "IGNORÉ"]
    ok = [r for r in done if r["status"] == "OK"]
    lang_ok = [r for r in done if r.get("lang_ok")]
    skipped = len(results) - len(done)
    print()
    by_section = {}
    for r in done:
        s = by_section.setdefault(r["section"], [0, 0])
        s[1] += 1
        s[0] += r["status"] == "OK"
    for name, (good, total) in by_section.items():
        print(f"  {good:3}/{total:<3} {name}")
    score = 100.0 * len(ok) / len(done) if done else 0.0
    print(f"\nContexte pertinent : {len(ok)}/{len(done)} ({score:.0f} %) — langue demandée correcte : "
          f"{len(lang_ok)}/{len(done)} — ignorées (mods absents) : {skipped}")
    if done:
        reqs = sum(r["groq_requests"] for r in done) / len(done)
        size = sum(r["prompt_chars"] for r in done) / len(done)
        print(f"Requêtes Groq par question : {reqs:.1f} — prompt système moyen : {size:.0f} caractères")
    print("(L = consigne de langue présente ; légende : CLAUDE.md §8, skill chester-testing)")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(results, f, ensure_ascii=False, indent=1)
    if a.min_score is not None and score < a.min_score:
        sys.exit(1)


if __name__ == "__main__":
    main()
