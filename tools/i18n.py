#!/usr/bin/env python3
"""Traductions des messages fixes de chester (core.get_translator("chester") -> S("…")).

  python3 -I tools/i18n.py           extrait les S("…") des *.lua du mod, met à jour locale/template.txt et ajoute
                                     les entrées manquantes (vides) à chaque locale/chester.<lang>.tr
  python3 -I tools/i18n.py --check   n'écrit rien ; code 1 si le modèle n'est pas à jour, s'il manque une
                                     traduction, ou si une traduction a des paramètres @1…@9 différents

Les concaténations de littéraux (S("a" .. "b")) sont prises en compte. Le texte source est le français.
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOCALE = os.path.join(ROOT, "locale")
CALL = re.compile(r'\bS\(\s*((?:"(?:[^"\\]|\\.)*"\s*(?:\.\.\s*)?)+)')
LIT = re.compile(r'"((?:[^"\\]|\\.)*)"')


def unescape(s):
    return re.sub(r'\\(.)', lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)


def tr_escape(s):
    return s.replace("=", "@=").replace("\n", "@n")


def extract():
    found = []
    for path in sorted(glob.glob(os.path.join(ROOT, "*.lua"))):
        src = open(path, encoding="utf-8").read()
        for m in CALL.finditer(src):
            s = "".join(unescape(x) for x in LIT.findall(m.group(1)))
            if s not in found:
                found.append(s)
    return found


def read_tr(path):
    entries = {}
    if not os.path.exists(path):
        return entries
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if not line or line.startswith("#"):
            continue
        m = re.match(r"^((?:[^=@]|@.)*)=(.*)$", line)
        if m:
            entries[m.group(1)] = m.group(2)
    return entries


def params(s):
    return sorted(set(re.findall(r"@(\d)", s)))


def main():
    check = "--check" in sys.argv
    strings = extract()
    keys = [tr_escape(s) for s in strings]
    template = "# textdomain: chester\n" + "".join(k + "=\n" for k in keys)
    problems = []
    tpath = os.path.join(LOCALE, "template.txt")
    old = open(tpath, encoding="utf-8").read() if os.path.exists(tpath) else ""
    if old != template:
        problems.append("locale/template.txt n'est pas à jour (lancer python3 -I tools/i18n.py)")
        if not check:
            os.makedirs(LOCALE, exist_ok=True)
            open(tpath, "w", encoding="utf-8").write(template)
    for path in sorted(glob.glob(os.path.join(LOCALE, "chester.*.tr"))):
        name = os.path.basename(path)
        entries = read_tr(path)
        for k in keys:
            if not entries.get(k):
                problems.append(f"{name} : traduction manquante : {k}")
            elif params(k) != params(entries[k]):
                problems.append(f"{name} : paramètres différents : {k}")
        stale = [k for k in entries if k not in keys]
        for k in stale:
            problems.append(f"{name} : entrée obsolète : {k}")
        if not check:
            out = ["# textdomain: chester"]
            out += [f"{k}={entries.get(k, '')}" for k in keys]
            out += [f"# obsolète : {k}={entries[k]}" for k in stale]
            open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")
    print(f"i18n : {len(keys)} message(s)" + (f", {len(problems)} problème(s)" if problems else " — OK"))
    for p in problems:
        print("  " + p)
    if check and problems:
        sys.exit(1)


if __name__ == "__main__":
    main()
