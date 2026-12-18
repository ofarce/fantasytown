class_name RuCanal
## Rus enchantés, piste retenue : canaux de pierre creusés dans le sol (eau sous le niveau de l'herbe),
## chargements sur des feuilles de nénuphar, aiguillage en tourniquet à aubes, chevrons légers dans le sens du courant.
## Cinq variantes (`V`) : pierre, chevrons, tourniquet et passage sous la route changent.
## --shot=img.png --nohud --seed=0 --ru=canal1 --cam=-114,-115,20   (canal1 à canal5 ; gros plan --cam=-114,-117,8)

const C := 2.0
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const ROAD_X := 2
const BR := 3
const AT := Vector3(-115, 0, -115)
const WOOD := 0x8a5a2a
## demi-largeur de l'eau, fond, surface de l'eau
const W := 0.55
const BED := -0.62
const WY := -0.24

## par variante : nom, pierre (flancs), margelle, eau, fond, chevrons, tourniquet, passage
const V := {
	1: {"n": "Douves de granit", "stone": 0x8f8c88, "cap": 0xa3a09a, "water": "#2f8a7a", "bed": 0x3a3226, "chev": "grave", "turn": "bleu", "cross": "dalle"},
	2: {"n": "Vieux canal moussu", "stone": 0x86857a, "cap": 0x96958a, "water": "#3a8a62", "bed": 0x33301e, "chev": "ecume", "turn": "chaume", "cross": "voute", "moss": true},
	3: {"n": "Canal de grès", "stone": 0xc09a72, "cap": 0xd6b48a, "water": "#2f9a8e", "bed": 0x9a8a62, "chev": "galets", "turn": "laiton", "cross": "balustre"},
	4: {"n": "Brique et pierre de taille", "stone": 0x9a4e38, "cap": 0xbcb6aa, "water": "#2a7f86", "bed": 0x3a3226, "chev": "lumiere", "turn": "follet", "cross": "grille"},
	5: {"n": "Ardoise et lotus", "stone": 0x535864, "cap": 0x666c78, "water": "#2f7a6a", "bed": 0x2a2620, "chev": "sillage", "turn": "lotus", "cross": "planches", "lotus": true},
}

static var v := 1
static var P := {}

static func planche(num: int) -> void:
	v = clampi(num, 1, 5)
	P = V[v]
	var root := Node3D.new()
	G.world.add_child(root)
	root.position = AT
	seed(11 + v)
	# tracé : case -> directions reliées ; le canal naît au pied de la mine et finit contre les ateliers
	var cells := {}
	var link := func(a: Vector2i, b: Vector2i):
		cells[a] = cells.get(a, []) + [b - a]
		cells[b] = cells.get(b, []) + [a - b]
	for x in range(-4, 0):
		link.call(Vector2i(x, 0), Vector2i(x + 1, 0))
	for s in [-1, 1]:
		for z in BR:
			link.call(Vector2i(0, z * s), Vector2i(0, (z + 1) * s))
		for x in 4:
			link.call(Vector2i(x, BR * s), Vector2i(x + 1, BR * s))
	_ground(root, cells)
	for k in cells:
		_cell(root, k, cells[k], _flow(k))
	_road(root)
	_tourniquet(root, Vector3.ZERO)
	_crossing(root, _w(Vector2i(ROAD_X, BR)))
	_spout(root)
	for s in [-1, 1]:
		var id: String = "forgeron" if s < 0 else "archerie"
		var g := BMesh.make(id)
		Style.dress_building(g, float(D.half_of(id)))
		g.position = Vector3(9 + D.half_of(id) + 0.1, 0, BR * C * s)
		g.rotation.y = PI / 2
		root.add_child(g)
		BMesh.place_service_door(BMesh.service_door(g), 0.0)
	# feuilles chargées le long du tronc puis de chaque branche
	var items := ["ore", "ingot", "plank", "keg", "ore", "sword", "ingot", "plank"]
	var n := 0
	for s in [-1, 1]:
		var pts: Array = [Vector3(-8.6, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, BR * C * s), Vector3(8.6, 0, BR * C * s)]
		if s > 0:
			pts[0] = Vector3(0, 0, 0)
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var d := b.distance_to(a)
			var t := 0.6 + U.rnd(0, 0.3)
			while t < d - 0.4:
				var p := a.lerp(b, t / d)
				var under: bool = absf(p.x - ROAD_X * C) < 1.2 and absf(absf(p.z) - BR * C) < 0.5
				if p.length() > 1.3 and not under:
					_pad(root, p, (b - a).normalized(), items[n % items.size()])
					n += 1
				t += U.rnd(1.2, 1.7)
	VLook._hero("guerrier", AT + Vector3(ROAD_X * C + 0.3, 0, -0.5), PI)
	VLook._hero("apprenti", AT + Vector3(ROAD_X * C - 0.3, 0, 1.6), 0.3)
	var f := VLook.follet("mine")
	root.add_child(f)
	f.position = Vector3(-9.6, 0, 1.7)
	f.rotation.y = PI / 2
	print("[ru] canal ", v, " ", P.n)

