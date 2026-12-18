class_name RuLook
## Planche des rus enchantés (convoyeurs à la Factorio, habillés médiéval-fantastique) : cinq propositions,
## même tracé à chaque fois : déversoir d'une mine, aiguillage, deux branches qui croisent une route
## (au nord par un pont du jeu, au sud par le passage propre au style) jusqu'à l'entrée des employés de deux ateliers.
## --shot=img.png --nohud --seed=0 --ru=1 --cam=0,0,22      (1 à 5 : pierre, aqueduc, runes, nenuphars, bulles)

const STYLES := ["pierre", "aqueduc", "runes", "nenuphars", "bulles"]
const C := 2.0
## directions : nord (-z), est (+x), sud (+z), ouest (-x)
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## colonne de la route (en cases) et rangées des deux branches
const ROAD_X := 2
const BR := 3
## hauteur du canal de l'aqueduc
const AQ_H := 2.0
const WOOD := 0x8a5a2a
## loin du centre de la carte, à l'écart de la faune et des passants des tests
const AT := Vector3(-115, 0, -115)

static var st := "pierre"

static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	if spec.begins_with("canal"):
		RuCanal.planche(int(spec.substr(5)))
		return
	st = STYLES[clampi(int(spec) - 1, 0, 4)] if spec.is_valid_int() else spec
	var root := Node3D.new()
	G.world.add_child(root)
	root.position = AT
	Gfx.part(root, Gfx.box(160, 0.1, 160), Color("#5f8a34"), 0, -0.05, 0, {"tex": "grass"})
	seed(11)
	# tracé : case -> directions reliées
	var cells := {}
	var link := func(a: Vector2i, b: Vector2i):
		cells[a] = cells.get(a, []) + [b - a]
		cells[b] = cells.get(b, []) + [a - b]
	cells[Vector2i(-4, 0)] = [Vector2i(-1, 0)]
	for x in range(-4, 0):
		link.call(Vector2i(x, 0), Vector2i(x + 1, 0))
	for s in [-1, 1]:
		for z in BR:
			link.call(Vector2i(0, z * s), Vector2i(0, (z + 1) * s))
		for x in 4:
			link.call(Vector2i(x, BR * s), Vector2i(x + 1, BR * s))
		cells[Vector2i(4, BR * s)].append(Vector2i(1, 0))
	# passage du sud : propre au style ; au nord : pont du jeu (l'aqueduc passe au-dessus)
	var south := Vector2i(ROAD_X, BR)
	var north := Vector2i(ROAD_X, -BR)
	var hide_south := st in ["pierre", "runes", "bulles"]
	for k in cells:
		if k == Vector2i(0, 0):
			continue
		if k == south and hide_south:
			continue
		_cell(root, k, cells[k])
	_road(root, north, south)
	_splitter(root, _w(Vector2i(0, 0)))
	_crossing(root, _w(south))
	_spout(root)
	# ateliers à l'arrivée, porte de service face au ru
	for s in [-1, 1]:
		var id: String = "forgeron" if s < 0 else "archerie"
		var g := BMesh.make(id)
		Style.dress_building(g, float(D.half_of(id)))
		g.position = Vector3(9 + D.half_of(id) + 0.1, 0, BR * C * s)
		g.rotation.y = PI / 2
		root.add_child(g)
		BMesh.place_service_door(BMesh.service_door(g), 0.0)
	# chargements : le long du tronc puis de chaque branche
	var items := ["ore", "ingot", "plank", "keg", "ore", "sword", "ingot", "plank"]
	var n := 0
	for s in [-1, 1]:
		var pts: Array = [Vector3(-8, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, BR * C * s), Vector3(9, 0, BR * C * s)]
		if s > 0:
			pts[0] = Vector3(0, 0, 0)
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var d := b.distance_to(a)
			var t := 0.7 + U.rnd(0, 0.3)
			while t < d - 0.4:
				var p := a.lerp(b, t / d)
				var skip: bool = absf(p.x - ROAD_X * C) < 1.3 and absf(absf(p.z) - BR * C) < 0.5 and (s < 0 or hide_south)
				if p.length() > 1.4 and not skip:
					_carrier(root, p, (b - a).normalized(), items[n % items.size()])
					n += 1
				t += U.rnd(1.15, 1.6)
	# repères d'échelle : deux héros sur la route, un feu follet au déversoir
	VLook._hero("guerrier", AT + Vector3(ROAD_X * C + 0.3, 0, -0.5), PI)
	VLook._hero("apprenti", AT + Vector3(ROAD_X * C - 0.3, 0, 1.6), 0.3)
	var f := VLook.follet("mine")
	root.add_child(f)
	f.position = Vector3(-9.2, 0, 1.6)
	f.rotation.y = PI / 2
	print("[ru] ", st)

static func _w(k: Vector2i) -> Vector3:
	return Vector3(k.x * C, 0, k.y * C)

