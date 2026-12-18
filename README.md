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

```
./Kanban.sh
```

Ouvre le tableau dans le navigateur (http://localhost:8765, Python 3 requis). Les cartes sont enregistrées à chaque modification dans `kanban/kanban.json`, versionné : committez ce fichier (bouton « Committer le kanban » ou `git commit`), poussez, puis `git pull` sur l'autre PC.
