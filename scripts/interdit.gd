class_name Interdit
## Barrières « défense aux héros » en jeu : là où une route des employés arrive de front sur une route des héros,
## une barrière levante rayée bleu et blanc (`_barriere`), posée et retirée à chaque recalcul des réseaux
## (`refresh`, appelé par `G.compute_net`) ; elle se lève au passage d'un feu follet ou d'un héros escorté (`update`).
##
## Planche « défense aux héros » (barrière retenue) : là où une route des employés touche une route des héros, un petit objet dit
## que les héros n'ont rien à faire plus loin. Cinq propositions (`STYLES`), posées sur une scène
## dédiée (`stage` : route des héros en L, routes des employés qui y arrivent de front, des deux côtés et au bout) :
## --shot=img.png --nohud --seed=0 --interdit=1..5 --cam=31,21.6,5.2 --yaw=180 --shotat=22   (vue d'ensemble : --cam=31,19,12)
## planche publiée dans rendus-da/interdit/
## 1 chaine : deux bornes coiffées d'une flamme de follet, chaîne tendue entre elles
## 2 panneau : disque d'interdiction, casque à cimier de héros barré de rouge, sur un piquet
## 3 barriere : barrière levante rayée bleu et blanc, abaissée à hauteur de héros, contrepoids
## 4 arche : arche basse de feu follet, trop petite pour un héros, lanterne bleue à la clé
## 5 tablier : poteau d'où pend un tablier (l'emblème des follets) et une pancarte « Personnel »

const STYLES := ["chaine", "panneau", "barriere", "arche", "tablier"]
const WOOD := 0x8a5a2a
const STONE := 0xb8ad98
const IRON := 0x3c3a40
const RED := 0xc8322a
const BLUE := 0x3fa8e8
const WISP := Color(0.55, 0.85, 1.6)
## barrières en jeu : case des employés -> {g, arm, p, up}
static var bars := {}
static var root: Node3D
static var off := false
static var tick := 0.0
## levée : distance de détection, angle de la lisse levée, vitesse
const LIFT_R := 2.4
const LIFT_UP := -1.35
const LIFT_SPD := 4.0
const DIRS := [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]

## Pose les barrières qui manquent, retire celles dont la jonction a disparu.
static func refresh() -> void:
	if off or G.world == null:
		return
	if root == null or not is_instance_valid(root):
		root = Node3D.new()
		root.name = "Barrieres"
		G.world.add_child(root)
		bars = {}
	var want := {}
	for j in junctions():
		var k := G.rkey(j[0])
		if not want.has(k) and not G.BRIDGES.has(k):
			want[k] = j
	for k in bars.keys():
		if not want.has(k) or bars[k].d != want[k][1]:
			bars[k].g.queue_free()
			bars.erase(k)
	for k in want:
		if bars.has(k):
			continue
		var c: Vector3 = want[k][0]
		var d: Vector3 = want[k][1]
		var g := make("barriere")
		g.position = c + d * 0.72 + Vector3(0, U.height_at(c.x, c.z) + 0.03, 0)
		g.rotation.y = atan2(d.x, d.z)
		root.add_child(g)
		var arm: Node3D = g.get_meta("arm")
		bars[k] = {"g": g, "arm": arm, "d": d, "p": g.position, "up": false, "rest": arm.rotation.z}

## Levée au passage : cibles relues toutes les 0,2 s, lisse animée seulement à l'écran.
static func update(dt: float) -> void:
	if bars.is_empty():
		return
	tick -= dt
	if tick <= 0.0:
		tick = 0.2
		var who := []
		for v in G.vills:
			if v.g != null and v.g.visible:
				who.append(v.g.global_position)
		for a in G.advs:
			if a.state == "escort" or a.state == "released":
				who.append(a.g.global_position)
		for k in bars:
			var b: Dictionary = bars[k]
			var up := false
			for p in who:
				if absf(p.x - b.p.x) < LIFT_R and absf(p.z - b.p.z) < LIFT_R:
					up = true
					break
			b.up = up
	for k in bars:
		var b: Dictionary = bars[k]
		var goal: float = LIFT_UP if b.up else b.rest
		var arm: Node3D = b.arm
		if absf(arm.rotation.z - goal) > 0.001 and G.seen(b.p, 2.0):
			arm.rotation.z = move_toward(arm.rotation.z, goal, LIFT_SPD * dt)
		elif absf(arm.rotation.z - goal) > 0.001:
			arm.rotation.z = goal

