#!/bin/sh
# Test d'intégration RÉEL : chester dans un serveur Luanti headless, monde jetable, faux Groq local.
# Usage : tests/integration/run.sh            (moteur : tools/luanti_bin.sh ; dépendances : .deps/, cf. make deps)
# Tout se passe dans tests/_tmp/itest/ : aucun monde ni réglage existant n'est touché, aucun appel réseau sortant.
# Code de sortie : nombre de contrôles en échec (0 = OK).
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
WORK="$ROOT/tests/_tmp/itest"
GROQ_PORT=${CHESTER_ITEST_GROQ_PORT:-8098}
SRV=$("$ROOT/tools/luanti_bin.sh") || exit 1
[ -d "$ROOT/.deps/games/minetest" ] || { echo "dépendances absentes : make deps"; exit 1; }

[ -d "$WORK" ] && rm -r "$WORK"
W="$WORK/user/worlds/itest"
mkdir -p "$WORK/user/games" "$W/worldmods"
ln -s "$ROOT/.deps/games/minetest" "$WORK/user/games/minetest"
ln -s "$ROOT" "$W/worldmods/chester"
ln -s "$ROOT/tests/integration/chester_itest" "$W/worldmods/chester_itest"
[ -d "$ROOT/.deps/mods/mobs" ] && ln -s "$ROOT/.deps/mods/mobs" "$W/worldmods/mobs"
# bouton du guide (CHESTER_EXTRA_MODS=unified_inventory make deps) : vérifié seulement s'il est là
[ -d "$ROOT/.deps/mods/unified_inventory" ] && ln -s "$ROOT/.deps/mods/unified_inventory" "$W/worldmods/unified_inventory"
cat > "$W/world.mt" <<EOF
gameid = minetest
backend = sqlite3
player_backend = sqlite3
auth_backend = sqlite3
mod_storage_backend = sqlite3
EOF
cat > "$WORK/luanti.conf" <<EOF
port = 30998
bind_address = 127.0.0.1
server_announce = false
mg_name = flat
secure.http_mods = chester
chester_groq_url = http://127.0.0.1:$GROQ_PORT/v1/chat/completions
chester_groq_api_key = itest-key
EOF

python3 -I "$ROOT/tools/fake_groq.py" --port "$GROQ_PORT" --log "$WORK/fake_groq.jsonl" --timeout-delay 3 \
	> "$WORK/fake_groq.out" 2>&1 &
GROQ_PID=$!
trap 'kill $GROQ_PID 2>/dev/null' EXIT INT TERM
i=0
until curl -s -m 1 "http://127.0.0.1:$GROQ_PORT/health" >/dev/null 2>&1; do
	i=$((i + 1)); [ $i -gt 20 ] && { echo "faux Groq indisponible"; exit 1; }
	sleep 0.25
done

echo "== moteur : $($SRV --version 2>/dev/null | head -1)"
# garde-fou : le mod de test arrête le serveur lui-même ; au-delà de 180 s, on l'arrête
# shellcheck disable=SC2086
MINETEST_USER_PATH="$WORK/user" LUANTI_USER_PATH="$WORK/user" $SRV --world "$W" --config "$WORK/luanti.conf" \
	--logfile "$WORK/server.log" >"$WORK/server.out" 2>&1 &
SRV_PID=$!
# (sortie détournée : sinon le `sleep` orphelin garde ouvert un éventuel pipe, ex. `make itest | tail`, 180 s)
( sleep 180; kill -TERM $SRV_PID 2>/dev/null ) >/dev/null 2>&1 &
GUARD=$!
wait $SRV_PID
pkill -P $GUARD 2>/dev/null
kill $GUARD 2>/dev/null

LOG="$WORK/server.log"
fails=0
grep -a "\[chester_itest\]" "$LOG" | sed 's/^.*\[chester_itest\] /  /'
grep -aq "\[chester_itest\] FIN : 0 échec" "$LOG" || fails=$((fails + 1))
grep -aq "\[chester_itest\] CORRIGÉ" "$LOG" && { echo "  → un bug connu est corrigé : mettre le test à jour"; fails=$((fails + 1)); }

# Erreurs Lua ou erreurs journalisées par chester. Exclues : le mod de test (déjà compté) et ERROR[CurlFetch], que le
# moteur journalise lui-même pour chaque échec HTTP (les erreurs provoquées exprès sont vérifiées par chester_itest).
errors=$(grep -a "ERROR\[" "$LOG" | grep -v "chester_itest\|ERROR\[CurlFetch\]" \
	| grep "chester\|attempt to\|stack traceback")
if [ -n "$errors" ]; then
	echo "  ÉCHEC erreur journalisée par chester ou le moteur :"
	echo "$errors" | head -10 | sed 's/^/    /'
	fails=$((fails + 1))
fi

# Contrôles côté faux Groq : requêtes bien formées, clé transmise, contexte injecté
python3 -I - "$WORK/fake_groq.jsonl" <<'EOF' || fails=$((fails + 1))
import json, sys
try:
    reqs = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8")]
except FileNotFoundError:
    reqs = []
fails = 0
def check(ok, label):
    global fails
    print(("  OK " if ok else "  ÉCHEC ") + label + " (faux Groq)")
    fails += 0 if ok else 1
check(len(reqs) == 4, f"{len(reqs)} requête(s) reçue(s) pour 4 questions transmises")
check(all(r["valid_json"] for r in reqs), "corps JSON valides")
check(all(r["auth"].startswith("Bearer itest") for r in reqs), "clé API transmise")
check(all(type(r.get("max_completion_tokens")) is int for r in reqs), "budget de tokens envoyé en entier (max_completion_tokens)")
check(all(r.get("reasoning_effort") == "low" for r in reqs if "gpt-oss" in (r.get("model") or "")), "modèle gpt-oss : réflexion courte demandée")
torch = [r for r in reqs if any("torche" in (m.get("content") or "") for m in (r["messages"] or []) if m["role"] == "user")]
sysmsg = lambda r: " ".join(m["content"] for m in r["messages"] if m["role"] == "system")
check(len(torch) == 1, f"question « torche » : un seul appel Groq ({len(torch)})")
check(any("<contexte>" in sysmsg(r) for r in torch), "question « torche » : contexte encadré injecté")
check(any("default:torch" in sysmsg(r) for r in torch), "question « torche » : default:torch dans le contexte")
check(all("chester_api.php" not in (r.get("path") or "") for r in reqs), "aucun appel à l'ancienne API PHP")
eng = [r for r in reqs if any("torch?" in (m.get("content") or "") for m in (r["messages"] or []) if m["role"] == "user")]
check(any("Answer in English" in sysmsg(r) for r in eng), "question en anglais : consigne de réponse en anglais")
check(max((len(sysmsg(r)) for r in reqs), default=0) < 9000, "prompt système < 9 000 caractères")
sys.exit(1 if fails else 0)
EOF

if [ "$fails" -eq 0 ]; then echo "INTÉGRATION : OK (journaux dans $WORK)"; else echo "INTÉGRATION : ÉCHEC (journaux dans $WORK)"; fi
exit "$fails"
