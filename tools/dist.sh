#!/bin/sh
# Archive distribuable du mod SEUL : code Lua, mod.conf, textures, licence, knowledge/ et settingtypes.txt s'ils existent.
# Usage : tools/dist.sh <version>
set -eu
cd "$(dirname "$0")/.."
VERSION=${1:-dev}
OUT="dist/chester-$VERSION.zip"
mkdir -p dist
[ -f "$OUT" ] && rm "$OUT"
files="mod.conf LICENSE textures $(ls ./*.lua | sed 's|^\./||')"
[ -d knowledge ] && files="$files knowledge"
[ -f settingtypes.txt ] && files="$files settingtypes.txt"
[ -d locale ] && files="$files locale"
# l'archive contient un dossier chester/ prêt à copier dans mods/
STAGE=$(mktemp -d)
mkdir "$STAGE/chester"
# shellcheck disable=SC2086
cp -R $files "$STAGE/chester/"
find "$STAGE/chester" \( -name '.DS_Store' -o -name '*.old' \) -delete
(cd "$STAGE" && zip -qr - chester) > "$OUT"
echo "$OUT"
