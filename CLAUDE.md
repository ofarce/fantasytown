# La Grotte Rentable — notes pour Claude Code

Jeu de gestion en 3D isométrique (Godot 4) : on bâtit une ville marchande à côté d'une grotte à monstres pour soutirer leur or aux aventuriers. Ton décalé et fun. Tout le texte du jeu est en français.

## Structure (Godot 4.7, GDScript)

- `project.godot`, `main.tscn` → `scripts/main.gd` : tout le jeu est construit en code au démarrage. `index.html` est l'ancienne version three.js (référence).
- Autoload `G` (`scripts/g.gd`) : état global, règles, vagues, routes, construction, boucle `update()`.

| Script | Contenu |
| --- | --- |
| `data.gd` (D) | constantes : `B`, `WEAPONS`, `SHIELDS`, `STOCK`, `CHAINS`, `RACES`, `CLASSES`, `SCENES`… |
| `util.gd` (U) | `rnd`, `pick`, bruit `fbm`, positions clés (SPAWN, CAVE_POS, routes) |
| `gfx.gd` (Gfx) | matériaux toon + contour (next_pass), maillages en cache, `part()`, toits, panneaux |
| `lbl.gd` (Lbl) | étiquettes 2D au-dessus des objets 3D (bulles, barres de vie, stocks, textes flottants) |
| `fx.gd` (Fx) | fumée, pièces, étincelles, sons synthétiques `sfx()` |
| `world.gd` | terrain, étang, végétation MultiMesh (herbe au vent), nuages, lucioles |
| `chars.gd`, `bmesh.gd` | personnages/chevaux ; modèles et icônes SVG des bâtiments |
| `nav.gd` | grille 128×128, trois `AStarGrid2D` (normal, routes, « brèche ») ; `move_to` / `nav_step` |
| `building.gd`, `villager.gd`, `cave.gd`, `monster.gd`, `adventurer.gd`, `party.gd`, `enemy.gd`, `guard.gd` | entités (RefCounted portant un `Node3D` `g`) |
| `hud.gd` | interface (CanvasLayer) : stats, grotte, fiche, barre de construction, écrans |
| `main.gd` | environnement, caméra iso orthographique, entrées, boucle, modes de test |

## Lancer et tester

```
godot --path .                                   # jouer
godot --headless --path . -- --autotest          # partie simulée (~3 min en x3), affiche un bilan
godot --path . -- --shot=/chemin/img.png --cam=x,z,zoom   # capture d'écran
godot --path . -- --uitest                       # parcours à la souris simulée
```

Touches de debug : F1 aventurier, F2 vague, F3 +500 or, F4 Héros de Renom. TAB : vue d'ensemble des aventuriers. `G.anim(dur, fn, done, node)` remplace `anim()` (passer `node` si la cible peut être libérée) ; `G.later(delay, fn)` remplace `setTimeout`.

## Règles de jeu clés

- Défaite : uniquement quand la dernière taverne est détruite (on peut en bâtir plusieurs).
- Tous les bâtiments sauf taverne, maison, muraille, porte et place des bagarres ont besoin d'un employé et d'une route reliée. Drapeau d'activité : vert (au travail), orange (employé absent), rouge (pas d'employé).
- Personne ne marche dans l'herbe : héros, habitants et gardes restent sur les routes, la place des bagarres et les chemins hors de la ville (grille `Nav.WALK`). Exceptions : poursuite d'un ennemi (`FREE`), monstres, ennemis (`BREACH`). La porte d'un bâtiment est sa case de route reliée (`G.road_door`).
- Routes : tronçons de 2×2 cases alignés sur une grille de 4 unités ; la route principale fait 2 cases de large. On peut paver avant la première taverne.
- Taverne : 6 places en terrasse ; auberge : 10. Bière locale : stock global (1000 au départ), 1 par chope ; champ d'orge → brasserie (1 orge = 6 bières).
- Nourriture : stock global ; une ferme produit 10 par cycle de 30 s, chaque aventurier mange 1 par cycle.
- Guilde : les solitaires paient 8 or pour former une compagnie. Place des bagarres (5×5) : les groupes rivaux s'y battent.
- Maisons : 4 places, +2 par niveau (clic sur la maison, jusqu'au niveau 4).
- Races : humain 40 %, les 60 % restants partagés entre les 9 autres. Héros de Renom : 1 %, niveau +5, bourse ×3, paie double, ★ autour du nom.
- Les habitants sont d'anciens aventuriers qui gardent leur profil (`Villager.prof`).

## Exécutable

```
godot --headless --path . --export-release "Linux" "La Grotte Rentable.x86_64"
```

`La Grotte Rentable.sh` lance la version source (Godot requis), `La Grotte Rentable.x86_64` est autonome.

## Conventions

- Graphismes : uniquement de la géométrie générée par code (aucun asset). Utiliser `Gfx.part()` pour avoir le contour cartoon et les ombres.
- Textes flottants et bulles : `Lbl.float_text()` et `say()`. Interface : Controls stylés (parchemin, bois) dans `hud.gd`.
- Après chaque changement : lancer `--autotest` en headless et vérifier qu'aucune `SCRIPT ERROR` n'apparaît.