static func _w(k: Vector2i) -> Vector3:
	return Vector3(k.x * C, 0, k.y * C)

## sens du courant dans une case (zéro à l'aiguillage)
static func _flow(k: Vector2i) -> Vector3:
	if k == Vector2i.ZERO:
		return Vector3.ZERO
	if k.x == 0 and absi(k.y) < BR:
		return Vector3(0, 0, signi(k.y))
	return Vector3(1, 0, 0)

## ----------------------------------------------------------------- sol percé
## L'herbe est posée par bandes, sauf sur les cases du canal : le canal est creusé, pas posé.
static func _ground(root: Node3D, cells: Dictionary) -> void:
	var x0 := -14
	var x1 := 14
	var z0 := -10
	var z1 := 10
	var gr := Color("#5f8a34")
	var o := {"tex": "grass", "outline": false, "cast": false}
	# grand pourtour
	Gfx.part(root, Gfx.box(200, 1.0, 100), gr, 0, -0.5, z0 * C - 50, o)
	Gfx.part(root, Gfx.box(200, 1.0, 100), gr, 0, -0.5, z1 * C + 50, o)
	Gfx.part(root, Gfx.box(100, 1.0, (z1 - z0) * C), gr, x0 * C - 50, -0.5, (z0 + z1) * C / 2, o)
	Gfx.part(root, Gfx.box(100, 1.0, (z1 - z0) * C), gr, x1 * C + 50, -0.5, (z0 + z1) * C / 2, o)
	for z in range(z0, z1):
		var x := x0
		while x < x1:
			if cells.has(Vector2i(x, z)):
				x += 1
				continue
			var e := x
			while e < x1 and not cells.has(Vector2i(e, z)):
				e += 1
			var cx := ((x + e) / 2.0 - 0.5) * C
			Gfx.part(root, Gfx.box((e - x) * C, 1.0, C), gr, cx + 0.0, -0.5, z * C, o)
			x = e

