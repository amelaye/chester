#!/bin/sh
# Serveur Luanti de DÉVELOPPEMENT, headless, pour chester. Tout vit dans .run/ (ignoré par git).
#
#   tools/server.sh start            démarre le faux Groq puis le serveur (monde plat, créatif, port 30001)
#   tools/server.sh stop             arrêt propre (SIGTERM, le moteur sauvegarde)
#   tools/server.sh restart          recharge le code du mod (Luanti ne recharge pas les mods à chaud)
#   tools/server.sh status           état du serveur et du faux Groq
#   tools/server.sh logs [-f]        journal du serveur (50 dernières lignes, ou suivi continu)
#   tools/server.sh ask "question"   envoie un message de chat sans client et affiche la réponse de Chester
#   tools/server.sh groq [N] [--full] dernières requêtes reçues par le faux Groq (contexte injecté)
#   tools/server.sh items [motif]    objets réellement enregistrés (nom, description), filtrés par motif
#   tools/server.sh reset            arrête le serveur et efface le monde de dev (.run/user/worlds/dev)
#
# Variables :
#   CHESTER_GROQ=fake|real   fake (défaut) : faux Groq local ; real : vrai Groq, clé dans GROQ_API_KEY
#   CHESTER_PORT=30001       port UDP du serveur ; CHESTER_GROQ_PORT=8099 port du faux Groq
#   CHESTER_LAN=1            écoute sur toutes les interfaces (sinon 127.0.0.1)
#   CHESTER_PLAYER=dev       nom du joueur simulé par « ask »
#   CHESTER_ASK_TIMEOUT=30   attente maximale d'une réponse (secondes)
#   LUANTI_BIN=…             moteur à utiliser (voir tools/luanti_bin.sh)
# Se connecter avec un client : adresse 127.0.0.1, port 30001, n'importe quel nom (le nom « dev » est admin).
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
RUN="$ROOT/.run"
USERDIR="$RUN/user"
WORLD="$USERDIR/worlds/dev"
CONF="$RUN/luanti.conf"
LOG="$RUN/server.log"
GROQ_LOG="$RUN/fake_groq.jsonl"
PORT=${CHESTER_PORT:-30001}
GROQ_PORT=${CHESTER_GROQ_PORT:-8099}
MODE=${CHESTER_GROQ:-fake}

is_running() { # <fichier pid>
	[ -f "$1" ] && kill -0 "$(cat "$1")" 2>/dev/null
}