## hauteur de l'eau (ou du courant) dans le canal
static func _wy() -> float:
	return {"pierre": 0.22, "aqueduc": AQ_H + 0.32, "runes": 0.06, "nenuphars": 0.08, "bulles": 0.05}[st]

static func _water_mat() -> Material:
	match st:
		"pierre":
			return Gfx.mat(Color("#2a74c8"), {"em": 0x1f5fb8, "emi": 0.9, "op": 0.92})
		"aqueduc":
			return Gfx.mat(Color("#3086cc"), {"em": 0x2066b8, "emi": 0.7, "op": 0.92})
		"runes":
			return Gfx.mat(Color("#2a2838"))
		"nenuphars":
			return Gfx.mat(Color("#2f8a7a"), {"em": 0x1f6a5a, "emi": 0.5, "op": 0.95})
	return Gfx.mat(Color("#58b8e8"), {"em": 0x3aa0e0, "emi": 1.0, "op": 0.85})

## ----------------------------------------------------------------- canal
static func _cell(root: Node3D, k: Vector2i, conn: Array) -> void:
	var c := _w(k)
	var w := 0.55
	var y0 := 0.0
	if st == "aqueduc":
		y0 = AQ_H
		_pillar(root, c, k.x == ROAD_X)
	# surface de l'eau (ou dallage) : carré central plus un bras vers chaque case reliée
	var wm := _water_mat()
	Gfx.part(root, Gfx.box(w * 2, 0.04, w * 2), 0, c.x, _wy(), c.z, {"mat": wm, "cast": false})
	for d in conn:
		var along := Vector3(d.x, 0, d.y)
		var mid := c + along * (w + 1.0) * 0.5
		var sz := Vector3(absf(d.x) * (1.0 - w) + absf(d.y) * w * 2, 0.04, absf(d.y) * (1.0 - w) + absf(d.x) * w * 2)
		Gfx.part(root, Gfx.box(sz.x, sz.y, sz.z), 0, mid.x, _wy(), mid.z, {"mat": wm, "cast": false})
		if st == "runes":
			_rune_lane(root, c, along, w)
	# bords : un mur en travers de chaque côté fermé, deux murs le long de chaque côté ouvert
	for d in DIRS:
		var along := Vector3(d.x, 0, d.y)
		var lat := Vector3(-d.y, 0, d.x)
		if conn.has(d):
			for sd in [-1.0, 1.0]:
				_bank(root, c + lat * sd * (w + 0.12) + along * (w + 1.0) * 0.5, along, 1.0 - w + 0.02, y0)
		else:
			_bank(root, c + along * (w + 0.12), lat, (w + 0.24) * 2, y0)
	_decor(root, c, conn, w)

## Un bord de canal, centré en p, allongé selon dir, de longueur len.
static func _bank(root: Node3D, p: Vector3, dir: Vector3, len: float, y0: float) -> void:
	var lx := absf(dir.x) * len + absf(dir.z) * 0.24
	var lz := absf(dir.z) * len + absf(dir.x) * 0.24
	match st:
		"pierre":
			Gfx.part(root, Gfx.box(lx, 0.42, lz), 0x8d8a86, p.x, 0.21, p.z, {"tex": "stone"})
			Gfx.part(root, Gfx.box(lx + 0.06, 0.07, lz + 0.06), 0xa8a39a, p.x, 0.44, p.z, {"tex": "stone"})
		"aqueduc":
			Gfx.part(root, Gfx.box(lx, 0.5, lz), 0xc9a27a, p.x, y0 + 0.25, p.z, {"tex": "stone"})
		"runes":
			Gfx.part(root, Gfx.box(lx, 0.12, lz), 0x4a4658, p.x, 0.06, p.z, {"tex": "stone"})
		"nenuphars":
			Gfx.part(root, Gfx.box(lx + 0.1, 0.2, lz + 0.1), 0x7a5a34, p.x, 0.08, p.z, {"tex": "dirt"})
			Gfx.part(root, Gfx.box(lx + 0.14, 0.05, lz + 0.14), 0x5f8a34, p.x, 0.2, p.z, {"tex": "grass"})
			if randf() < 0.55:
				_reeds(root, p + Vector3(U.rnd(-0.3, 0.3), 0, U.rnd(-0.3, 0.3)))
		"bulles":
			# galets moussus au lieu d'un mur
			var n := maxi(1, roundi(len / 0.38))
			for i in n:
				var q: Vector3 = p + dir * (i - (n - 1) / 2.0) * (len / n)
				var r := U.rnd(0.16, 0.24)
				var rk := Gfx.part(root, Gfx.sph(r, 10), Color("#8e8a7e").lerp(Color("#6f8a48"), randf() * 0.6), q.x, r * 0.5, q.z, {"tex": "stone"})
				rk.scale = Vector3(1.1, 0.7, 1.0)

