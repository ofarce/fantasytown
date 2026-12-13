# La Grotte Rentable — notes pour Claude Code

Jeu de gestion en 3D isométrique (three.js) : on bâtit une ville marchande à côté d'une grotte à monstres pour soutirer leur or aux aventuriers. Ton décalé et fun. Tout le texte du jeu est en français.

## Structure

- `index.html` : le jeu entier, en un seul fichier (HTML + CSS + un module JS). Pas de build.
- three.js **0.160.0** est chargé depuis jsDelivr via une `importmap` (addons : EffectComposer, UnrealBloomPass, OutputPass, ShaderPass, CSS2DRenderer, BufferGeometryUtils).
- Polices Google : Grenze Gotisch (titres) et Nunito (interface).

## Lancer

Servir le dossier en HTTP, puis ouvrir http://localhost:8000 :

```
python3 -m http.server 8000
```

## Plan du script (sections `// =====` dans index.html)

| Section | Contenu |
| --- | --- |
| utilitaires | `rnd`, `pick`, `clamp`, `V()`, bruit `fbm` |
| rendu | renderer, caméra orthographique iso, lumières, post-traitement (bloom, étalonnage) |
| matériaux & formes | `mat()` (toon + cache), contour par coque inversée (`outlineMat`), `part()`, `signBoard()`, `label()` (CSS2D) |
| petits systèmes | `anim()`, `floatText()`, `puff()`, pièces, fumée, étincelles, sons synthétiques `sfx()` |
| monde | terrain, étang, végétation instanciée (herbe animée par le vent), nuages (ombres seules) |
| données du jeu | `B` (bâtiments), `WEAPONS`, `SHIELDS`, `STOCK`, `CHAINS`, `RACES`, `CLASSES`, état global `G` |
| personnages | `makeChar()`, `walkAnim()`, `makeHorse()` |
| navigation | grille 128×128 (cases de 2 unités), A* avec `OCC` (bâtiments), `STATIC` (étang, grotte), `RG` (routes) ; `moveTo()` / `navStep()` (mode « brèche » pour les ennemis) |
| bâtiments | `makeBuilding(id)`, `iconSVG(id)`, classe `Building` (stocks, employé, production, `remove()`) |
| transporteurs | classe `Villager` (habitants : emploi, logement, sommeil, livraisons) ; `assignJobs()`, `assignHomes()`, `vacancies()` |
| la grotte | objet `cave` (étages, XP et niveau, résolution des expéditions), classe `Monster` |
| aventuriers | classe `Adventurer` (races, classes, équipement, cheval, besoins), classe `Party` (groupes) |
| saynètes | `SCENES`, `stepScenes()` |
| bagarres | `stepBrawls()` (groupes rivaux) |
| ennemis, gardes, héraut | `Enemy`, `Guard`, héraut des vagues |
| règles du jeu | `addGold`, `spend`, vagues (`announceWave`, `spawnWave`, `waveWon`), classes débloquées, game over |
| routes | `placeRoad`, `paveMain`, réseau `computeNet()` / `linked()` (un bâtiment doit toucher une route reliée à la route principale) |
| construction & sélection | modes de construction, peinture (route, muraille, démolir), `canPlace`, `tryPlace`, pierre |
| entrées / interface / boucle / démarrage | souris, clavier, HUD (HTML), `update()`, `frame()` |

## Règles de jeu clés

- Défaite : uniquement si la taverne est détruite.
- Tous les bâtiments sauf taverne, maison, muraille et porte ont besoin d'un employé (un habitant) et d'une route reliée.
- Les habitants sont d'anciens aventuriers honteux qui s'installent quand un poste est vacant.
- Ressources : minerai → lingots (forge), bois (archerie, temple), pierre (tour, muraille, porte).
- Les bâtiments bloquent le passage (sauf les portes). Les ennemis cassent ce qui les bloque.

## Conventions

- Graphismes : uniquement de la géométrie générée par code (aucun asset). Utiliser `part()` pour avoir le contour cartoon et les ombres.
- Textes flottants et bulles : `floatText()` et `say()`. Interface : éléments HTML stylés (parchemin, bois).
- Une console de test est exposée dans `window.__api` et `window.__G` (placer un bâtiment, faire apparaître des héros, forcer une vague…).
- Tester dans un navigateur : ouvrir la console, vérifier qu'aucune erreur n'apparaît, accélérer avec les boutons x2 et x3.
