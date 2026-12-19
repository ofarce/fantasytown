#!/bin/sh
# Rend les états de ruban.html en 1600x900 (Firefox requis) : 0 actuel, 1 à 10 rangements du ruban, a à e refontes de toute l'interface.
# Sans argument : tous ; sinon la liste donnée (./rendre_ruban.sh 6 a).
cd "$(dirname "$0")" || exit 1
[ $# -eq 0 ] && set -- 0 1 2 3 4 5 6 7 8 9 10 a b c d e
for p in "$@"; do
  firefox --headless --no-remote --profile "$(mktemp -d)" --window-size=1600,900 --screenshot "$PWD/ruban_$p.png" "file://$(pwd | sed 's/ /%20/g')/ruban.html?p=$p" >/dev/null 2>&1
done