## ----------------------------------------------------------------- case de canal
static func _cell(root: Node3D, k: Vector2i, conn: Array, flow: Vector3) -> void:
	var c := _w(k)
	var t := 1.0 - W
	# fond et eau (carré central + un bras par côté ouvert)
	var wm := _water_mat()
	Gfx.part(root, Gfx.box(C, 0.1, C), P.bed, c.x, BED - 0.05, c.z, {"cast": false})
	Gfx.part(root, Gfx.box(W * 2, 0.04, W * 2), 0, c.x, WY, c.z, {"mat": wm, "cast": false})
	for d in conn:
		var a := Vector3(d.x, 0, d.y)
		var mid := c + a * (W + 1.0) * 0.5
		Gfx.part(root, Gfx.box(absf(d.x) * t + absf(d.y) * W * 2, 0.04, absf(d.y) * t + absf(d.x) * W * 2), 0, mid.x, WY, mid.z, {"mat": wm, "cast": false})
	# maçonnerie : quatre pierres d'angle, et deux pierres sur chaque côté fermé
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_stone(root, c.x + sx * (W + t / 2), c.z + sz * (W + t / 2), t, t)
	for d in DIRS:
		if conn.has(d):
			continue
		var a := Vector3(d.x, 0, d.y)
		var lat := Vector3(-d.y, 0, d.x)
		for i in [-1.0, 1.0]:
			var q: Vector3 = c + a * (W + t / 2) + lat * i * W / 2
			_stone(root, q.x, q.z, absf(a.x) * t + absf(lat.x) * W, absf(a.z) * t + absf(lat.z) * W)
	if flow != Vector3.ZERO:
		_chevrons(root, c, flow)
	# roseaux dans les angles
	var reeds := 0.45 if P.has("moss") or P.has("lotus") else 0.22
	if randf() < reeds and absf(c.x - ROAD_X * C) > 1.5:
		var sx := 1.0 if randf() < 0.5 else -1.0
		var sz := 1.0 if randf() < 0.5 else -1.0
		_reeds(root, c + Vector3(sx * (W - 0.12), 0, sz * (W - 0.12)))
	if P.has("lotus") and randf() < 0.4:
		var q := c + Vector3(U.rnd(-0.3, 0.3), 0, U.rnd(-0.3, 0.3))
		Gfx.part(root, Gfx.cyl(0.18, 0.18, 0.02, 12), 0x4f8a3a, q.x, WY + 0.03, q.z, {"cast": false})
		RuLook._lotus(root, q + Vector3(0, WY + 0.05, 0), 0.7)

## Une pierre de margelle, du fond jusqu'au ras de l'herbe (un peu au-dessus).
static func _stone(root: Node3D, x: float, z: float, sx: float, sz: float) -> void:
	var top := 0.04 + U.rnd(-0.015, 0.015)
	var h := top - BED
	var col := U.col(P.stone).lerp(Color.WHITE if randf() < 0.5 else Color.BLACK, U.rnd(0.0, 0.08))
	if v == 4:
		# flancs de brique, margelle de pierre de taille claire
		Gfx.part(root, Gfx.box(sx, h - 0.14, sz), col, x, BED + (h - 0.14) / 2, z, {"tex": "brick"})
		Gfx.part(root, Gfx.box(sx + 0.02, 0.14, sz + 0.02), P.cap, x, top - 0.07, z, {"tex": "stone"})
	else:
		Gfx.part(root, Gfx.box(sx - 0.02, h, sz - 0.02), col, x, BED + h / 2, z, {"tex": "stone"})
	if P.has("moss") and randf() < 0.45:
		var m := Gfx.part(root, Gfx.sph(U.rnd(0.1, 0.18), 8), 0x5f8a34, x + U.rnd(-sx, sx) * 0.3, top, z + U.rnd(-sz, sz) * 0.3, {"tex": "grass", "cast": false})
		m.scale = Vector3(1.4, 0.3, 1.2)

static func _water_mat() -> Material:
	var c := Color(P.water)
	return Gfx.mat(c, {"em": c.darkened(0.4).to_html(false).hex_to_int(), "emi": 0.45, "op": 0.55 if P.chev == "galets" else 0.9})

## ----------------------------------------------------------------- chevrons du courant
static func _chevrons(root: Node3D, c: Vector3, flow: Vector3) -> void:
	var lat := Vector3(-flow.z, 0, flow.x)
	match P.chev:
		"grave":
			# gravés dans la margelle, de part et d'autre, une teinte plus claire
			for sd in [-1.0, 1.0]:
				_vee(root, c + lat * sd * (W + (1.0 - W) / 2), flow, 0.16, 0.04, 0.06 + 0.012, Gfx.mat(U.col(P.cap).lightened(0.35), {"outline": false}))
		"lumiere":
			# filet bleu des employés, à peine lumineux
			for sd in [-1.0, 1.0]:
				_vee(root, c + lat * sd * (W + (1.0 - W) / 2), flow, 0.16, 0.035, 0.06 + 0.012, Gfx.mat(Color("#9fd0ff"), {"em": 0x3a86e0, "emi": 0.9, "outline": false}))
		"ecume":
			# écume à la surface
			for f in [-0.45, 0.45]:
				_vee(root, c + flow * f, flow, 0.3, 0.07, WY + 0.03, Gfx.mat(Color("#f4fbf6"), {"op": 0.75}))
		"galets":
			# galets clairs posés en V au fond, vus à travers l'eau
			for i in 5:
				var j := i - 2
				var q := c + flow * (0.18 - absf(j) * 0.14) + lat * j * 0.14
				Gfx.part(root, Gfx.sph(0.09, 8), 0xfff6e0, q.x, WY - 0.1, q.z, {"cast": false, "outline": false}).scale.y = 0.5
		"sillage":
			pass

