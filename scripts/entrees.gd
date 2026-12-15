class_name Entrees
## Modèles des accès au donjon (niveaux 2 à 10, trois types dès le niveau 3 : prudent = escalier,
## express = machine, casse-cou = saut ; règles dans D.KINDS / D.ACCESS) et façade « Guichet » de la grotte.
## En jeu, BMesh.make passe par `into` ; la planche de conception (capture « --planche=… ») aligne les modèles
## avec des héros de démonstration (`demo`).

const CAVES := ["guichet"]
## id du bâtiment -> fonction du modèle (« _<nom> ») quand ils diffèrent
const MODEL := {"rats": "fromagerie", "puits": "monteseau", "crypte": "mausolee", "ogres": "portail_ogre", "faille": "basalte",
	"plongeon": "grand_plongeoir", "portail": "portail_runes", "escalier": "escalier_royal", "gueule": "gueule_dragon"}
const LEVELS := {
	2: ["fromagerie"],
	3: ["clocher", "monteseau", "plongeoir"],
	4: ["mausolee", "corbillard", "tombe"],
	5: ["portail_ogre", "monteplats", "marmite"],
	6: ["basalte", "ascenseur", "toboggan"],
	7: ["embarcadere", "cloche", "grand_plongeoir"],
	8: ["galerie", "wagonnet", "tyrolienne"],
	9: ["bibliotheque", "portail_runes", "trappe"],
	10: ["escalier_royal", "wyverne", "gueule_dragon"],
}

## coin de la carte, loin des passants ; capture : --cam=-115,-115,zoom
const AT := Vector3(-115, 0, -115)
const STONE := 0x8a8478
const DSTONE := 0x5e5a64
const WOOD := 0x7a4a26
const DWOOD := 0x5a3720
const IRON := 0x4a4a52
const ROPE := 0xc8b080
const GOLD := 0xffc531
const HOLE := 0x07040a
const MOSS := 0x6f9a3e
const BONE := 0xf0e8d4

static var n: Node3D
## héros de démonstration (planche seulement)
static var demo := false
## effets du bâtiment (fumée, étincelles), lus par Building
static var fx := []

# ---------------------------------------------------------------- mise en scène

## spec : « grotte:<id> », « acces:<id> », « n<niveau> » (les accès d'un niveau côte à côte),
## « grottes » (les cinq en rangée).
static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	Gfx.part(G.world, Gfx.box(160, 0.1, 160), Color("#5f8a34"), AT.x, -0.05, AT.z, {"tex": "grass"})
	var ids := []
	var gap := 7.5
	demo = true
	if spec.begins_with("grotte:"):
		ids = ["grotte_" + spec.get_slice(":", 1)]
	elif spec.begins_with("acces:"):
		ids = [spec.get_slice(":", 1)]
	elif spec == "grottes":
		ids = CAVES.map(func(c): return "grotte_" + c)
		gap = 15.0
	elif spec.begins_with("n"):
		ids = LEVELS.get(int(spec.substr(1)), [])
	demo = true
	var right := Vector3(1, 0, -1).normalized()
	for i in ids.size():
		var m := make(ids[i])
		m.position = AT + right * (i - (ids.size() - 1) / 2.0) * gap
		m.rotation.y = PI / 4 - 0.3
	print("[planche] ", spec, " : ", ids)

static func make(id: String) -> Node3D:
	var m := Node3D.new()
	G.world.add_child(m)
	if id.begins_with("grotte_"):
		n = m
		Callable(Entrees, "_" + id.substr(7)).call()
	else:
		into(m, id)
	return m

## Construit l'accès `id` dans `node`, ramené à l'emprise du bâtiment ; renvoie ses effets.
static func into(node: Node3D, id: String) -> Array:
	n = node
	fx = []
	var f: String = "_" + MODEL.get(id, id)
	if has_method_static(f):
		Callable(Entrees, f).call()
	else:
		push_warning("Entrees : modèle inconnu " + id)
	if D.B.has(id):
		var k := fit(node, D.half_of(id) * 1.1)
		for e in fx:
			for key in e:
				if e[key] is Vector3:
					e[key] *= k
	return fx

## Réduit le modèle (si besoin) pour qu'il tienne dans ±h autour de son centre.
static func fit(node: Node3D, h: float) -> float:
	var ext := _extent(node, Transform3D.IDENTITY)
	if ext <= h:
		return 1.0
	var k := h / ext
	var sc := Transform3D(Basis.from_scale(Vector3(k, k, k)), Vector3.ZERO)
	for c in node.get_children():
		if c is Node3D:
			c.transform = sc * c.transform
		if c is OmniLight3D:
			c.omni_range *= k
	return k

static func _extent(node: Node3D, t: Transform3D) -> float:
	var e := 0.0
	for c in node.get_children():
		if not (c is Node3D) or c is Light3D or c is Label3D:
			continue
		var ct: Transform3D = t * c.transform
		if c is MeshInstance3D and c.mesh != null:
			var bb: AABB = ct * c.mesh.get_aabb()
			e = maxf(e, maxf(maxf(absf(bb.position.x), absf(bb.end.x)), maxf(absf(bb.position.z), absf(bb.end.z))))
		e = maxf(e, _extent(c, ct))
	return e

static func has_method_static(m: String) -> bool:
	for d in (Entrees as Script).get_script_method_list():
		if d.name == m:
			return true
	return false

# ---------------------------------------------------------------- briques

