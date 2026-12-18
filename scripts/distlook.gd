class_name DistLook
## Modèles propres des bâtiments qui partageaient une silhouette (maisonnette à colombages avec un objet sur
## le toit, ou tour ronde commune aux six ateliers de légende) : chacun une forme lisible de loin.
## En jeu via BMesh.make (build). Chaque modèle garde un corps en boîte au fond pour la porte de service
## (BMesh.service_door) et range ses fumées et étincelles dans la méta « fx ».
## Planche : --shot=img.png --nohud --seed=0 --distinct=legende|hybrides|communs --cam=-115,-115,16
## Un bâtiment seul : --distinct=<id> --cam=-114.6,-114.6,7

const AT := Vector3(-115, 0, -115)
const BEAM := 0x5a3720
const PAGES := {
	"legende": ["lg_lame", "lg_arba", "lg_druide", "lg_traqueur", "lg_paladin", "lg_necro"],
	"hybrides": ["arbaleterie", "forge_benie", "fourbisseur", "serre", "tonnelier", "funebre"],
	"communs": ["maison", "entrepot", "buvette"],
}
const IDEA := {
	"lg_lame": "Étoile tombée, éclats de mithril",
	"lg_arba": "Tour d'horloge à engrenages",
	"lg_druide": "Arbre de corail",
	"lg_traqueur": "Loge sur pilotis, bois de cerf",
	"lg_paladin": "Chapelle à la balance d'or",
	"lg_necro": "Coupole et lunette astrale",
	"arbaleterie": "Tour de bois, arbalète en batterie",
	"forge_benie": "Baldaquin gothique sur l'enclume",
	"fourbisseur": "Meule géante et menhirs runiques",
	"serre": "Verrière en berceau",
	"tonnelier": "Fortin de pieux et croix de guet",
	"funebre": "Flèche gothique et enclos",
	"maison": "Maison-lanterne des follets",
	"entrepot": "Grange à comble brisé et palan",
	"buvette": "Tonneau-comptoir sous la treille",
}

static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	BLook.tag_anim = true
	var right := Vector3(1, 0, -1).normalized()
	var near := Vector3(1, 0, 1).normalized()
	Gfx.part(G.world, Gfx.box(160, 0.1, 160), Color("#5f8a34"), AT.x, -0.05, AT.z, {"tex": "grass"})
	var ids: Array = [spec] if IDEA.has(spec) else PAGES.get(spec, PAGES.legende)
	var k := ids.size()
	for i in k:
		var id: String = ids[i]
		var b := BMesh.make(id)
		b.position = AT + right * (float(i) - (k - 1) / 2.0) * 6.2
		G.world.add_child(b)
		if D.STAFF_IN.has(id):
			BMesh.place_service_door(BMesh.service_door(b), 0.0)
		if k > 1:
			_label(D.B[id].name + "\n" + IDEA[id], b.position + near * 3.0 + Vector3(0, 0.1, 0), 54, Color("#fbe9c4"))
	print("[planche] distinct %s : %d modèles" % [spec, k])