## Un chevron pointé dans le sens du courant (deux branches).
static func _vee(root: Node3D, c: Vector3, flow: Vector3, len: float, th: float, y: float, m: Material) -> void:
	var ang := atan2(flow.x, flow.z)
	for sd in [-1.0, 1.0]:
		var a: float = ang + sd * 0.75
		var dir := Vector3(sin(a), 0, cos(a))
		var q := c - dir * len * 0.5 + flow * len * 0.35
		var b := Gfx.part(root, Gfx.box(th, 0.02, len), 0, q.x, y, q.z, {"mat": m, "cast": false})
		b.rotation.y = a

## ----------------------------------------------------------------- feuilles chargées
static func _pad(root: Node3D, p: Vector3, dir: Vector3, item: String) -> void:
	var n := Node3D.new()
	root.add_child(n)
	n.position = p + Vector3(0, WY, 0)
	n.rotation.y = atan2(dir.x, dir.z) + U.rnd(-0.3, 0.3)
	n.scale = Vector3.ONE * 1.25
	Gfx.part(n, Gfx.cyl(0.38, 0.38, 0.03, 14), 0x4f8a3a, 0, 0.03, 0, {"cast": false})
	# encoche de la feuille, vers l'arrière
	Gfx.part(n, Gfx.box(0.03, 0.035, 0.3), 0x3a6a2a, 0.0, 0.035, -0.22, {"outline": false, "cast": false})
	RuLook._item(n, item, 0.05)
	if P.has("lotus") and randf() < 0.3:
		RuLook._lotus(n, Vector3(0.22, 0.05, 0.12), 0.6)
	if P.chev == "sillage":
		# sillage en V derrière la feuille
		var m := Gfx.mat(Color("#eaf6f0"), {"op": 0.55})
		for sd in [-1.0, 1.0]:
			var b := Gfx.part(n, Gfx.box(0.05, 0.015, 0.34), 0, sd * 0.2, 0.012, -0.48, {"mat": m, "cast": false})
			b.rotation.y = sd * 0.45

static func _reeds(root: Node3D, p: Vector3) -> void:
	for i in randi_range(2, 4):
		var q := p + Vector3(U.rnd(-0.1, 0.1), 0, U.rnd(-0.1, 0.1))
		var h := U.rnd(0.7, 1.05)
		var r := Gfx.part(root, Gfx.cyl(0.015, 0.02, h, 5), 0x6f9a3a, q.x, WY + h / 2, q.z, {"cast": false})
		r.rotation.z = U.rnd(-0.15, 0.15)
		if randf() < 0.6:
			Gfx.part(root, Gfx.cyl(0.04, 0.04, 0.14, 6), 0x6a3e1e, q.x, WY + h - 0.05, q.z, {"cast": false})

