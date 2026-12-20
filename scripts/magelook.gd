class_name MageLook
## Tour du mage fou : modèle du jeu (`build`, le mélange 7) et planches de conception (voir docs/tour-mage.md) : cinq propositions
## de modèle 3×3, chacune avec son mage feu follet et deux héros sur la route pour l'échelle.
## Capture : --shot=img.png --nohud --seed=0 --mage=1..5 --cam=-117,-117,17 (les cinq côte à côte : --mage=tous --cam=-117,-117,34)
## Seconde planche, mélanges de la tour penchée et de l'observatoire-canon : --mage=6..10, les cinq : --mage=mix

const AT := Vector3(-115, 0, -115)
const NAMES := ["Tour penchée rafistolée", "Tour-alambic", "Tour sur pattes de poulet", "Tour à l'envers", "Observatoire-canon",
	"Lunette dans le chapeau", "Coupole coiffée", "Chapeau-couvercle", "Tour à deux têtes", "Lunette sur échafaud"]
## échelle des modèles : dessinés hauts de 10, ramenés à la taille d'un grand bâtiment du jeu
const K := 0.82
const BEAM := 0x5a3720
const STONE := 0x8a8496
const DARK := 0x4a4658
const ROOF := 0x6b3fa8
const COPPER := 0xc8793a
const BRASS := 0xc9a23f
const PLASTER := 0xe6d9b8

static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	var right := Vector3(1, 0, -1).normalized()
	var near := Vector3(1, 0, 1).normalized()
	Gfx.part(G.world, Gfx.box(220, 0.1, 220), Color("#5f8a34"), AT.x, -0.05, AT.z, {"tex": "grass"})
	var road := Gfx.part(G.world, Gfx.box(90, 0.04, 2.2), Color("#a5814f"), 0, 0.0, 0, {"outline": false, "tex": "dirt"})
	road.position = AT + near * 5.2
	road.rotation.y = PI / 4
	var all := not spec.is_valid_int()
	var list: Array = [int(spec)]
	if all:
		list = [6, 7, 8, 9, 10] if spec == "mix" else [1, 2, 3, 4, 5]
	for i in list.size():
		var v: int = list[i]
		var at: Vector3 = AT + right * (i - (list.size() - 1) / 2.0) * 10.5
		var n := make(v)
		G.world.add_child(n)
		n.position = at
		n.rotation.y = PI / 4 - 0.3
		VLook._hero(["guerrier", "ranger", "magicien", "clerc", "guerrier"][(v - 1) % 5], at + near * 4.3 - right * 2.6, PI / 4 + PI + 0.7)
		if not all:
			VLook._hero("magicien", at + near * 4.6 + right * 2.9, PI / 4 + PI - 0.8)
		else:
			DistLook._label("%d. %s" % [v, NAMES[v - 1]], at + near * 7.5 + Vector3(0, 0.3, 0), 80, Color("#f3ead8"))
		print("[planche] tour du mage %d : %s" % [v, NAMES[v - 1]])

static func make(v: int) -> Node3D:
	var n := Node3D.new()
	match v:
		1: _penchee(n)
		2: _alambic(n)
		3: _poulet(n)
		4: _envers(n)
		5: _canon(n)
		_: _mix(n, v)
	n.scale = Vector3.ONE * K
	return n

## ----------------------------------------------------------------- pièces communes