## Jonctions : [case de la route des employés, direction vers la route des héros voisine]
static func junctions() -> Array:
	var out := []
	for k in G.SROADS:
		var xz: PackedStringArray = k.split(",")
		var c := Vector3(float(xz[0]), 0, float(xz[1]))
		for d in DIRS:
			var h := G.rkey(c + d)
			# seulement de front : la route des employés arrive droit sur la route des héros (pas côte à côte)
			if (G.ROADS.has(h) or G.RAMPS.has(h)) and _head_on(c, d):
				out.append([c, d.normalized()])
	return out

## La route des employés vient de l'autre côté (ou s'arrête là) : c'est un passage, pas une simple bordure.
static func _head_on(c: Vector3, d: Vector3) -> bool:
	if G.SROADS.has(G.rkey(c - d)):
		return true
	for e in DIRS:
		if e != d and G.SROADS.has(G.rkey(c + e)):
			return false
	return true

## Scène de la planche (carte classique, au sud de la route principale, à l'écart des terres fertiles) :
## route des héros en L depuis la route principale, routes des employés qui s'y branchent des deux côtés et au bout.
static func stage(spec: String) -> void:
	# la planche pose ses propres objets : pas de barrières automatiques
	off = true
	if root != null and is_instance_valid(root):
		root.queue_free()
	bars = {}
	for b in G.buildings.duplicate():
		if b.pos.x > 8 and b.pos.x < 50 and b.pos.z > 4 and b.pos.z < 34:
			b.remove()
	# terrain net : ni route (sauf la principale), ni route des employés, ni arbre
	for k in G.ROADS.keys() + G.SROADS.keys():
		var xz: PackedStringArray = k.split(",")
		var c := Vector3(float(xz[0]), 0, float(xz[1]))
		if not _in(c):
			continue
		if G.SROADS.has(k):
			G.remove_staff_road(c)
		elif not G.ROADS[k].main:
			G.remove_road(c)
	G.world.clear_flora(10, 5, 48, 32)
	for z in range(5, 23, 2):
		G.place_road(Vector3(21, 0, z), false)
	for x in range(23, 39, 2):
		G.place_road(Vector3(x, 0, 21), false)
	G.compute_net()
	for c in [Vector3(25, 0, 19), Vector3(25, 0, 17), Vector3(31, 0, 23), Vector3(31, 0, 25), Vector3(39, 0, 21), Vector3(41, 0, 21),
			Vector3(35, 0, 19), Vector3(35, 0, 17), Vector3(37, 0, 17)]:
		G.add_staff_road(c)
	mark_all(spec, true)
	# repères d'échelle : un héros sur sa route, un follet sur la sienne
	VLook._hero("guerrier", Vector3(28.4, 0, 21.3), -PI * 0.4)
	VLook._hero("ranger", Vector3(34.2, 0, 20.7), PI * 0.6)
	VLook._place(VLook.follet("transport"), Vector3(31, 0, 24.6), PI)
	VLook._place(VLook.follet("forgeron"), Vector3(25, 0, 17.2), 0.3)

static func _in(c: Vector3) -> bool:
	return c.x > 10 and c.x < 48 and c.z > 4 and c.z < 32

## Pose un objet du style à chaque jonction de la ville.
static func mark_all(spec: String, here := false) -> void:
	var st: String = STYLES[clampi(int(spec) - 1, 0, STYLES.size() - 1)] if spec.is_valid_int() else spec
	var js := junctions()
	print("[interdit] %s : %d jonctions" % [st, js.size()])
	for j in js:
		if here and not _in(j[0]):
			continue
		var g := make(st)
		var c: Vector3 = j[0]
		var d: Vector3 = j[1]
		# sur la case des employés, contre le bord qui touche la route des héros, face aux héros (+z local)
		g.position = c + d * 0.72 + Vector3(0, 0.03, 0)
		g.rotation.y = atan2(d.x, d.z)
		G.world.add_child(g)

static func make(st: String) -> Node3D:
	var g := Node3D.new()
	match st:
		"chaine": _chaine(g)
		"panneau": _panneau(g)
		"barriere": _barriere(g)
		"arche": _arche(g)
		"tablier": _tablier(g)
	return g

## petite flamme de feu follet (cœur blanc, halo bleu)
static func _wisp(p: Node3D, x: float, y: float, z: float, s: float = 1.0) -> void:
	Gfx.part(p, Gfx.sph(0.11 * s, 10), 0, x, y, z, {"mat": Gfx.glow(WISP), "cast": false})
	var tip := Gfx.part(p, Gfx.cone(0.08 * s, 0.2 * s, 10), 0, x, y + 0.13 * s, z, {"mat": Gfx.glow(WISP), "cast": false})
	tip.rotation.z = 0.15
	Gfx.part(p, Gfx.sph(0.05 * s, 8), 0, x, y + 0.01, z + 0.06 * s, {"mat": Gfx.glow(Color(1.6, 1.7, 1.8)), "cast": false})