prepare() {
	[ -d "$ROOT/.deps/games/minetest" ] || { echo "dépendances absentes : lancer tools/fetch_deps.sh (make deps)"; exit 1; }
	mkdir -p "$USERDIR/games" "$WORLD/worldmods"
	[ -e "$USERDIR/games/minetest" ] || ln -s "$ROOT/.deps/games/minetest" "$USERDIR/games/minetest"
	# mods du monde : chester (le dépôt lui-même), l'outil chester_dev, et tout .deps/mods/*
	for link in "$WORLD"/worldmods/*; do [ -L "$link" ] && rm "$link"; done
	ln -s "$ROOT" "$WORLD/worldmods/chester"
	ln -s "$ROOT/tools/chester_dev" "$WORLD/worldmods/chester_dev"
	for m in "$ROOT"/.deps/mods/*; do
		[ -d "$m" ] && ln -s "$m" "$WORLD/worldmods/$(basename "$m")"
	done
	[ -f "$WORLD/world.mt" ] || cat > "$WORLD/world.mt" <<EOF
gameid = minetest
backend = sqlite3
player_backend = sqlite3
auth_backend = sqlite3
mod_storage_backend = sqlite3
EOF
	if [ "$MODE" = real ]; then
		[ -n "${GROQ_API_KEY:-}" ] || { echo "CHESTER_GROQ=real : définir GROQ_API_KEY"; exit 1; }
		groq_url="https://api.groq.com/openai/v1/chat/completions"
		groq_key=$GROQ_API_KEY
	else
		groq_url="http://127.0.0.1:$GROQ_PORT/v1/chat/completions"
		groq_key="fake-dev-key"
	fi
	bind="127.0.0.1"; [ "${CHESTER_LAN:-0}" = 1 ] && bind="0.0.0.0"
	umask 077
	cat > "$CONF" <<EOF
# Généré par tools/server.sh — serveur de DÉVELOPPEMENT (ne pas copier en production)
port = $PORT
bind_address = $bind
server_announce = false
server_name = Chester (dev)
name = dev
mg_name = flat
creative_mode = true
enable_damage = false
default_privs = interact, shout, fly, fast, noclip, give, teleport, settime
secure.http_mods = chester
chester_groq_url = $groq_url
chester_groq_api_key = $groq_key
chester_dev.enabled = true
# dev : pas de limite globale gênante pour make eval (production : 30 par minute)
chester_max_questions_per_minute = 600
EOF
	umask 022
}

start_groq() {
	[ "$MODE" = real ] && return 0
	is_running "$RUN/fake_groq.pid" && return 0
	nohup python3 -I "$ROOT/tools/fake_groq.py" --port "$GROQ_PORT" --log "$GROQ_LOG" \
		> "$RUN/fake_groq.out" 2>&1 &
	echo $! > "$RUN/fake_groq.pid"
	i=0
	until curl -s -m 1 "http://127.0.0.1:$GROQ_PORT/health" >/dev/null 2>&1; do
		i=$((i + 1)); [ $i -gt 20 ] && { echo "le faux Groq ne démarre pas (voir $RUN/fake_groq.out)"; exit 1; }
		sleep 0.25
	done
	echo "faux Groq : http://127.0.0.1:$GROQ_PORT (journal $GROQ_LOG)"
}

cmd_start() {
	if is_running "$RUN/server.pid"; then echo "déjà démarré (pid $(cat "$RUN/server.pid"))"; return 0; fi
	SRV=$("$ROOT/tools/luanti_bin.sh") || exit 1
	prepare
	start_groq
	: > "$LOG"
	# shellcheck disable=SC2086
	MINETEST_USER_PATH="$USERDIR" LUANTI_USER_PATH="$USERDIR" nohup $SRV --world "$WORLD" --config "$CONF" \
		--logfile "$LOG" > "$RUN/server.out" 2>&1 &
	echo $! > "$RUN/server.pid"
	i=0
	until grep -aq "listening on" "$LOG" 2>/dev/null; do
		if ! is_running "$RUN/server.pid"; then
			echo "le serveur s'est arrêté au démarrage :"; grep -a "ERROR" "$LOG" | tail -20; tail -5 "$RUN/server.out"
			exit 1
		fi
		i=$((i + 1)); [ $i -gt 120 ] && { echo "pas prêt après 60 s (voir $LOG)"; exit 1; }
		sleep 0.5
	done
	echo "serveur : $($SRV --version 2>/dev/null | head -1) — 127.0.0.1:$PORT (pid $(cat "$RUN/server.pid"), groq=$MODE)"
	grep -a "\[Chester\]\|\[chester_dev\]" "$LOG" | sed 's/^/  /'
	grep -a "ERROR\|WARNING.*chester" "$LOG" | sed 's/^/  ! /' | head -20
}

cmd_stop() {
	if is_running "$RUN/server.pid"; then
		pid=$(cat "$RUN/server.pid")
		kill -TERM "$pid"
		i=0
		while kill -0 "$pid" 2>/dev/null; do
			i=$((i + 1)); [ $i -gt 60 ] && { echo "arrêt forcé"; kill -KILL "$pid"; break; }
			sleep 0.25
		done
		echo "serveur arrêté"
	else
		echo "serveur non démarré"
	fi
	rm -f "$RUN/server.pid"
	if is_running "$RUN/fake_groq.pid"; then kill -TERM "$(cat "$RUN/fake_groq.pid")"; echo "faux Groq arrêté"; fi
	rm -f "$RUN/fake_groq.pid"
}

cmd_status() {
	if is_running "$RUN/server.pid"; then echo "serveur : en marche (pid $(cat "$RUN/server.pid"), port $PORT)"
	else echo "serveur : arrêté"; fi
	if is_running "$RUN/fake_groq.pid"; then echo "faux Groq : en marche (port $GROQ_PORT)"
	else echo "faux Groq : arrêté"; fi
}

cmd_logs() {
	[ -f "$LOG" ] || { echo "aucun journal"; exit 1; }
	if [ "${1:-}" = "-f" ]; then tail -f "$LOG"; else tail -n 50 "$LOG"; fi
}

cmd_ask() {
	msg=${1:-}
	[ -n "$msg" ] || { echo 'usage : tools/server.sh ask "chester comment faire une torche ?"'; exit 1; }
	is_running "$RUN/server.pid" || { echo "serveur non démarré (tools/server.sh start)"; exit 1; }
	case "$msg" in
		/*|[Cc]hester*) ;;
		*) msg="chester $msg" ;;
	esac
	player=${CHESTER_PLAYER:-dev}
	outbox="$WORLD/chester_outbox.txt"
	touch "$outbox"
	before=$(wc -l < "$outbox")
	printf '%s\t%s\n' "$player" "$msg" >> "$WORLD/chester_inbox.txt"
	timeout=${CHESTER_ASK_TIMEOUT:-30}
	waited=0; shown=$before; done_at=""
	while [ "$waited" -lt $((timeout * 4)) ]; do
		now=$(wc -l < "$outbox")
		if [ "$now" -gt "$shown" ]; then
			tail -n +"$((shown + 1))" "$outbox" | head -n "$((now - shown))" | cut -f2- | sed 's/\t/ : /'
			if tail -n +"$((shown + 1))" "$outbox" | head -n "$((now - shown))" \
				| grep -v "Un instant" | grep -q "\[Chester\]\|commande inconnue\|ERREUR"; then
				done_at=$waited
			fi
			shown=$now
		fi
		# une fois la réponse vue, laisser 1 s pour les messages suivants (réponses en plusieurs lignes)
		[ -n "$done_at" ] && [ $((waited - done_at)) -ge 4 ] && return 0
		sleep 0.25; waited=$((waited + 1))
	done
	[ -n "$done_at" ] && return 0
	echo "(aucune réponse de Chester après ${timeout} s — voir tools/server.sh logs)"
	return 1
}

cmd_reset() {
	cmd_stop
	if [ -d "$WORLD" ]; then rm -r "$WORLD"; echo "monde de dev effacé"; fi
	rm -f "$GROQ_LOG"
}

case "${1:-}" in
	start) cmd_start ;;
	stop) cmd_stop ;;
	restart) cmd_stop; cmd_start ;;
	status) cmd_status ;;
	logs) cmd_logs "${2:-}" ;;
	ask) cmd_ask "${2:-}" ;;
	groq) shift; python3 -I "$ROOT/tools/groq_log.py" "$GROQ_LOG" "$@" ;;
	items)
		f="$WORLD/registered_items.txt"
		[ -f "$f" ] || { echo "liste absente : démarrer le serveur (tools/server.sh start)"; exit 1; }
		if [ -n "${2:-}" ]; then grep -i -- "$2" "$f"; else cat "$f"; fi ;;
	reset) cmd_reset ;;
	*) sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