## Petits détails par case : runes, champignons, nénuphars à fleurs…
static func _decor(root: Node3D, c: Vector3, conn: Array, w: float) -> void:
	var flow: Vector3 = Vector3.ZERO
	for d in conn:
		flow += Vector3(d.x, 0, d.y)
	match st:
		"pierre":
			# chevrons lumineux gravés sur la margelle, dans le sens du courant
			if conn.size() == 2 and conn[0] == -conn[1]:
				var a := Vector3(conn[1].x, 0, conn[1].y)
				var lat := Vector3(-a.z, 0, a.x)
				for sd in [-1.0, 1.0]:
					var q: Vector3 = c + lat * sd * (w + 0.12)
					var ch := Gfx.part(root, Gfx.box(0.08, 0.02, 0.26), 0, q.x, 0.49, q.z, {"mat": Gfx.glow(Color(0.6, 1.5, 2.8)), "cast": false})
					ch.rotation.y = atan2(a.x, a.z)
		"bulles":
			if randf() < 0.5:
				var lat := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
				var q: Vector3 = c + lat * (w + 0.45)
				if absf(q.x - ROAD_X * C) > 1.4:
					for i in randi_range(1, 3):
						var m: Vector3 = q + Vector3(U.rnd(-0.2, 0.2), 0, U.rnd(-0.2, 0.2))
						var h := U.rnd(0.12, 0.26)
						Gfx.part(root, Gfx.cyl(0.03, 0.04, h, 6), 0xf0e6d0, m.x, h / 2, m.z, {"cast": false})
						Gfx.part(root, Gfx.hemi(U.rnd(0.08, 0.13), 10), 0, m.x, h, m.z, {"mat": Gfx.glow(Color(0.5, 1.6, 2.2)), "cast": false})
			# fond de galets clairs
			for i in 3:
				var p := c + Vector3(U.rnd(-0.4, 0.4), 0, U.rnd(-0.4, 0.4))
				Gfx.part(root, Gfx.sph(0.08, 6), 0xd8d0b8, p.x, 0.01, p.z, {"cast": false}).scale.y = 0.4
		"nenuphars":
			if randf() < 0.35:
				var p := c + Vector3(U.rnd(-0.35, 0.35), 0, U.rnd(-0.35, 0.35))
				Gfx.part(root, Gfx.cyl(0.2, 0.2, 0.02, 12), 0x4f8a3a, p.x, _wy() + 0.03, p.z, {"cast": false})
				if randf() < 0.6:
					_lotus(root, p + Vector3(0, _wy() + 0.05, 0), 0.6)
		"aqueduc":
			pass

## Deux voies lumineuses (gauche et droite, comme les deux côtés d'un tapis) et un chevron.
static func _rune_lane(root: Node3D, c: Vector3, along: Vector3, w: float) -> void:
	var lat := Vector3(-along.z, 0, along.x)
	var gm := Gfx.glow(Color(1.6, 0.7, 2.8))
	for sd in [-1.0, 1.0]:
		var q: Vector3 = c + along * 0.5 + lat * sd * 0.26
		var b := Gfx.part(root, Gfx.box(0.06, 0.02, 1.0), 0, q.x, 0.085, q.z, {"mat": gm, "cast": false})
		b.rotation.y = atan2(along.x, along.z)
	# glyphe : petit losange au milieu du bras
	var g := c + along * 0.75
	var r := Gfx.part(root, Gfx.box(0.16, 0.02, 0.16), 0, g.x, 0.09, g.z, {"mat": Gfx.glow(Color(2.4, 1.2, 2.8)), "cast": false})
	r.rotation.y = PI / 4

static func _pillar(root: Node3D, c: Vector3, over_road: bool) -> void:
	# pilier sous le canal (sauf au-dessus de la route : l'arche passe par-dessus)
	Gfx.part(root, Gfx.box(1.5, 0.3, 1.5), 0xc9a27a, c.x, AQ_H - 0.15, c.z, {"tex": "stone"})
	if over_road:
		return
	Gfx.part(root, Gfx.box(0.62, AQ_H - 0.3, 0.62), 0xb8916a, c.x, (AQ_H - 0.3) / 2, c.z, {"tex": "stone"})
	Gfx.part(root, Gfx.box(0.82, 0.2, 0.82), 0xa07a56, c.x, 0.1, c.z, {"tex": "stone"})
	Gfx.part(root, Gfx.box(0.86, 0.14, 0.86), 0xd8b48a, c.x, AQ_H - 0.37, c.z, {"tex": "stone"})

