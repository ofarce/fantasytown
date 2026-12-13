#!/bin/bash
# Lance le jeu « La Grotte Rentable » (Godot 4.7).
cd "$(dirname "$(readlink -f "$0")")"
exec godot --path . "$@"
