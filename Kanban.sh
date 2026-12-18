#!/bin/sh
# Ouvre le kanban du projet (kanban/index.html, cartes rangées dans le fichier lui-même).
# Chrome, Chromium ou Edge de préférence : eux seuls peuvent l'enregistrer.
f="$(cd "$(dirname "$0")" && pwd)/kanban/index.html"
for b in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge brave-browser; do
  command -v "$b" >/dev/null 2>&1 && exec "$b" "$f"
done
exec xdg-open "$f"