static func _reeds(root: Node3D, p: Vector3) -> void:
	for i in randi_range(2, 4):
		var q: Vector3 = p + Vector3(U.rnd(-0.12, 0.12), 0, U.rnd(-0.12, 0.12))
		var h := U.rnd(0.45, 0.8)
		var r := Gfx.part(root, Gfx.cyl(0.015, 0.02, h, 5), 0x6f9a3a, q.x, 0.2 + h / 2, q.z, {"cast": false})
		r.rotation.z = U.rnd(-0.15, 0.15)
		if randf() < 0.6:
			Gfx.part(root, Gfx.cyl(0.04, 0.04, 0.14, 6), 0x6a3e1e, q.x, 0.2 + h - 0.05, q.z, {"cast": false})

static func _lotus(root: Node3D, p: Vector3, k: float) -> void:
	for i in 6:
		var a := TAU * i / 6
		var pt := Gfx.part(root, Gfx.sph(0.08 * k * 1.6, 8), 0xf4a6c8, p.x + cos(a) * 0.07 * k, p.y + 0.05 * k, p.z + sin(a) * 0.07 * k, {"cast": false})
		pt.scale = Vector3(0.6, 1.0, 0.6)
	Gfx.part(root, Gfx.sph(0.05 * k, 8), 0, p.x, p.y + 0.09 * k, p.z, {"mat": Gfx.glow(Color(2.4, 2.0, 0.8)), "cast": false})

## ----------------------------------------------------------------- route et passages
static func _road(root: Node3D, north: Vector2i, south: Vector2i) -> void:
	var x := ROAD_X * C
	var gaps: Array = []
	if st != "aqueduc":
		gaps.append([-BR * C - 3.0, -BR * C + 3.0])
		var br := BMesh.bridge()
		br.position = _w(north)
		br.rotation.y = PI / 2
		root.add_child(br)
	if st == "nenuphars":
		gaps.append([BR * C - 1.0, BR * C + 1.0])
	var z := -16.0
	gaps.append([16.0, 16.0])
	for gp in gaps:
		if gp[0] > z:
			Gfx.part(root, Gfx.box(2.0, 0.04, gp[0] - z), Color("#a5814f"), x, 0.0, (z + gp[0]) / 2, {"outline": false, "tex": "dirt", "cast": false})
		z = gp[1]

## Comment le ru du sud passe la route, selon le style.
static func _crossing(root: Node3D, p: Vector3) -> void:
	match st:
		"pierre":
			# siphon : le ru plonge sous la route par deux gueules voûtées
			for sd in [-1.0, 1.0]:
				var q: Vector3 = p + Vector3(sd * 1.25, 0, 0)
				Gfx.part(root, Gfx.box(0.5, 0.9, 1.7), 0x8d8a86, q.x, 0.45, q.z, {"tex": "stone"})
				Gfx.part(root, Gfx.box(0.08, 0.42, 0.9), 0x1a1820, q.x - sd * 0.26, 0.24, q.z, {"outline": false})
				var arc := Gfx.part(root, Gfx.arc_mesh(0.45, 0.07, PI, 10, 5), 0xa8a39a, q.x - sd * 0.27, 0.45, q.z, {"tex": "stone"})
				arc.rotation.y = PI / 2
				for i in 4:
					Gfx.part(root, Gfx.cyl(0.025, 0.025, 0.42, 5), 0x3a3a44, q.x - sd * 0.3, 0.24, q.z - 0.33 + i * 0.22, {"cast": false})
			# raccord de l'eau jusqu'aux gueules
			for sd in [-1.0, 1.0]:
				var q: Vector3 = p + Vector3(sd * 1.0, 0, 0)
				for lz in [-1.0, 1.0]:
					Gfx.part(root, Gfx.box(0.5, 0.42, 0.24), 0x8d8a86, q.x + sd * 0.5, 0.21, q.z + lz * 0.67, {"tex": "stone"})
		"aqueduc":
			# l'arche au-dessus de la route : deux piliers de part et d'autre, une voûte
			for sd in [-1.0, 1.0]:
				var q: Vector3 = p + Vector3(sd * 1.35, 0, 0)
				Gfx.part(root, Gfx.box(0.5, AQ_H - 0.3, 1.2), 0xb8916a, q.x, (AQ_H - 0.3) / 2, q.z, {"tex": "stone"})
			var arc := Gfx.part(root, Gfx.arc_mesh(1.1, 0.16, PI, 14, 6), 0xd8b48a, p.x, AQ_H - 1.1 - 0.3, p.z + 0.62, {"tex": "stone"})
			var arc2 := Gfx.part(root, Gfx.arc_mesh(1.1, 0.16, PI, 14, 6), 0xd8b48a, p.x, AQ_H - 1.1 - 0.3, p.z - 0.62, {"tex": "stone"})
			arc.scale.y = 1.0
			arc2.scale.y = 1.0
		"runes":
			# portails jumeaux : le courant entre dans l'un et ressort de l'autre, par-delà la route
			for sd in [-1.0, 1.0]:
				var q: Vector3 = p + Vector3(sd * 1.3, 0, 0)
				var ring := Gfx.part(root, Gfx.arc_mesh(0.62, 0.1, TAU, 24, 6), 0x5a5470, q.x, 0.7, q.z, {"tex": "stone"})
				ring.rotation.y = PI / 2
				var disk := Gfx.part(root, Gfx.cyl(0.55, 0.55, 0.03, 24), 0, q.x, 0.7, q.z, {"mat": Gfx.glow(Color(1.5, 0.6, 2.6)), "cast": false})
				disk.rotation.z = PI / 2
				for lz in [-1.0, 1.0]:
					Gfx.part(root, Gfx.box(0.22, 0.18, 0.22), 0x4a4658, q.x, 0.09, q.z + lz * 0.62, {"tex": "stone"})
		"nenuphars":
			# passerelle de planches sur le canal, la route continue dessus
			Gfx.part(root, Gfx.box(2.0, 0.1, 2.3), 0x9a6a3a, p.x, 0.36, p.z, {"tex": "wood"})
			for i in 5:
				Gfx.part(root, Gfx.box(1.96, 0.02, 0.06), 0x5a3a1e, p.x, 0.42, p.z - 0.9 + i * 0.45, {"outline": false, "cast": false})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					Gfx.part(root, Gfx.cyl(0.07, 0.07, 0.8, 6), WOOD, p.x + sx * 0.92, 0.4, p.z + sz * 1.05)
				Gfx.part(root, Gfx.box(0.08, 0.06, 2.2), WOOD, p.x + sx * 0.92, 0.72, p.z)
		"bulles":
			# fleurs souffleuses : les bulles s'envolent par-dessus la route et retombent de l'autre côté
			for sd in [-1.0, 1.0]:
				var q: Vector3 = p + Vector3(sd * 1.45, 0, 0)
				_flower(root, q, 0.75, sd < 0)
			for i in 5:
				var t := (i + 0.5) / 5.0
				var q: Vector3 = p + Vector3(lerpf(-1.3, 1.3, t), 0.8 + sin(t * PI) * 1.5, 0)
				_carrier(root, q - Vector3(0, _wy(), 0), Vector3(1, 0, 0), ["ore", "plank", "ingot", "keg", "sword"][i])