static func _label(t: String, p: Vector3, fs: int, c: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = Registre.tit
	l.font_size = fs
	l.pixel_size = 0.009
	l.modulate = c
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 14
	l.outline_modulate = Color("#2a160a")
	l.position = p
	G.world.add_child(l)

static func make(id: String) -> Node3D:
	var n := Node3D.new()
	Style.bid = id
	build(n, id)
	Style.bid = ""
	return n

## Construit le modèle dans n (appelé par BMesh.make, Style.bid déjà posé) ; méta « fx » : fumées et étincelles.
static func build(n: Node3D, id: String) -> void:
	n.set_meta("fx", [])
	match id:
		"lg_lame": _etoile(n)
		"lg_arba": _horloge(n)
		"lg_druide": _corail(n)
		"lg_traqueur": _loge(n)
		"lg_paladin": _jugement(n)
		"lg_necro": _observatoire(n)
		"arbaleterie": _arbaleterie(n)
		"forge_benie": _baldaquin(n)
		"fourbisseur": _meule(n)
		"serre": _verriere(n)
		"tonnelier": _fortin(n)
		"funebre": _fleche(n)
		"maison": _lanterne(n)
		"entrepot": _grange(n)
		"buvette": _treille(n)

## ----------------------------------------------------------------- pièces communes

static func P(n: Node3D, m: Mesh, c, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	return Gfx.part(n, m, c, x, y, z, o)

static func roofc(id: String) -> Color:
	return Color(BLook.ROOF[id])

static func _fx(n: Node3D, f: Dictionary) -> void:
	(n.get_meta("fx") as Array).append(f)

static func _base(n: Node3D, c: int, w := 3.6, d := 3.4) -> void:
	P(n, Gfx.box(w, 0.25, d), c, 0, 0.12, 0, {"tex": "stone"})

static func _glow(n: Node3D, m: Mesh, c: Color, x: float, y: float, z: float) -> MeshInstance3D:
	return P(n, m, 0, x, y, z, {"mat": Gfx.glow(c), "cast": false, "outline": false})

static func _door(n: Node3D, x: float, z: float, y := 0.25, c := 0x6b3f20, w := 0.8, h := 1.32) -> void:
	P(n, Gfx.box(w + 0.15, h + 0.13, 0.08), BEAM, x, y + h / 2 + 0.04, z)
	P(n, Gfx.box(w, h, 0.1), c, x, y + h / 2, z + 0.01)
	P(n, Gfx.sph(0.05, 6), 0xffd447, x + w * 0.32, y + h / 2, z + 0.07, {"outline": false})

static func _win(n: Node3D, x: float, y: float, z: float, w := 0.5, h := 0.45, ry := 0.0) -> void:
	var e := Node3D.new()
	e.position = Vector3(x, y, z)
	e.rotation.y = ry
	n.add_child(e)
	P(e, Gfx.box(w + 0.14, h + 0.14, 0.08), BEAM, 0, 0, 0)
	P(e, Gfx.box(w, h, 0.1), 0xffd37a, 0, 0, 0.01, {"em": 0xffa53a, "emi": 1.6, "outline": false})

## Autel de la relique (ateliers de légende) : l'objet flotte au-dessus, cercle de lumière au sol.
static func _altar(n: Node3D, id: String, p: Vector3, stone := 0xb8b0a0) -> void:
	var L: Dictionary = D.LEGEND[id]
	var lc: Color = Chars.LEGEND_COL[L.wep]
	P(n, Gfx.cyl(0.45, 0.55, 0.7, 10), stone, p.x, 0.6, p.z, {"tex": "stone"})
	var ring := P(n, Gfx.arc_mesh(0.95, 0.05, TAU, 28), 0, p.x, 0.27, p.z, {"mat": Gfx.glow(lc * 0.8), "cast": false, "outline": false})
	ring.rotation.x = PI / 2
	var lw := Chars.build_weapon(L.wep, 0)
	lw.position = Vector3(p.x, 1.15, p.z)
	lw.scale = Vector3.ONE * 1.3
	n.add_child(lw)
	n.set_meta("relique", lw)
	for i in 3:
		P(n, Gfx.sph(0.16, 6), D.MATERIALS[L.mat].col, p.x - 0.35 + i * 0.3, 0.4, p.z + 0.75, {"outline": false})
	BMesh._light(n, lc.to_rgba32() >> 8, 14, 6, p + Vector3(0, 1.4, 0))

## Roue dentée dans le plan XY (normale z), centrée sur p.
static func _gear(n: Node3D, r: float, th: float, teeth: int, c: int, p: Vector3, ry := 0.0, rz := 0.0) -> Node3D:
	var e := Node3D.new()
	e.position = p
	e.rotation = Vector3(0, ry, rz)
	n.add_child(e)
	P(e, Gfx.cyl(r, r, th, 24), c, 0, 0, 0, {"tex": "plaster"}).rotation.x = PI / 2
	P(e, Gfx.cyl(r * 0.35, r * 0.35, th + 0.08, 12), U.col(c).darkened(0.35), 0, 0, 0).rotation.x = PI / 2
	for k in teeth:
		var a := k * TAU / teeth
		var t := P(e, Gfx.box(r * 0.22, r * 0.24, th), c, cos(a) * (r + r * 0.1), sin(a) * (r + r * 0.1), 0)
		t.rotation.z = a
	for k in 4:
		var a := k * TAU / 4 + PI / 4
		var s := P(e, Gfx.box(r * 0.62, 0.08, th + 0.04), U.col(c).darkened(0.2), cos(a) * r * 0.5, sin(a) * r * 0.5, 0, {"outline": false})
		s.rotation.z = a
	return e

## Branche : cylindre posé sur son pied p, incliné (rx, rz), longueur l.
static func _limb(n: Node3D, p: Vector3, l: float, r0: float, r1: float, rx: float, rz: float, c, o := {}) -> Vector3:
	var e := Node3D.new()
	e.position = p
	e.rotation = Vector3(rx, 0, rz)
	n.add_child(e)
	P(e, Gfx.cyl(r1, r0, l, 8), c, 0, l / 2, 0, o)
	return p + e.basis.y * l

## ----------------------------------------------------------------- ateliers de légende

## Forge-étoile : un éclat d'étoile tombé dans son cratère, hérissé de cristaux de mithril ; l'enclume devant.
static func _etoile(n: Node3D) -> void:
	_base(n, 0x6a6e7a)
	P(n, Gfx.cyl(1.2, 1.35, 0.18, 18), 0x3a3440, -0.7, 0.3, -0.4, {"tex": "stone"})
	var m := P(n, Gfx.sph(0.85, 14), 0x6a8ac0, -0.7, 0.75, -0.4, {"em": 0x5a8aff, "emi": 0.7, "tex": "stone"})
	m.scale = Vector3(1.25, 0.75, 1.05)
	for q in [[-0.5, -0.6, 3.6, -0.05, 0.08], [-1.15, -0.2, 2.5, 0.2, 0.45], [0.15, -0.9, 2.2, -0.35, -0.4], [-0.9, -1.2, 1.9, -0.45, 0.3], [0.05, -0.05, 1.5, 0.35, -0.5], [-1.4, -0.9, 1.3, -0.2, 0.6]]:
		var e := Node3D.new()
		e.position = Vector3(q[0] - 0.2, 0.7, q[1] + 0.1)
		e.rotation = Vector3(q[3], 0, q[4])
		n.add_child(e)
		P(e, Gfx.cyl(0.0, 0.3, q[2], 6), 0xd8e8ff, 0, q[2] / 2, 0, {"em": 0x8ab8ff, "emi": 0.9, "tex": "plaster"})
	for i in 5:
		var a := i * TAU / 5 + 0.3
		P(n, Gfx.sph(0.12, 6), 0xd8e8ff, -0.7 + cos(a) * 1.1, 0.42, -0.4 + sin(a) * 1.1, {"em": 0x8ab8ff, "emi": 0.6, "outline": false})
	# forge : enclume et soufflet sous un auvent de pierre
	P(n, Gfx.box(0.6, 0.35, 0.35), 0x2e2e34, 0.0, 0.6, 1.25)
	P(n, Gfx.box(0.35, 0.42, 0.3), 0x3a3a40, 0.0, 0.25, 1.25)
	# forge de pierre au fond (porte de service derrière)
	P(n, Gfx.box(1.4, 1.3, 1.1), 0x7a7e8a, 1.05, 0.9, -1.05, {"tex": "stone"})
	Gfx.roof(n, 1.7, 0.6, 1.4, roofc("lg_lame"), 1.05, 1.55, -1.05)
	_glow(n, Gfx.box(0.6, 0.4, 0.06), Color(1.4, 2.0, 3.4), 1.05, 0.75, -0.48)
	P(n, Gfx.cyl(0.16, 0.22, 1.4, 10), 0x5a5e6a, 1.5, 2.1, -1.3, {"tex": "stone"})
	_fx(n, {"smoke": Vector3(1.5, 2.9, -1.3), "work": true})
	_fx(n, {"sparks": Vector3(0.0, 0.9, 1.25), "work": true})
	_altar(n, "lg_lame", Vector3(1.1, 0, 1.0), 0x9aa4b8)
	Gfx.sign_board(n, D.B.lg_lame.name, 1.4, 0.36, -1.0, 0.75, 1.45, 0, "#2a3a6a")
	BMesh._light(n, 0x8ab8ff, 16, 7, Vector3(-0.7, 2.0, -0.4))

## Horlogerie balistique : tour carrée à cadran, roues dentées géantes sur le flanc, atelier bas devant.
static func _horloge(n: Node3D) -> void:
	_base(n, 0x9a948a)
	var rc := roofc("lg_arba")
	P(n, Gfx.box(1.9, 3.7, 1.9), 0xc8b89a, -0.6, 2.1, -0.7, {"tex": "stone"})
	P(n, Gfx.box(2.1, 0.2, 2.1), 0x9a8a70, -0.6, 3.95, -0.7, {"tex": "stone"})
	var pr := P(n, Gfx.cyl(0.0, 1.6, 1.5, 4), rc, -0.6, 4.8, -0.7, {"tex": "tile"})
	pr.rotation.y = PI / 4
	P(n, Gfx.sph(0.16, 8), 0xe8b030, -0.6, 5.62, -0.7, {"em": 0xffa000, "emi": 0.4})
	# cadran
	P(n, Gfx.cyl(0.68, 0.68, 0.1, 28), 0xf3ead6, -0.6, 3.05, 0.27, {"tex": "plaster"}).rotation.x = PI / 2
	P(n, Gfx.arc_mesh(0.7, 0.06, TAU, 28), 0xb08a40, -0.6, 3.05, 0.33)
	for k in 12:
		var a := k * TAU / 12
		P(n, Gfx.box(0.05, 0.12, 0.03), 0x2a2018, -0.6 + cos(a) * 0.55, 3.05 + sin(a) * 0.55, 0.33, {"outline": false}).rotation.z = a + PI / 2
	P(n, Gfx.box(0.06, 0.48, 0.03), 0x2a2018, -0.6, 3.25, 0.36, {"outline": false})
	P(n, Gfx.box(0.36, 0.06, 0.03), 0x2a2018, -0.43, 3.05, 0.36, {"outline": false})
	_door(n, -0.6, 0.27)
	# roues dentées sur le flanc
	_gear(n, 1.05, 0.22, 12, 0xb08a40, Vector3(0.5, 2.0, -0.6), PI / 2, 0.1)
	_gear(n, 0.55, 0.2, 8, 0xc89a50, Vector3(0.55, 3.35, 0.15), PI / 2, 0.3)
	_gear(n, 0.4, 0.18, 7, 0x8a6a30, Vector3(0.55, 1.0, 0.55), PI / 2, 0.0)
	# balancier sous la tour
	P(n, Gfx.cyl(0.03, 0.03, 1.2, 6), 0x5a4a30, 0.6, 2.4, -1.5, {"outline": false})
	P(n, Gfx.cyl(0.22, 0.22, 0.06, 14), 0xe8b030, 0.6, 1.75, -1.5).rotation.x = PI / 2
	_altar(n, "lg_arba", Vector3(1.15, 0, 1.15))
	_fx(n, {"sparks": Vector3(1.15, 1.4, 1.15), "work": true})
	Gfx.sign_board(n, D.B.lg_arba.name, 1.5, 0.36, -0.9, 0.8, 1.35, 0, "#3a4a1a")

## Bosquet des abysses : un arbre de corail qui sort d'une mare ; porte dans le tronc, bulles, coquillages.
static func _corail(n: Node3D) -> void:
	_base(n, 0xd8c8a0)
	P(n, Gfx.cyl(1.25, 1.3, 0.12, 20), 0x3a8ab0, -0.4, 0.3, -0.35, {"em": 0x2a6aa0, "emi": 0.3, "outline": false})
	# resserre aux coquillages au fond (porte de service derrière)
	P(n, Gfx.box(1.5, 1.0, 0.5), 0xc8a890, -0.4, 0.75, -1.45, {"tex": "stone"})
	for k in 4:
		P(n, Gfx.hemi(0.2, 8), [0xf8e0c8, 0xf07a8a, 0xffb07a, 0xf8e0c8][k], -0.95 + k * 0.37, 1.25, -1.45)
	var trunk := 0xe06a7a
	P(n, Gfx.cyl(0.45, 0.75, 2.4, 12), trunk, -0.4, 1.45, -0.6, {"tex": "plaster"})
	P(n, Gfx.box(0.55, 0.85, 0.1), 0x4a1a2a, -0.4, 0.75, 0.08)
	P(n, Gfx.cyl(0.28, 0.28, 0.1, 12), 0x4a1a2a, -0.4, 1.18, 0.08).rotation.x = PI / 2
	_win(n, -0.75, 1.9, 0.0, 0.26, 0.26)
	var cols := [0xf07a8a, 0xff9a5a, 0xc86ad8, 0xf0a0b0]
	var top := Vector3(-0.4, 2.5, -0.6)
	for b in [[2.0, -0.55, 0.75, 0], [2.3, 0.25, -0.7, 1], [1.8, 0.7, 0.45, 2], [2.1, -0.45, -0.45, 3], [2.4, 0.05, 0.1, 0], [1.7, 0.5, -0.2, 3]]:
		var tip := _limb(n, top, b[0], 0.3, 0.16, b[1], b[2], cols[b[3]], {"tex": "plaster"})
		P(n, Gfx.sph(0.22, 8), cols[b[3]], tip.x, tip.y, tip.z, {"tex": "plaster"})
		for f in [-0.5, 0.5]:
			var t2 := _limb(n, tip, 0.9, 0.14, 0.07, b[1] * 0.6 + f * 0.6, b[2] * 0.6 - f * 0.5, cols[(b[3] + 1) % 4], {"tex": "plaster"})
			P(n, Gfx.sph(0.13, 6), cols[(b[3] + 1) % 4], t2.x, t2.y, t2.z)
	for q in [[0.6, 0.8, 0.4, 0.2], [-1.3, 1.3, 0.2, 0.15], [0.3, 2.2, -0.3, 0.12], [-1.0, 3.2, -0.9, 0.18], [0.2, 3.6, -1.2, 0.1]]:
		P(n, Gfx.sph(q[3], 10), 0xc8f0ff, q[0], q[1], q[2], {"op": 0.45})
	for q in [[0.6, 1.2], [1.0, -1.3], [-1.6, 1.1]]:
		P(n, Gfx.hemi(0.18, 8), 0xf8e0c8, q[0], 0.25, q[1])
	_altar(n, "lg_druide", Vector3(1.15, 0, 1.15), 0xd0c0a0)
	_fx(n, {"sparks": Vector3(1.15, 1.4, 1.15), "work": true})
	Gfx.sign_board(n, D.B.lg_druide.name, 1.5, 0.36, -1.1, 0.75, 1.45, 0, "#1a5a5a")

## Loge des spectres : cabane de traqueur sur pilotis, bois de cerf au pignon, échelle, feux spectraux.
static func _loge(n: Node3D) -> void:
	_base(n, 0x7a6a5a)
	var rc := roofc("lg_traqueur")
	for q in [[-1.5, -1.6], [0.9, -1.6], [-1.5, 0.1], [0.9, 0.1]]:
		P(n, Gfx.cyl(0.13, 0.16, 1.6, 8), 0x4a3424, q[0], 1.0, q[1], {"tex": "wood"})
	P(n, Gfx.box(2.9, 0.16, 2.3), 0x6a4a30, -0.3, 1.82, -0.75, {"tex": "wood"})
	for sx in [-0.55, 0.55]:
		P(n, Gfx.box(1.1, 1.35, 1.7), 0x5a4030, -0.3 + sx, 2.58, -0.85, {"tex": "wood"})
	# réserve aux peaux, au sol sous les pilotis (porte de service derrière)
	P(n, Gfx.box(2.3, 1.3, 1.05), 0x4a3424, -0.3, 0.9, -1.1, {"tex": "wood"})
	for k in 3:
		P(n, Gfx.box(0.5, 0.6, 0.04), [0xb08a5a, 0x8a6a4a, 0xc8a878][k], -1.0 + k * 0.7, 1.0, -0.55, {"outline": false})
	Gfx.roof(n, 2.7, 1.5, 2.2, rc, -0.3, 3.25, -0.85)
	_door(n, -0.3, 0.02, 1.9, 0x3a2418, 0.6, 1.0)
	_win(n, 0.4, 2.6, 0.02, 0.32, 0.3)
	# bois de cerf au pignon
	for s in [-1.0, 1.0]:
		var base := Vector3(-0.3 + s * 0.2, 4.45, 0.2)
		var tip := _limb(n, base, 1.6, 0.11, 0.06, 0.15, -s * 0.75, 0xe8dcc0)
		_limb(n, base + (tip - base) * 0.35, 0.8, 0.08, 0.04, 0.25, -s * 0.05, 0xe8dcc0)
		_limb(n, base + (tip - base) * 0.7, 0.7, 0.07, 0.03, 0.15, -s * 0.2, 0xe8dcc0)
		_limb(n, tip, 0.6, 0.06, 0.03, 0.0, -s * 1.4, 0xe8dcc0)
	P(n, Gfx.sph(0.22, 8), 0xe8dcc0, -0.3, 4.45, 0.2)
	# échelle
	var lad := Node3D.new()
	lad.position = Vector3(-1.2, 0, 0.6)
	lad.rotation.x = -0.35
	n.add_child(lad)
	for s in [-0.22, 0.22]:
		P(lad, Gfx.box(0.07, 2.0, 0.07), 0x7a5030, s, 1.0, 0)
	for k in 5:
		P(lad, Gfx.box(0.44, 0.05, 0.05), 0x7a5030, 0, 0.3 + k * 0.38, 0, {"outline": false})
	# feux spectraux
	for q in [[1.3, 2.6, -1.4], [-1.7, 3.0, -0.2], [0.5, 4.1, -1.6]]:
		_glow(n, Gfx.sph(0.16, 8), Color(1.0, 3.2, 2.0), q[0], q[1], q[2]).scale = Vector3(1, 1.6, 1)
	# pieux fichés devant
	for k in 4:
		P(n, Gfx.cyl(0.0, 0.08, 0.7, 6), 0xc8a878, -1.65 + k * 0.22, 0.6, 1.3)
	_altar(n, "lg_traqueur", Vector3(1.15, 0, 1.15))
	_fx(n, {"sparks": Vector3(1.15, 1.4, 1.15), "work": true})
	Gfx.sign_board(n, D.B.lg_traqueur.name, 1.4, 0.34, 0.6, 1.25, 0.15, 0, "#3a2a4a")

## Chapelle du Jugement : nef blanche au toit d'or, campanile coiffé d'une grande balance dorée, encensoir.
static func _jugement(n: Node3D) -> void:
	_base(n, 0xd9d4c8)
	var rc := roofc("lg_paladin")
	P(n, Gfx.box(2.0, 1.8, 2.5), 0xf4eee0, -0.6, 1.15, -0.4, {"tex": "plaster"})
	Gfx.roof(n, 2.5, 1.2, 2.9, rc, -0.6, 2.05, -0.4)
	P(n, Gfx.box(0.8, 1.0, 0.1), BEAM, -0.6, 0.78, 0.86)
	P(n, Gfx.cyl(0.4, 0.4, 0.1, 14), BEAM, -0.6, 1.28, 0.86).rotation.x = PI / 2
	P(n, Gfx.box(0.66, 0.9, 0.12), 0x8a6a2a, -0.6, 0.72, 0.88)
	P(n, Gfx.cyl(0.3, 0.3, 0.12, 14), 0x8a6a2a, -0.6, 1.17, 0.88).rotation.x = PI / 2
	P(n, Gfx.cyl(0.28, 0.28, 0.1, 16), 0x8ac8ff, -0.6, 2.35, 0.86, {"em": 0x8ac8ff, "emi": 0.5}).rotation.x = PI / 2
	# campanile
	P(n, Gfx.box(1.0, 3.3, 1.0), 0xf4eee0, 1.0, 1.9, -1.0, {"tex": "plaster"})
	P(n, Gfx.box(1.15, 0.18, 1.15), 0xd8c8a0, 1.0, 3.6, -1.0)
	P(n, Gfx.box(0.5, 0.6, 1.02), 0x3a3020, 1.0, 2.9, -1.0)
	# balance
	var g := 0xe8b830
	P(n, Gfx.cyl(0.07, 0.09, 1.4, 8), g, 1.0, 4.4, -1.0)
	P(n, Gfx.sph(0.14, 8), g, 1.0, 5.15, -1.0, {"em": 0xffa000, "emi": 0.3})
	var beam := Node3D.new()
	beam.position = Vector3(1.0, 5.0, -1.0)
	beam.rotation = Vector3(0, PI / 4, 0.12)
	n.add_child(beam)
	P(beam, Gfx.box(2.3, 0.1, 0.1), g, 0, 0, 0)
	for s in [-1.0, 1.0]:
		var x: float = s * 1.1
		var dy := -0.95
		for c in [-0.18, 0.18]:
			var ch := P(beam, Gfx.cyl(0.015, 0.015, 0.95, 4), 0x8a6a20, x + c * 0.5, dy / 2, c * 0.5, {"outline": false})
			ch.rotation = Vector3(-c * 0.35, 0, c * 0.35)
		P(beam, Gfx.cyl(0.34, 0.24, 0.1, 16), g, x, dy, 0)
	# encensoir fumant
	P(n, Gfx.cyl(0.04, 0.04, 1.1, 6), 0x5a4a30, -1.6, 0.8, 1.3)
	P(n, Gfx.sph(0.18, 10), g, -1.6, 1.3, 1.3)
	_altar(n, "lg_paladin", Vector3(1.15, 0, 1.15), 0xe8e0d0)
	_fx(n, {"smoke": Vector3(-1.6, 1.5, 1.3), "work": true})
	Gfx.sign_board(n, D.B.lg_paladin.name, 1.4, 0.34, -0.6, 3.6, 0.7, 0, "#8a6a1a")

## Observatoire astral : tour basse à coupole étoilée, longue lunette, orbes et anneau en orbite.
static func _observatoire(n: Node3D) -> void:
	_base(n, 0x5a5560)
	var rc := roofc("lg_necro")
	P(n, Gfx.cyl(1.2, 1.3, 2.1, 20), 0x5a5670, -0.4, 1.3, -0.3, {"tex": "stone"})
	P(n, Gfx.cyl(1.32, 1.32, 0.16, 20), 0x3a3648, -0.4, 2.35, -0.3, {"tex": "stone"})
	P(n, Gfx.hemi(1.25, 20), rc, -0.4, 2.42, -0.3, {"tex": "tile"})
	# annexe des archives au fond (porte de service derrière)
	P(n, Gfx.box(1.7, 1.25, 0.6), 0x4a4660, -0.4, 0.87, -1.35, {"tex": "stone"})
	P(n, Gfx.box(1.85, 0.12, 0.72), 0x3a3648, -0.4, 1.55, -1.35)
	for k in 9:
		var a := k * 2.3
		var el := 0.3 + fmod(k * 0.37, 1.0) * 0.9
		var d := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el)) * 1.27
		_glow(n, Gfx.sph(0.05, 6), Color(3, 3, 2.2), -0.4 + d.x, 2.42 + d.y, -0.3 + d.z)
	# lunette
	var t := Node3D.new()
	t.position = Vector3(-0.4, 3.3, -0.3)
	t.rotation = Vector3(0.0, -PI / 4, -0.75)
	n.add_child(t)
	P(t, Gfx.cyl(0.17, 0.26, 2.6, 12), 0xb08a40, 0, 1.0, 0, {"tex": "plaster"})
	P(t, Gfx.cyl(0.2, 0.2, 0.18, 12), 0x5a4020, 0, 2.3, 0)
	P(t, Gfx.cyl(0.29, 0.29, 0.15, 12), 0x5a4020, 0, -0.25, 0)
	_door(n, -0.4, 0.97, 0.25, 0x2a1a3a, 0.7, 1.2)
	_win(n, -1.3, 1.5, 0.55, 0.26, 0.4, -0.6)
	# orbes et anneau
	var ring := P(n, Gfx.arc_mesh(1.9, 0.04, TAU, 40), 0, -0.4, 3.0, -0.3, {"mat": Gfx.glow(Color(1.2, 1.4, 3.6) * 0.7), "cast": false, "outline": false})
	ring.rotation = Vector3(PI / 2 - 0.35, 0, 0.25)
	for q in [[1.4, 3.4, -0.9, 0.2], [-2.0, 2.7, -0.2, 0.15], [-0.6, 3.9, 1.0, 0.13]]:
		_glow(n, Gfx.sph(q[3], 10), Color(1.4, 1.6, 3.6), q[0], q[1], q[2])
	_altar(n, "lg_necro", Vector3(1.2, 0, 1.2), 0x8a849a)
	_fx(n, {"sparks": Vector3(1.2, 1.4, 1.2), "work": true})
	Gfx.sign_board(n, D.B.lg_necro.name, 1.5, 0.36, -1.1, 0.75, 1.45, 0, "#2a1a4a")

