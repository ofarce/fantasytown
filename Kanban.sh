#!/bin/sh
# Ouvre le kanban du projet dans le navigateur (cartes dans kanban/kanban.json, versionné).
cd "$(dirname "$0")" && exec python3 kanban/serveur.py "$@"