## Fleur géante (aiguillage ou souffleuse des bulles).
static func _flower(root: Node3D, p: Vector3, k: float, up: bool) -> void:
	Gfx.part(root, Gfx.cyl(0.06 * k, 0.09 * k, 0.9 * k, 6), 0x4f8a3a, p.x, 0.45 * k, p.z)
	for i in 2:
		var lf := Gfx.part(root, Gfx.sph(0.22 * k, 8), 0x5a9a40, p.x + (i * 2 - 1) * 0.2 * k, 0.25 * k, p.z, {"cast": false})
		lf.scale = Vector3(1.4, 0.25, 0.7)
	for i in 7:
		var a := TAU * i / 7
		var pt := Gfx.part(root, Gfx.sph(0.22 * k, 10), 0xf08ac0 if up else 0xb08af0, p.x + cos(a) * 0.26 * k, 0.95 * k, p.z + sin(a) * 0.26 * k)
		pt.scale = Vector3(1.0, 0.35, 1.0)
		pt.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
	Gfx.part(root, Gfx.sph(0.16 * k, 10), 0, p.x, 1.0 * k, p.z, {"mat": Gfx.glow(Color(2.6, 2.2, 0.8)), "cast": false})

## ----------------------------------------------------------------- aiguillage
static func _splitter(root: Node3D, p: Vector3) -> void:
	var wm := _water_mat()
	match st:
		"pierre":
			# bassin carré et tourniquet à aubes : un panier à gauche, un à droite
			Gfx.part(root, Gfx.box(1.9, 0.04, 1.9), 0, p.x, _wy(), p.z, {"mat": wm, "cast": false})
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				Gfx.part(root, Gfx.box(0.36, 0.55, 0.36), 0x8d8a86, p.x + c.x * 0.86, 0.27, p.z + c.y * 0.86, {"tex": "stone"})
				Gfx.part(root, Gfx.sph(0.1, 8), 0, p.x + c.x * 0.86, 0.62, p.z + c.y * 0.86, {"mat": Gfx.glow(Color(0.6, 1.5, 2.8)), "cast": false})
			Gfx.part(root, Gfx.box(0.36, 0.42, 1.36), 0x8d8a86, p.x + 0.86, 0.21, p.z, {"tex": "stone"})
			Gfx.part(root, Gfx.cyl(0.1, 0.1, 2.0, 8), WOOD, p.x, 1.0, p.z)
			for i in 4:
				var a := TAU * i / 4 + 0.35
				var pd := Gfx.part(root, Gfx.box(0.78, 0.5, 0.06), 0xb07a3e, p.x + cos(a) * 0.42, 0.45, p.z + sin(a) * 0.42, {"tex": "wood"})
				pd.rotation.y = -a
			Gfx.part(root, Gfx.cone(0.7, 0.6, 8), 0x3a5ab0, p.x, 2.2, p.z, {"tex": "tile"})
			Gfx.part(root, Gfx.sph(0.12, 8), 0, p.x, 2.55, p.z, {"mat": Gfx.glow(Color(0.6, 1.5, 2.8)), "cast": false})
			var lan := Gfx.part(root, Gfx.sph(0.11, 8), 0, p.x + 0.5, 1.75, p.z, {"mat": Gfx.glow(Color(0.6, 1.5, 2.8)), "cast": false})
			Gfx.part(root, Gfx.box(0.5, 0.04, 0.04), WOOD, p.x + 0.25, 1.9, p.z, {"cast": false})
			lan.scale.y = 1.3
		"aqueduc":
			# tour d'aiguillage : le canal entre au pied, la roue à vanne règle le partage
			_pillar(root, p, false)
			Gfx.part(root, Gfx.box(1.5, 0.04, 1.5), 0, p.x, _wy(), p.z, {"mat": wm, "cast": false})
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				Gfx.part(root, Gfx.box(0.34, 1.3, 0.34), 0xc9a27a, p.x + c.x * 0.62, AQ_H + 0.65, p.z + c.y * 0.62, {"tex": "stone"})
			Gfx.part(root, Gfx.box(0.34, 0.5, 1.0), 0xc9a27a, p.x + 0.62, AQ_H + 0.25, p.z, {"tex": "stone"})
			Gfx.part(root, Gfx.roof_mesh(1.8, 0.7, 1.8), 0xb04a3a, p.x, AQ_H + 1.3, p.z, {"tex": "tile"})
			var wh := Gfx.part(root, Gfx.arc_mesh(0.32, 0.04, TAU, 16, 5), WOOD, p.x - 0.5, AQ_H + 0.95, p.z)
			wh.rotation.y = PI / 2
			for i in 3:
				var sp := Gfx.part(root, Gfx.box(0.03, 0.62, 0.03), WOOD, p.x - 0.5, AQ_H + 0.95, p.z, {"cast": false})
				sp.rotation.x = PI * i / 3
		"runes":
			# cristal flottant au-dessus d'un cercle de runes : il pivote à chaque objet
			Gfx.part(root, Gfx.cyl(0.95, 0.95, 0.06, 28), 0x3a3648, p.x, 0.03, p.z, {"tex": "stone"})
			Gfx.part(root, Gfx.arc_mesh(0.8, 0.035, TAU, 32, 4), 0, p.x, 0.07, p.z, {"mat": Gfx.glow(Color(1.6, 0.7, 2.8)), "cast": false}).rotation.x = PI / 2
			for i in 6:
				var a := TAU * i / 6
				var gl := Gfx.part(root, Gfx.box(0.12, 0.02, 0.12), 0, p.x + cos(a) * 0.55, 0.08, p.z + sin(a) * 0.55, {"mat": Gfx.glow(Color(2.4, 1.2, 2.8)), "cast": false})
				gl.rotation.y = a
			var top := Gfx.part(root, Gfx.cone(0.42, 0.8, 4), 0x9a6af0, p.x, 1.9, p.z, {"em": 0x7a3ae0, "emi": 1.4})
			var bot := Gfx.part(root, Gfx.cone(0.42, 0.7, 4), 0x9a6af0, p.x, 1.15, p.z, {"em": 0x7a3ae0, "emi": 1.4})
			bot.rotation.x = PI
			top.rotation.y = 0.4
			bot.rotation.y = 0.4
			var halo := Gfx.part(root, Gfx.arc_mesh(0.7, 0.03, TAU, 24, 4), 0, p.x, 1.5, p.z, {"mat": Gfx.glow(Color(1.6, 0.7, 2.8)), "cast": false})
			halo.rotation.x = PI / 2 - 0.3
		"nenuphars":
			# écluse à deux portes ; la grenouille portière pousse un panier de chaque côté
			Gfx.part(root, Gfx.box(1.9, 0.04, 1.9), 0, p.x, _wy(), p.z, {"mat": wm, "cast": false})
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				Gfx.part(root, Gfx.cyl(0.09, 0.09, 0.9, 6), WOOD, p.x + c.x * 0.78, 0.45, p.z + c.y * 0.78)
			Gfx.part(root, Gfx.box(0.22, 0.3, 1.5), 0x7a5a34, p.x + 0.85, 0.12, p.z, {"tex": "dirt"})
			var gate := Gfx.part(root, Gfx.box(0.06, 0.4, 0.75), 0xa0703a, p.x + 0.05, 0.25, p.z - 0.3, {"tex": "wood"})
			gate.rotation.y = 0.6
			Gfx.part(root, Gfx.cyl(0.45, 0.45, 0.03, 14), 0x4f8a3a, p.x - 0.2, _wy() + 0.03, p.z + 0.35, {"cast": false})
			_frog(root, Vector3(p.x - 0.2, _wy() + 0.05, p.z + 0.35), 2.6)
		"bulles":
			# fleur d'aiguillage : elle souffle les bulles tour à tour au nord et au sud
			Gfx.part(root, Gfx.box(1.6, 0.04, 1.6), 0, p.x, _wy(), p.z, {"mat": wm, "cast": false})
			_flower(root, p, 1.6, true)
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, 0)]:
				var r := Gfx.part(root, Gfx.sph(0.22, 10), 0x8e8a7e, p.x + c.x * 0.8, 0.1, p.z + c.y * 0.8, {"tex": "stone"})
				r.scale = Vector3(1.2, 0.7, 1.0)