## ----------------------------------------------------------------- ateliers hybrides

## Arbalèterie : tour de bois à hourds, une arbalète de rempart en batterie au sommet ; atelier bas et cible.
static func _arbaleterie(n: Node3D) -> void:
	_base(n, 0x9a948a)
	var rc := roofc("arbaleterie")
	P(n, Gfx.box(2.0, 1.4, 1.6), 0xc0a070, -0.7, 0.95, 0.0, {"tex": "plaster"})
	Gfx.roof(n, 2.4, 0.8, 2.0, rc, -0.7, 1.65, 0.0)
	_door(n, -0.95, 0.81, 0.25, 0x6b3f20, 0.7, 1.05)
	_win(n, -0.2, 1.05, 0.81, 0.34, 0.3)
	# tour
	for q in [[0.35, -1.55], [1.55, -1.55], [0.35, -0.35], [1.55, -0.35]]:
		P(n, Gfx.box(0.2, 3.2, 0.2), BEAM, q[0], 1.85, q[1], {"tex": "wood"})
	P(n, Gfx.box(1.1, 2.2, 1.1), 0x8a6a40, 0.95, 1.35, -0.95, {"tex": "wood"})
	for y in [1.0, 2.0]:
		P(n, Gfx.box(1.42, 0.1, 0.06), BEAM, 0.95, y, -0.33, {"outline": false}).rotation.z = 0.7 if y < 1.5 else -0.7
	P(n, Gfx.box(1.8, 0.16, 1.8), 0x6a4a30, 0.95, 3.48, -0.95, {"tex": "wood"})
	for q in [[-0.7, -0.7], [0.7, -0.7], [-0.7, 0.7], [0.7, 0.7], [0.0, -0.7], [-0.7, 0.0]]:
		P(n, Gfx.box(0.32, 0.42, 0.32), 0x8a6a40, 0.95 + q[0], 3.77, -0.95 + q[1], {"tex": "wood"})
	var cb := Chars.build_weapon("arbalete", 0)
	cb.position = Vector3(0.95, 3.75, -0.95)
	cb.rotation = Vector3(PI / 2 - 0.15, -0.6, 0)
	cb.scale = Vector3.ONE * 2.4
	n.add_child(cb)
	BLook._tag(n, "embleme", cb)
	# cible criblée
	var tg := Node3D.new()
	tg.position = Vector3(-1.4, 0, 1.3)
	tg.rotation.y = 0.5
	n.add_child(tg)
	P(tg, Gfx.box(0.08, 1.0, 0.08), 0x7a5030, 0, 0.5, 0)
	for i in 3:
		P(tg, Gfx.cyl(0.38 - i * 0.12, 0.38 - i * 0.12, 0.06, 18), [0xf3ead6, 0x5d6b3a, 0xf3ead6][i], 0, 1.05, 0.05 + i * 0.012, {"outline": i == 0}).rotation.x = PI / 2
	Gfx.sign_board(n, "Arbalèterie", 1.3, 0.34, -0.7, 2.0, 0.85, 0, "#3a4a22")

