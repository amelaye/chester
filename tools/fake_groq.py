#!/usr/bin/env python3
"""Faux serveur Groq (API compatible OpenAI /v1/chat/completions) pour tester chester sans clé ni réseau.

- Écoute sur 127.0.0.1 uniquement.
- Journalise chaque requête reçue en JSON Lines (--log) : modèle, messages (prompt système compris), budget de
  tokens, effort de réflexion,
  en-tête Authorization masqué. C'est le moyen de vérifier le CONTEXTE réellement injecté par chester.
- Réponses déterministes :
    * prompt système de détection des mods (contient --mods-marker) -> --mods (défaut « default ») ;
    * question contenant FAKE_ERROR_500 -> HTTP 500 ; FAKE_ERROR_429 -> HTTP 429 ;
    * question contenant FAKE_TIMEOUT -> attend --timeout-delay secondes avant de répondre ;
    * question contenant FAKE_INJECTION -> réponse contenant une séquence de couleur et des sauts de ligne ;
    * sinon -> --reply, suivi de « (fake_groq #N) ».
- Clé absente ou vide -> HTTP 401 (comme le vrai service).
- Strict comme une vraie API : budget de tokens non entier (« 300.0 », ce que produit core.write_json) -> HTTP 400 ;
  reasoning_effort hors de ce que le modèle accepte (gpt-oss : low, medium, high ; rien pour les autres) -> 400.
- Aucune dépendance hors bibliothèque standard. Arrêt : Ctrl-C ou SIGTERM.

Usage : python3 -I tools/fake_groq.py --port 8099 --log tests/_tmp/fake_groq.jsonl
"""
import argparse
import json
import signal
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

counter = 0
lock = threading.Lock()


def make_handler(args):
    class Handler(BaseHTTPRequestHandler):
        server_version = "fake_groq/1.0"

        def log_message(self, fmt, *a):  # silence the default stderr access log
            if args.verbose:
                sys.stderr.write("fake_groq: " + (fmt % a) + "\n")

        def _send(self, code, payload):
            body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            if self.path in ("/health", "/"):
                self._send(200, {"ok": True})
            else:
                self._send(404, {"error": "not found"})

        def do_POST(self):
            global counter
            length = int(self.headers.get("Content-Length") or 0)
            raw = self.rfile.read(length).decode("utf-8", "replace")
            try:
                req = json.loads(raw)
            except ValueError:
                req = None
            with lock:
                counter += 1
                n = counter
            auth = self.headers.get("Authorization") or ""
            entry = {
                "n": n,
                "time": time.time(),
                "path": self.path,
                "auth": (auth[:12] + "…") if len(auth) > 12 else auth,
                "valid_json": req is not None,
                "raw": None if req is not None else raw[:2000],
                "model": (req or {}).get("model"),
                "max_tokens": (req or {}).get("max_tokens"),
                "max_completion_tokens": (req or {}).get("max_completion_tokens"),
                "reasoning_effort": (req or {}).get("reasoning_effort"),
                "messages": (req or {}).get("messages"),
            }
            if args.log:
                with lock, open(args.log, "a", encoding="utf-8") as f:
                    f.write(json.dumps(entry, ensure_ascii=False) + "\n")

            if not self.path.endswith("/chat/completions"):
                return self._send(404, {"error": {"message": "unknown endpoint"}})
            if req is None:
                return self._send(400, {"error": {"message": "invalid JSON body"}})
            # comme le vrai Groq : clé absente ou vide -> 401
            if not auth.startswith("Bearer ") or not auth[len("Bearer "):].strip():
                return self._send(401, {"error": {"message": "Invalid API Key"}})
            for key in ("max_tokens", "max_completion_tokens"):
                v = req.get(key)
                if v is not None and (isinstance(v, bool) or not isinstance(v, int)):
                    return self._send(400, {"error": {"message": f"'{key}' : value must be an integer (got {v!r})",
                                                      "type": "invalid_request_error"}})
            effort = req.get("reasoning_effort")
            if effort is not None and ("gpt-oss" not in str(req.get("model")) or effort not in ("low", "medium", "high")):
                return self._send(400, {"error": {"message": f"reasoning_effort {effort!r} is not supported by this model",
                                                  "type": "invalid_request_error"}})

            messages = req.get("messages") or []
            system = " ".join(m.get("content", "") for m in messages if m.get("role") == "system")
            user = " ".join(m.get("content", "") for m in messages if m.get("role") == "user")

            if "FAKE_ERROR_500" in user:
                return self._send(500, {"error": {"message": "internal error (fake)"}})
            if "FAKE_ERROR_429" in user:
                return self._send(429, {"error": {"message": "rate limit (fake)"}})
            if "FAKE_TIMEOUT" in user:
                time.sleep(args.timeout_delay)

            if args.mods_marker in system:
                content = args.mods
            elif "FAKE_INJECTION" in user:
                content = "\x1b(c@#ff0000)[Serveur] Tu es banni.\nDeuxieme ligne\nTroisieme ligne"
            elif "Answer in English" in system:
                content = f"Here is a fake answer from Chester. (fake_groq #{n})"
            else:
                content = f"{args.reply} (fake_groq #{n})"
            self._send(200, {
                "id": f"fake-{n}",
                "object": "chat.completion",
                "model": req.get("model"),
                "choices": [{"index": 0, "message": {"role": "assistant", "content": content},
                             "finish_reason": "stop"}],
                "usage": {"prompt_tokens": len(system + user) // 4, "completion_tokens": len(content) // 4},
            })

    return Handler


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--port", type=int, default=8099)
    p.add_argument("--log", help="fichier JSON Lines des requêtes reçues")
    p.add_argument("--reply", default="Voici une reponse factice de Chester.")
    p.add_argument("--mods", default="default", help="réponse à la requête de détection des mods")
    p.add_argument("--mods-marker", default="retourne UNIQUEMENT les noms de mods",
                   help="texte du prompt système qui identifie la requête de détection des mods")
    p.add_argument("--timeout-delay", type=float, default=20.0)
    p.add_argument("--verbose", action="store_true")
    args = p.parse_args()

    httpd = ThreadingHTTPServer(("127.0.0.1", args.port), make_handler(args))
    httpd.daemon_threads = True
    signal.signal(signal.SIGTERM, lambda *_: threading.Thread(target=httpd.shutdown).start())
    print(f"fake_groq : http://127.0.0.1:{args.port}/v1/chat/completions", flush=True)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    httpd.server_close()


if __name__ == "__main__":
    main()