## 1. Deux bornes de pierre et une chaîne qui pend entre elles
static func _chaine(g: Node3D) -> void:
	for sx in [-0.78, 0.78]:
		Gfx.part(g, Gfx.cyl(0.13, 0.17, 0.6), STONE, sx, 0.3, 0)
		Gfx.part(g, Gfx.cyl(0.16, 0.16, 0.06), STONE, sx, 0.62, 0)
		Gfx.part(g, Gfx.cyl(0.07, 0.1, 0.06), BLUE, sx, 0.68, 0, {"outline": false})
		_wisp(g, sx, 0.8, 0)
	# maillons le long d'une chaînette
	var n := 13
	for i in n:
		var u := float(i) / (n - 1)
		var x := lerpf(-0.7, 0.7, u)
		var y := 0.5 - 0.18 * (1.0 - pow(2.0 * u - 1.0, 2))
		var m := Gfx.part(g, Gfx.arc_mesh(0.055, 0.018, TAU, 10, 5), IRON, x, y, 0, {"outline": false, "cast": false})
		m.rotation.y = PI / 2 if i % 2 == 0 else 0.0
		m.rotation.z = (u - 0.5) * 0.6
	# plaque bleue suspendue au milieu
	var pl := Gfx.part(g, Gfx.box(0.34, 0.2, 0.03), BLUE, 0, 0.18, 0.02)
	pl.rotation.z = 0.04
	Gfx.part(g, Gfx.box(0.22, 0.035, 0.01), 0xf2ead2, 0, 0.2, 0.04, {"outline": false})

## 2. Disque d'interdiction : casque de héros barré, sur un piquet de bois au bord de la case
static func _panneau(g: Node3D) -> void:
	var s := Node3D.new()
	s.position = Vector3(0.7, 0, 0)
	g.add_child(s)
	Gfx.part(s, Gfx.box(0.09, 1.25, 0.09), WOOD, 0, 0.62, -0.05)
	var y := 1.3
	var disc := Gfx.part(s, Gfx.cyl(0.3, 0.3, 0.04, 24), 0xf6efe0, 0, y, 0)
	disc.rotation.x = PI / 2
	var ring := Gfx.part(s, Gfx.arc_mesh(0.3, 0.045, TAU, 28, 6), RED, 0, y, 0.01)
	# casque à cimier de héros, de face
	var hm := Gfx.part(s, Gfx.hemi(0.16, 14), 0x9aa0a8, 0, y - 0.08, 0.03, {"outline": false})
	hm.scale = Vector3(1.0, 1.15, 0.2)
	Gfx.part(s, Gfx.box(0.2, 0.035, 0.02), 0x4a4e56, 0, y - 0.02, 0.06, {"outline": false})
	Gfx.part(s, Gfx.box(0.035, 0.12, 0.02), 0x4a4e56, 0, y - 0.07, 0.06, {"outline": false})
	Gfx.part(s, Gfx.box(0.05, 0.12, 0.02), RED, 0, y + 0.14, 0.04, {"outline": false})
	var bar := Gfx.part(s, Gfx.box(0.56, 0.07, 0.02), RED, 0, y, 0.05, {"outline": false})
	bar.rotation.z = -PI / 4
	# un ruban bleu noué au piquet (couleur des transporteurs)
	Gfx.part(s, Gfx.box(0.12, 0.08, 0.12), BLUE, 0, 0.85, -0.05, {"outline": false})

## 3. Barrière levante rayée, abaissée en travers de la case
static func _barriere(g: Node3D) -> void:
	# poteau et contrepoids à droite, lisse qui part vers la gauche, fourche d'appui à gauche
	Gfx.part(g, Gfx.box(0.16, 0.8, 0.16), WOOD, 0.8, 0.4, 0)
	Gfx.part(g, Gfx.box(0.22, 0.06, 0.22), WOOD, 0.8, 0.82, 0)
	_wisp(g, 0.8, 0.98, 0, 0.8)
	var arm := Node3D.new()
	arm.position = Vector3(0.8, 0.66, 0.11)
	arm.rotation.z = 0.06
	g.add_child(arm)
	g.set_meta("arm", arm)
	var seg := 8
	for i in seg:
		var x := -0.2 * i - 0.1
		Gfx.part(arm, Gfx.box(0.2, 0.08, 0.07), BLUE if i % 2 == 0 else 0xf6efe0, x, 0, 0, {"outline": i == 0})
	Gfx.part(arm, Gfx.box(0.24, 0.18, 0.16), STONE, 0.22, 0, 0)
	# petit écriteau pendu à la lisse
	var tag := Gfx.part(arm, Gfx.box(0.18, 0.18, 0.02), RED, -0.8, -0.14, 0.04, {"outline": false})
	tag.rotation.z = PI / 4
	Gfx.part(arm, Gfx.box(0.16, 0.04, 0.01), 0xf6efe0, -0.8, -0.14, 0.055, {"outline": false})
	# fourche d'appui
	Gfx.part(g, Gfx.box(0.07, 0.6, 0.07), WOOD, -0.85, 0.3, 0.11)
	Gfx.part(g, Gfx.box(0.2, 0.05, 0.07), WOOD, -0.85, 0.6, 0.11)