## Forge bénie : baldaquin gothique ouvert sur une enclume-autel, pinacles d'or, flèche ; foyer doré.
static func _baldaquin(n: Node3D) -> void:
	_base(n, 0xd9d4c8)
	var rc := roofc("forge_benie")
	var w := 2.6
	var d := 2.2
	var cz := -0.4
	for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		var x: float = q[0] * w / 2
		var z: float = cz + q[1] * d / 2
		P(n, Gfx.box(0.3, 2.5, 0.3), 0xf4eee0, x, 1.5, z, {"tex": "stone"})
		P(n, Gfx.box(0.38, 0.3, 0.38), 0xd8c8a0, x, 2.9, z)
		P(n, Gfx.cyl(0.0, 0.2, 1.0, 4), rc, x, 3.55, z, {"tex": "tile"}).rotation.y = PI / 4
		P(n, Gfx.sph(0.07, 6), 0xffe070, x, 4.08, z, {"em": 0xffc040, "emi": 0.5, "outline": false})
	# arcs brisés sur chaque face
	for f in [[0, cz + d / 2, 0.0, w], [0, cz - d / 2, 0.0, w], [-w / 2, cz, PI / 2, d], [w / 2, cz, PI / 2, d]]:
		var e := Node3D.new()
		e.position = Vector3(f[0], 2.75, f[1])
		e.rotation.y = f[2]
		n.add_child(e)
		var half: float = f[3] / 2 - 0.15
		for s in [-1.0, 1.0]:
			var arc := P(e, Gfx.box(half * 1.2, 0.18, 0.2), 0xf4eee0, s * half * 0.5, -0.05, 0, {"tex": "stone"})
			arc.rotation.z = s * -0.5
		P(e, Gfx.box(f[3] + 0.3, 0.2, 0.26), 0xd8c8a0, 0, 0.3, 0)
	# retable entre les piliers du fond (porte de service derrière)
	P(n, Gfx.box(2.3, 1.7, 0.3), 0xf4eee0, 0, 1.1, cz - d / 2, {"tex": "stone"})
	_glow(n, Gfx.box(0.08, 0.5, 0.04), Color(3, 2.4, 0.8), 0, 1.4, cz - d / 2 + 0.17)
	_glow(n, Gfx.box(0.3, 0.08, 0.04), Color(3, 2.4, 0.8), 0, 1.5, cz - d / 2 + 0.17)
	var py := P(n, Gfx.cyl(0.0, 2.0, 1.8, 4), rc, 0, 4.0, cz, {"tex": "tile"})
	py.rotation.y = PI / 4
	P(n, Gfx.cyl(0.0, 0.14, 1.2, 6), rc, 0, 5.4, cz)
	P(n, Gfx.box(0.07, 0.45, 0.07), 0xffe890, 0, 6.2, cz, {"em": 0xffc040, "emi": 0.6, "outline": false})
	P(n, Gfx.box(0.28, 0.07, 0.07), 0xffe890, 0, 6.27, cz, {"em": 0xffc040, "emi": 0.6, "outline": false})
	# enclume sur l'autel, foyer d'or
	P(n, Gfx.box(1.0, 0.6, 0.6), 0xe8e0d0, 0, 0.55, cz, {"tex": "stone"})
	P(n, Gfx.box(0.62, 0.32, 0.34), 0x2e2e34, 0, 1.0, cz)
	P(n, Gfx.box(0.36, 0.2, 0.3), 0x3a3a40, 0, 0.78, cz)
	P(n, Gfx.box(0.75, 0.5, 0.6), 0x8a8478, -0.75, 0.5, cz - 0.35)
	_glow(n, Gfx.box(0.55, 0.1, 0.45), Color(3, 2.1, 0.5), -0.75, 0.78, cz - 0.35)
	for q in [[0.9, 1.3], [1.3, 1.3], [1.1, 1.0]]:
		P(n, Gfx.cyl(0.05, 0.06, 0.35, 8), 0xfaf2dc, q[0], 0.42, q[1], {"outline": false})
		_glow(n, Gfx.sph(0.05, 6), Color(3, 1.8, 0.5), q[0], 0.65, q[1]).scale.y = 1.6
	var m := Chars.build_weapon("benie", 0)
	m.position = Vector3(0.3, 1.16, cz)
	m.rotation.z = -PI / 2
	m.scale = Vector3.ONE * 0.8
	n.add_child(m)
	BLook._tag(n, "embleme", m)
	_fx(n, {"smoke": Vector3(-0.75, 1.0, cz - 0.35), "work": true})
	_fx(n, {"sparks": Vector3(0, 1.2, cz), "work": true})
	Gfx.sign_board(n, "Forge bénie", 1.3, 0.34, -0.9, 0.7, 1.35, 0, "#8a6a1a")
	BMesh._light(n, 0xffc040, 16, 7, Vector3(-0.6, 1.4, cz - 0.3))