static func _frog(root: Node3D, p: Vector3, k: float) -> void:
	var b := Gfx.part(root, Gfx.sph(0.14 * k, 12), 0x6ab83a, p.x, p.y + 0.1 * k, p.z)
	b.scale = Vector3(1.2, 0.85, 1.0)
	Gfx.part(root, Gfx.sph(0.1 * k, 10), 0xd8e890, p.x + 0.05 * k, p.y + 0.06 * k, p.z, {"cast": false}).scale = Vector3(1, 0.6, 1)
	for sz in [-1.0, 1.0]:
		Gfx.part(root, Gfx.sph(0.05 * k, 8), 0x6ab83a, p.x + 0.06 * k, p.y + 0.22 * k, p.z + sz * 0.07 * k, {"cast": false})
		Gfx.part(root, Gfx.sph(0.026 * k, 6), 0x161010, p.x + 0.1 * k, p.y + 0.23 * k, p.z + sz * 0.07 * k, {"outline": false, "cast": false})
	# couronne de portier
	Gfx.part(root, Gfx.cyl(0.06 * k, 0.07 * k, 0.06 * k, 6), 0xf2c23a, p.x - 0.02 * k, p.y + 0.27 * k, p.z, {"cast": false})

## ----------------------------------------------------------------- déversoir
static func _spout(root: Node3D) -> void:
	var p := Vector3(-9.0, 0, 0)
	var g := BMesh.make("mine")
	Style.dress_building(g, float(D.half_of("mine")))
	g.position = Vector3(-9.0 - D.half_of("mine") - 0.6, 0, 0)
	g.rotation.y = -PI / 2
	root.add_child(g)
	var y := 0.0 if st != "aqueduc" else AQ_H
	match st:
		"runes":
			# obélisque d'où naît le courant
			Gfx.part(root, Gfx.box(0.5, 1.6, 0.5), 0x4a4658, p.x, 0.8, p.z, {"tex": "stone"})
			Gfx.part(root, Gfx.cone(0.36, 0.4, 4), 0x4a4658, p.x, 1.8, p.z).rotation.y = PI / 4
			for i in 3:
				Gfx.part(root, Gfx.box(0.04, 0.16, 0.18), 0, p.x + 0.26, 0.5 + i * 0.35, p.z, {"mat": Gfx.glow(Color(2.4, 1.2, 2.8)), "cast": false})
		"nenuphars":
			# tonneau couché qui se déverse
			var k := Gfx.part(root, Gfx.cyl(0.4, 0.4, 0.8, 12), 0x8a5a2a, p.x, 0.55, p.z, {"tex": "wood"})
			k.rotation.z = PI / 2
			_frog(root, Vector3(p.x, 0.92, p.z), 1.0)
			Gfx.part(root, Gfx.box(0.6, 0.5, 0.7), 0x7a5a34, p.x, 0.15, p.z, {"tex": "dirt"})
		"bulles":
			_flower(root, p + Vector3(0.1, 0, 0), 0.9, false)
		_:
			# gargouille de pierre qui crache le ru
			Gfx.part(root, Gfx.box(0.8, 0.8 + y, 1.0), 0x8d8a86 if st == "pierre" else 0xc9a27a, p.x - 0.2, (0.8 + y) / 2, p.z, {"tex": "stone"})
			var h := Gfx.part(root, Gfx.box(0.55, 0.42, 0.5), 0x6f6c78, p.x + 0.3, 0.75 + y, p.z, {"tex": "stone"})
			h.rotation.z = -0.15
			for sz in [-1.0, 1.0]:
				Gfx.part(root, Gfx.sph(0.06, 8), 0, p.x + 0.55, 0.85 + y, p.z + sz * 0.13, {"mat": Gfx.glow(Color(0.6, 1.5, 2.8)), "cast": false})
				Gfx.part(root, Gfx.cone(0.07, 0.25, 5), 0x6f6c78, p.x + 0.2, 1.05 + y, p.z + sz * 0.17, {"cast": false})
			var jet := Gfx.part(root, Gfx.cyl(0.1, 0.13, 0.5, 8), 0, p.x + 0.72, 0.45 + y, p.z, {"mat": _water_mat(), "cast": false})
			jet.rotation.z = 0.5