## ----------------------------------------------------------------- tourniquet d'aiguillage
static func _tourniquet(root: Node3D, p: Vector3) -> void:
	var post: int = 0xa8a39a if P.turn == "laiton" else WOOD
	var paddle: int = {"laiton": 0xb8903a, "follet": 0x3f6c96, "lotus": 0x6a4a2e}.get(P.turn, 0xb07a3e)
	if P.turn == "laiton":
		Gfx.part(root, Gfx.cyl(0.16, 0.2, 2.3, 10), post, p.x, BED + 1.15, p.z, {"tex": "stone"})
	else:
		Gfx.part(root, Gfx.cyl(0.1, 0.1, 2.5, 8), post, p.x, BED + 1.25, p.z)
	# quatre aubes qui trempent dans l'eau
	for i in 4:
		var a := TAU * i / 4 + 0.35
		var col: int = paddle
		if P.turn == "follet" and i % 2 == 1:
			col = 0xe8e0d0
		var pd := Gfx.part(root, Gfx.box(0.72, 0.5, 0.06), col, p.x + cos(a) * 0.42, WY + 0.08, p.z + sin(a) * 0.42, {"tex": "wood"})
		pd.rotation.y = -a
	var top := BED + 2.5
	match P.turn:
		"bleu":
			Gfx.part(root, Gfx.cone(0.7, 0.6, 8), 0x3a5ab0, p.x, top + 0.25, p.z, {"tex": "tile"})
			Gfx.part(root, Gfx.sph(0.12, 8), 0, p.x, top + 0.6, p.z, {"mat": Gfx.glow(Color(0.6, 1.5, 2.8)), "cast": false})
		"chaume":
			Gfx.part(root, Gfx.cone(0.75, 0.7, 8), 0xc8a456, p.x, top + 0.3, p.z, {"tex": "thatch"})
			RuLook._frog(root, Vector3(p.x, top + 0.62, p.z), 1.6)
		"laiton":
			Gfx.part(root, Gfx.hemi(0.5, 14), 0x5aa090, p.x, top - 0.1, p.z, {"em": 0x1a4a40, "emi": 0.2})
			Gfx.part(root, Gfx.cyl(0.03, 0.03, 0.4, 6), 0x8a6a2a, p.x, top + 0.55, p.z, {"cast": false})
			var lan := Gfx.part(root, Gfx.sph(0.13, 10), 0, p.x + 0.42, top - 0.45, p.z, {"mat": Gfx.glow(Color(2.6, 1.8, 0.8)), "cast": false})
			lan.scale.y = 1.3
			Gfx.part(root, Gfx.box(0.42, 0.04, 0.04), 0x8a6a2a, p.x + 0.21, top - 0.25, p.z, {"cast": false})
		"follet":
			Gfx.part(root, Gfx.cone(0.68, 0.55, 8), 0x3a5ab0, p.x, top + 0.22, p.z, {"tex": "tile"})
			# lanterne à feu follet, comme aux portes de service
			Gfx.part(root, Gfx.box(0.5, 0.04, 0.04), WOOD, p.x + 0.25, top - 0.15, p.z, {"cast": false})
			var lan := Gfx.part(root, Gfx.sph(0.14, 10), 0, p.x + 0.5, top - 0.38, p.z, {"mat": Gfx.glow(Color(0.7, 1.5, 2.8)), "cast": false})
			lan.scale.y = 1.4
		"lotus":
			Gfx.part(root, Gfx.cone(0.7, 0.55, 8), 0x4a505c, p.x, top + 0.22, p.z, {"tex": "tile"})
			RuLook._lotus(root, Vector3(p.x, top + 0.5, p.z), 1.6)

## ----------------------------------------------------------------- route et passages
static func _road(root: Node3D) -> void:
	var x := ROAD_X * C
	var br := BMesh.bridge()
	br.position = _w(Vector2i(ROAD_X, -BR))
	br.rotation.y = PI / 2
	root.add_child(br)
	var gaps := [[-BR * C - 3.0, -BR * C + 3.0], [BR * C - 1.0, BR * C + 1.0], [16.0, 16.0]]
	var z := -16.0
	for gp in gaps:
		if gp[0] > z:
			Gfx.part(root, Gfx.box(2.0, 0.04, gp[0] - z), Color("#a5814f"), x, 0.0, (z + gp[0]) / 2, {"outline": false, "tex": "dirt", "cast": false})
		z = gp[1]