## Fourbisseur : meule géante dressée sur son bâti, cercle de menhirs gravés de runes ; petit atelier derrière.
static func _meule(n: Node3D) -> void:
	_base(n, 0x8a8e9a)
	var rc := roofc("fourbisseur")
	P(n, Gfx.box(1.6, 1.5, 1.4), 0xa8b0c4, -1.0, 1.0, -1.0, {"tex": "stone"})
	P(n, Gfx.box(1.8, 0.16, 1.6), rc, -1.0, 1.82, -1.0, {"tex": "tile"})
	_door(n, -1.0, -0.29, 0.25, 0x2a3a6a, 0.6, 1.0)
	# meule
	var wh := P(n, Gfx.cyl(1.2, 1.2, 0.4, 28), 0xb8b0a0, 0.55, 1.55, -0.3, {"tex": "stone"})
	wh.rotation = Vector3(0, -PI / 4, PI / 2)
	var hub := P(n, Gfx.cyl(0.18, 0.18, 0.7, 10), BEAM, 0.55, 1.55, -0.3)
	hub.rotation = Vector3(0, -PI / 4, PI / 2)
	var e := Node3D.new()
	e.position = Vector3(0.55, 0, -0.3)
	e.rotation.y = -PI / 4
	n.add_child(e)
	for s in [-0.42, 0.42]:
		var leg := P(e, Gfx.box(0.16, 1.65, 0.16), BEAM, s, 0.82, 0.0, {"tex": "wood"})
		leg.rotation.z = 0.0
	P(e, Gfx.box(0.18, 0.18, 0.6), BEAM, 0.55, 1.55, 0.3)
	P(e, Gfx.box(0.9, 0.3, 0.7), 0x6a5040, 0, 0.35, 0.0, {"tex": "wood"})
	P(e, Gfx.box(0.8, 0.04, 0.6), 0x4a8ab0, 0, 0.5, 0.0, {"outline": false})
	# menhirs runiques
	for q in [[-1.5, 0.9, 1.8, 0.1], [-0.3, 1.45, 1.4, -0.12], [1.5, 0.9, 2.1, 0.08]]:
		var m := Node3D.new()
		m.position = Vector3(q[0], 0.25, q[1])
		m.rotation = Vector3(0, 0.3, q[3])
		n.add_child(m)
		P(m, Gfx.box(0.5, q[2], 0.32), 0x8a8a94, 0, q[2] / 2, 0, {"tex": "stone"})
		P(m, Gfx.cyl(0.0, 0.29, 0.3, 4), 0x8a8a94, 0, q[2] + 0.1, 0, {"tex": "stone"}).rotation.y = PI / 4
		for k in 3:
			P(m, Gfx.box(0.08 + (k % 2) * 0.1, 0.08, 0.04), 0, 0.0, q[2] * (0.3 + k * 0.2), 0.17, {"mat": Gfx.glow(Color(1.2, 1.8, 3.6)), "cast": false, "outline": false})
	var bl := Chars.build_weapon("runique", 0)
	bl.position = Vector3(1.0, 0.3, 0.9)
	bl.rotation.z = 0.3
	n.add_child(bl)
	Gfx.sign_board(n, "Fourbisseur", 1.2, 0.32, -1.0, 2.15, -0.15, 0, "#2a3a7a")
	_fx(n, {"sparks": Vector3(0.9, 1.0, 0.1), "work": true})
	BMesh._light(n, 0x6a8aff, 12, 6, Vector3(0, 1.5, 0.9))