## ----------------------------------------------------------------- chargements
static func _carrier(root: Node3D, p: Vector3, dir: Vector3, item: String) -> void:
	var n := Node3D.new()
	root.add_child(n)
	n.position = p + Vector3(0, _wy(), 0)
	n.rotation.y = atan2(dir.x, dir.z) + U.rnd(-0.25, 0.25)
	n.scale = Vector3.ONE * 1.35
	var top := 0.0
	match st:
		"pierre":
			Gfx.part(n, Gfx.cyl(0.3, 0.22, 0.22, 10), 0xc0904e, 0, 0.06, 0, {"tex": "thatch"})
			Gfx.part(n, Gfx.arc_mesh(0.3, 0.025, TAU, 14, 4), 0x8a5a2a, 0, 0.17, 0, {"cast": false}).rotation.x = PI / 2
			top = 0.17
		"aqueduc":
			Gfx.part(n, Gfx.box(0.34, 0.12, 0.62), 0x9a6a3a, 0, 0.04, 0, {"tex": "wood"})
			Gfx.part(n, Gfx.box(0.34, 0.08, 0.08), 0x7a4a26, 0, 0.12, 0.3, {"cast": false})
			top = 0.1
		"runes":
			Gfx.part(n, Gfx.arc_mesh(0.22, 0.02, TAU, 16, 4), 0, 0, 0.12, 0, {"mat": Gfx.glow(Color(1.6, 0.7, 2.8)), "cast": false}).rotation.x = PI / 2
			top = 0.42 + U.rnd(-0.04, 0.04)
		"nenuphars":
			Gfx.part(n, Gfx.cyl(0.4, 0.4, 0.03, 14), 0x4f8a3a, 0, 0.02, 0, {"cast": false})
			Gfx.part(n, Gfx.box(0.04, 0.035, 0.4), 0x3a6a2a, 0.0, 0.025, 0.2, {"outline": false, "cast": false})
			top = 0.04
		"bulles":
			top = 0.36
	_item(n, item, top)
	if st == "bulles":
		Gfx.part(n, Gfx.sph(0.34, 16), 0, 0, top + 0.04, 0, {"mat": Gfx.mat(Color("#cfefff"), {"em": 0x9adfff, "emi": 0.4, "op": 0.3}), "cast": false})
		Gfx.part(n, Gfx.sph(0.06, 8), 0, -0.14, top + 0.22, 0.12, {"mat": Gfx.glow(Color(2.2, 2.2, 2.4)), "cast": false})

