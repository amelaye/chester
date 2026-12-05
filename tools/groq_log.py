#!/usr/bin/env python3
"""Affiche les dernières requêtes reçues par le faux Groq (journal JSON Lines de tools/fake_groq.py).

Usage : python3 -I tools/groq_log.py <journal.jsonl> [N] [--full]
  N       nombre de requêtes à afficher (défaut 3)
  --full  prompt système complet (sinon : seulement le contexte injecté après le prompt de base)
"""
import json
import sys


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    full = "--full" in sys.argv
    if not args:
        print(__doc__)
        return 2
    path = args[0]
    n = int(args[1]) if len(args) > 1 else 3
    try:
        lines = open(path, encoding="utf-8").read().splitlines()
    except FileNotFoundError:
        print(f"aucun journal : {path}")
        return 1
    for line in lines[-n:]:
        e = json.loads(line)
        msgs = e.get("messages") or []
        system = "\n".join(m.get("content", "") for m in msgs if m.get("role") == "system")
        user = "\n".join(m.get("content", "") for m in msgs if m.get("role") == "user")
        tokens = e.get("max_completion_tokens", e.get("max_tokens"))
        print(f"=== requête #{e['n']}  modèle={e.get('model')}  tokens={tokens}  "
              f"réflexion={e.get('reasoning_effort')}  auth={e.get('auth')!r}  json_valide={e.get('valid_json')}")
        print(f"--- question : {user}")
        print(f"--- prompt système : {len(system)} caractères (~{len(system) // 4} tokens)")
        if full:
            print(system)
        else:
            # le contexte injecté suit le prompt de base, séparé par une section « === … === »
            idx = system.find("\n===")
            print(system[idx:].strip() if idx >= 0 else system[-800:])
        print()
    return 0


if __name__ == "__main__":
    sys.exit(main())
