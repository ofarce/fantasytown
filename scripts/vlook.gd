class_name VLook
## Prototypes d'apparence des villageois, pour les distinguer des héros : les feux follets ont été retenus (voir Follet) ;
## six familles de silhouettes, quatre métiers chacune. Planche :
## --shot=img.png --nohud --seed=0 --villageois=follet --cam=-115,-115,5      (de près, deux héros en repère)
## --shot=img.png --nohud --seed=0 --villageois=follet,foule --cam=-115,-115,13  (mêlés à des héros, distance de jeu)
## --villageois=metiers --cam=-115,-115,8 : coiffes de tous les métiers, moral en baisse, héros reconvertis
## --villageois=charge --cam=-115,-115,6 : chargements portés et pancartes de la fronde

const AT := Vector3(-115, 0, -115)
const KINDS := ["actuel", "trapu", "follet", "objet", "champignon", "taupe", "epouvantail"]
const JOBS := ["mine", "forgeron", "auberge", "transport"]
## teinte de métier : flamme, chapeau de champignon, foulard…
const TINT := {"mine": 0x3fa8e8, "forgeron": 0xf0602a, "auberge": 0xf2c23a, "transport": 0x5cc05a}
const WOOD := 0x8a5a2a
const LINEN := 0xe6d8b8

static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	var kind := spec.get_slice(",", 0)
	var right := Vector3(1, 0, -1).normalized()
	var near := Vector3(1, 0, 1).normalized()
	Gfx.part(G.world, Gfx.box(160, 0.1, 160), Color("#5f8a34"), AT.x, -0.05, AT.z, {"tex": "grass"})
	if spec == "metiers":
		# tous les métiers, puis moral en baisse (80, 35, 10 %) et héros reconvertis
		var ids := Follet.JOBS.keys() + ["puits"]
		for i in ids.size():
			_place(follet(ids[i]), AT + right * (i % 8 - 3.5) * 1.35 + near * (i / 8 - 1.5) * 1.9, PI / 4)
		# rangée suivante, après le dernier métier
		var row := near * (ceili(ids.size() / 8.0) - 1.5) * 1.9
		for i in 3:
			_place(follet("auberge", [80.0, 35.0, 10.0][i]), AT + right * (i - 2.5 + 0.0) * 1.35 + row, PI / 4)
		for i in 4:
			_place(follet("", 80.0, ["seau", "cornes", "plume", "calotte"][i]), AT + right * (i + 0.5) * 1.35 + row, PI / 4)
	elif spec == "charge":
		# habitants du jeu : chaque chargement porté, puis deux frondeurs et leur pancarte
		var kinds := ["ore", "orge", "wood", "plank", "mandra", "ess", "wax", "candle", "ing", "", ""]
		for i in kinds.size():
			var v := Villager.new("Témoin", 0, AT + right * (i % 6 - 2.5) * 1.5 + near * (i / 6 * 2.4 - 1.2))
			v.g.rotation.y = PI / 4 - 0.3
			if kinds[i] == "":
				v.join_fronde(v.g.position)
			else:
				v.carry = 3
				v.kind = kinds[i]
				v.show_load()
			for k in 60:
				Follet.anim(v.c, k * 0.05, 0.05, kinds[i] != "", 80.0, false, v.carry > 0)
	elif spec.ends_with(",foule"):
		seed(7)
		var road := Gfx.part(G.world, Gfx.box(60, 0.04, 9), Color("#a5814f"), AT.x, 0.0, AT.z, {"outline": false, "tex": "dirt"})
		road.rotation.y = PI / 4
		var n := 0
		for row in 4:
			for col in 7:
				var p := AT + right * ((col - 3) * 2.3 + U.rnd(-0.4, 0.4) + (row % 2) * 0.9) + near * ((row - 1.5) * 2.1 + U.rnd(-0.3, 0.3))
				var ry := U.rnd(-PI, PI)
				if (col + row * 2) % 3 == 0:
					_place(make(kind, JOBS[n % 4]), p, ry)
					n += 1
				else:
					_hero(["apprenti", "guerrier", "apprenti", "ranger", "magicien", "clerc"][(col + row * 3) % 6], p, ry)
	else:
		for i in 4:
			_place(make(kind, JOBS[i]), AT + right * (i - 2.5) * 1.5, PI / 4 - 0.25)
		_hero("apprenti", AT + right * 2.4, PI / 4 - 0.25)
		_hero("guerrier", AT + right * 3.9, PI / 4 - 0.25)
	print("[planche] villageois : ", spec)

