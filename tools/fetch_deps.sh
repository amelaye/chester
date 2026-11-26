#!/bin/sh
# Prépare .deps/ (ignoré par git) : tout ce qu'il faut pour faire tourner chester dans un serveur headless.
#   .deps/games/minetest/   jeu minetest_game  (requis : chester dépend de « default »)
#   .deps/mods/mobs/        mobs_redo          (PNJ Chester)
#   .deps/mods/<autres>/    mods supplémentaires (facultatif, voir CHESTER_EXTRA_MODS)
#   .deps/luanti/           moteur (facultatif ; de préférence la version de production, 5.15.1)
#
# Variables :
#   CHESTER_DEPS_FROM=<dossier>   COPIER minetest_game et mobs depuis un dossier existant (ex. ../Awards/.audit_src)
#                                 — sinon clonage git (--depth 1) des dépôts publics
#   CHESTER_EXTRA_MODS="a b c"    mods à copier en plus depuis CHESTER_DEPS_FROM (ex. "ethereal glooptest rings")
#   LUANTI_APP=<chemin>           COPIER un moteur existant dans .deps/luanti (dossier contenant luanti.app ou bin/)
#   CHESTER_DEPS_LINK=1           lier (lien symbolique) au lieu de copier — plus léger, mais .deps/ dépend alors
#                                 de l'existence du dossier source
# Les éléments déjà présents sont conservés (relancer le script est sans danger). Rien n'est écrit hors de .deps/.
set -eu
cd "$(dirname "$0")/.."
mkdir -p .deps/games .deps/mods

import() { # <source> <destination>
	src=$(cd "$1" && pwd -P)
	if [ "${CHESTER_DEPS_LINK:-0}" = 1 ]; then
		ln -s "$src" "$2"; echo "lien     $2 -> $src"
	elif command -v ditto >/dev/null 2>&1; then
		ditto "$src" "$2"; echo "copié    $2 <- $src"     # macOS : préserve la signature des .app
	else
		cp -R "$src" "$2"; echo "copié    $2 <- $src"
	fi
}

get() { # <destination> <nom dans CHESTER_DEPS_FROM> <url git>
	dest=$1; name=$2; url=$3
	if [ -e "$dest" ] || [ -L "$dest" ]; then
		if [ -L "$dest" ] && [ ! -e "$dest" ]; then echo "CASSÉ    $dest (lien vers un dossier disparu : le supprimer)"; return; fi
		echo "présent  $dest"; return
	fi
	if [ -n "${CHESTER_DEPS_FROM:-}" ] && [ -d "$CHESTER_DEPS_FROM/$name" ]; then
		import "$CHESTER_DEPS_FROM/$name" "$dest"
	else
		git clone -q --depth 1 "$url" "$dest"
		echo "cloné    $dest ($url)"
	fi
}

get .deps/games/minetest minetest_game https://github.com/luanti-org/minetest_game.git
get .deps/mods/mobs mobs https://codeberg.org/tenplus1/mobs_redo.git

for m in ${CHESTER_EXTRA_MODS:-}; do
	if [ -z "${CHESTER_DEPS_FROM:-}" ] || [ ! -d "$CHESTER_DEPS_FROM/$m" ]; then
		echo "ignoré   $m (introuvable dans CHESTER_DEPS_FROM)"; continue
	fi
	[ -e ".deps/mods/$m" ] && { echo "présent  .deps/mods/$m"; continue; }
	import "$CHESTER_DEPS_FROM/$m" ".deps/mods/$m"
done

if [ -n "${LUANTI_APP:-}" ]; then
	if [ -e .deps/luanti ]; then echo "présent  .deps/luanti"
	else import "$LUANTI_APP" .deps/luanti; fi
fi

echo "moteur   $(./tools/luanti_bin.sh 2>&1)"