## Serre druidique : verrière en berceau (demi-cylindre de verre), arceaux de bois, ronces qui crèvent la voûte.
static func _verriere(n: Node3D) -> void:
	_base(n, 0x8a7a5a)
	var rc := roofc("serre")
	var z0 := -0.2
	P(n, Gfx.box(3.0, 0.4, 2.9), 0x7a5030, 0, 0.45, z0, {"tex": "wood"})
	# pignon du fond, plein (porte de service derrière)
	P(n, Gfx.box(1.6, 1.45, 0.12), rc, 0, 1.17, z0 - 1.47)
	# voûte de verre en panneaux (demi-cylindre au-dessus du soubassement)
	var seg := 9
	var chord := 2.0 * 1.43 * sin(PI / seg / 2.0) + 0.02
	for k in seg:
		var am := (k + 0.5) * PI / seg
		var g := P(n, Gfx.box(chord, 0.04, 2.9), 0xc8f0e0, cos(am) * 1.43, 0.65 + sin(am) * 1.43, z0, {"op": 0.4})
		g.rotation.z = am - PI / 2
	for k in 5:
		var z := z0 - 1.4 + k * 0.7
		P(n, Gfx.arc_mesh(1.47, 0.05, PI, 18), rc, 0, 0.65, z)
	for x in [-1.0, 0.0, 1.0]:
		var a := asin(x / 1.47)
		P(n, Gfx.box(0.07, 0.07, 2.95), rc, x, 0.65 + cos(a) * 1.46, z0, {"outline": false})
	# pignon de devant : porte
	P(n, Gfx.box(0.9, 1.4, 0.1), rc, 0, 1.3, z0 + 1.45)
	P(n, Gfx.box(0.7, 1.25, 0.12), 0x6a4a2a, 0, 1.25, z0 + 1.46)
	# plantes dedans
	for i in 8:
		P(n, Gfx.sph(0.36, 8), [0x3a8a2a, 0x5ab03a, 0x2a7a3a][i % 3], -1.0 + (i % 4) * 0.66, 0.95 + (i / 4) * 0.4, z0 - 0.7 + (i / 4) * 1.0, {"outline": false})
	for q in [[0.3, z0 - 0.3, 1.9, 0.1], [-0.5, z0 + 0.2, 1.6, -0.2]]:
		var r := Chars.build_weapon("ronces", 0)
		r.position = Vector3(q[0], q[1] * 0 + 0.8, q[1])
		r.rotation.z = q[3]
		r.scale = Vector3.ONE * q[2]
		n.add_child(r)
	for q in [[-0.75, 1.5], [-1.05, 1.0]]:
		P(n, Gfx.cyl(0.22, 0.18, 0.35, 10), 0xb0603a, q[0], 0.42, q[1])
		P(n, Gfx.sph(0.22, 8), 0x5ab03a, q[0], 0.7, q[1], {"outline": false})
	P(n, Gfx.cyl(0.3, 0.3, 0.7, 12), 0x7a5030, -1.5, 0.6, 1.3, {"tex": "wood"})
	P(n, Gfx.cyl(0.26, 0.26, 0.02, 12), 0x4a8ab0, -1.5, 0.96, 1.3, {"outline": false})
	Gfx.sign_board(n, "Serre druidique", 1.3, 0.32, 0.9, 0.55, 1.35, 0, "#2a6a3a")
	BMesh._light(n, 0x9aff7a, 10, 6, Vector3(0, 1.4, z0))

## Pieux bénits : fortin — palissade de pieux taillés autour d'une cabane de rondins, croix de guet au-dessus.
static func _fortin(n: Node3D) -> void:
	_base(n, 0x8a7a6a)
	var rc := roofc("tonnelier")
	P(n, Gfx.box(1.8, 1.3, 1.5), 0x6a4a3a, -0.3, 0.9, -0.7, {"tex": "wood"})
	Gfx.roof(n, 2.2, 0.9, 1.9, rc, -0.3, 1.55, -0.7)
	# palissade (ouverte devant)
	var pts := []
	for k in 30:
		var a := k * TAU / 30
		if abs(a - PI / 2) < 0.45 or abs(a - 3 * PI / 2) < 0.5:
			continue
		pts.append(a)
	for a in pts:
		var r := 1.6
		var h := 1.2 + fmod(a * 7.3, 0.35)
		var x := cos(a) * r - 0.1
		var z := sin(a) * r * 0.95 - 0.2
		P(n, Gfx.cyl(0.1, 0.11, h, 6), 0xa8885a, x, 0.25 + h / 2, z, {"tex": "wood"})
		P(n, Gfx.cyl(0.0, 0.1, 0.3, 6), 0xd8c8a0, x, 0.25 + h + 0.15, z)
	# tour de guet et croix
	P(n, Gfx.box(0.22, 3.6, 0.22), BEAM, 0.9, 2.05, -1.2, {"tex": "wood"})
	P(n, Gfx.box(0.7, 0.12, 0.7), 0x6a4a30, 0.9, 3.3, -1.2)
	P(n, Gfx.box(0.14, 1.3, 0.14), 0xe8e0c8, 0.9, 4.4, -1.2)
	P(n, Gfx.box(0.8, 0.14, 0.14), 0xe8e0c8, 0.9, 4.65, -1.2)
	_glow(n, Gfx.sph(0.1, 8), Color(1.6, 2.4, 3.2), 0.9, 4.65, -1.05)
	# billot et pieux en taille
	P(n, Gfx.cyl(0.32, 0.36, 0.55, 12), 0x8a6a4a, 0.5, 0.52, 0.5, {"tex": "wood"})
	var hk := Chars.build_weapon("pieux", 0)
	hk.position = Vector3(0.5, 0.8, 0.5)
	hk.rotation.z = 0.4
	n.add_child(hk)
	for i in 5:
		var pz := Chars.build_weapon("pieux", 0)
		pz.position = Vector3(-0.9 + (i % 3) * 0.18, 0.35 + (i / 3) * 0.12, 0.6)
		pz.rotation.z = -PI / 2
		n.add_child(pz)
	_fx(n, {"sparks": Vector3(0.5, 0.9, 0.5), "work": true})
	Gfx.sign_board(n, "Pieux bénits", 1.2, 0.32, 0.0, 1.0, 1.55, 0, "#5a2a1a")

