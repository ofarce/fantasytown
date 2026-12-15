#!/bin/sh
# Rend les déclinaisons de livre.html en 1600x900 (Firefox requis) ; avec « plat » : fond magenta, pour mesurer la surface couverte.
cd "$(dirname "$0")" || exit 1
for p in 1 2 2b 3 4 4b 5; do
  if [ "$1" = plat ]; then u="?p=$p&bg=0"; o="$PWD/plat_$p.png"; else u="?p=$p"; o="$PWD/livre_$p.png"; fi
  firefox --headless --no-remote --profile "$(mktemp -d)" --window-size=1600,900 --screenshot "$o" "file://$(pwd | sed 's/ /%20/g')/livre.html$u" >/dev/null 2>&1
done