static func _place(m: Node3D, p: Vector3, ry: float) -> void:
	G.world.add_child(m)
	m.position = p
	m.rotation.y = ry

static func _hero(cls: String, p: Vector3, ry: float) -> void:
	G.force_race = "humain"
	G.force_mount = false
	var h := Adventurer.new(1, 10, p, cls)
	G.force_race = null
	G.force_mount = null
	h.entered = true
	h.g.rotation.y = ry
	var w: String = {"guerrier": "epee", "ranger": "arc", "magicien": "baton", "clerc": "noueux"}.get(cls, "")
	if w != "":
		h.wep = {"id": w, "tier": 0}
		h.rebuild_equip()

static func make(kind: String, job: String) -> Node3D:
	var m := Node3D.new()
	match kind:
		"actuel": _actuel(m)
		"trapu": _trapu(m, job)
		"follet": m.add_child(follet("" if job == "transport" else job))
		"objet": _objet(m, job)
		"champignon": _champignon(m, job)
		"taupe": _taupe(m, job)
		"epouvantail": _epouvantail(m, job)
	return m

## ----------------------------------------------------------------- pièces communes
## Pièce à la matière unie (tissu, peau, pelage) : sans elle la teinte choisirait brique, bois ou feuillage.
static func _soft(p: Node3D, mesh: Mesh, color, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	o["tex"] = "paint"
	return Gfx.part(p, mesh, color, x, y, z, o)

static func _pivot(p: Node3D, x: float, y: float, z: float, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation = rot
	p.add_child(n)
	return n

static func _eyes(p: Node3D, y: float, z: float, dx: float, r: float, white := false) -> void:
	for sx in [-1.0, 1.0]:
		var zz := z
		if white:
			Gfx.part(p, Gfx.sph(r * 1.7, 12), 0xffffff, sx * dx, y, z, {"outline": false, "cast": false})
			zz = z + r * 1.1
		Gfx.part(p, Gfx.sph(r, 10), 0x161010, sx * dx, y, zz, {"outline": false, "cast": false})
		Gfx.part(p, Gfx.sph(r * 0.35, 6), 0xffffff, sx * dx + r * 0.35, y + r * 0.45, zz + r * 0.8, {"outline": false, "cast": false})

## Coiffe de métier posée à la hauteur y sur une tête de rayon r.
static func _hat(p: Node3D, job: String, y: float, r: float, tilt := 0.0) -> void:
	Follet.hat(_pivot(p, 0, y, 0, Vector3(tilt, 0, 0)), {"mine": "bougie", "forgeron": "foulard", "auberge": "toque", "transport": "casquette"}[job], r)

## Outil de métier tenu en (x, y, z).
static func _tool(p: Node3D, job: String, x: float, y: float, z: float) -> void:
	var t := _pivot(p, x, y, z)
	match job:
		"mine":
			Gfx.part(t, Gfx.cyl(0.035, 0.035, 0.95, 6), WOOD, 0, 0.1, 0)
			for sx in [-1.0, 1.0]:
				Gfx.part(t, Gfx.cone(0.06, 0.36, 6), 0x9aa0aa, 0, 0.5, sx * 0.16).rotation.x = sx * 1.85
		"forgeron":
			Gfx.part(t, Gfx.cyl(0.035, 0.035, 0.7, 6), WOOD, 0, 0.12, 0)
			Gfx.part(t, Gfx.box(0.2, 0.2, 0.4), 0x6a707c, 0, 0.5, 0)
		"auberge":
			Gfx.part(t, Gfx.cyl(0.13, 0.12, 0.28, 12), 0xc07a2a, 0, 0.1, 0.06)
			Gfx.part(t, Gfx.sph(0.12, 10), 0xfffaf0, 0, 0.26, 0.06).scale.y = 0.6
			Gfx.part(t, Gfx.box(0.04, 0.18, 0.12), 0x7a4a1a, 0.15, 0.1, 0.06)

## Caisse ficelée ou hotte, centrée en (0, y, z).
static func _crate(p: Node3D, y: float, z: float, s: float) -> void:
	Gfx.part(p, Gfx.box(s, s * 0.8, s * 0.8), 0xb07a40, 0, y, z, {"tex": "wood"})
	for k in [-0.3, 0.3]:
		Gfx.part(p, Gfx.box(s * 1.04, s * 0.1, s * 0.84), 0x6a4426, 0, y + k * s, z, {"outline": false})

## ----------------------------------------------------------------- 0. repère : l'habitant d'aujourd'hui
static func _actuel(m: Node3D) -> void:
	var c := Chars.make_char(U.pick(D.TUNICS), U.pick(D.RACES.humain.skin), 0.95)
	m.add_child(c.g)
	var hat := Gfx.part(c.b, Gfx.cyl(0.5, 0.5, 0.05, 16), 0xe0c070, 0, 1.38, 0)
	Gfx.part(hat, Gfx.cyl(0.24, 0.3, 0.24, 14), 0xe0c070, 0, 0.13, 0)
	Gfx.part(hat, Gfx.cyl(0.305, 0.305, 0.06, 14), 0xc84a3a, 0, 0.05, 0, {"outline": false})
	Gfx.part(c.b, Gfx.box(0.42, 0.42, 0.06), 0xf3ead6, 0, 0.5, 0.29, {"outline": false})

## ----------------------------------------------------------------- 1. trapus : humains ronds, lin écru, coiffe de métier
static func _trapu(m: Node3D, job: String) -> void:
	var skin: int = U.pick(D.RACES.humain.skin)
	var cloth: int = {"mine": 0x8f8778, "forgeron": 0x7a6a5a, "auberge": 0xcdbb95, "transport": 0xa89878}[job]
	var apron: int = {"mine": 0x5f5648, "forgeron": 0x5a3a24, "auberge": 0xf6efdf, "transport": 0xb08a52}[job]
	for sx in [-1.0, 1.0]:
		_soft(m, Gfx.cyl(0.12, 0.12, 0.18, 10), 0x5a4a38, sx * 0.17, 0.12, 0)
		_soft(m, Gfx.sph(0.15, 10), 0x7a5228, sx * 0.17, 0.07, 0.07).scale = Vector3(1, 0.6, 1.4)
	_soft(m, Gfx.sph(0.46, 20), cloth, 0, 0.5, 0).scale = Vector3(1, 0.86, 0.95)
	# tablier enveloppant, bavette, noeud dans le dos
	_soft(m, Gfx.cyl(0.46, 0.5, 0.32, 18), apron, 0, 0.36, 0.015)
	_soft(m, Gfx.sph(0.46, 20), apron, 0, 0.52, 0.045).scale = Vector3(0.62, 0.86, 0.95)
	for sx in [-1.0, 1.0]:
		_soft(m, Gfx.sph(0.12, 8), apron, sx * 0.12, 0.55, -0.48).scale = Vector3(1.2, 0.8, 0.5)
		var a := _pivot(m, sx * 0.43, 0.68, 0.04, Vector3(-0.5, 0, sx * 0.45))
		_soft(a, Gfx.cyl(0.1, 0.12, 0.28, 10), cloth, 0, -0.1, 0)
		_soft(a, Gfx.sph(0.12, 10), skin, 0, -0.28, 0)
	# tête large posée sur le ventre, gros nez
	_soft(m, Gfx.sph(0.33, 18), skin, 0, 1.02, 0.02).scale = Vector3(1.12, 0.92, 1)
	_eyes(m, 1.07, 0.33, 0.12, 0.045)
	_soft(m, Gfx.sph(0.095, 10), 0xf09a80, 0, 0.98, 0.37)
	if job != "auberge":
		_soft(m, Gfx.sph(0.12, 10), 0x6a4426, 0, 0.88, 0.32, {"outline": false}).scale = Vector3(1.7, 0.45, 0.6)
	_hat(m, job, 1.23, 0.31, -0.22)
	if job == "transport":
		_crate(m, 0.82, -0.56, 0.6)
	else:
		_tool(m, job, 0.56, 0.45, 0.2)

## ----------------------------------------------------------------- 2. feux follets : piste retenue, modèle du jeu (Follet)
static func follet(job: String, morale: float = 80.0, keep: String = "", loaded := false) -> Node3D:
	var c := Follet.make(job)
	if keep != "":
		Follet.dress(c, job, keep)
	for i in 60:
		Follet.anim(c, i * 0.05, 0.05, false, morale, false, loaded)
	return c.g

## ----------------------------------------------------------------- 3. objets enchantés : l'outil du métier fait le travail
static func _feet(m: Node3D, dx: float, col: int) -> void:
	for sx in [-1.0, 1.0]:
		Gfx.part(m, Gfx.cyl(0.05, 0.05, 0.2, 8), 0x3a2a1e, sx * dx, 0.15, 0)
		Gfx.part(m, Gfx.sph(0.13, 10), col, sx * dx, 0.07, 0.06).scale = Vector3(1, 0.6, 1.5)

static func _gloves(m: Node3D, dx: float, y: float) -> void:
	for sx in [-1.0, 1.0]:
		Gfx.part(m, Gfx.sph(0.12, 10), 0xfffaf0, sx * dx, y, 0.16)

static func _objet(m: Node3D, job: String) -> void:
	match job:
		"mine":
			# lanterne
			_feet(m, 0.15, 0x5a3a1e)
			_gloves(m, 0.5, 0.55)
			Gfx.part(m, Gfx.cyl(0.36, 0.4, 0.12, 8), 0x4a4e58, 0, 0.3, 0)
			Gfx.part(m, Gfx.cyl(0.28, 0.28, 0.5, 12), 0, 0, 0.6, 0, {"mat": Gfx.mat(0xffd070, {"em": 0xffa030, "emi": 0.9})})
			for i in 4:
				var a := i * PI / 2 + PI / 4
				Gfx.part(m, Gfx.cyl(0.03, 0.03, 0.52, 6), 0x4a4e58, cos(a) * 0.32, 0.6, sin(a) * 0.32)
			Gfx.part(m, Gfx.cyl(0.14, 0.42, 0.22, 8), 0x4a4e58, 0, 0.95, 0)
			Gfx.part(m, Gfx.arc_mesh(0.16, 0.03, PI), 0x8a8f9a, 0, 1.06, 0)
			_eyes(m, 0.64, 0.27, 0.1, 0.05, true)
			_tool(m, job, 0.5, 0.5, 0.18)
		"forgeron":
			# enclume
			_feet(m, 0.17, 0x8a3a1e)
			_gloves(m, 0.56, 0.6)
			Gfx.part(m, Gfx.box(0.6, 0.14, 0.42), 0x565c68, 0, 0.3, 0)
			Gfx.part(m, Gfx.box(0.36, 0.24, 0.3), 0x565c68, 0, 0.46, 0)
			Gfx.part(m, Gfx.box(0.72, 0.32, 0.44), 0x6a707c, 0, 0.72, 0)
			Gfx.part(m, Gfx.cone(0.15, 0.42, 10), 0x6a707c, -0.55, 0.77, 0).rotation.z = PI / 2
			Gfx.part(m, Gfx.box(0.2, 0.06, 0.28), 0, 0.08, 0.91, 0, {"mat": Gfx.glow(Color(2.6, 0.9, 0.25)), "cast": false})
			_eyes(m, 0.74, 0.22, 0.13, 0.055, true)
			_tool(m, job, 0.56, 0.56, 0.18)
		"auberge":
			# tonneau couronné de mousse
			_feet(m, 0.16, 0x5a3a1e)
			_gloves(m, 0.52, 0.55)
			Gfx.part(m, Gfx.cyl(0.4, 0.32, 0.36, 16), 0xa8662c, 0, 0.42, 0, {"tex": "wood"})
			Gfx.part(m, Gfx.cyl(0.32, 0.4, 0.36, 16), 0xa8662c, 0, 0.78, 0, {"tex": "wood"})
			for y in [0.34, 0.86]:
				Gfx.part(m, Gfx.cyl(0.385, 0.385, 0.07, 16), 0x8a8f9a, 0, y, 0)
			for i in 6:
				var a := i * TAU / 6
				Gfx.part(m, Gfx.sph(0.15, 10), 0xfffaf0, cos(a) * 0.2, 1.0, sin(a) * 0.2)
			Gfx.part(m, Gfx.sph(0.2, 10), 0xfffaf0, 0, 1.06, 0)
			_eyes(m, 0.66, 0.39, 0.12, 0.055, true)
			Gfx.part(m, Gfx.cyl(0.04, 0.04, 0.16, 8), 0xe8c040, 0, 0.5, 0.42).rotation.x = PI / 2
			_tool(m, job, 0.52, 0.52, 0.2)
		"transport":
			# coffre qui trottine, couvercle entrouvert sur sa marchandise
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					Gfx.part(m, Gfx.cyl(0.07, 0.06, 0.24, 8), 0x5a3a1e, sx * 0.28, 0.12, sz * 0.18)
			Gfx.part(m, Gfx.box(0.86, 0.46, 0.58), 0xa8662c, 0, 0.46, 0, {"tex": "wood"})
			for sx in [-1.0, 1.0]:
				Gfx.part(m, Gfx.box(0.09, 0.5, 0.62), 0xe0b040, sx * 0.32, 0.46, 0)
			var lid := _pivot(m, 0, 0.7, -0.29, Vector3(-0.55, 0, 0))
			Gfx.part(lid, Gfx.box(0.88, 0.16, 0.6), 0x8a4f20, 0, 0.08, 0.3, {"tex": "wood"})
			for sx in [-1.0, 1.0]:
				Gfx.part(lid, Gfx.box(0.09, 0.2, 0.62), 0xe0b040, sx * 0.32, 0.08, 0.3)
			for i in 4:
				Gfx.part(m, Gfx.sph(0.12, 8), [0xc8402a, 0xe8c040, 0x6fae3e, 0xc8402a][i], -0.24 + i * 0.16, 0.72, 0.1)
			_eyes(m, 0.52, 0.29, 0.14, 0.055, true)

## ----------------------------------------------------------------- 4. champignons : le chapeau dit le métier
static func _champignon(m: Node3D, job: String) -> void:
	var col := U.col(TINT[job]).darkened(0.12)
	for sx in [-1.0, 1.0]:
		_soft(m, Gfx.sph(0.13, 10), 0xd8c49a, sx * 0.15, 0.08, 0.05).scale = Vector3(1, 0.7, 1.3)
		_soft(m, Gfx.sph(0.1, 10), 0xf3e6c8, sx * 0.39, 0.45, 0.14)
	_soft(m, Gfx.cyl(0.27, 0.36, 0.82, 16), 0xf3e6c8, 0, 0.5, 0)
	_soft(m, Gfx.cyl(0.36, 0.37, 0.24, 16), 0xa08458, 0, 0.26, 0.0)
	_eyes(m, 0.66, 0.29, 0.11, 0.055)
	for sx in [-1.0, 1.0]:
		_soft(m, Gfx.sph(0.05, 6), 0xf09a86, sx * 0.2, 0.55, 0.25, {"outline": false, "cast": false})
	# collerette de lamelles, large chapeau, pois
	_soft(m, Gfx.cyl(0.5, 0.26, 0.12, 20), 0xe8d4ac, 0, 0.92, -0.06).rotation.x = -0.3
	var cap := _pivot(m, 0, 0.96, -0.07, Vector3(-0.3, 0, 0.05))
	var flat := job == "transport"
	var dome := _soft(cap, Gfx.hemi(0.54, 22), col, 0, 0, 0)
	dome.scale.y = {"mine": 0.95, "forgeron": 0.72, "auberge": 0.85, "transport": 0.4}[job]
	var dy: float = dome.scale.y
	if not flat:
		for e in [[0.0, 1.35], [0.4, 0.75], [1.7, 0.6], [2.9, 0.8], [4.1, 0.6], [5.3, 0.75]]:
			var d := Vector3(cos(e[0]) * cos(e[1]), sin(e[1]) * dy, sin(e[0]) * cos(e[1])) * 0.53
			_soft(cap, Gfx.sph(0.1, 10), 0xfff4dc, d.x, d.y, d.z, {"outline": false, "cast": false}).scale.y = 0.6
	match job:
		"mine":
			_soft(cap, Gfx.cyl(0.05, 0.06, 0.18, 8), 0xf6ecd0, 0, 0.59, 0)
			Gfx.part(cap, Gfx.sph(0.07, 8), 0, 0, 0.74, 0, {"mat": Gfx.glow(Color(3, 1.8, 0.5)), "cast": false}).scale.y = 1.6
		"transport":
			# chapeau plat : il porte la marchandise sur la tête
			_crate(cap, 0.4, 0, 0.48)
	if job != "transport":
		_tool(m, job, 0.46, 0.4, 0.2)

## ----------------------------------------------------------------- 5. taupes : ventrues, museau rose, grosses pattes
static func _taupe(m: Node3D, job: String) -> void:
	var fur: int = {"mine": 0x6a6078, "forgeron": 0x7a5a48, "auberge": 0x8a7068, "transport": 0x766a5c}[job]
	for sx in [-1.0, 1.0]:
		_soft(m, Gfx.sph(0.15, 10), 0xf0a090, sx * 0.19, 0.07, 0.12).scale = Vector3(1, 0.5, 1.5)
	# corps en poire, sans cou ni épaules
	_soft(m, Gfx.sph(0.46, 20), fur, 0, 0.48, 0)
	_soft(m, Gfx.sph(0.36, 18), fur, 0, 0.86, 0.03)
	_soft(m, Gfx.sph(0.36, 16), 0xb8a494, 0, 0.45, 0.14, {"outline": false})
	# museau pointu, truffe, moustaches, dents
	_soft(m, Gfx.cone(0.2, 0.36, 14), U.col(fur).lightened(0.15), 0, 0.82, 0.42).rotation.x = PI / 2
	_soft(m, Gfx.sph(0.1, 10), 0xff8fa0, 0, 0.83, 0.62)
	_soft(m, Gfx.box(0.1, 0.09, 0.03), 0xffffff, 0, 0.7, 0.44, {"outline": false})
	for sx in [-1.0, 1.0]:
		for k in [-0.25, 0.1]:
			_soft(m, Gfx.box(0.28, 0.015, 0.015), 0xf3ead6, sx * 0.22, 0.8, 0.46, {"outline": false, "cast": false}).rotation.z = sx * k
		# lunettes rondes : elles n'y voient rien
		_soft(m, Gfx.cyl(0.11, 0.11, 0.04, 14), 0xd9a632, sx * 0.13, 0.97, 0.33).rotation.x = PI / 2
		_soft(m, Gfx.cyl(0.08, 0.08, 0.05, 14), 0xcfeaf6, sx * 0.13, 0.97, 0.335, {"outline": false}).rotation.x = PI / 2
		_soft(m, Gfx.sph(0.03, 6), 0x161010, sx * 0.13, 0.97, 0.36, {"outline": false, "cast": false})
		# pattes de terrassier
		_soft(m, Gfx.sph(0.17, 10), 0xf0a090, sx * 0.5, 0.5, 0.2).scale = Vector3(0.8, 1, 0.6)
		for k in 3:
			_soft(m, Gfx.cone(0.035, 0.13, 6), 0xf3ead6, sx * (0.43 + k * 0.07), 0.37, 0.26, {"outline": false}).rotation.x = PI
	# foulard de métier
	_soft(m, Gfx.cyl(0.37, 0.41, 0.1, 18), TINT[job], 0, 0.68, 0.02)
	_hat(m, job, 1.1, 0.28, -0.2)
	if job == "transport":
		_crate(m, 0.75, -0.56, 0.6)
	else:
		_tool(m, job, 0.58, 0.48, 0.24)

## ----------------------------------------------------------------- 6. épouvantails : une seule jambe, bras en croix, paille
static func _epouvantail(m: Node3D, job: String) -> void:
	var rag: int = {"mine": 0x6a7484, "forgeron": 0x8a4a34, "auberge": 0xd8c49a, "transport": 0x6f8450}[job]
	var b := _pivot(m, 0, 0.12, 0, Vector3(0, 0, 0.05))
	Gfx.part(b, Gfx.cyl(0.05, 0.06, 0.8, 8), WOOD, 0, 0.26, 0)
	Gfx.part(b, Gfx.cyl(0.04, 0.04, 1.3, 8), WOOD, 0, 0.98, 0).rotation.z = PI / 2
	# tunique en loques, paille qui dépasse en bas, aux manches et au col
	_soft(b, Gfx.cyl(0.2, 0.33, 0.52, 12), rag, 0, 0.8, 0)
	for i in 10:
		var a := i * TAU / 10
		Gfx.part(b, Gfx.cone(0.06, 0.28, 5), 0xe6c25a, cos(a) * 0.24, 0.5, sin(a) * 0.24).rotation = Vector3(PI - sin(a) * 0.35, 0, cos(a) * 0.35)
	for sx in [-1.0, 1.0]:
		_soft(b, Gfx.cyl(0.14, 0.1, 0.4, 10), rag, sx * 0.36, 0.98, 0).rotation.z = sx * PI / 2
		for k in 4:
			var kk := (k - 1.5) * 0.35
			Gfx.part(b, Gfx.cone(0.04, 0.24, 5), 0xe6c25a, sx * 0.64, 0.98 + kk * 0.14, 0.04 * (k % 2)).rotation.z = -sx * PI / 2 + kk
	_soft(b, Gfx.box(0.16, 0.14, 0.03), TINT[job], 0.08, 0.72, 0.27, {"outline": false}).rotation.z = 0.2
	# tête en toile de jute : yeux boutons, bouche cousue
	_soft(b, Gfx.sph(0.31, 16), 0xd2ae72, 0, 1.34, 0).scale = Vector3(1, 1.05, 0.95)
	Gfx.part(b, Gfx.cyl(0.17, 0.24, 0.1, 10), 0xe6c25a, 0, 1.08, 0)
	for sx in [-1.0, 1.0]:
		_soft(b, Gfx.cyl(0.062, 0.062, 0.04, 12), 0x2a1a12 if sx > 0 else 0x2f5a9a, sx * 0.12, 1.38, 0.28, {"outline": false}).rotation.x = PI / 2
		_soft(b, Gfx.sph(0.018, 6), 0xffffff, sx * 0.12 + 0.02, 1.4, 0.305, {"outline": false, "cast": false})
		_soft(b, Gfx.sph(0.055, 8), 0xe88a6a, sx * 0.2, 1.29, 0.225, {"outline": false, "cast": false}).scale.z = 0.5
	for k in 5:
		var x := (k - 2) * 0.055
		_soft(b, Gfx.box(0.05, 0.022, 0.03), 0x5a3420, x, 1.21 + x * x * 3.5, 0.29, {"outline": false}).rotation.z = x * 6.0
	_hat(b, job, 1.52, 0.28, -0.2)
	if job == "transport":
		for sx in [-1.0, 1.0]:
			var s := _pivot(b, sx * 0.62, 0.62, 0)
			_soft(s, Gfx.cyl(0.015, 0.015, 0.36, 5), 0x3a2414, 0, 0.2, 0)
			_crate(s, -0.1, 0, 0.3)
	else:
		_tool(b, job, 0.74, 0.95, 0.06)