## Officine funèbre : maison étroite à flèche gothique effilée, pignons à corbeaux, enclos de tombes ferré.
static func _fleche(n: Node3D) -> void:
	_base(n, 0x5a5560)
	var rc := roofc("funebre")
	P(n, Gfx.box(1.9, 2.2, 1.9), 0x6a6474, -0.5, 1.35, -0.8, {"tex": "stone"})
	Gfx.roof(n, 2.2, 1.9, 2.2, rc, -0.5, 2.45, -0.8)
	# flèche
	P(n, Gfx.box(0.8, 1.2, 0.8), 0x6a6474, 0.8, 1.6, -1.2, {"tex": "stone"})
	P(n, Gfx.box(0.8, 1.6, 0.8), 0x6a6474, 0.8, 2.6, -1.2, {"tex": "stone"})
	P(n, Gfx.box(0.3, 0.6, 0.82), 0x2a2030, 0.8, 2.9, -1.2)
	var sp := P(n, Gfx.cyl(0.0, 0.62, 3.0, 4), rc, 0.8, 4.9, -1.2, {"tex": "tile"})
	sp.rotation.y = PI / 4
	_glow(n, Gfx.sph(0.12, 8), Color(1.2, 3.2, 1.8), 0.8, 6.5, -1.2)
	# porte en ogive
	P(n, Gfx.box(0.8, 1.2, 0.1), BEAM, -0.5, 0.85, 0.16)
	P(n, Gfx.cyl(0.0, 0.42, 0.45, 4), BEAM, -0.5, 1.65, 0.16).scale = Vector3(1, 1, 0.12)
	P(n, Gfx.box(0.64, 1.1, 0.12), 0x2a1a2a, -0.5, 0.82, 0.18)
	_win(n, -0.5, 2.25, 0.12, 0.3, 0.45)
	# enclos de tombes
	for k in 9:
		var x := -1.6 + k * 0.4
		P(n, Gfx.box(0.04, 0.7, 0.04), 0x1a161e, x, 0.6, 1.5, {"outline": false})
		P(n, Gfx.cyl(0.0, 0.05, 0.12, 4), 0x1a161e, x, 1.0, 1.5, {"outline": false})
	P(n, Gfx.box(3.3, 0.05, 0.05), 0x1a161e, 0.0, 0.85, 1.5, {"outline": false})
	for q in [[-1.0, 0.95], [0.1, 1.0], [1.2, 0.85]]:
		P(n, Gfx.box(0.42, 0.55, 0.12), 0x9a96a0, q[0], 0.52, q[1], {"tex": "stone"})
		P(n, Gfx.cyl(0.21, 0.21, 0.12, 10), 0x9a96a0, q[0], 0.8, q[1]).rotation.x = PI / 2
	# corbeaux
	for q in [[-0.5, 4.38, -0.8], [0.8, 3.45, -0.75]]:
		var cr := Node3D.new()
		cr.position = Vector3(q[0], q[1], q[2])
		n.add_child(cr)
		P(cr, Gfx.sph(0.14, 8), 0x1a161e, 0, 0.1, 0)
		P(cr, Gfx.sph(0.08, 6), 0x1a161e, 0, 0.26, 0.08)
	Gfx.sign_board(n, "Officine funèbre", 1.3, 0.32, 1.1, 0.65, 0.55, -0.3, "#2a1a3a")
	BMesh._light(n, 0x7aff9a, 12, 6, Vector3(-0.5, 1.2, 1.0))
	_fx(n, {"smoke": Vector3(0.8, 6.6, -1.2), "work": true})

## ----------------------------------------------------------------- bâtiments communs

## Maison des follets : chaumière ronde coiffée d'une lanterne où dansent des flammes ; hublots allumés.
static func _lanterne(n: Node3D) -> void:
	_base(n, 0x9a948a, 3.2, 3.0)
	var rc := roofc("maison")
	# cœur de murs (boîte) : Site.grow y coupe les étages
	P(n, Gfx.box(1.6, 1.6, 1.6), 0xf1dfb8, 0, 1.05, -0.2, {"tex": "plaster"})
	P(n, Gfx.cyl(1.15, 1.25, 1.6, 16), 0xf1dfb8, 0, 1.05, -0.2, {"tex": "plaster"})
	for k in 6:
		var a := k * TAU / 6
		P(n, Gfx.box(0.14, 1.6, 0.14), BEAM, cos(a) * 1.2, 1.05, -0.2 + sin(a) * 1.2, {"tex": "wood"})
	P(n, Gfx.cyl(0.25, 1.65, 1.5, 16), rc, 0, 2.6, -0.2, {"tex": "tile"})
	# lanterne au faîte
	P(n, Gfx.cyl(0.42, 0.42, 0.1, 8), 0x2a2a30, 0, 3.4, -0.2)
	for k in 6:
		var a := k * TAU / 6
		P(n, Gfx.box(0.06, 0.8, 0.06), 0x2a2a30, cos(a) * 0.36, 3.85, -0.2 + sin(a) * 0.36, {"outline": false})
	P(n, Gfx.cyl(0.36, 0.36, 0.75, 6), 0xfff0c0, 0, 3.85, -0.2, {"op": 0.35})
	P(n, Gfx.cyl(0.0, 0.5, 0.5, 6), 0x2a2a30, 0, 4.5, -0.2)
	P(n, Gfx.arc_mesh(0.14, 0.03, TAU, 12), 0x2a2a30, 0, 4.85, -0.2)
	for q in [[0, 0, 0x7ac8ff], [0.14, 0.05, 0xff9ad0], [-0.12, -0.05, 0x9aff9a]]:
		var c := Color(q[2])
		_glow(n, Gfx.sph(0.11, 8), Color(c.r * 3, c.g * 3, c.b * 3), q[0], 3.8 + q[1] * 2, -0.2 + q[1]).scale = Vector3(1, 1.8, 1)
	_door(n, 0, 1.03, 0.25, 0x4a6a9a, 0.6, 1.0)
	for a in [0.55, 2.6, -0.2]:
		var p := Vector3(cos(a) * 1.24, 1.3, -0.2 + sin(a) * 1.24)
		var hw := P(n, Gfx.cyl(0.18, 0.18, 0.08, 12), 0xffd37a, p.x, p.y, p.z, {"em": 0xffa53a, "emi": 1.6})
		hw.rotation = Vector3(PI / 2, atan2(cos(a), sin(a)), 0)
	Gfx.sign_board(n, "Maison des follets", 1.3, 0.3, 0.9, 0.55, 1.25, -0.3, "#2a4a7a")