static func _p(mesh: Mesh, col, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	return Gfx.part(n, mesh, col, x, y, z, o)

static func bx(w: float, h: float, d: float, col, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	return _p(Gfx.box(w, h, d), col, x, y, z, o)

static func cy(t: float, b: float, h: float, col, x: float, y: float, z: float, o: Dictionary = {}, s: int = 12) -> MeshInstance3D:
	return _p(Gfx.cyl(t, b, h, s), col, x, y, z, o)

static func sp(r: float, col, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	return _p(Gfx.sph(r, 12), col, x, y, z, o)

static func cn(r: float, h: float, col, x: float, y: float, z: float, o: Dictionary = {}, s: int = 10) -> MeshInstance3D:
	return _p(Gfx.cone(r, h, s), col, x, y, z, o)

static func rock(r: float, x: float, y: float, z: float, sx: float, sy: float, sz: float, col) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = 10
	m.rings = 5
	var p := _p(m, col, x, y, z, {"tex": "paint"})
	p.scale = Vector3(sx, sy, sz)
	return p

static func lump(r: float, x: float, y: float, z: float, sx: float, sy: float, sz: float, col) -> MeshInstance3D:
	var p := _p(Gfx.lump_mesh(r, x * 0.7 + 3.1, z * 0.7 + 1.3), col, x, y, z, {"tex": "paint"})
	p.scale = Vector3(sx, sy, sz)
	return p

static func glow(r: float, c: Color, x: float, y: float, z: float) -> MeshInstance3D:
	return sp(r, 0, x, y, z, {"mat": Gfx.glow(c), "cast": false})

static func hole(rx: float, rz: float, x: float, z: float, y: float = 0.03, col = HOLE) -> MeshInstance3D:
	var h := cy(1, 1, 0.04, col, x, y, z, {"outline": false, "cast": false}, 28)
	h.scale = Vector3(rx, 1, rz)
	return h

static func roof(w: float, h: float, d: float, col, x: float, y: float, z: float, tex: String = "tile") -> MeshInstance3D:
	return _p(Gfx.roof_mesh(w, h, d), col, x, y, z, {"tex": tex})

static func light(col: int, e: float, r: float, p: Vector3) -> void:
	var L := OmniLight3D.new()
	L.light_color = U.col(col)
	L.light_energy = e
	L.omni_range = r
	L.position = p
	n.add_child(L)

static func torch(x: float, z: float, h: float = 1.3, c: Color = Color(2.4, 1.2, 0.2)) -> void:
	cy(0.06, 0.08, h, 0x4a2e18, x, h / 2, z)
	cy(0.15, 0.11, 0.2, 0x2a2a2a, x, h + 0.05, z)
	cn(0.14, 0.4, 0, x, h + 0.33, z, {"mat": Gfx.glow(c), "cast": false})
	light(0xff9a3a if c.r > c.g else (0x7affc0 if c.g > c.b else 0xb08aff), 1.2, 6, Vector3(x, h + 0.6, z + 0.3))

static func panneau(text: String, w: float, x: float, y: float, z: float, ry: float = 0.0, bg: String = "#7a4a26", post: bool = true) -> void:
	if post:
		cy(0.06, 0.07, y, DWOOD, x, y / 2, z - 0.06)
	Gfx.sign_board(n, text, w, 0.4, x, y, z, ry, bg)

## Cylindre tendu entre deux points (cordes, câbles, rails, chaînes).
static func beam(a: Vector3, b: Vector3, r: float, col, o: Dictionary = {}) -> MeshInstance3D:
	var d := b - a
	var l := d.length()
	var m := cy(r, r, snappedf(l, 0.01), col, (a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2, o, 6)
	var yv := d / l
	var xv := yv.cross(Vector3.FORWARD)
	if xv.length() < 0.01:
		xv = yv.cross(Vector3.RIGHT)
	xv = xv.normalized()
	m.basis = Basis(xv, yv, xv.cross(yv))
	return m

## Marches qui s'enfoncent vers -z en s'assombrissant, entre deux murets ; fond noir.
static func stairs(x: float, z: float, w: float, steps: int, d: float, top: float, col: int, walls: int = -1) -> void:
	var c := U.col(col)
	for i in steps:
		var h := top * (1.0 - float(i) / steps) + 0.04
		bx(w, h, d, c.darkened(0.75 * i / steps), x, h / 2, z - i * d, {"outline": i < 2})
	bx(w, top + 0.3, 0.1, HOLE, x, (top + 0.3) / 2, z - steps * d + d / 2, {"outline": false})
	if walls >= 0:
		var L := steps * d
		for sx in [-1.0, 1.0]:
			bx(0.3, top + 0.3, L + 0.1, walls, x + sx * (w / 2 + 0.15), (top + 0.3) / 2, z - L / 2 + d / 2)

static func bat(x: float, y: float, z: float, s: float = 1.0) -> void:
	sp(0.11 * s, 0x3a2a48, x, y, z)
	for k in [-1.0, 1.0]:
		bx(0.3 * s, 0.03, 0.16 * s, 0x5a4468, x + k * 0.2 * s, y + 0.04, z, {"outline": false}).rotation.z = k * 0.45
	for k in [-0.04, 0.04]:
		glow(0.025, Color(2.6, 0.4, 0.4), x + k * s, y + 0.03, z + 0.1 * s)

static func book(x: float, y: float, z: float, col: int, r := Vector3.ZERO) -> void:
	var b := bx(0.34, 0.08, 0.26, col, x, y, z)
	b.rotation = r
	bx(0.3, 0.06, 0.02, 0xf6ebcd, x, y, z + 0.12, {"outline": false}).rotation = r

## Héros pour l'échelle et l'action. pose : « jump » (bras levés, penché), « hang » (bras en l'air), « sit ».
static func hero(cls: String, tunic: int, x: float, y: float, z: float, ry: float = 0.0, pose: String = "") -> Node3D:
	if not demo:
		return null
	var c := Chars.make_char(tunic)
	Chars.outfit(c.b, cls, tunic)
	var g: Node3D = c.g
	g.position = Vector3(x, y, z)
	g.rotation.y = ry
	match pose:
		"jump":
			c.b.rotation.x = 0.55
			c.lh.position = Vector3(-0.3, 1.55, 0.15)
			c.rh.position = Vector3(0.3, 1.55, 0.15)
		"hang":
			c.lh.position = Vector3(-0.12, 1.6, 0.0)
			c.rh.position = Vector3(0.12, 1.6, 0.0)
		"wave":
			c.rh.position = Vector3(0.36, 1.45, 0.1)
		"sit":
			c.b.position.y = -0.25
	n.add_child(g)
	return g

# ================================================================= GROTTES (niveau 1)

## La grotte (niveau 1) en attraction payante : la façade « Guichet ».
## Planche : roche, bouche et étais autour de la façade (en jeu, Cave.build pose les siens).
static func _guichet() -> void:
	lump(4.2, 0, 0.0, -3.0, 1.4, 1.0, 1.0, 0x8b8197)
	lump(2.6, -4.3, -0.2, -2.2, 1.0, 0.9, 1.0, 0x948aa0)
	lump(2.3, 4.6, 0.0, -2.5, 1.0, 1.1, 1.0, 0x7e7489)
	sp(1.6, HOLE, 0, 1.0, 1.0, {"outline": false}).scale = Vector3(1.0, 1.2, 0.5)
	for sx in [-1.0, 1.0]:
		bx(0.32, 2.9, 0.32, 0x6b4424, sx * 1.5, 1.45, 1.4)
	bx(3.8, 0.38, 0.4, 0x6b4424, 0, 2.95, 1.4)
	guichet_front(n, 1.4)
	hero("ranger", 0x4a8a3a, 0.1, 0, 4.0, PI)
	hero("clerc", 0xe8e0c8, -0.2, 0, 4.8, PI + 0.2)
	hero("guerrier", 0xc0402a, 0.2, 0, 5.6, PI - 0.2)

## Banderole, guirlande, tourniquet, file balisée, billetterie et souvenirs devant l'entrée
## (z0 : façade de la bouche ; +z vers la ville).
static func guichet_front(node: Node3D, z0: float) -> void:
	n = node
	for sx in [-1.0, 1.0]:
		cy(0.08, 0.1, 4.6, 0xb08a5a, sx * 2.9, 2.3, z0 + 1.2)
		cn(0.16, 0.4, GOLD, sx * 2.9, 4.8, z0 + 1.2)
	bx(5.4, 0.9, 0.06, 0xc83a2a, 0, 4.0, z0 + 1.2)
	Gfx.sign_board(n, "LA GROTTE ! Frissons garantis", 5.0, 0.6, 0, 4.0, z0 + 1.26, 0, "#c83a2a")
	for i in 11:
		var t := i / 10.0
		glow(0.09, [Color(3, 2.2, 0.4), Color(3, 0.8, 0.6), Color(0.8, 2.6, 1.2)][i % 3], -2.9 + t * 5.8, 3.3 - sin(t * PI) * 0.5, z0 + 1.2)
	# tourniquet et file balisée
	cy(0.12, 0.12, 0.9, IRON, 0, 0.45, z0 + 1.5)
	for k in 3:
		bx(0.7, 0.06, 0.06, 0xa0a0a8, 0, 0.85, z0 + 1.5).rotation.y = k * TAU / 3
	for i in 4:
		for sx in [-1.0, 1.0]:
			cy(0.05, 0.08, 0.9, GOLD, sx * 0.8, 0.45, z0 + 1.9 + i * 0.8)
			if i < 3:
				beam(Vector3(sx * 0.8, 0.8, z0 + 1.9 + i * 0.8), Vector3(sx * 0.8, 0.8, z0 + 2.7 + i * 0.8), 0.03, 0xc83a2a, {"outline": false})
	# billetterie
	var bz := z0 + 3.2
	bx(1.5, 1.7, 1.3, 0xe8d8b0, 3.4, 0.85, bz)
	roof(1.9, 0.8, 1.7, 0xc83a2a, 3.4, 1.7, bz)
	bx(0.8, 0.5, 0.06, 0xffd37a, 3.4, 1.1, bz + 0.67, {"em": 0xffa53a, "emi": 1.2, "outline": false})
	bx(1.6, 0.08, 0.4, WOOD, 3.4, 0.8, bz + 0.8)
	Gfx.sign_board(n, "Billets", 1.0, 0.3, 3.4, 2.75, bz + 0.4, 0, "#2a4a7a")
	# présentoir à souvenirs
	bx(1.2, 1.4, 0.2, WOOD, -3.4, 0.7, bz)
	for k in 4:
		bx(0.38, 0.4, 0.04, [0xe0e0e0, 0xc83a2a, 0x3a5ac0, GOLD][k], -3.65 + (k % 2) * 0.5, 0.95 + (k / 2) * 0.48, bz + 0.12, {"outline": false})
	Gfx.sign_board(n, "J'ai survécu !", 1.4, 0.3, -3.4, 1.65, bz + 0.16, 0, "#2a6a3a")

# ================================================================= NIVEAU 2

## Trappe de la fromagerie : échoppe de fromager, trappe ouverte dans le sol et échelle.
static func _fromagerie() -> void:
	bx(2.8, 1.8, 2.0, 0xe8d8b0, 0, 0.9, -1.2)
	roof(3.2, 1.0, 2.4, 0xe0a030, 0, 1.8, -1.2)
	bx(2.4, 0.8, 0.6, WOOD, 0, 0.4, 0.1)
	for i in 3:
		var w := cy(0.32, 0.32, 0.2, GOLD, -0.7 + i * 0.7, 0.9, 0.1)
		w.rotation.z = 0.1 * i
	# grosse meule-enseigne
	var ch := cy(0.6, 0.6, 0.35, GOLD, 0, 3.0, -0.1, {}, 3)
	ch.rotation.x = PI / 2
	for q in [[-0.15, 3.05], [0.18, 2.85], [0.05, 3.25]]:
		sp(0.08, 0xd08a1a, q[0], q[1], 0.1, {"outline": false, "cast": false})
	# trappe
	bx(1.6, 0.12, 1.3, DWOOD, 1.2, 0.06, 1.7)
	bx(1.3, 0.14, 1.0, HOLE, 1.2, 0.07, 1.7, {"outline": false})
	var lid := bx(1.3, 0.08, 1.0, 0x8a5a32, 1.2, 0.55, 1.15)
	lid.rotation.x = -1.2
	for sx in [-0.3, 0.3]:
		cy(0.04, 0.04, 1.6, DWOOD, 1.2 + sx, 0.75, 1.95).rotation.x = -0.25
	for i in 3:
		bx(0.6, 0.05, 0.05, DWOOD, 1.2, 0.5 + i * 0.4, 2.0 - i * 0.1)
	# queue de rat qui dépasse, yeux dans le trou
	beam(Vector3(0.8, 0.1, 1.9), Vector3(0.2, 0.15, 2.5), 0.03, 0xe8a0a0, {"outline": false})
	for k in [-0.07, 0.07]:
		glow(0.04, Color(3, 0.8, 0.4), 1.35 + k, 0.16, 1.6)
	panneau("Fromages & sous-sol", 1.8, -1.6, 1.3, 1.2, 0.3, "#6a5a2a")

# ================================================================= NIVEAU 3 — chauves-souris

## Prudent : clocher enterré, on n'en voit que le beffroi ; escalier en colimaçon.
static func _clocher() -> void:
	var t := Node3D.new()
	t.rotation.z = 0.06
	n.add_child(t)
	var keep := n
	n = t
	for q in [[0, -1.15, 2.6, 0.3], [0, 1.15, 2.6, 0.3], [-1.15, 0, 0.3, 2.0], [1.15, 0, 0.3, 2.0]]:
		bx(q[2], 0.5, q[3], 0x8a8478, q[0], 0.25, q[1])
	hole(1.0, 1.0, 0, 0, 0.04)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(0.4, 2.4, 0.4, 0x9a948a, sx * 1.1, 1.7, sz * 1.1)
	for q in [[0, -1.1, 2.6, 0.4], [0, 1.1, 2.6, 0.4], [-1.1, 0, 0.4, 2.6], [1.1, 0, 0.4, 2.6]]:
		bx(q[2], 0.4, q[3], 0x8a8478, q[0], 3.1, q[1])
	var r := cn(2.2, 2.0, 0x6a4a8a, 0, 4.3, 0, {"tex": "tile"}, 4)
	r.rotation.y = PI / 4
	cy(0.03, 0.03, 0.8, IRON, 0, 5.6, 0)
	cn(0.15, 0.4, GOLD, 0, 6.1, 0).rotation.x = PI
	# cloche
	cy(0.22, 0.45, 0.6, 0xc08a3a, 0, 2.5, 0)
	sp(0.1, 0xc08a3a, 0, 2.15, 0)
	# colimaçon
	cy(0.12, 0.12, 1.6, 0x9a948a, 0, 0.6, 0)
	for i in 9:
		var a := i * 0.7
		var s := bx(0.7, 0.08, 0.28, U.col(0xb0a898).darkened(i * 0.08), sin(a) * 0.45, 1.25 - i * 0.14, cos(a) * 0.45)
		s.rotation.y = a + PI / 2
	n = keep
	for q in [[1.6, 4.2, 0.8], [-1.4, 4.8, -0.4], [0.6, 5.4, 1.4], [-2.0, 3.6, 1.0]]:
		bat(q[0], q[1], q[2])
	panneau("Clocher (entrée par le haut)", 2.2, 2.0, 1.2, 2.2, -0.3, "#4a3a6a")
	hero("clerc", 0xe8e0c8, -0.4, 0.5, 1.4, PI)

## Express : monte-seau ; un seau géant descendu au treuil dans le vieux puits.
static func _monteseau() -> void:
	cy(1.75, 1.85, 0.12, 0x7a766e, 0, 0.06, 0, {"cast": false}, 20)
	for i in 12:
		var a := i * TAU / 12
		bx(0.62, 0.85, 0.36, 0x9a948a if i % 2 else 0x86807a, sin(a) * 1.2, 0.5, cos(a) * 1.2).rotation.y = a
	cy(1.0, 1.0, 0.05, HOLE, 0, 0.82, 0, {"outline": false, "cast": false}, 20)
	for sx in [-1.0, 1.0]:
		beam(Vector3(sx * 1.8, 0, -0.6), Vector3(sx * 0.3, 3.6, 0), 0.12, DWOOD)
		beam(Vector3(sx * 1.8, 0, 0.6), Vector3(sx * 0.3, 3.6, 0), 0.12, DWOOD)
	cy(0.12, 0.12, 1.4, 0x8a5a32, 0, 3.5, 0).rotation.z = PI / 2
	# grande roue à manivelle
	var wh := _p(Gfx.arc_mesh(1.0, 0.07, TAU, 24), 0x8a5a32, 0.8, 3.5, 0)
	wh.rotation.y = PI / 2
	for k in 4:
		var s := bx(0.06, 2.0, 0.06, 0x8a5a32, 0.8, 3.5, 0)
		s.rotation.x = k * PI / 4
	# seau-nacelle avec un héros dedans
	beam(Vector3(0, 3.5, 0), Vector3(0, 1.9, 0), 0.03, ROPE, {"outline": false})
	cy(0.6, 0.48, 0.7, 0x8a5a32, 0, 1.55, 0)
	for y in [1.3, 1.8]:
		cy(0.62, 0.62, 0.06, IRON, 0, y, 0, {"outline": false})
	_p(Gfx.arc_mesh(0.6, 0.03, PI, 12), IRON, 0, 1.9, 0)
	hero("ranger", 0x4a8a3a, 0, 1.15, 0.05, 0.4, "wave")
	# contrepoids et liftier
	cy(0.25, 0.25, 0.5, IRON, -0.9, 2.2, 0.6)
	beam(Vector3(-0.9, 2.45, 0.6), Vector3(-0.6, 3.5, 0.2), 0.02, ROPE, {"outline": false})
	for q in [[1.4, 4.6, 0.6], [-1.2, 4.2, -0.8]]:
		bat(q[0], q[1], q[2])
	panneau("Monte-seau (2 par 2)", 1.8, 1.9, 1.1, 2.0, -0.3, "#4a3a6a")

## Casse-cou : plongeoir au-dessus du gouffre.
static func _plongeoir() -> void:
	hole(1.9, 1.7, 0, -0.3, 0.04)
	for i in 14:
		var a := i * TAU / 14
		rock(0.5, sin(a) * 2.1, 0.15, -0.3 + cos(a) * 1.9, 1.2, 0.6 + (i % 3) * 0.2, 1.0, 0x6a6470 if i % 2 else 0x7a7480)
	# tréteau et planche
	for sx in [-0.35, 0.35]:
		bx(0.12, 1.0, 0.12, DWOOD, sx, 0.5, 2.4)
		bx(0.12, 0.7, 0.12, DWOOD, sx, 0.35, 3.3)
	bx(0.6, 0.1, 3.2, 0xc89a5a, 0, 0.95, 1.4).rotation.x = 0.1
	bx(0.5, 0.06, 0.1, 0xc83a2a, 0, 0.75, -0.1)
	hero("guerrier", 0xc0402a, 0, 1.05, 0.25, 0, "jump")
	for q in [[0.6, 1.0, -0.6], [-0.8, 1.6, -0.2], [0.3, 2.4, -1.0], [-0.3, 0.6, 0.2]]:
		bat(q[0], q[1], q[2], 0.8)
	panneau("Saut de l'ange — criez fort", 2.2, -1.9, 1.3, 2.8, 0.3, "#4a3a6a")

# ================================================================= NIVEAU 4 — nécropole

## Prudent : mausolée ouvert sur un grand escalier de marbre.
static func _mausolee() -> void:
	bx(5.0, 0.14, 5.2, 0x6a7064, 0, 0.07, 0, {"cast": false})
	for sx in [-1.0, 1.0]:
		bx(0.5, 2.4, 3.4, 0x7e8490, sx * 1.35, 1.2, -0.6)
	bx(3.2, 2.4, 0.4, 0x7e8490, 0, 1.2, -2.2)
	stairs(0, 1.0, 2.2, 8, 0.36, 0.95, 0xb8bcc4)
	bx(3.4, 0.25, 3.8, 0x9a9ea6, 0, 2.5, -0.5)
	roof(3.6, 1.1, 3.9, 0x4a5a6a, 0, 2.62, -0.5)
	for sx in [-1.0, 1.0]:
		cy(0.17, 0.2, 2.4, 0xb0b4ba, sx * 1.25, 1.2, 1.25)
		torch(sx * 1.9, 1.8, 1.0, Color(0.4, 2.2, 1.2))
	sp(0.3, BONE, 0, 3.2, 1.45)
	for sx in [-0.11, 0.11]:
		sp(0.08, 0x1a1410, sx, 3.22, 1.7, {"outline": false, "cast": false})
	for q in [[-2.1, 0.8, 0.1], [2.15, 0.4, -0.12], [2.1, -1.6, 0.15]]:
		bx(0.5, 0.7, 0.16, 0xa4a8a8, q[0], 0.4, q[1]).rotation.z = q[2]
	light(0x5affb0, 2, 6, Vector3(0, 1.2, 1.8))
	panneau("Mausolée — visites", 1.8, -1.6, 1.2, 2.4, 0.3, "#2a3a3a")
	hero("clerc", 0xe8e0c8, 0.3, 0.75, 1.2, PI)

## Express : corbillard sur rails, le cercueil-wagonnet file dans la tombe.
static func _corbillard() -> void:
	# tertre et bouche de tombe
	rock(1.8, 0, 0.2, -1.8, 1.4, 0.9, 1.0, 0x6a7a5a)
	bx(2.2, 1.8, 0.6, 0x7e8490, 0, 0.9, -0.6)
	bx(1.4, 1.4, 0.1, HOLE, 0, 0.7, -0.28, {"outline": false})
	roof(2.6, 0.7, 0.9, 0x4a5a6a, 0, 1.8, -0.6)
	# rails qui descendent
	for x in [-0.42, 0.42]:
		beam(Vector3(x, 0.55, 3.2), Vector3(x, 0.05, -0.3), 0.04, 0x8a8a92, {"outline": false})
	for i in 6:
		bx(1.2, 0.06, 0.16, DWOOD, 0, 0.5 - i * 0.09, 2.9 - i * 0.6, {"outline": false})
	bx(1.6, 0.5, 1.6, 0x6a7064, 0, 0.25, 3.6)
	# cercueil sur roues
	var cf := Node3D.new()
	cf.position = Vector3(0, 0.62, 2.2)
	cf.rotation.x = 0.15
	n.add_child(cf)
	var keep := n
	n = cf
	bx(0.8, 0.4, 1.7, 0x5a3a2a, 0, 0.2, 0)
	bx(0.84, 0.06, 1.74, 0x3a2418, 0, 0.42, 0)
	for sx in [-0.42, 0.42]:
		for sz in [-0.55, 0.55]:
			cy(0.12, 0.12, 0.06, IRON, sx, 0.0, sz).rotation.z = PI / 2
	n = keep
	hero("magicien", 0x3a5ac0, 0, 0.75, 2.4, 0.2, "sit")
	# cloche du croque-mort
	cy(0.06, 0.07, 2.0, DWOOD, 1.4, 1.0, 3.6)
	bx(0.5, 0.06, 0.06, DWOOD, 1.2, 2.0, 3.6)
	cy(0.08, 0.16, 0.22, 0xc08a3a, 1.05, 1.85, 3.6)
	panneau("Dernier voyage — 1 or", 1.8, -1.6, 1.2, 3.4, 0.3, "#2a3a3a")

## Casse-cou : tombe fraîche, on saute dans la fosse.
static func _tombe() -> void:
	bx(1.3, 0.06, 2.3, 0x4a3a2a, 0, 0.03, 0)
	bx(1.0, 0.08, 2.0, HOLE, 0, 0.05, 0, {"outline": false})
	rock(1.0, 1.4, 0.1, 0.1, 0.8, 0.5, 1.4, 0x6a4a30)
	var sh := cy(0.04, 0.04, 1.4, DWOOD, 1.5, 0.9, -0.2)
	sh.rotation.z = 0.25
	bx(0.3, 0.4, 0.04, 0x9a9aa2, 1.65, 0.3, -0.2).rotation.z = 0.25
	bx(1.0, 1.2, 0.22, 0xa4a8a8, 0, 0.6, -1.4)
	cy(0.5, 0.5, 0.22, 0xa4a8a8, 0, 1.2, -1.4).rotation.x = PI / 2
	Gfx.sign_board(n, "Ci-gît l'entrée", 0.9, 0.3, 0, 0.85, -1.27, 0, "#5a5e66")
	for q in [[-0.7, -1.1], [0.7, -1.2], [-0.8, 1.3]]:
		cy(0.02, 0.02, 0.3, 0x4a8a2a, q[0], 0.15, q[1])
		sp(0.08, 0xe85a8a, q[0], 0.32, q[1], {"outline": false})
	# fantôme encourageant
	sp(0.4, 0xe8f4ff, -1.4, 1.6, 0.4, {"op": 0.7}).scale = Vector3(1, 1.3, 1)
	cn(0.4, 0.6, 0xe8f4ff, -1.4, 1.0, 0.4, {"op": 0.7}).rotation.x = PI
	for k in [-0.12, 0.12]:
		sp(0.06, 0x101820, -1.4 + k, 1.7, 0.76, {"outline": false})
	hero("guerrier", 0xc0402a, -0.95, 0.05, 1.1, PI * 0.75, "jump")
	light(0x8acaff, 1.2, 5, Vector3(-1.4, 1.6, 1.2))
	panneau("Saut libre", 1.2, 1.8, 1.1, 1.9, -0.3, "#2a3a3a")

# ================================================================= NIVEAU 5 — ogres

## Prudent : grand portail d'ogre entrouvert, marches géantes… et un petit escalier à côté.
static func _portail_ogre() -> void:
	rock(2.4, 0, 0.6, -1.4, 1.3, 1.5, 0.7, 0x8a7a68)
	rock(1.4, -2.2, 0.2, -0.8, 0.8, 1.6, 0.8, 0x7a6c5c)
	rock(1.4, 2.2, 0.2, -0.8, 0.8, 1.4, 0.8, 0x968673)
	for sx in [-1.0, 1.0]:
		bx(0.55, 3.8, 0.6, 0x9a9084, sx * 1.4, 1.9, -0.1)
		cn(0.18, 0.8, 0xfff3d6, sx * 1.4, 4.2, -0.1).rotation.z = -sx * 0.3
	bx(3.4, 0.6, 0.7, 0x9a9084, 0, 3.9, -0.1)
	bx(2.3, 3.6, 0.1, HOLE, 0, 1.8, -0.2, {"outline": false})
	var dr := bx(1.15, 3.5, 0.18, 0x7a4a26, -0.95, 1.75, 0.35)
	dr.rotation.y = 0.9
	# marches d'ogre (hautes) et escalier pour humains
	for i in 3:
		bx(2.2, 0.7 - i * 0.2, 0.7, U.col(0x9a9084).darkened(i * 0.15), 0.3, (0.7 - i * 0.2) / 2, 1.6 - i * 0.7)
	for i in 6:
		bx(0.5, 0.12 * (6 - i), 0.22, 0xb08a5a, 1.65, 0.06 * (6 - i), 2.2 - i * 0.22)
	Gfx.sign_board(n, "Escalier pour petits", 1.0, 0.25, 1.65, 1.1, 2.4, 0, "#8a4a1a")
	cy(0.03, 0.03, 0.9, DWOOD, 1.65, 0.55, 2.35)
	for sx in [-1.0, 1.0]:
		var cl := cy(0.17, 0.07, 1.4, 0x6b4424, sx * 0.28, 4.0, 0.4)
		cl.rotation.z = sx * 0.9
	panneau("Réfectoire — entrée", 1.8, -2.0, 1.4, 2.0, 0.3, "#8a4a1a")
	hero("guerrier", 0xc0402a, 1.65, 0.75, 1.6, PI)

## Express : monte-plats ; les héros descendent sous une cloche de service.
static func _monteplats() -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(0.25, 3.6, 0.25, DWOOD, sx * 1.2, 1.8, sz * 1.2)
	bx(2.7, 0.3, 2.7, WOOD, 0, 3.6, 0)
	roof(3.0, 0.9, 3.0, 0xb86a2a, 0, 3.75, 0)
	cy(0.35, 0.35, 0.2, IRON, 0, 3.3, 0).rotation.x = PI / 2
	bx(2.2, 0.1, 2.2, HOLE, 0, 0.04, 0, {"outline": false})
	for sx in [-1.0, 1.0]:
		beam(Vector3(sx * 0.9, 3.3, 0), Vector3(sx * 0.9, 1.0, 0), 0.03, ROPE, {"outline": false})
	bx(1.9, 0.1, 1.9, 0xa0a0a8, 0, 0.95, 0)
	cy(0.95, 0.95, 0.06, 0xe8e8f0, 0, 1.03, 0, {}, 20)
	var cl := _p(Gfx.hemi(0.9), 0xd0d4dc, 0.0, 1.06, 0.0)
	cl.position = Vector3(0.6, 1.5, 0.9)
	cl.rotation.z = -1.0
	sp(0.08, GOLD, 0.0, 1.95, 0.9)
	hero("ranger", 0x4a8a3a, -0.3, 1.0, 0.0, 0.6, "wave")
	hero("clerc", 0xe8e0c8, 0.35, 1.0, -0.3, 0.2)
	# sonnette de service
	bx(0.6, 0.8, 0.5, WOOD, 1.8, 0.4, 1.6)
	_p(Gfx.hemi(0.16), GOLD, 1.8, 0.8, 1.6)
	panneau("Service en salle", 1.6, -1.9, 1.2, 1.9, 0.3, "#8a4a1a")

## Casse-cou : la marmite ; on plonge dans la soupe, qui fait toboggan.
static func _marmite() -> void:
	for i in 7:
		var a := i * TAU / 7
		rock(0.35, sin(a) * 1.4, 0.15, cos(a) * 1.4, 1, 0.7, 1, 0x6a6470)
	glow(0.6, Color(3, 1.0, 0.15), 0, 0.2, 0).scale = Vector3(1.6, 0.4, 1.6)
	sp(1.5, 0x2e2e34, 0, 1.5, 0).scale = Vector3(1, 0.8, 1)
	_p(Gfx.arc_mesh(1.25, 0.12, TAU, 28), 0x3a3a42, 0, 2.55, 0).rotation.x = PI / 2
	cy(1.2, 1.2, 0.05, 0x8ac83a, 0, 2.5, 0, {"outline": false, "em": 0x5a9a1a, "emi": 0.7}, 24)
	sp(0.25, 0x8ac83a, 0.4, 2.55, 0.2, {"em": 0x5a9a1a, "emi": 0.7}).scale.y = 0.4
	cy(0.05, 0.05, 1.2, BONE, -0.5, 2.9, -0.3).rotation.z = 0.5
	# échelle et planche d'appel
	for sx in [-0.3, 0.3]:
		beam(Vector3(1.0 + sx * 0.5, 0, 2.4 + sx), Vector3(0.6 + sx * 0.5, 2.6, 1.3 + sx), 0.05, DWOOD)
	for i in 5:
		var t := (i + 1) / 6.0
		bx(0.7, 0.05, 0.05, DWOOD, lerpf(1.0, 0.6, t), t * 2.6, lerpf(2.4, 1.3, t)).rotation.y = -0.45
	bx(0.4, 0.08, 1.1, 0xc89a5a, 0.4, 2.7, 1.1)
	hero("magicien", 0x3a5ac0, 0.35, 2.75, 1.0, PI, "jump")
	light(0xff8a3a, 1.6, 6, Vector3(0, 0.6, 1.8))
	fx.append({"smoke": Vector3(0, 2.7, 0)})
	panneau("Plat du jour : vous", 1.8, -2.0, 1.2, 1.6, 0.3, "#8a4a1a")

# ================================================================= NIVEAU 6 — démons

## Prudent : escalier taillé dans la faille, garde-fou de chaînes, lueur de lave.
static func _basalte() -> void:
	cy(2.6, 2.8, 0.14, 0x3a2e30, 0, 0.07, 0, {"cast": false}, 22)
	for i in 10:
		var a := i * TAU / 10
		if cos(a) > 0.7:
			continue
		rock(0.6, sin(a) * 2.2, 0.25, cos(a) * 2.0, 0.9, 0.8 + (i % 3) * 0.45, 0.8, 0x4a3a3e if i % 2 else 0x5a464a)
	stairs(0, 1.8, 1.4, 8, 0.4, 0.8, 0x5a464a, 0x3a2e34)
	glow(0.5, Color(3, 0.8, 0.12), 0, 0.12, -1.6).scale = Vector3(1.4, 0.2, 0.9)
	for sx in [-1.0, 1.0]:
		for i in 3:
			cy(0.06, 0.06, 1.0, IRON, sx * 1.15, 0.5 + 0.6 - i * 0.3, 1.8 - i * 1.2)
		beam(Vector3(sx * 1.15, 1.6, 1.8), Vector3(sx * 1.15, 1.0, -0.6), 0.025, 0x8a8a92, {"outline": false})
		cy(0.07, 0.1, 1.0, 0x2a2022, sx * 1.8, 0.6, 2.4)
		cn(0.17, 0.5, 0, sx * 1.8, 1.32, 2.4, {"mat": Gfx.glow(Color(2.8, 0.9, 0.15)), "cast": false})
	light(0xff6a20, 2.5, 6, Vector3(0, 1.0, -0.4))
	fx.append({"sparks": Vector3(0, 0.3, -1.6)})
	fx.append({"smoke": Vector3(0, 0.6, -1.4), "dark": true})
	panneau("Descente (tenez la chaîne)", 2.2, 2.2, 1.4, 2.2, -0.3, "#8a1a0a")
	hero("guerrier", 0xc0402a, 0, 0.75, 1.5, PI)

## Express : ascenseur infernal, cage de fer, pentagramme et diablotin liftier.
static func _ascenseur() -> void:
	glow(1.0, Color(2.8, 0.3, 0.2), 0, 0.02, 0).scale = Vector3(1.9, 0.02, 1.9)
	cy(1.6, 1.6, 0.05, 0x2a1a1a, 0, 0.04, 0, {"outline": false}, 5)
	bx(1.8, 0.08, 1.8, HOLE, 0, 0.08, 0, {"outline": false})
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(0.2, 4.6, 0.2, 0x3a3a44, sx * 1.1, 2.3, sz * 1.1)
	bx(2.6, 0.3, 2.6, 0x3a3a44, 0, 4.6, 0)
	var gr := _p(Gfx.arc_mesh(0.6, 0.12, TAU, 16), 0x6a6a74, 0, 5.2, 0)
	for k in 8:
		cn(0.1, 0.2, 0x6a6a74, sin(k * TAU / 8) * 0.75, 5.2 + cos(k * TAU / 8) * 0.75, 0).rotation.z = -k * TAU / 8
	gr.rotation.y = 0
	for sx in [-0.5, 0.5]:
		beam(Vector3(sx, 4.6, 0), Vector3(sx, 2.6, 0), 0.04, 0x8a8a92, {"outline": false})
	# cage
	bx(1.5, 0.1, 1.5, IRON, 0, 0.5, 0)
	bx(1.5, 0.1, 1.5, IRON, 0, 2.5, 0)
	for i in 6:
		var t := -0.7 + i * 0.28
		for q in [[t, 0.7], [t, -0.7], [0.7, t], [-0.7, t]]:
			cy(0.025, 0.025, 2.0, IRON, q[0], 1.5, q[1], {"outline": false})
	hero("magicien", 0x3a5ac0, 0, 0.55, 0, 0.4)
	# diablotin liftier
	sp(0.32, 0xc83a2a, 1.7, 0.45, 1.2)
	sp(0.22, 0xc83a2a, 1.7, 0.95, 1.2)
	for k in [-1.0, 1.0]:
		cn(0.05, 0.25, 0xe8dcc0, 1.7 + k * 0.12, 1.2, 1.2).rotation.z = -k * 0.3
		glow(0.035, Color(3, 2.6, 0.4), 1.7 + k * 0.07, 1.0, 1.4)
	cy(0.03, 0.03, 0.6, IRON, 2.0, 0.6, 1.2).rotation.z = 0.4
	light(0xff4020, 2.0, 6, Vector3(0, 1.0, 1.4))
	panneau("Ascenseur — descente seulement", 2.4, -2.0, 1.4, 1.8, 0.3, "#8a1a0a")

## Casse-cou : toboggan d'obsidienne en spirale autour d'un piton, jusqu'à la lave.
static func _toboggan() -> void:
	rock(0.7, 0, 1.7, 0, 0.8, 2.6, 0.8, 0x3a2e34)
	hole(1.3, 1.1, 1.9, 1.9, 0.04)
	glow(0.5, Color(3, 0.8, 0.12), 1.9, 0.06, 1.9).scale = Vector3(1.9, 0.1, 1.6)
	bx(0.9, 0.1, 0.9, 0x4a3a3e, 0, 3.5, 0)
	for i in 22:
		var a := i * 0.36
		var y := 3.3 - i * 0.14
		var r := 1.15
		var s := bx(0.75, 0.1, 0.48, 0x6a4a9a if i % 2 else 0x5a3a8a, sin(a) * r, y, cos(a) * r, {"em": 0x2a1a4a, "emi": 0.4})
		s.rotation = Vector3(0, a + PI / 2, -0.25)
		bx(0.08, 0.25, 0.48, 0x2a2032, sin(a) * (r + 0.38), y + 0.12, cos(a) * (r + 0.38)).rotation.y = a + PI / 2
	for i in 8:
		bx(0.4, 0.05, 0.05, DWOOD, -0.7, 0.4 + i * 0.4, -0.8)
	for sx in [-0.2, 0.2]:
		cy(0.04, 0.04, 3.4, DWOOD, -0.7 + sx, 1.7, -0.8)
	hero("ranger", 0x4a8a3a, sin(2.5) * 1.15, 3.3 - 7 * 0.14 + 0.1, cos(2.5) * 1.15, 2.5 + PI, "hang")
	light(0xff6a20, 2.5, 6, Vector3(1.6, 0.8, 2.2))
	fx.append({"sparks": Vector3(1.9, 0.2, 1.9)})
	panneau("Toboggan — sans freins", 2.0, -2.2, 1.3, 1.6, 0.3, "#8a1a0a")

# ================================================================= NIVEAU 7 — lac souterrain

## Prudent : embarcadère ; une barque suit le ruisseau sous une arche.
static func _embarcadere() -> void:
	bx(1.8, 0.05, 6.0, 0x2a5a8a, 0, 0.03, 0.4, {"em": 0x1a3a6a, "emi": 0.3})
	for sx in [-1.0, 1.0]:
		bx(0.35, 0.25, 6.0, 0x8a8478, sx * 1.05, 0.12, 0.4)
	rock(2.0, 0, 0.6, -2.8, 1.5, 1.2, 0.9, 0x6a7080)
	sp(1.0, HOLE, 0, 0.5, -2.2, {"outline": false}).scale = Vector3(1.0, 0.9, 0.5)
	# barque
	var b := sp(0.6, 0x8a5a32, 0, 0.12, 0.5)
	b.scale = Vector3(0.9, 0.35, 2.0)
	cy(0.03, 0.03, 0.8, DWOOD, 0, 0.5, 1.5)
	cy(0.1, 0.12, 0.2, 0x2a2a2a, 0, 0.95, 1.5)
	glow(0.08, Color(3, 2.2, 0.6), 0, 1.0, 1.5)
	hero("ranger", 0x4a8a3a, 0, 0.0, 0.3, PI, "sit")
	beam(Vector3(0.3, 0.3, 0.6), Vector3(1.2, 0.0, 0.0), 0.03, DWOOD)
	# ponton
	bx(1.4, 0.12, 2.0, 0xb08a5a, 1.9, 0.25, 1.8)
	for sz in [1.0, 2.6]:
		cy(0.08, 0.08, 0.8, DWOOD, 2.5, 0.3, sz)
	cy(0.06, 0.06, 1.3, DWOOD, 2.5, 0.65, 2.6)
	light(0x8acaff, 1.2, 6, Vector3(0, 1, -1))
	panneau("Croisière souterraine", 1.8, -2.2, 1.3, 1.6, 0.3, "#2a4a7a")

## Express : cloche de plongée sous une grue.
static func _cloche() -> void:
	cy(1.6, 1.7, 0.4, 0x8a8478, 0, 0.2, 0, {}, 20)
	cy(1.35, 1.35, 0.05, 0x1a3a6a, 0, 0.4, 0, {"outline": false, "em": 0x0a2a5a, "emi": 0.4}, 20)
	cy(0.18, 0.22, 4.4, DWOOD, -1.9, 2.2, -0.4)
	beam(Vector3(-1.9, 4.2, -0.4), Vector3(0, 4.0, 0), 0.12, DWOOD)
	beam(Vector3(-1.9, 2.8, -0.4), Vector3(-0.8, 4.1, -0.2), 0.08, DWOOD)
	beam(Vector3(0, 4.0, 0), Vector3(0, 2.6, 0), 0.03, 0x8a8a92, {"outline": false})
	cy(0.15, 0.15, 0.3, IRON, 0, 4.0, 0).rotation.x = PI / 2
	# cloche de bronze à hublots
	_p(Gfx.hemi(0.85), 0xc08a3a, 0, 1.55, 0).scale = Vector3(1, 1.2, 1)
	cy(0.88, 0.88, 0.15, 0xa0702a, 0, 1.5, 0, {}, 20)
	sp(0.12, 0xc08a3a, 0, 2.6, 0)
	for k in 3:
		var a := k * TAU / 3 + 0.3
		glow(0.15, Color(2.4, 2.2, 1.4), sin(a) * 0.72, 1.9, cos(a) * 0.72)
	# pompe à air
	bx(0.6, 0.8, 0.6, IRON, 1.9, 0.4, 1.3)
	cy(0.15, 0.15, 0.6, 0x6a6a74, 1.9, 1.1, 1.3)
	beam(Vector3(1.9, 0.8, 1.3), Vector3(0.5, 2.3, 0.3), 0.04, 0x2a2a2a, {"outline": false})
	hero("clerc", 0xe8e0c8, 2.3, 0, 2.2, -0.4)
	panneau("Cloche de plongée", 1.8, -1.8, 1.2, 2.0, 0.3, "#2a4a7a")

## Casse-cou : grand plongeoir au-dessus d'un tourbillon noir.
static func _grand_plongeoir() -> void:
	cy(1.8, 1.9, 0.3, 0x8a8478, 0, 0.15, 0.6, {}, 22)
	cy(1.55, 1.55, 0.05, 0x1a3a6a, 0, 0.31, 0.6, {"outline": false}, 22)
	for r in [1.1, 0.7, 0.35]:
		_p(Gfx.arc_mesh(r, 0.04, TAU * 0.8, 20), 0x6a9ac8, 0, 0.34, 0.6, {"outline": false}).rotation = Vector3(PI / 2, 0, r * 3)
	cy(0.25, 0.25, 0.04, HOLE, 0, 0.34, 0.6, {"outline": false}, 16)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			beam(Vector3(sx * 0.9, 0, -2.0 + sz * 0.9), Vector3(sx * 0.4, 4.6, -2.0 + sz * 0.4), 0.09, DWOOD)
	for y in [1.5, 3.0]:
		bx(1.6 - y * 0.2, 0.08, 1.6 - y * 0.2, DWOOD, 0, y, -2.0)
	bx(1.1, 0.12, 1.1, 0xb08a5a, 0, 4.6, -2.0)
	bx(0.5, 0.08, 2.0, 0xc89a5a, 0, 4.65, -0.8)
	for i in 10:
		bx(0.45, 0.04, 0.04, DWOOD, 0.55, 0.4 + i * 0.44, -1.55)
	hero("guerrier", 0xc0402a, 0, 4.7, -0.1, 0, "jump")
	glow(0.1, Color(2.4, 2.8, 3.0), 0, 0.36, 0.6)
	panneau("Plongeon (le fond est loin)", 2.2, -2.2, 1.2, 1.4, 0.3, "#2a4a7a")

# ================================================================= NIVEAU 8 — forge des golems

## Prudent : galerie de mine étayée, escalier de planches et lanternes.
static func _galerie() -> void:
	rock(2.6, 0, 0.6, -1.8, 1.3, 1.1, 0.9, 0x7a6e62)
	rock(1.3, -2.4, 0.2, -0.6, 0.9, 1.2, 0.9, 0x6a5e52)
	rock(1.3, 2.4, 0.2, -0.6, 0.9, 1.1, 0.9, 0x8a7e72)
	stairs(0, 1.6, 1.4, 7, 0.4, 0.8, 0xb08a5a, 0x6a5e52)
	for z in [1.6, 0.4, -0.6]:
		for sx in [-1.0, 1.0]:
			bx(0.22, 2.0, 0.22, 0x6b4424, sx * 0.95, 1.0, z)
		bx(2.2, 0.24, 0.26, 0x6b4424, 0, 2.05, z)
	# clé de voûte en visage de golem
	bx(0.6, 0.6, 0.2, 0x9a9488, 0, 2.5, 1.7)
	for k in [-0.13, 0.13]:
		glow(0.06, Color(0.4, 2.0, 3.0), k, 2.55, 1.82)
	for sx in [-1.0, 1.0]:
		cy(0.1, 0.1, 0.25, 0x2a2a2a, sx * 1.1, 1.7, 1.75)
		glow(0.09, Color(3, 2.0, 0.6), sx * 1.1, 1.7, 1.75)
	light(0xffb060, 1.5, 6, Vector3(0, 1.6, 2.2))
	panneau("Galerie n° 8", 1.4, -1.9, 1.2, 2.4, 0.3, "#5a4a3a")
	hero("guerrier", 0xc0402a, 0.2, 0.75, 1.5, PI)

## Express : wagonnet fou ; rails en montagne russe qui piquent dans un puits.
static func _wagonnet() -> void:
	var pts := [Vector3(-3.2, 0.3, 1.0), Vector3(-2.0, 1.4, 0.6), Vector3(-0.8, 2.2, 0.2), Vector3(0.4, 2.3, -0.1), Vector3(1.3, 1.4, -0.3), Vector3(2.0, 0.1, -0.4)]
	for i in pts.size() - 1:
		for off in [-0.3, 0.3]:
			beam(pts[i] + Vector3(0, 0, off), pts[i + 1] + Vector3(0, 0, off), 0.04, 0x8a8a92, {"outline": false})
		var m: Vector3 = (pts[i] + pts[i + 1]) / 2
		bx(0.14, 0.06, 0.8, DWOOD, m.x, m.y - 0.05, m.z, {"outline": false})
		if m.y > 0.4:
			cy(0.07, 0.07, m.y, DWOOD, m.x, m.y / 2, m.z - 0.35)
			cy(0.07, 0.07, m.y, DWOOD, m.x, m.y / 2, m.z + 0.35)
	hole(1.2, 1.2, 2.4, -0.5, 0.04)
	for i in 8:
		var a := i * TAU / 8
		rock(0.35, 2.4 + sin(a) * 1.3, 0.1, -0.5 + cos(a) * 1.3, 1, 0.6, 1, 0x7a6e62)
	# wagonnet au sommet
	var w := bx(0.9, 0.5, 0.75, 0x6e5a48, -0.2, 2.55, 0.05)
	w.rotation.z = -0.05
	hero("magicien", 0x3a5ac0, -0.2, 2.35, 0.05, PI / 2, "hang")
	panneau("Wagonnet express", 1.8, -2.6, 1.2, 2.0, 0.3, "#5a4a3a")

## Casse-cou : tyrolienne depuis une tour jusqu'à un trou au loin.
static func _tyrolienne() -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			beam(Vector3(-2.2 + sx * 0.8, 0, -1.2 + sz * 0.8), Vector3(-2.2 + sx * 0.5, 4.2, -1.2 + sz * 0.5), 0.09, DWOOD)
	bx(1.4, 0.12, 1.4, 0xb08a5a, -2.2, 4.2, -1.2)
	roof(1.6, 0.6, 1.6, 0x7a6a5a, -2.2, 5.3, -1.2)
	for sx in [-0.55, 0.55]:
		cy(0.05, 0.05, 1.1, DWOOD, -2.2 + sx, 4.8, -1.2 + sx)
	for i in 9:
		bx(0.45, 0.04, 0.04, DWOOD, -1.65, 0.4 + i * 0.44, -0.6)
	hole(1.1, 1.1, 2.4, 1.4, 0.04)
	for i in 8:
		var a := i * TAU / 8
		rock(0.3, 2.4 + sin(a) * 1.2, 0.1, 1.4 + cos(a) * 1.2, 1, 0.6, 1, 0x7a6e62)
	cy(0.1, 0.12, 1.8, DWOOD, 2.4, 0.9, 0.0)
	var a0 := Vector3(-2.2, 5.0, -1.2)
	var b0 := Vector3(2.4, 1.7, 0.0)
	beam(a0, b0, 0.025, 0x2a2a2a, {"outline": false})
	var mid := a0.lerp(b0, 0.55)
	cy(0.1, 0.1, 0.12, IRON, mid.x, mid.y - 0.05, mid.z).rotation.x = PI / 2
	hero("ranger", 0x4a8a3a, mid.x, mid.y - 1.75, mid.z, PI / 2 + 0.3, "hang")
	panneau("Tyrolienne — accrochez-vous", 2.2, 0.4, 1.0, 2.6, 0, "#5a4a3a")

# ================================================================= NIVEAU 9 — bibliothèque interdite

## Prudent : bibliothèque à passage secret ; un rayonnage pivote sur l'escalier.
static func _bibliotheque() -> void:
	bx(3.6, 0.2, 3.0, 0x6a5a6a, 0, 0.1, -0.6)
	bx(3.6, 3.0, 0.3, 0x8a7a6a, 0, 1.6, -2.0)
	bx(0.3, 3.0, 2.6, 0x8a7a6a, -1.65, 1.6, -0.8)
	for sz in [-1.9, 0.4]:
		bx(0.3, 3.0, 0.3, 0x8a7a6a, 1.65, 1.6, sz)
	roof(4.0, 1.2, 3.4, 0x3a2a5a, 0, 3.1, -0.7)
	stairs(-0.6, 0.0, 1.0, 5, 0.35, 0.2, 0x8a7a6a)
	# rayonnages
	var cols := [0xc83a2a, 0x3a5ac0, 0x4a8a3a, GOLD, 0x8a3a8a, 0xe8e0c8]
	for k in 2:
		var x: float = [0.75, -0.9][k]
		var sh := Node3D.new()
		sh.position = Vector3(x, 0.2, -0.5 if k == 0 else 0.3)
		sh.rotation.y = 0.0 if k == 0 else -1.2
		n.add_child(sh)
		var keep := n
		n = sh
		bx(1.2, 2.4, 0.35, WOOD, 0, 1.2, 0)
		for s in 4:
			bx(1.1, 0.05, 0.3, DWOOD, 0, 0.3 + s * 0.55, 0.02)
			for b in 6:
				bx(0.12, 0.38, 0.24, cols[(b + s * 2 + k) % 6], -0.42 + b * 0.17, 0.52 + s * 0.55, 0.05, {"outline": false})
		n = keep
	cy(0.08, 0.1, 1.4, IRON, 1.5, 0.7, 1.2)
	cy(0.12, 0.12, 0.25, 0x2a2a2a, 1.5, 1.5, 1.2)
	glow(0.1, Color(3, 2.2, 0.6), 1.5, 1.5, 1.2)
	panneau("Silence. Et descendez.", 1.8, -1.8, 1.2, 1.8, 0.3, "#3a2a5a")
	hero("magicien", 0x3a5ac0, -0.3, 0.2, 1.4, PI + 0.4)

## Express : portail de runes, livres en orbite.
static func _portail_runes() -> void:
	cy(1.8, 1.9, 0.2, 0x6a6a74, 0, 0.1, 0, {}, 24)
	_p(Gfx.arc_mesh(1.75, 0.04, TAU, 32), 0, 0, 0.22, 0, {"mat": Gfx.glow(Color(1.6, 0.6, 3.0)), "cast": false}).rotation.x = PI / 2
	for k in 8:
		var a := k * TAU / 8
		bx(0.18, 0.02, 0.18, 0, sin(a) * 1.5, 0.22, cos(a) * 1.5, {"mat": Gfx.glow(Color(1.6, 0.6, 3.0)), "cast": false}).rotation.y = a
	var ring := _p(Gfx.arc_mesh(1.4, 0.25, TAU, 28, 8), 0x8a8490, 0, 1.8, -0.3)
	ring.rotation.y = 0
	sp(1.25, 0x8a4ae0, 0, 1.8, -0.3, {"op": 0.75}).scale = Vector3(1, 1, 0.08)
	glow(0.4, Color(2.0, 1.0, 3.2), 0, 1.8, -0.25).scale = Vector3(1, 1, 0.1)
	for sx in [-1.0, 1.0]:
		bx(0.5, 0.7, 0.6, 0x6a6a74, sx * 1.2, 0.35, -0.3)
	var cols := [0xc83a2a, 0x3a5ac0, 0x4a8a3a, GOLD, 0x8a3a8a]
	for k in 7:
		var a := k * TAU / 7
		book(sin(a) * 2.0, 1.8 + cos(a) * 1.6, -0.3 + cos(a * 2) * 0.4, cols[k % 5], Vector3(0.3, a, 0.5))
	light(0xb08aff, 3, 7, Vector3(0, 1.8, 1.0))
	panneau("Portail (aller simple)", 1.8, 2.0, 1.2, 1.8, -0.3, "#3a2a5a")
	hero("clerc", 0xe8e0c8, 0.6, 0.2, 1.3, PI + 0.5)

## Casse-cou : trappe du bibliothécaire ; il ne fallait pas tirer ce livre.
static func _trappe() -> void:
	bx(4.0, 0.15, 3.6, 0x9a8a7a, 0, 0.075, 0)
	for i in 4:
		for j in 4:
			if (i + j) % 2 == 0:
				bx(0.9, 0.02, 0.8, 0x7a6a5a, -1.35 + i * 0.9, 0.16, -1.2 + j * 0.8, {"outline": false, "cast": false})
	bx(1.6, 0.18, 1.6, HOLE, 0.2, 0.08, 0.4, {"outline": false})
	for r in [0.6, 0.35]:
		_p(Gfx.arc_mesh(r, 0.03, TAU * 0.75, 16), 0, 0.2, 0.18, 0.4, {"mat": Gfx.glow(Color(1.6, 0.6, 3.0)), "cast": false}).rotation = Vector3(PI / 2, 0, r * 4)
	for sx in [-1.0, 1.0]:
		var lid := bx(0.78, 0.08, 1.5, 0x8a5a32, 0.2 + sx * 1.15, 0.5, 0.4)
		lid.rotation.z = sx * 1.1
	# pupitre et livre-levier
	cy(0.1, 0.14, 1.1, WOOD, -1.3, 0.7, -1.2)
	bx(0.8, 0.08, 0.6, WOOD, -1.3, 1.3, -1.2).rotation.x = 0.4
	book(-1.3, 1.38, -1.2, 0x8a3a8a, Vector3(0.4, 0, 0))
	beam(Vector3(-0.8, 0.15, -1.3), Vector3(-0.6, 1.0, -1.0), 0.04, IRON)
	sp(0.09, 0xc83a2a, -0.6, 1.0, -1.0)
	Gfx.sign_board(n, "NE PAS TIRER", 1.0, 0.26, -1.3, 1.9, -1.4, 0, "#8a1a0a")
	# chaise renversée
	var ch := bx(0.5, 0.06, 0.5, WOOD, 1.6, 0.35, -1.0)
	ch.rotation.z = 1.2
	hero("ranger", 0x4a8a3a, 0.2, 0.4, 0.4, 0.4, "hang")
	panneau("Salle de lecture", 1.6, 1.8, 1.1, 1.6, -0.3, "#3a2a5a")

# ================================================================= NIVEAU 10 — antre du dragon

static func _dragon_statue(x: float, z: float, ry: float, col: int) -> void:
	var s := Node3D.new()
	s.position = Vector3(x, 0, z)
	s.rotation.y = ry
	n.add_child(s)
	var keep := n
	n = s
	bx(1.0, 0.7, 1.4, 0x8a8478, 0, 0.35, 0)
	sp(0.5, col, 0, 1.15, -0.1).scale = Vector3(0.9, 0.9, 1.3)
	beam(Vector3(0, 1.3, 0.2), Vector3(0, 2.2, 0.55), 0.17, col)
	bx(0.35, 0.3, 0.6, col, 0, 2.3, 0.75)
	for k in [-1.0, 1.0]:
		cn(0.07, 0.4, BONE, k * 0.13, 2.55, 0.55).rotation.x = -0.6
		var wg := bx(0.06, 0.8, 1.0, col, k * 0.55, 1.7, -0.3)
		wg.rotation = Vector3(0.3, 0, k * 0.5)
		glow(0.04, Color(3, 1.2, 0.2), k * 0.1, 2.38, 1.03)
	n = keep

## Prudent : escalier royal entre deux dragons de pierre, porte dans la montagne.
static func _escalier_royal() -> void:
	rock(2.8, 0, 0.6, -2.4, 1.4, 1.3, 0.9, 0x6a5e66)
	bx(2.0, 2.8, 0.1, HOLE, 0, 1.4, -0.4, {"outline": false})
	for sx in [-1.0, 1.0]:
		bx(0.5, 3.2, 0.5, 0x9a9090, sx * 1.25, 1.6, -0.3)
	bx(3.0, 0.5, 0.6, 0x9a9090, 0, 3.3, -0.3)
	cn(0.4, 0.7, GOLD, 0, 3.9, -0.3)
	stairs(0, 2.2, 2.0, 7, 0.4, 0.8, 0xb0a8a0)
	_dragon_statue(-2.2, 1.2, 0.2, 0x7a8a7a)
	_dragon_statue(2.2, 1.2, -0.2, 0x7a8a7a)
	for sx in [-1.0, 1.0]:
		bx(0.5, 1.3, 0.04, 0xc83a2a, sx * 0.7, 2.4, -0.15)
		cn(0.25, 0.3, GOLD, sx * 0.7, 1.6, -0.15).rotation.x = PI
	light(0xffa040, 2, 7, Vector3(0, 1.4, 1.0))
	panneau("Antre — tenue correcte exigée", 2.4, 2.6, 1.2, 3.0, -0.3, "#5a2a1a")
	hero("guerrier", 0xc0402a, 0.4, 0.75, 1.8, PI)

## Express : taxi-wyverne ; perchoir de pierre, wyverne sellée au bord du puits de lave.
static func _wyverne() -> void:
	hole(1.4, 1.3, 1.4, -0.8, 0.04)
	glow(0.4, Color(3, 0.8, 0.12), 1.4, 0.06, -0.8).scale = Vector3(2.4, 0.1, 2.2)
	for i in 8:
		var a := i * TAU / 8
		rock(0.35, 1.4 + sin(a) * 1.5, 0.1, -0.8 + cos(a) * 1.4, 1, 0.6, 1, 0x4a3a3e)
	bx(2.0, 1.0, 2.0, 0x8a8478, -1.4, 0.5, 0.6)
	for i in 3:
		bx(0.7, 0.33 * (i + 1), 0.4, 0x9a948a, -1.4 + 1.2, 0.165 * (i + 1), 1.4 - i * 0.4)
	# wyverne
	var w := Node3D.new()
	w.position = Vector3(-1.4, 1.0, 0.6)
	w.rotation.y = 0.9
	n.add_child(w)
	var keep := n
	n = w
	var c := 0x4a8a6a
	sp(0.6, c, 0, 0.7, 0).scale = Vector3(0.9, 0.8, 1.4)
	beam(Vector3(0, 0.9, 0.6), Vector3(0, 1.8, 1.1), 0.18, c)
	bx(0.4, 0.32, 0.7, c, 0, 1.9, 1.35)
	beam(Vector3(0, 0.6, -0.7), Vector3(0, 0.3, -1.8), 0.12, c)
	for k in [-1.0, 1.0]:
		cn(0.06, 0.35, BONE, k * 0.12, 2.15, 1.15).rotation.x = -0.8
		glow(0.04, Color(3, 2.6, 0.3), k * 0.13, 1.98, 1.66)
		var wg := bx(1.8, 0.05, 1.0, 0x6aaa8a, k * 1.1, 1.3, -0.1)
		wg.rotation = Vector3(0, 0, k * 0.45)
		beam(Vector3(k * 0.3, 0.4, 0.2), Vector3(k * 0.35, 0.0, 0.3), 0.08, c)
	bx(0.7, 0.12, 0.6, 0x8a3a2a, 0, 1.25, 0.05)
	n = keep
	panneau("Taxi — aller simple", 1.6, -2.6, 1.3, 2.2, 0.3, "#5a2a1a")
	hero("clerc", 0xe8e0c8, -0.3, 0.0, 2.2, PI + 0.6, "wave")

## Casse-cou : la gueule du dragon ; un crâne géant à demi enterré, on saute dedans.
static func _gueule_dragon() -> void:
	lump(1.8, 0, 2.0, -1.0, 1.4, 0.75, 1.2, 0xd8ccb0)
	rock(1.2, 0, 1.6, 0.9, 1.1, 0.45, 1.3, 0xd8ccb0)
	# gueule béante (lave au fond), mâchoire inférieure au sol
	sp(1.2, HOLE, 0, 0.75, 1.3, {"outline": false}).scale = Vector3(1.05, 0.6, 1.0)
	sp(1.2, 0xd8ccb0, 0, 0.12, 2.0, {"tex": "paint"}).scale = Vector3(1.1, 0.18, 1.2)
	glow(0.5, Color(3, 0.9, 0.15), 0, 0.3, 1.5).scale = Vector3(1.4, 0.12, 1.1)
	for i in 7:
		var a := -1.1 + i * 0.37
		cn(0.14, 0.55, 0xfff6e0, sin(a) * 1.1, 0.4, 1.8 + cos(a) * 1.0)
		cn(0.13, 0.5, 0xfff6e0, sin(a) * 1.0, 1.05, 1.5 + cos(a) * 0.95).rotation.x = PI
	for sx in [-1.0, 1.0]:
		sp(0.42, HOLE, sx * 0.8, 2.15, 0.55, {"outline": false}).scale = Vector3(1, 0.7, 0.6)
		glow(0.14, Color(3, 1.0, 0.2), sx * 0.8, 2.15, 0.8)
		var h := cn(0.35, 2.4, 0xc8bca0, sx * 1.6, 3.0, -1.6)
		h.rotation = Vector3(-0.7, 0, -sx * 0.6)
	for i in 5:
		var p := Vector3(-2.6 + i * 1.3, 0.2, -2.6 + absf(i - 2) * 0.4)
		cy(0.12, 0.12, 1.4, 0xe0d4b8, p.x, p.y, p.z).rotation = Vector3(0, 0.3 * i, 1.4)
	light(0xff6a20, 2.5, 6, Vector3(0, 1.0, 2.6))
	fx.append({"smoke": Vector3(0, 1.2, 1.3), "dark": true})
	hero("ranger", 0x4a8a3a, 1.5, 0.0, 3.0, PI + 0.9, "jump")
	panneau("Pas de remboursement", 1.8, 2.4, 1.2, 2.4, -0.3, "#5a2a1a")
