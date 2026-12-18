#!/bin/sh
# Ouvre le kanban du projet (cartes dans kanban/kanban.json, versionné).
# Première fois sur un PC : ./Kanban.sh --installer (le serveur démarre ensuite tout seul à chaque session).
cd "$(dirname "$0")" || exit 1
case "$1" in --installer|--desinstaller) exec python3 kanban/serveur.py "$@" ;; esac
URL=http://localhost:8765/
if ! python3 -c "import urllib.request; urllib.request.urlopen('${URL}api/kanban', timeout=1)" 2>/dev/null; then
  nohup python3 kanban/serveur.py --sans-navigateur >/dev/null 2>&1 &
  sleep 0.5
fi
exec xdg-open "$URL"