## Entrepôt : grange au comble brisé, portes charretières, palan au pignon avec une caisse suspendue.
static func _grange(root: Node3D) -> void:
	# emprise 3×3 comme l'entrepôt actuel
	var n := Node3D.new()
	n.scale = Vector3.ONE * 1.45
	root.add_child(n)
	_base(n, 0x9a948a, 3.8, 3.6)
	var rc := roofc("entrepot")
	var z0 := -0.4
	P(n, Gfx.box(3.0, 1.8, 2.6), 0xa86a3a, 0, 1.15, z0, {"tex": "wood"})
	for x in [-1.5, -0.75, 0.75, 1.5]:
		P(n, Gfx.box(0.12, 1.8, 0.06), 0xe8d8b8, x, 1.15, z0 + 1.31, {"outline": false})
	# comble brisé : deux pentes raides puis deux pentes douces, pignon rempli
	for s in [-1.0, 1.0]:
		var lo := P(n, Gfx.box(1.05, 0.12, 2.9), rc, s * 1.33, 2.45, z0, {"tex": "tile"})
		lo.rotation.z = s * -1.05
		var hi := P(n, Gfx.box(1.15, 0.12, 2.9), rc, s * 0.52, 3.12, z0, {"tex": "tile"})
		hi.rotation.z = s * -0.38
	for zz in [z0 + 1.28, z0 - 1.28]:
		P(n, Gfx.box(2.6, 0.85, 0.06), 0xa86a3a, 0, 2.45, zz, {"tex": "wood"})
		P(n, Gfx.box(1.3, 0.35, 0.06), 0xa86a3a, 0, 3.05, zz, {"tex": "wood"})
	# portes charretières avec croix de saint André
	for s in [-1.0, 1.0]:
		var x: float = s * 0.45
		P(n, Gfx.box(0.88, 1.5, 0.08), 0x8a4a2a, x, 1.0, z0 + 1.34, {"tex": "wood"})
		for r in [0.95, -0.95]:
			P(n, Gfx.box(0.08, 1.65, 0.04), 0xe8d8b8, x, 1.0, z0 + 1.39, {"outline": false}).rotation.z = r * 0.5
	P(n, Gfx.box(1.95, 0.12, 0.1), 0xe8d8b8, 0, 1.78, z0 + 1.38, {"outline": false})
	# porte de fenil et palan
	P(n, Gfx.box(0.55, 0.55, 0.08), 0x3a2418, 0, 2.6, z0 + 1.33)
	P(n, Gfx.box(0.14, 0.14, 1.3), BEAM, 0, 3.15, z0 + 1.9)
	P(n, Gfx.cyl(0.12, 0.12, 0.08, 10), 0x5a5a60, 0, 3.0, z0 + 2.45).rotation.z = PI / 2
	P(n, Gfx.cyl(0.015, 0.015, 1.0, 4), 0x3a3020, 0, 2.5, z0 + 2.48, {"outline": false})
	P(n, Gfx.box(0.5, 0.45, 0.5), 0xc89a5a, 0, 1.8, z0 + 2.48, {"tex": "wood"})
	# caisses et sacs
	for q in [[-1.6, 1.3, 0], [-1.6, 1.3, 1], [1.5, 1.2, 0], [1.1, 1.5, 0]]:
		P(n, Gfx.box(0.45, 0.45, 0.45), 0xc89a5a, q[0], 0.48 + q[2] * 0.45, q[1], {"tex": "wood"})
	for q in [[-1.0, 1.55], [1.65, 0.7]]:
		P(n, Gfx.sph(0.24, 8), 0xe8d8a8, q[0], 0.42, q[1], {"tex": "plaster"}).scale = Vector3(1, 0.8, 0.9)
	Gfx.sign_board(n, "Entrepôt", 1.0, 0.3, 0.9, 2.15, z0 + 1.35, 0, "#5a3a1a")
	for c in n.get_children():
		var t: Transform3D = n.transform * c.transform
		n.remove_child(c)
		root.add_child(c)
		c.transform = t
	root.remove_child(n)
	n.free()

## Buvette du personnel : comptoir taillé dans un tonneau géant couché, sous une treille de vigne ; tabourets.
static func _treille(n: Node3D) -> void:
	_base(n, 0x9a948a)
	var rc := roofc("buvette")
	# tonneau géant couché, ouvert en façade (le comptoir)
	var z0 := -0.7
	var t := P(n, Gfx.cyl(1.15, 1.15, 2.6, 20), 0xa8703a, 0, 1.4, z0, {"tex": "wood"})
	t.rotation.z = PI / 2
	P(n, Gfx.sph(1.18, 20), 0xa8703a, 0, 1.4, z0, {"tex": "wood"}).scale = Vector3(1.15, 1.0, 1.0)
	for x in [-1.05, -0.35, 0.35, 1.05]:
		var h := P(n, Gfx.cyl(1.2 + (0.05 if abs(x) < 0.5 else 0.0), 1.2, 0.12, 20), 0x4a4a52, x, 1.4, z0)
		h.rotation.z = PI / 2
	P(n, Gfx.box(1.6, 1.0, 0.3), 0x3a2418, 0, 1.45, z0 + 1.08)
	P(n, Gfx.box(1.9, 0.12, 0.5), 0x8a5a30, 0, 0.95, z0 + 1.25, {"tex": "wood"})
	P(n, Gfx.box(1.7, 0.6, 0.12), 0x7a4a26, 0, 0.6, z0 + 1.45, {"tex": "wood"})
	# robinet doré au fond
	P(n, Gfx.cyl(0.08, 0.08, 0.35, 8), 0xe8b030, 1.55, 1.1, z0 + 0.0).rotation.z = PI / 2
	P(n, Gfx.cyl(0.06, 0.06, 0.2, 8), 0xe8b030, 1.7, 0.98, z0)
	# treille
	for q in [[-1.5, 1.4], [1.5, 1.4], [-1.5, -1.6], [1.5, -1.6]]:
		P(n, Gfx.box(0.16, 3.0, 0.16), BEAM, q[0], 1.6, q[1], {"tex": "wood"})
	for z in [1.4, -1.6]:
		P(n, Gfx.box(3.3, 0.14, 0.16), BEAM, 0, 3.1, z, {"tex": "wood"})
	for k in 6:
		P(n, Gfx.box(0.1, 0.1, 3.4), BEAM, -1.5 + k * 0.6, 3.22, -0.1, {"outline": false})
	for k in 11:
		var x := -1.6 + fmod(k * 1.37, 3.2)
		var z := -1.6 + fmod(k * 0.91, 3.0)
		P(n, Gfx.sph(0.36, 8), rc.lightened(0.1 * (k % 3)), x, 3.35, z, {"outline": false}).scale = Vector3(1.2, 0.55, 1.2)
	for q in [[-1.1, 3.05, 1.4], [0.4, 3.05, 1.4], [1.2, 3.05, -1.6]]:
		for j in 3:
			P(n, Gfx.sph(0.07, 6), 0x7a3a8a, q[0] + (j - 1) * 0.08, q[1] - j * 0.1, q[2] + 0.1, {"outline": false})
	# tabourets et chopes
	for x in [-0.7, 0.0, 0.7]:
		P(n, Gfx.cyl(0.18, 0.18, 0.08, 10), 0x8a5a30, x, 0.7, z0 + 1.85, {"tex": "wood"})
		P(n, Gfx.cyl(0.05, 0.05, 0.45, 6), BEAM, x, 0.47, z0 + 1.85)
	for x in [-0.5, 0.4]:
		P(n, Gfx.cyl(0.08, 0.07, 0.18, 8), 0xd88a28, x, 1.1, z0 + 1.25, {"outline": false})
	Gfx.sign_board(n, "Buvette", 1.0, 0.3, 0, 2.75, 1.48, 0, "#3a5a2a")
	BMesh._light(n, 0xffb15a, 10, 6, Vector3(0, 2.0, 0.8))