## Passage du canal du sud sous la route.
static func _crossing(root: Node3D, p: Vector3) -> void:
	var cap: int = P.cap
	match P.cross:
		"dalle", "voute", "balustre", "grille":
			# dalle de pierre au ras de la route ; la terre de la route continue dessus
			Gfx.part(root, Gfx.box(2.0, 0.2, 2.0), cap, p.x, -0.07, p.z, {"tex": "stone"})
			Gfx.part(root, Gfx.box(1.9, 0.04, 1.6), Color("#a5814f"), p.x, 0.04, p.z, {"outline": false, "tex": "dirt", "cast": false})
			for sx in [-1.0, 1.0]:
				var q := p + Vector3(sx * 0.96, 0, 0)
				match P.cross:
					"voute":
						var arc := Gfx.part(root, Gfx.arc_mesh(0.5, 0.08, PI, 10, 5), cap, q.x, WY - 0.05, q.z, {"tex": "stone"})
						arc.rotation.y = PI / 2
						arc.scale = Vector3(1, 0.7, 1)
					"balustre":
						for i in 5:
							Gfx.part(root, Gfx.cyl(0.05, 0.07, 0.42, 8), cap, q.x, 0.24, q.z - 0.8 + i * 0.4, {"tex": "stone"})
						Gfx.part(root, Gfx.box(0.14, 0.08, 1.9), cap, q.x, 0.48, q.z, {"tex": "stone"})
					"grille":
						for i in 5:
							Gfx.part(root, Gfx.cyl(0.02, 0.02, 0.5, 5), 0x2e2e36, q.x, WY + 0.1, q.z - 0.4 + i * 0.2, {"cast": false})
						Gfx.part(root, Gfx.box(0.04, 0.04, 1.0), 0x2e2e36, q.x, WY + 0.32, q.z, {"cast": false})
					_:
						for lz in [-1.0, 1.0]:
							Gfx.part(root, Gfx.box(0.22, 0.12, 0.22), cap, q.x, 0.06, q.z + lz * 0.85, {"tex": "stone"})
		"planches":
			# tablier de planches sur des corbeaux de pierre
			for i in 8:
				Gfx.part(root, Gfx.box(0.24, 0.08, 2.1), 0x8a5e34, p.x - 0.84 + i * 0.24, 0.0, p.z, {"tex": "wood"})
			for sx in [-1.0, 1.0]:
				Gfx.part(root, Gfx.box(2.0, 0.12, 0.2), 0x5a3a1e, p.x, -0.1, p.z + sx * 0.75, {"tex": "wood"})

## ----------------------------------------------------------------- déversoir
static func _spout(root: Node3D) -> void:
	var g := BMesh.make("mine")
	Style.dress_building(g, float(D.half_of("mine")))
	g.position = Vector3(-9.0 - D.half_of("mine") - 0.6, 0, 0)
	g.rotation.y = -PI / 2
	root.add_child(g)
	# tête de gargouille sur la margelle du bout : elle crache le canal
	var p := Vector3(-8.75, 0, 0)
	Gfx.part(root, Gfx.box(0.5, 0.6, 1.0), P.cap, p.x - 0.1, 0.3, p.z, {"tex": "stone"})
	var h := Gfx.part(root, Gfx.box(0.5, 0.38, 0.46), U.col(P.stone).darkened(0.2), p.x + 0.25, 0.42, p.z, {"tex": "stone"})
	h.rotation.z = -0.2
	for sz in [-1.0, 1.0]:
		Gfx.part(root, Gfx.sph(0.055, 8), 0, p.x + 0.48, 0.52, p.z + sz * 0.12, {"mat": Gfx.glow(Color(0.6, 1.5, 2.8)), "cast": false})
		Gfx.part(root, Gfx.cone(0.06, 0.22, 5), U.col(P.stone).darkened(0.2), p.x + 0.15, 0.7, p.z + sz * 0.15, {"cast": false})
	var jet := Gfx.part(root, Gfx.cyl(0.08, 0.12, 0.6, 8), 0, p.x + 0.62, 0.0, p.z, {"mat": _water_mat(), "cast": false})
	jet.rotation.z = 0.35