static func P(n: Node3D, m: Mesh, c, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	return Gfx.part(n, m, c, x, y, z, o)

static func _piv(n: Node3D, p: Vector3, r := Vector3.ZERO) -> Node3D:
	var e := Node3D.new()
	e.position = p
	e.rotation = r
	n.add_child(e)
	return e

## Tronçon (tuyau, étai, os) de a à b : rayon r0 en a, r1 en b.
static func S(n: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, c, o := {}) -> MeshInstance3D:
	var l := snappedf(a.distance_to(b), 0.01)
	var m := P(n, Gfx.cyl(r1, r0, l, 8), c, 0, 0, 0, o)
	var d := (b - a).normalized()
	if absf(d.y) < 0.9999:
		m.basis = Basis(Quaternion(Vector3.UP, d))
	elif d.y < 0:
		m.basis = Basis(Vector3.RIGHT, PI)
	m.position = (a + b) / 2
	return m

static func _glow(n: Node3D, m: Mesh, c: Color, x: float, y: float, z: float) -> MeshInstance3D:
	return P(n, m, 0, x, y, z, {"mat": Gfx.glow(c), "cast": false, "outline": false})

## Fenêtre éclairée tournée vers l'extérieur d'une tour ronde (angle a, rayon r).
static func _rwin(n: Node3D, a: float, r: float, y: float, w := 0.42, h := 0.6, col := 0xffd37a) -> void:
	var e := _piv(n, Vector3(sin(a) * r, y, cos(a) * r), Vector3(0, a, 0))
	P(e, Gfx.box(w + 0.14, h + 0.14, 0.1), BEAM, 0, 0, 0)
	P(e, Gfx.box(w, h, 0.12), col, 0, 0, 0.01, {"em": col, "emi": 1.6, "outline": false})

## Volutes de fumée colorée qui montent depuis p.
static func _puff(n: Node3D, p: Vector3, col: int, k := 1.0) -> void:
	for i in 4:
		P(n, Gfx.sph((0.2 + i * 0.09) * k, 10), col, p.x + sin(i * 1.9) * 0.22 * k, p.y + i * 0.42 * k, p.z + cos(i * 2.3) * 0.2 * k, {"op": 0.85 - i * 0.15})

static func _mage(n: Node3D, p: Vector3, ry := 0.0) -> void:
	var m := VLook.follet("echoppe")
	m.position = p
	m.rotation.y = ry
	m.scale = Vector3.ONE / K
	n.add_child(m)

static func _slab(n: Node3D, c := 0x6b6470) -> void:
	P(n, Gfx.box(5.7, 0.2, 5.7), c, 0, 0.1, 0, {"tex": "stone"})

static func _sign(n: Node3D, x: float, y: float, z: float, ry := 0.0) -> void:
	Gfx.sign_board(n, "Mage fou", 1.3, 0.36, x, y, z, ry, "#3a2258")

## Colombages d'un étage carré (demi-côté h, hauteur ht) posé sur son pivot.
static func _timber(e: Node3D, h: float, ht: float, y: float) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P(e, Gfx.box(0.18, ht, 0.18), BEAM, sx * h, y + ht / 2, sz * h)
	for s in [-1.0, 1.0]:
		S(e, Vector3(s * h * 0.95, y + 0.1, h + 0.02), Vector3(s * 0.15, y + ht - 0.1, h + 0.02), 0.06, 0.06, BEAM)
		S(e, Vector3(h + 0.02, y + 0.1, s * h * 0.95), Vector3(h + 0.02, y + ht - 0.1, s * 0.15), 0.06, 0.06, BEAM)

## ----------------------------------------------------------------- 1. tour penchée rafistolée

## Trois étages empilés de travers, chacun plus large que celui du dessous, tenus par des étais ;
## toit en chapeau de sorcier tordu, cheminées qui crachent des fumées de couleur.
static func _penchee(n: Node3D) -> void:
	_slab(n)
	var t := _piv(n, Vector3(-0.35, 0.2, -0.2), Vector3(0, 0, -0.12))
	P(t, Gfx.cyl(1.3, 1.6, 2.5, 14), STONE, 0, 1.25, 0, {"tex": "stone"})
	DistLook._door(t, 0, 1.5, 0.0, 0x4a2a6a)
	_rwin(t, 1.1, 1.42, 1.5)
	# rustines de planches clouées sur la pierre
	for q in [[-0.9, 0.9, 0.5], [-1.3, 1.9, -0.3], [0.6, 2.1, 0.9]]:
		var a := atan2(q[0], 1.0)
		var e := _piv(t, Vector3(sin(a + q[2]) * 1.47, q[1], cos(a + q[2]) * 1.47), Vector3(0, a + q[2], q[2]))
		P(e, Gfx.box(0.7, 0.16, 0.08), 0x8a6238, 0, 0, 0)
		P(e, Gfx.box(0.6, 0.16, 0.08), 0x7a5230, 0.05, 0.2, 0)
	# étage à colombages, en porte-à-faux
	var a1 := _piv(t, Vector3(0.12, 2.5, 0), Vector3(0.05, 0.3, -0.1))
	P(a1, Gfx.box(3.0, 0.2, 3.0), BEAM, 0, 0.1, 0)
	P(a1, Gfx.box(2.6, 1.8, 2.6), PLASTER, 0, 1.1, 0, {"tex": "plaster"})
	_timber(a1, 1.3, 1.8, 0.2)
	DistLook._win(a1, 0, 1.15, 1.32, 0.5, 0.6)
	DistLook._win(a1, 1.32, 1.15, 0.2, 0.5, 0.6, PI / 2)
	# second étage de pierre, encore plus de travers
	var a2 := _piv(a1, Vector3(0.2, 2.0, 0.05), Vector3(-0.07, -0.35, -0.12))
	P(a2, Gfx.box(3.2, 0.2, 3.2), BEAM, 0, 0.1, 0)
	P(a2, Gfx.cyl(1.3, 1.45, 1.6, 10), STONE, 0, 1.0, 0, {"tex": "stone"})
	_rwin(a2, 0.5, 1.33, 1.05, 0.4, 0.55, 0x9affc0)
	_rwin(a2, 2.2, 1.33, 1.05, 0.4, 0.55, 0x9affc0)
	# chapeau tordu
	var r1 := _piv(a2, Vector3(0, 1.8, 0), Vector3(0, 0, -0.08))
	P(r1, Gfx.cyl(1.95, 1.95, 0.14, 14), 0x3a2258, 0, 0.07, 0)
	P(r1, Gfx.cyl(0.75, 1.8, 1.5, 14), ROOF, 0, 0.85, 0, {"tex": "tile"})
	var r2 := _piv(r1, Vector3(0, 1.55, 0), Vector3(0, 0, 0.4))
	P(r2, Gfx.cyl(0.32, 0.77, 1.2, 12), ROOF, 0, 0.55, 0, {"tex": "tile"})
	var r3 := _piv(r2, Vector3(0, 1.1, 0), Vector3(0, 0, 0.65))
	P(r3, Gfx.cone(0.33, 0.95, 10), ROOF, 0, 0.42, 0, {"tex": "tile"})
	_glow(r3, Gfx.sph(0.16, 8), Color(3.4, 2.8, 1.0), 0, 0.95, 0)
	# étais du côté où elle penche
	for z in [-0.8, 0.9]:
		S(n, Vector3(2.7, 0.2, z), Vector3(1.15, 3.7, z * 0.7), 0.13, 0.1, 0x7a5230)
		P(n, Gfx.box(0.5, 0.2, 0.5), DARK, 2.7, 0.3, z, {"tex": "stone"})
	S(n, Vector3(2.3, 1.2, -0.75), Vector3(2.3, 1.2, 0.85), 0.07, 0.07, 0x7a5230)
	# cheminées de travers et leurs fumées
	S(a1, Vector3(-1.3, 1.3, -0.4), Vector3(-1.9, 2.5, -0.5), 0.16, 0.2, COPPER)
	_puff(a1, Vector3(-1.95, 2.8, -0.5), 0x7ae06a)
	S(a2, Vector3(0.9, 1.6, -0.9), Vector3(1.5, 2.6, -1.2), 0.13, 0.17, COPPER)
	_puff(a2, Vector3(1.55, 2.9, -1.2), 0xf07ac0, 0.8)
	_sign(n, 1.6, 0.75, 2.5, -0.2)
	_mage(n, Vector3(-1.5, 0.2, 2.3), 0.5)
	BMesh._light(n, 0x9affc0, 10, 6, Vector3(0, 6.2, 1.5))

## ----------------------------------------------------------------- 2. tour-alambic

## Fût de pierre ceint d'un serpentin de cuivre, cornue et ballon de verre au pied,
## couronne de paratonnerres autour d'une boule de foudre.
static func _alambic(n: Node3D) -> void:
	_slab(n, 0x5e5a68)
	P(n, Gfx.cyl(1.55, 1.8, 1.2, 16), DARK, 0, 0.8, 0, {"tex": "stone"})
	P(n, Gfx.cyl(1.15, 1.35, 4.8, 16), 0x7d7a8c, 0, 3.8, 0, {"tex": "stone"})
	DistLook._door(n, 0, 1.72, 0.2, 0x2a4a5a)
	P(n, Gfx.roof_mesh(1.5, 0.5, 0.7), ROOF, 0, 1.75, 1.9, {"tex": "tile"})
	# serpentin
	for i in 6:
		var ring := P(n, Gfx.arc_mesh(1.42 - i * 0.025, 0.09, TAU, 28), COPPER, 0, 2.0 + i * 0.68, 0)
		ring.rotation = Vector3(PI / 2 + (0.17 if i % 2 == 0 else -0.17), i * 0.9, 0)
	for a in [0.4, 2.6, 4.4]:
		_rwin(n, a, 1.25, 3.3 + a * 0.4, 0.34, 0.55, 0x8ad8ff)
	# cornue de cuivre sur son foyer
	P(n, Gfx.box(1.3, 0.5, 1.3), 0x9a5a48, 2.0, 0.45, 1.3, {"tex": "stone"})
	_glow(n, Gfx.box(0.6, 0.22, 0.1), Color(3.4, 1.5, 0.4), 2.0, 0.42, 1.96)
	P(n, Gfx.sph(0.8, 16), COPPER, 2.0, 1.4, 1.3)
	P(n, Gfx.cyl(0.14, 0.3, 0.7, 10), COPPER, 2.0, 2.35, 1.3)
	S(n, Vector3(2.0, 2.65, 1.3), Vector3(1.5, 3.3, 0.8), 0.13, 0.11, COPPER)
	S(n, Vector3(1.5, 3.3, 0.8), Vector3(0.95, 3.1, 0.5), 0.11, 0.1, COPPER)
	# ballon de verre où bouillonne la potion
	P(n, Gfx.cyl(0.55, 0.65, 0.3, 12), BEAM, -2.0, 0.35, 1.5)
	_glow(n, Gfx.sph(0.52, 14), Color(0.6, 2.6, 0.9), -2.0, 1.1, 1.5)
	P(n, Gfx.sph(0.75, 16), 0xbfe8d8, -2.0, 1.2, 1.5, {"op": 0.38})
	P(n, Gfx.cyl(0.16, 0.22, 0.9, 10), 0xbfe8d8, -2.0, 2.2, 1.5, {"op": 0.5})
	S(n, Vector3(-2.0, 2.6, 1.5), Vector3(-1.4, 3.0, 0.8), 0.1, 0.1, COPPER)
	S(n, Vector3(-1.4, 3.0, 0.8), Vector3(-0.95, 2.7, 0.5), 0.1, 0.1, COPPER)
	_puff(n, Vector3(-2.0, 2.9, 1.5), 0x9af0a0, 0.6)
	# couronne crénelée et paratonnerres
	P(n, Gfx.cyl(1.65, 1.2, 0.55, 16), DARK, 0, 6.45, 0, {"tex": "stone"})
	for k in 8:
		var a := k * TAU / 8
		P(n, Gfx.box(0.5, 0.45, 0.3), 0x7d7a8c, sin(a) * 1.45, 6.95, cos(a) * 1.45, {"tex": "stone"}).rotation.y = a
	for k in 4:
		var a := k * TAU / 4 + 0.4
		var d := Vector3(sin(a), 0, cos(a))
		S(n, d * 1.35 + Vector3(0, 6.7, 0), d * 1.75 + Vector3(0, 8.0, 0), 0.1, 0.08, COPPER)
		S(n, d * 1.75 + Vector3(0, 8.0, 0), d * 0.95 + Vector3(0, 9.0, 0), 0.08, 0.05, COPPER)
		P(n, Gfx.sph(0.12, 8), BRASS, d.x * 0.95, 9.0, d.z * 0.95)
		# arc électrique vers la boule
		var q := d * 0.95 + Vector3(0, 9.0, 0)
		var mid := q.lerp(Vector3(0, 8.5, 0), 0.5) + Vector3(d.z, 0.4, -d.x) * 0.25
		S(n, q, mid, 0.035, 0.035, 0, {"mat": Gfx.glow(Color(2.2, 3.0, 4.5)), "cast": false, "outline": false})
		S(n, mid, Vector3(0, 8.5, 0), 0.035, 0.035, 0, {"mat": Gfx.glow(Color(2.2, 3.0, 4.5)), "cast": false, "outline": false})
	_glow(n, Gfx.sph(0.62, 16), Color(1.8, 2.8, 4.6), 0, 8.5, 0)
	P(n, Gfx.cyl(0.12, 0.2, 1.3, 8), COPPER, 0, 7.35, 0)
	BMesh._light(n, 0x8ac8ff, 16, 9, Vector3(0, 8.5, 0))
	_sign(n, -0.2, 2.55, 1.45)
	_mage(n, Vector3(0.9, 0.2, 2.4), -0.4)

## ----------------------------------------------------------------- 3. tour sur pattes de poulet

## Une chaumière-tour perchée sur deux pattes de poulet géantes, nid de paille dessous, échelle de corde.
static func _poulet(n: Node3D) -> void:
	P(n, Gfx.cyl(2.8, 2.8, 0.08, 20), 0x8a6a40, 0, 0.04, 0, {"tex": "dirt", "outline": false})
	var leg := 0xe8a030
	for sx in [-1.0, 1.0]:
		var hip := Vector3(sx * 1.15, 3.5, -0.1)
		var knee := Vector3(sx * 1.45, 2.0, -0.95 + sx * 0.25)
		var foot := Vector3(sx * 1.5, 0.3, 0.3 + sx * 0.45)
		P(n, Gfx.sph(0.62, 12), 0xf0e6cc, hip.x, hip.y - 0.25, hip.z - 0.1).scale = Vector3(1, 1.3, 1)
		S(n, hip + Vector3(0, -0.5, -0.15), knee, 0.4, 0.27, leg)
		P(n, Gfx.sph(0.31, 10), leg, knee.x, knee.y, knee.z)
		S(n, knee, foot, 0.25, 0.21, leg)
		P(n, Gfx.sph(0.28, 10), leg, foot.x, foot.y, foot.z)
		for toe in [[-0.55, 1.1], [0.0, 1.35], [0.55, 1.1], [0.0, -0.8]]:
			var tip := foot + Vector3(toe[0], -0.18, toe[1])
			S(n, foot, tip, 0.19, 0.12, leg)
			var cl := S(n, tip, tip + Vector3(toe[0], -0.1, toe[1]).normalized() * 0.38, 0.12, 0.0, 0x3a2a1e)
			cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# la chaumière, de guingois comme à mi-pas
	var h := _piv(n, Vector3(0, 3.55, 0), Vector3(-0.05, 0, 0.07))
	P(h, Gfx.cyl(1.9, 1.2, 0.45, 16), 0xc9a84a, 0, -0.12, 0, {"tex": "thatch"})
	P(h, Gfx.box(3.5, 0.24, 3.3), BEAM, 0, 0.16, 0)
	P(h, Gfx.box(2.9, 1.9, 2.7), PLASTER, 0, 1.2, 0, {"tex": "plaster"})
	_timber(h, 1.4, 1.9, 0.26)
	DistLook._door(h, -0.3, 1.37, 0.28, 0x4a2a6a, 0.7, 1.2)
	DistLook._win(h, 0.75, 1.35, 1.37, 0.5, 0.5)
	DistLook._win(h, 1.47, 1.3, 0.0, 0.5, 0.5, PI / 2)
	P(h, Gfx.roof_mesh(3.5, 1.5, 3.2), ROOF, 0, 2.15, 0, {"tex": "tile"})
	# tourelle qui sort du toit
	P(h, Gfx.cyl(0.75, 0.85, 2.6, 12), STONE, 0.7, 3.5, -0.4, {"tex": "stone"})
	P(h, Gfx.cyl(1.15, 0.8, 0.35, 12), DARK, 0.7, 4.95, -0.4, {"tex": "stone"})
	_rwin(_piv(h, Vector3(0.7, 0, -0.4)), 0.3, 0.8, 4.1, 0.36, 0.5, 0x9affc0)
	var r1 := _piv(h, Vector3(0.7, 5.1, -0.4), Vector3(0, 0, 0.06))
	P(r1, Gfx.cyl(0.4, 1.3, 1.4, 12), ROOF, 0, 0.7, 0, {"tex": "tile"})
	var r2 := _piv(r1, Vector3(0, 1.35, 0), Vector3(0, 0, -0.55))
	P(r2, Gfx.cone(0.41, 1.1, 10), ROOF, 0, 0.5, 0, {"tex": "tile"})
	_glow(r2, Gfx.sph(0.15, 8), Color(3.4, 2.8, 1.0), 0, 1.1, 0)
	S(h, Vector3(-1.0, 2.6, -0.6), Vector3(-1.35, 3.7, -0.8), 0.15, 0.19, COPPER)
	_puff(h, Vector3(-1.38, 4.0, -0.8), 0xc89af0, 0.8)
	# plumes de la queue
	for k in 3:
		var f := P(h, Gfx.cone(0.32, 1.5, 8), 0xf0e6cc, (k - 1) * 0.5, 0.6 + absf(k - 1.0) * -0.1, -1.95)
		f.rotation = Vector3(-1.1, 0, (k - 1) * -0.35)
		f.scale = Vector3(1, 1, 0.35)
	# échelle de corde
	var top := Vector3(-0.3, 3.75, 1.75)
	var bot := Vector3(-0.3, 0.1, 2.6)
	for s in [-0.3, 0.3]:
		S(n, top + Vector3(s, 0, 0), bot + Vector3(s, 0, 0), 0.035, 0.035, 0xb89a6a)
	for k in 8:
		var c := top.lerp(bot, (k + 0.5) / 8.0)
		S(n, c + Vector3(-0.34, 0, 0), c + Vector3(0.34, 0, 0), 0.04, 0.04, BEAM)
	# œuf géant dans la paille, au pied
	P(n, Gfx.cyl(0.8, 0.6, 0.3, 12), 0xc9a84a, 2.0, 0.2, 1.6, {"tex": "thatch"})
	P(n, Gfx.sph(0.45, 12), 0xf3ead8, 2.0, 0.65, 1.6).scale = Vector3(1, 1.3, 1)
	_sign(n, 1.9, 1.5, 2.3, -0.3)
	_mage(n, Vector3(-1.9, 0.1, 2.2), 0.5)
	BMesh._light(n, 0xffc070, 10, 6, Vector3(0, 4.6, 2.2))

## ----------------------------------------------------------------- 4. tour à l'envers

## Arrachée et replantée la tête en bas : la pointe du toit fichée dans un cratère, les fondations en l'air
## avec leur motte de terre et ses racines ; marches flottantes en spirale jusqu'à la porte, tout en haut.
static func _envers(n: Node3D) -> void:
	for k in 9:
		var a := k * TAU / 9
		var l := P(n, Gfx.lump_mesh(0.42 + fmod(k * 0.37, 0.25), k * 1.7, k * 0.9), 0x7a5a38, sin(a) * 1.55, 0.0, cos(a) * 1.55, {"tex": "dirt"})
		l.scale = Vector3(0.8, 0.4, 0.8)
	var t := _piv(n, Vector3(0, 0, 0), Vector3(0.03, 0, 0.05))
	P(t, Gfx.cone(1.7, 2.9, 14), ROOF, 0, 1.25, 0, {"tex": "tile"}).rotation.x = PI
	P(t, Gfx.cyl(1.95, 1.95, 0.16, 14), 0x3a2258, 0, 2.72, 0)
	P(t, Gfx.cyl(1.5, 1.2, 3.8, 14), STONE, 0, 4.6, 0, {"tex": "stone"})
	# créneaux pendus sous l'avancée
	P(t, Gfx.cyl(1.75, 1.45, 0.4, 14), DARK, 0, 3.0, 0, {"tex": "stone"})
	# fondations et motte de terre
	P(t, Gfx.cyl(1.95, 1.6, 0.55, 14), DARK, 0, 6.75, 0, {"tex": "stone"})
	var clod := P(t, Gfx.lump_mesh(1.75, 3.1, 7.7), 0x6a4a2c, 0, 7.25, 0, {"tex": "dirt"})
	clod.scale.y = 0.5
	for k in 6:
		var a := k * 1.1 + 0.3
		var b := Vector3(sin(a) * 0.9, 7.6, cos(a) * 0.9)
		var m := b + Vector3(sin(a) * 0.5, 0.7 + fmod(k * 0.31, 0.4), cos(a) * 0.5)
		S(t, b, m, 0.11, 0.07, 0x4a3420)
		S(t, m, m + Vector3(sin(a + 1.2) * 0.5, 0.5, cos(a + 1.2) * 0.5), 0.07, 0.02, 0x4a3420)
	# porte et fenêtres la tête en bas
	var dp := _piv(t, Vector3(0, 6.3, 0), Vector3(0, 0, PI))
	DistLook._door(dp, 0, 1.42, 0.0, 0x4a2a6a, 0.75, 1.25)
	Gfx.sign_board(_piv(t, Vector3(0.1, 4.4, 1.42), Vector3(0, 0, PI)), "Mage fou", 1.3, 0.36, 0, 0, 0, 0, "#3a2258")
	for q in [[1.3, 4.0], [2.6, 5.2], [4.6, 4.3], [5.5, 5.6]]:
		_rwin(t, q[0], 1.36 + (q[1] - 4.6) * 0.08, q[1], 0.38, 0.55, 0xd8a8ff)
	# cheminée qui pend, fumée qui remonte quand même
	S(t, Vector3(-1.0, 1.9, 0.4), Vector3(-1.75, 1.5, 0.7), 0.17, 0.15, COPPER)
	S(t, Vector3(-1.75, 1.5, 0.7), Vector3(-1.9, 1.0, 0.75), 0.15, 0.19, COPPER)
	_puff(n, Vector3(-2.2, 1.2, 0.85), 0xc89af0, 0.8)
	# marches flottantes en spirale
	for k in 11:
		var a := 0.5 - k * 0.42
		var r := 2.6 - k * 0.06
		var y := 0.55 + k * 0.5
		var st := _piv(n, Vector3(sin(a) * r, y, cos(a) * r), Vector3(0, a, 0))
		P(st, Gfx.box(0.55, 0.14, 0.95), 0xa49cb0, 0, 0, 0, {"tex": "stone"})
		_glow(st, Gfx.box(0.4, 0.04, 0.8), Color(2.0, 1.2, 3.4), 0, -0.1, 0)
	# cailloux en lévitation
	for q in [[2.5, 3.6, -1.2, 0.4], [-2.5, 5.0, -0.6, 0.5], [-2.1, 7.4, 1.4, 0.32], [2.2, 7.9, 0.4, 0.38], [-0.4, 8.9, -1.6, 0.26]]:
		P(n, Gfx.lump_mesh(q[3], q[0], q[2]), 0x8a8496, q[0], q[1], q[2], {"tex": "stone"})
		_glow(n, Gfx.sph(q[3] * 0.45, 8), Color(2.0, 1.2, 3.4), q[0], q[1] - q[3] * 1.0, q[2])
	_mage(n, Vector3(1.9, 0.1, 2.3), -0.5)
	BMesh._light(n, 0xc89af0, 14, 8, Vector3(1.5, 3.5, 2.0))

## ----------------------------------------------------------------- 5. observatoire-canon

## Tour à huit pans, galerie et coupole fendue d'où sort une lunette géante qui sert aussi de canon à sorts ;
## engrenages de pointage sur le flanc, boulets de météo en pile au pied.
static func _canon(n: Node3D) -> void:
	_slab(n, 0x5e5a68)
	P(n, Gfx.cyl(1.55, 1.85, 4.3, 8), STONE, 0, 2.35, 0, {"tex": "stone"})
	for k in 4:
		var a := k * TAU / 4 + PI / 4
		var e := _piv(n, Vector3(sin(a) * 1.75, 0.2, cos(a) * 1.75), Vector3(0, a, 0))
		P(e, Gfx.box(0.6, 2.2, 0.7), DARK, 0, 1.1, 0, {"tex": "stone"})
		P(e, Gfx.roof_mesh(0.6, 0.5, 0.7), DARK, 0, 2.2, 0, {"tex": "stone"}).rotation.y = PI / 2
	DistLook._door(n, 0, 1.8, 0.2, 0x4a2a6a)
	_rwin(n, 0.0, 1.62, 3.0, 0.4, 0.6)
	_rwin(n, PI / 2, 1.62, 3.4, 0.4, 0.6)
	# galerie
	P(n, Gfx.cyl(2.15, 1.6, 0.45, 8), DARK, 0, 4.7, 0, {"tex": "stone"})
	for k in 8:
		var a := k * TAU / 8 + PI / 8
		P(n, Gfx.box(0.12, 0.6, 0.12), BRASS, sin(a) * 2.0, 5.2, cos(a) * 2.0)
	P(n, Gfx.arc_mesh(2.0, 0.05, TAU, 32), BRASS, 0, 5.5, 0).rotation.x = PI / 2
	# coupole
	P(n, Gfx.cyl(1.6, 1.6, 0.3, 20), BRASS, 0, 5.05, 0)
	P(n, Gfx.hemi(1.55, 20), ROOF, 0, 5.2, 0, {"tex": "tile"})
	for k in 5:
		var a := 0.9 + k * 1.2
		var el := 0.35 + fmod(k * 0.41, 0.7)
		_glow(n, Gfx.sph(0.07, 6), Color(3.2, 3.0, 1.6), sin(a) * cos(el) * 1.57, 5.2 + sin(el) * 1.57, cos(a) * cos(el) * 1.57)
	# la lunette-canon
	var c := _piv(n, Vector3(0, 5.9, 0), Vector3(0.95, -1.15, 0))
	P(c, Gfx.cyl(0.42, 0.56, 4.4, 14), BRASS, 0, 1.6, 0)
	for y in [0.2, 1.4, 2.6]:
		P(c, Gfx.cyl(0.6 - y * 0.035, 0.6 - y * 0.035, 0.2, 14), 0x5a4020, 0, y, 0)
	P(c, Gfx.cyl(0.66, 0.44, 0.45, 14), 0x5a4020, 0, 3.95, 0)
	_glow(c, Gfx.sph(0.42, 12), Color(2.4, 1.3, 4.2), 0, 4.1, 0)
	P(c, Gfx.cyl(0.2, 0.3, 0.6, 10), 0x5a4020, 0, -0.85, 0)
	P(c, Gfx.sph(0.42, 10), 0x3a3640, 0, -1.3, 0)
	# engrenages de pointage et manivelle
	DistLook._gear(n, 0.75, 0.16, 10, 0x9a7a38, Vector3(1.72, 3.3, -0.2), PI / 2)
	DistLook._gear(n, 0.45, 0.16, 8, 0x7a6a50, Vector3(1.72, 2.25, 0.55), PI / 2, 0.3)
	S(n, Vector3(1.85, 2.25, 0.55), Vector3(2.35, 2.25, 0.55), 0.05, 0.05, 0x3a3640)
	S(n, Vector3(2.35, 2.25, 0.55), Vector3(2.35, 1.8, 0.55), 0.05, 0.05, 0x3a3640)
	# boulets de météo : pluie, neige, canicule, fées
	var pile := Vector3(-2.0, 0.2, 2.0)
	P(n, Gfx.box(1.3, 0.14, 1.3), BEAM, pile.x, 0.27, pile.z)
	var cols := [Color(0.9, 1.8, 4.0), Color(3.2, 3.4, 3.8), Color(4.0, 1.8, 0.5), Color(1.0, 3.6, 1.6), Color(3.4, 1.0, 3.0)]
	for k in 4:
		_glow(n, Gfx.sph(0.3, 12), cols[k], pile.x + (k % 2 - 0.5) * 0.6, 0.63, pile.z + (k / 2 - 0.5) * 0.6)
	_glow(n, Gfx.sph(0.3, 12), cols[4], pile.x, 1.07, pile.z)
	# bannière
	P(n, Gfx.box(0.08, 2.2, 0.08), BEAM, -1.2, 5.9, -1.4)
	P(n, Gfx.box(0.9, 0.6, 0.05), ROOF, -1.67, 6.65, -1.4)
	_glow(n, Gfx.sph(0.12, 6), Color(3.2, 3.0, 1.6), -1.67, 6.65, -1.36)
	_sign(n, 0.1, 2.1, 1.75)
	_mage(n, Vector3(1.3, 0.2, 2.4), -0.4)
	BMesh._light(n, 0xc89af0, 14, 8, Vector3(2.5, 8.0, 2.5))

## ----------------------------------------------------------------- mélanges de la tour penchée (1) et de l'observatoire-canon (5)

## Pied de pierre penché, rustines, étais : rend le pivot de la tour.
static func _foot(n: Node3D) -> Node3D:
	_slab(n)
	var t := _piv(n, Vector3(-0.35, 0.2, -0.2), Vector3(0, 0, -0.12))
	P(t, Gfx.cyl(1.3, 1.6, 2.5, 14), STONE, 0, 1.25, 0, {"tex": "stone"})
	DistLook._door(t, 0, 1.5, 0.0, 0x4a2a6a)
	_rwin(t, 1.1, 1.42, 1.5)
	for q in [[-1.3, 1.9, -0.3], [0.6, 2.1, 0.9]]:
		var a := atan2(q[0], 1.0)
		var e := _piv(t, Vector3(sin(a + q[2]) * 1.47, q[1], cos(a + q[2]) * 1.47), Vector3(0, a + q[2], q[2]))
		P(e, Gfx.box(0.7, 0.16, 0.08), 0x8a6238, 0, 0, 0)
		P(e, Gfx.box(0.6, 0.16, 0.08), 0x7a5230, 0.05, 0.2, 0)
	for z in [-0.8, 0.9]:
		S(n, Vector3(2.7, 0.2, z), Vector3(1.15, 3.7, z * 0.7), 0.13, 0.1, 0x7a5230)
		P(n, Gfx.box(0.5, 0.2, 0.5), DARK, 2.7, 0.3, z, {"tex": "stone"})
	S(n, Vector3(2.3, 1.2, -0.75), Vector3(2.3, 1.2, 0.85), 0.07, 0.07, 0x7a5230)
	# engrenages de pointage sur le pied
	DistLook._gear(t, 0.62, 0.16, 10, 0x9a7a38, Vector3(-1.08, 1.75, 1.08), -0.78)
	DistLook._gear(t, 0.38, 0.16, 8, 0x7a6a50, Vector3(-1.2, 0.85, 1.2), -0.78, 0.3)
	return t

## Étage à colombages en porte-à-faux, cheminée à fumée verte.
static func _storey(t: Node3D) -> Node3D:
	var a1 := _piv(t, Vector3(0.12, 2.5, 0), Vector3(0.05, 0.3, -0.1))
	P(a1, Gfx.box(3.0, 0.2, 3.0), BEAM, 0, 0.1, 0)
	P(a1, Gfx.box(2.6, 1.8, 2.6), PLASTER, 0, 1.1, 0, {"tex": "plaster"})
	_timber(a1, 1.3, 1.8, 0.2)
	DistLook._win(a1, 0, 1.15, 1.32, 0.5, 0.6)
	DistLook._win(a1, 1.32, 1.15, 0.2, 0.5, 0.6, PI / 2)
	return a1

## Second étage de pierre, encore plus de travers.
static func _upper(a1: Node3D) -> Node3D:
	var a2 := _piv(a1, Vector3(0.2, 2.0, 0.05), Vector3(-0.07, -0.35, -0.12))
	P(a2, Gfx.box(3.2, 0.2, 3.2), BEAM, 0, 0.1, 0)
	P(a2, Gfx.cyl(1.3, 1.45, 1.6, 10), STONE, 0, 1.0, 0, {"tex": "stone"})
	_rwin(a2, 0.5, 1.33, 1.05, 0.4, 0.55, 0x9affc0)
	_rwin(a2, 2.2, 1.33, 1.05, 0.4, 0.55, 0x9affc0)
	return a2

## Chapeau de sorcier tordu (base en `at`, échelle k) : rend le pivot du bas du chapeau.
static func _hat(p: Node3D, at: Vector3, k := 1.0, rz := -0.08) -> Node3D:
	var r1 := _piv(p, at, Vector3(0, 0, rz))
	r1.scale = Vector3.ONE * k
	P(r1, Gfx.cyl(1.95, 1.95, 0.14, 14), 0x3a2258, 0, 0.07, 0)
	P(r1, Gfx.cyl(0.75, 1.8, 1.5, 14), ROOF, 0, 0.85, 0, {"tex": "tile"})
	var r2 := _piv(r1, Vector3(0, 1.55, 0), Vector3(0, 0, 0.4))
	P(r2, Gfx.cyl(0.32, 0.77, 1.2, 12), ROOF, 0, 0.55, 0, {"tex": "tile"})
	var r3 := _piv(r2, Vector3(0, 1.1, 0), Vector3(0, 0, 0.65))
	P(r3, Gfx.cone(0.33, 0.95, 10), ROOF, 0, 0.42, 0, {"tex": "tile"})
	_glow(r3, Gfx.sph(0.16, 8), Color(3.4, 2.8, 1.0), 0, 0.95, 0)
	return r1

## Lunette-canon de laiton (culasse en `at`).
static func _scope(p: Node3D, at: Vector3, rot: Vector3, k := 1.0) -> Node3D:
	var c := _piv(p, at, rot)
	c.scale = Vector3.ONE * k
	P(c, Gfx.cyl(0.42, 0.56, 4.4, 14), BRASS, 0, 1.6, 0)
	for y in [0.2, 1.4, 2.6]:
		P(c, Gfx.cyl(0.6 - y * 0.035, 0.6 - y * 0.035, 0.2, 14), 0x5a4020, 0, y, 0)
	P(c, Gfx.cyl(0.66, 0.44, 0.45, 14), 0x5a4020, 0, 3.95, 0)
	_glow(c, Gfx.sph(0.42, 12), Color(2.4, 1.3, 4.2), 0, 4.1, 0)
	P(c, Gfx.cyl(0.2, 0.3, 0.6, 10), 0x5a4020, 0, -0.85, 0)
	P(c, Gfx.sph(0.42, 10), 0x3a3640, 0, -1.3, 0)
	return c

## Coupole violette cerclée de laiton, semée d'étoiles (rayon r, base en `at`).
static func _dome(p: Node3D, at: Vector3, r: float) -> void:
	P(p, Gfx.cyl(r + 0.08, r + 0.08, 0.28, 20), BRASS, at.x, at.y + 0.14, at.z)
	P(p, Gfx.hemi(r, 20), ROOF, at.x, at.y + 0.28, at.z, {"tex": "tile"})
	for k in 5:
		var a := 0.9 + k * 1.2
		var el := 0.35 + fmod(k * 0.41, 0.7)
		_glow(p, Gfx.sph(0.07, 6), Color(3.2, 3.0, 1.6), at.x + sin(a) * cos(el) * (r + 0.02), at.y + 0.28 + sin(el) * (r + 0.02), at.z + cos(a) * cos(el) * (r + 0.02))

## Boulets de météo en pile.
static func _balls(n: Node3D, pile: Vector3) -> void:
	P(n, Gfx.box(1.3, 0.14, 1.3), BEAM, pile.x, 0.27, pile.z)
	var cols := [Color(0.9, 1.8, 4.0), Color(3.2, 3.4, 3.8), Color(4.0, 1.8, 0.5), Color(1.0, 3.6, 1.6), Color(3.4, 1.0, 3.0)]
	for k in 4:
		_glow(n, Gfx.sph(0.3, 12), cols[k], pile.x + (k % 2 - 0.5) * 0.6, 0.63, pile.z + (k / 2 - 0.5) * 0.6)
	_glow(n, Gfx.sph(0.3, 12), cols[4], pile.x, 1.07, pile.z)

## Modèle du jeu (BMesh.make("magetour")) : le mélange 7, sans le mage ni la pancarte de la planche.
## Les pièces sont ramenées à l'échelle K une à une, pour que le chantier les monte séparément.
static func build(n: Node3D) -> void:
	n.set_meta("fx", [])
	var h := Node3D.new()
	_mix(h, 7, true)
	for c in h.get_children():
		h.remove_child(c)
		n.add_child(c)
		if c is Light3D:
			c.position *= K
		else:
			(c as Node3D).transform = Transform3D(Basis().scaled(Vector3.ONE * K), Vector3.ZERO) * (c as Node3D).transform
	h.free()

static func _mix(n: Node3D, v: int, game := false) -> void:
	var t := _foot(n)
	var a1 := _storey(t)
	_balls(n, Vector3(-2.05, 0.2, 2.05))
	if not game:
		_sign(n, 1.7, 0.75, 2.5, -0.2)
		_mage(n, Vector3(0.4, 0.2, 2.5), 0.2)
	BMesh._light(n, 0xc89af0, 12, 7, Vector3(0, 6.2, 1.5))
	var aim := Vector3(0.95, -1.15, 0)
	match v:
		6:
			# la lunette crève le chapeau
			var a2 := _upper(a1)
			var r1 := _hat(a2, Vector3(0, 1.8, 0))
			P(_piv(r1, Vector3(-0.35, 0.95, 0.5), Vector3(1.05, -1.0, 0)), Gfx.cyl(0.62, 0.62, 0.22, 14), BRASS, 0, 0, 0)
			_scope(r1, Vector3(0.1, 0.5, 0.0), Vector3(1.05, -1.0, 0), 0.72)
			S(a1, Vector3(-1.3, 1.3, -0.4), Vector3(-1.9, 2.5, -0.5), 0.16, 0.2, COPPER)
			_puff(a1, Vector3(-1.95, 2.8, -0.5), 0x7ae06a)
		7:
			# coupole de travers, coiffée d'un petit chapeau ; un étage de plus que les autres, qui repart dans l'autre sens
			var mid := _piv(a1, Vector3(0.1, 2.0, 0), Vector3(-0.04, 0.45, 0.2))
			P(mid, Gfx.box(2.7, 0.2, 2.7), BEAM, 0, 0.1, 0)
			P(mid, Gfx.box(2.2, 1.8, 2.2), PLASTER, 0, 1.1, 0, {"tex": "plaster"})
			_timber(mid, 1.1, 1.8, 0.2)
			DistLook._win(mid, 0, 1.15, 1.12, 0.45, 0.6)
			DistLook._win(mid, 1.12, 1.15, 0.0, 0.45, 0.6, PI / 2)
			S(mid, Vector3(1.1, 1.2, -0.5), Vector3(1.8, 2.3, -0.7), 0.13, 0.17, COPPER)
			_puff(mid, Vector3(1.85, 2.6, -0.7), 0xf07ac0, 0.8)
			S(n, Vector3(-2.6, 0.2, -1.6), Vector3(-0.9, 5.6, -0.9), 0.13, 0.09, 0x7a5230)
			P(n, Gfx.box(0.5, 0.2, 0.5), DARK, -2.6, 0.3, -1.6, {"tex": "stone"})
			var a2 := _upper(mid)
			P(a2, Gfx.cyl(1.85, 1.4, 0.35, 10), DARK, 0, 1.95, 0, {"tex": "stone"})
			P(a2, Gfx.arc_mesh(1.75, 0.05, TAU, 32), BRASS, 0, 2.7, 0).rotation.x = PI / 2
			for k in 8:
				P(a2, Gfx.box(0.1, 0.6, 0.1), BRASS, sin(k * TAU / 8) * 1.75, 2.4, cos(k * TAU / 8) * 1.75)
			_dome(a2, Vector3(0, 2.1, 0), 1.35)
			_scope(a2, Vector3(0, 2.75, 0), aim, 0.8)
			_hat(a2, Vector3(0.35, 3.55, -0.3), 0.42, -0.45)
			S(a1, Vector3(-1.3, 1.3, -0.4), Vector3(-1.9, 2.5, -0.5), 0.16, 0.2, COPPER)
			_puff(a1, Vector3(-1.95, 2.8, -0.5), 0x7ae06a)
		8:
			# le chapeau s'ouvre comme un couvercle, la lunette sort de la tour
			var a2 := _upper(a1)
			P(a2, Gfx.cyl(1.5, 1.5, 0.25, 14), BRASS, 0, 1.9, 0)
			P(a2, Gfx.cyl(1.25, 1.25, 0.1, 14), 0x1a1426, 0, 2.0, 0, {"outline": false})
			_scope(a2, Vector3(0, 1.9, 0), Vector3(0.6, -1.15, 0), 0.85)
			var hinge := _piv(a2, Vector3(1.35, 1.95, -0.2), Vector3(0, 0, -1.25))
			P(hinge, Gfx.cyl(0.14, 0.14, 0.9, 8), BRASS, 0, 0, 0).rotation.x = PI / 2
			_hat(hinge, Vector3(1.75, 0.1, 0), 0.95, 0.0)
			S(a1, Vector3(-1.3, 1.3, -0.4), Vector3(-1.9, 2.5, -0.5), 0.16, 0.2, COPPER)
			_puff(a1, Vector3(-1.95, 2.8, -0.5), 0xf07ac0)
		9:
			# deux têtes sur l'étage : la tourelle au chapeau et la coupole à lunette
			P(a1, Gfx.box(3.2, 0.2, 3.2), BEAM, 0, 2.1, 0)
			P(a1, Gfx.cyl(0.8, 0.9, 2.2, 10), STONE, -0.7, 3.3, 0.2, {"tex": "stone"})
			_rwin(_piv(a1, Vector3(-0.7, 0, 0.2)), 0.3, 0.85, 3.4, 0.36, 0.5, 0x9affc0)
			_hat(a1, Vector3(-0.7, 4.4, 0.2), 0.62, 0.12)
			var d := _piv(a1, Vector3(0.75, 2.2, -0.35), Vector3(0, 0, -0.14))
			P(d, Gfx.cyl(0.9, 1.0, 1.0, 8), STONE, 0, 0.5, 0, {"tex": "stone"})
			_dome(d, Vector3(0, 1.0, 0), 0.9)
			_scope(d, Vector3(0, 1.5, 0), Vector3(0.95, 0.5, 0), 0.6)
		_:
			# la tour penchée entière ; la lunette sur un échafaud accroché à l'étage
			var a2 := _upper(a1)
			_hat(a2, Vector3(0, 1.8, 0))
			P(a1, Gfx.box(2.3, 0.18, 2.2), 0x8a6238, -2.3, 0.3, 0.3)
			for z in [-0.6, 1.2]:
				S(a1, Vector3(-3.2, 0.25, z), Vector3(-1.2, -1.7, z * 0.5), 0.09, 0.09, 0x7a5230)
				P(a1, Gfx.box(0.1, 0.8, 0.1), 0x7a5230, -3.35, 0.75, z)
			S(a1, Vector3(-3.35, 1.1, -0.6), Vector3(-3.35, 1.1, 1.2), 0.05, 0.05, 0x7a5230)
			for l in [Vector3(-2.9, 0.4, 0.9), Vector3(-1.8, 0.4, 0.9), Vector3(-2.3, 0.4, -0.4)]:
				S(a1, l, Vector3(-2.35, 1.5, 0.35), 0.07, 0.07, 0x3a3640)
			_scope(a1, Vector3(-2.35, 1.7, 0.35), Vector3(0.95, -1.4, 0), 0.72)
			S(a2, Vector3(0.9, 1.6, -0.9), Vector3(1.5, 2.6, -1.2), 0.13, 0.17, COPPER)
			_puff(a2, Vector3(1.55, 2.9, -1.2), 0x7ae06a, 0.8)
