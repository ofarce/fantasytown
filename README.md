# La Grotte Rentable

Prototype jouable d'un jeu de gestion en 3D isométrique. Une grotte pleine de monstres, des héros pleins d'or, et vous au milieu avec une taverne.

## Jouer

```
python3 -m http.server 8000
```

Puis ouvrir http://localhost:8000 dans Chrome, Firefox ou Edge.

## Commandes

- Clic gauche : choisir, poser un bâtiment, sélectionner un héros ou un garde (glisser pour sélectionner plusieurs gardes)
- Clic droit : déplacer les gardes sélectionnés, annuler une construction
- ZQSD, WASD ou flèches : déplacer la caméra. Molette : zoom
- Échap : annuler. P : pause

## Kanban du projet

Ouvrir `kanban/index.html` (double-clic, ou `./Kanban.sh`) : aucun serveur, les cartes sont rangées dans le fichier lui-même. Dans Chrome, Chromium ou Edge, chaque modification s'enregistre directement dans `kanban/index.html` (la première fois sur un PC, choisir ce fichier quand la page le demande ; ensuite un clic sur « Enregistrer » peut être demandé à chaque session). Firefox l'affiche en lecture seule. Committer et pousser `kanban/index.html`, puis `git pull` sur l'autre PC.
