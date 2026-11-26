#!/usr/bin/env python3
"""Hook PostToolUse (Edit|Write) : contrôle rapide et non destructif du fichier modifié.

- .lua  : compilation LuaJIT (`luajit -bl`, syntaxe seulement) ; luacheck en plus s'il est installé (erreurs seulement).
- .py   : compilation Python (py_compile).
- .json : JSON valide.
- .sh   : `sh -n` (syntaxe).
- knowledge/**/*.md : en-tête `---` avec un champ `mots:` (format des fiches, skill knowledge-base).
- .claude/agents/*.md, .claude/skills/*/SKILL.md : frontmatter avec name et description.
- Écriture dans .deps/ ou .run/ signalée (dépendances tierces et serveur de dev : jamais modifiés à la main).
Code de sortie 2 = message renvoyé à Claude (le fichier est déjà écrit : il doit le corriger). Ne modifie rien.
"""
import json
import os
import re
import shutil
import subprocess
import sys


def fail(msg):
    print(msg, file=sys.stderr)
    sys.exit(2)


try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
path = (data.get("tool_input") or {}).get("file_path") or ""
if not path or not os.path.isfile(path):
    sys.exit(0)
root = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
rel = os.path.relpath(os.path.realpath(path), os.path.realpath(root))

for protected in (".deps", ".run"):
    if rel == protected or rel.startswith(protected + os.sep):
        fail(f"{rel} : {protected}/ n'est jamais modifié à la main (CLAUDE.md, règles de sécurité). Annule cette "
             f"modification ; .deps/ se prépare avec tools/fetch_deps.sh, .run/ avec tools/server.sh.")

if path.endswith(".lua"):
    luajit = shutil.which("luajit")
    if luajit:
        r = subprocess.run([luajit, "-bl", path, os.devnull], capture_output=True, text=True)
        if r.returncode != 0:
            fail(f"Erreur de syntaxe Lua dans {rel} :\n{(r.stderr or r.stdout).strip()}")
    luacheck = shutil.which("luacheck")
    if luacheck:
        r = subprocess.run([luacheck, "--no-color", "-q", path], capture_output=True, text=True, cwd=root)
        if r.returncode not in (0, 1):  # 1 = avertissements seulement
            fail(f"luacheck signale des erreurs dans {rel} :\n{r.stdout.strip()}")
elif path.endswith(".py"):
    r = subprocess.run([sys.executable, "-m", "py_compile", path], capture_output=True, text=True)
    if r.returncode != 0:
        fail(f"Erreur de syntaxe Python dans {rel} :\n{r.stderr.strip()}")
elif path.endswith(".json"):
    try:
        with open(path, encoding="utf-8") as f:
            json.load(f)
    except Exception as e:
        fail(f"JSON invalide dans {rel} : {e}")
elif path.endswith(".sh"):
    r = subprocess.run(["sh", "-n", path], capture_output=True, text=True)
    if r.returncode != 0:
        fail(f"Erreur de syntaxe shell dans {rel} :\n{r.stderr.strip()}")
elif rel.startswith("knowledge" + os.sep) and path.endswith(".md"):
    with open(path, encoding="utf-8") as f:
        text = f.read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        fail(f"{rel} : une fiche commence par un en-tête '---' … '---' (skill knowledge-base).")
    if not re.search(r"^mots:\s*\S", m.group(1), re.M):
        fail(f"{rel} : champ « mots: » manquant ou vide dans l'en-tête de la fiche.")
elif re.search(r"\.claude/(agents/[^/]+\.md|skills/[^/]+/SKILL\.md)$", path):
    with open(path, encoding="utf-8") as f:
        text = f.read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        fail(f"{rel} : le frontmatter YAML doit commencer à la première ligne (---).")
    for field in ("name", "description"):
        if not re.search(rf"^{field}:\s*\S", m.group(1), re.M):
            fail(f"{rel} : champ « {field} » manquant dans le frontmatter.")
sys.exit(0)