static func _item(n: Node3D, item: String, y: float) -> void:
	match item:
		"ore":
			for i in 3:
				var r := Gfx.part(n, Gfx.sph(0.1, 8), 0x6b6f78, (i - 1) * 0.1, y + 0.07, (i % 2) * 0.07 - 0.03, {"tex": "stone"})
				r.scale = Vector3(1.1, 0.8, 1.0)
			Gfx.part(n, Gfx.sph(0.03, 6), 0xe08a3a, 0.02, y + 0.14, 0.0, {"outline": false, "cast": false})
		"ingot":
			for i in 2:
				Gfx.part(n, Gfx.box(0.3, 0.09, 0.13), 0xd98a3a, 0, y + 0.05 + i * 0.09, (0.5 - i) * 0.0, {"em": 0x5a2a0a, "emi": 0.2})
		"plank":
			for i in 3:
				Gfx.part(n, Gfx.box(0.1, 0.05, 0.44), 0xc49a5a, (i - 1) * 0.105, y + 0.03 + (i % 2) * 0.05, 0, {"tex": "wood"})
		"keg":
			Gfx.part(n, Gfx.cyl(0.13, 0.13, 0.28, 10), 0x8a5a2a, 0, y + 0.14, 0, {"tex": "wood"})
			Gfx.part(n, Gfx.cyl(0.135, 0.135, 0.03, 10), 0x3a3a44, 0, y + 0.06, 0, {"cast": false})
			Gfx.part(n, Gfx.cyl(0.135, 0.135, 0.03, 10), 0x3a3a44, 0, y + 0.22, 0, {"cast": false})
		"sword":
			var s := Node3D.new()
			n.add_child(s)
			s.position = Vector3(0, y + 0.04, 0)
			s.rotation.x = PI / 2
			Gfx.part(s, Gfx.box(0.06, 0.5, 0.02), 0xd8dde6, 0, 0.1, 0)
			Gfx.part(s, Gfx.box(0.22, 0.04, 0.04), 0x8a6a2a, 0, -0.15, 0)
			Gfx.part(s, Gfx.box(0.04, 0.14, 0.04), 0x5a3a1e, 0, -0.24, 0)