## 4. Arche basse du personnel : assez haute pour un follet, pas pour un héros
static func _arche(g: Node3D) -> void:
	var r := 0.5
	for sx in [-r, r]:
		Gfx.part(g, Gfx.box(0.18, 0.55, 0.22), STONE, sx, 0.275, 0)
	var arc := Gfx.part(g, Gfx.arc_mesh(r, 0.1, PI, 16, 6), STONE, 0, 0.55, 0)
	arc.scale = Vector3(1, 0.8, 2.0)
	# claveau bleu et lanterne à feu follet
	Gfx.part(g, Gfx.box(0.16, 0.18, 0.24), BLUE, 0, 0.55 + r * 0.8, 0)
	Gfx.part(g, Gfx.box(0.02, 0.14, 0.02), IRON, 0, 0.42 + r * 0.8, 0.0, {"outline": false})
	Gfx.part(g, Gfx.cyl(0.07, 0.07, 0.02), IRON, 0, 0.34 + r * 0.8, 0)
	_wisp(g, 0, 0.18 + r * 0.8, 0, 0.7)
	# écriteau « hauteur maximale » : une barre au-dessus d'un petit follet
	var plate := Gfx.part(g, Gfx.box(0.36, 0.22, 0.03), 0xf6efe0, 0.88, 0.45, 0.06)
	plate.rotation.y = -0.3
	Gfx.part(g, Gfx.box(0.04, 0.45, 0.04), WOOD, 0.88, 0.22, 0.0)
	var bar := Gfx.part(plate, Gfx.box(0.28, 0.03, 0.01), RED, 0, 0.06, 0.02, {"outline": false})
	Gfx.part(plate, Gfx.sph(0.04, 8), 0, 0, -0.03, 0.02, {"mat": Gfx.glow(WISP), "cast": false})
	bar.position.y = 0.05

## 5. Poteau au tablier : l'emblème des follets, avec une pancarte « Personnel »
static func _tablier(g: Node3D) -> void:
	var s := Node3D.new()
	s.position = Vector3(0.72, 0, 0)
	g.add_child(s)
	Gfx.part(s, Gfx.box(0.1, 1.4, 0.1), WOOD, 0, 0.7, 0)
	# potence vers le milieu de la case
	Gfx.part(s, Gfx.box(0.62, 0.07, 0.07), WOOD, -0.3, 1.34, 0)
	var br := Gfx.part(s, Gfx.box(0.3, 0.05, 0.05), WOOD, -0.11, 1.22, 0)
	br.rotation.z = -PI / 4
	# tablier pendu à la potence (bavette, ceinture, poche)
	var ap := Node3D.new()
	ap.position = Vector3(-0.42, 1.3, 0)
	ap.rotation.z = 0.05
	ap.scale = Vector3.ONE * 1.4
	s.add_child(ap)
	Gfx.part(ap, Gfx.box(0.01, 0.06, 0.01), IRON, -0.08, -0.03, 0, {"outline": false})
	Gfx.part(ap, Gfx.box(0.01, 0.06, 0.01), IRON, 0.08, -0.03, 0, {"outline": false})
	Gfx.part(ap, Gfx.box(0.2, 0.16, 0.03), BLUE, 0, -0.14, 0)
	Gfx.part(ap, Gfx.box(0.32, 0.04, 0.035), 0xf6efe0, 0, -0.23, 0, {"outline": false})
	Gfx.part(ap, Gfx.box(0.28, 0.32, 0.03), BLUE, 0, -0.41, 0)
	Gfx.part(ap, Gfx.box(0.14, 0.09, 0.01), 0x2c7ab8, 0, -0.42, 0.02, {"outline": false})
	# pancarte clouée au poteau
	Gfx.sign_board(s, "Personnel", 0.78, 0.24, 0, 0.8, 0.08, 0.0, "#3f8fc8")
	_wisp(s, 0, 1.5, 0, 0.7)
