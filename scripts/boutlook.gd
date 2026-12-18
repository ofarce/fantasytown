class_name BoutLook
## Planche de conception de la Boutique générique (pas encore en jeu) : cinq propositions de modèle 3×3,
## chacune avec quatre étals dont un vide, garnis des vrais objets des héros (Chars.build_weapon / build_shield),
## un vendeur feu follet et deux héros devant la façade.
## Capture : --shot=img.png --nohud --seed=0 --boutique=1..5 --cam=-115,-115,10 (gros plan --cam=-114,-114,6)

const AT := Vector3(-115, 0, -115)
const BEAM := 0x5a3720
const NAMES := ["Échoppe à étals", "Halle du marché", "Bazar aux tentures", "Comptoir aux vitrines", "Boutique enchantée"]
## étals de la planche : objet et couleur de la filière (Follet.TINT) ; le dernier est vide
const SHELF := [["epee", 0xf0602a], ["arc", 0x5cc05a], ["baton", 0xa66cf0], ["", 0x9a948a]]

static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	var right := Vector3(1, 0, -1).normalized()
	var near := Vector3(1, 0, 1).normalized()
	Gfx.part(G.world, Gfx.box(160, 0.1, 160), Color("#5f8a34"), AT.x, -0.05, AT.z, {"tex": "grass"})
	var road := Gfx.part(G.world, Gfx.box(40, 0.04, 2.2), Color("#a5814f"), 0, 0.0, 0, {"outline": false, "tex": "dirt"})
	road.position = AT + near * 4.4
	road.rotation.y = PI / 4
	var v := int(spec)
	var n := make(v)
	G.world.add_child(n)
	n.position = AT
	n.rotation.y = PI / 4 - 0.4
	# deux héros sur la route, de part et d'autre, tournés vers la boutique
	VLook._hero("guerrier", AT + near * 3.4 - right * 2.7, PI / 4 + PI + 0.7)
	VLook._hero("magicien", AT + near * 3.8 + right * 2.9, PI / 4 + PI - 0.8)
	print("[planche] boutique %d : %s" % [v, NAMES[clampi(v - 1, 0, 4)]])

static func make(v: int) -> Node3D:
	var n := Node3D.new()
	Style.bid = "boutique"
	match v:
		1: _echoppe(n)
		2: _halle(n)
		3: _bazar(n)
		4: _vitrines(n)
		_: _enchantee(n)
	Style.bid = ""
	return n

## ----------------------------------------------------------------- pièces communes

static func P(n: Node3D, m: Mesh, c, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	return Gfx.part(n, m, c, x, y, z, o)

## Objet d'étal : arme couchée (ou debout), bouclier posé à plat.
static func _item(n: Node3D, id: String, p: Vector3, upright := false, ry := 0.0, s := 0.8) -> void:
	if id == "":
		return
	var g: Node3D = Chars.build_shield(id.substr(9)) if id.begins_with("bouclier_") else Chars.build_weapon(id, 0)
	var e := Node3D.new()
	e.position = p
	e.rotation.y = ry
	e.scale = Vector3(s, s, s)
	n.add_child(e)
	e.add_child(g)
	if not upright:
		g.rotation.z = PI / 2
		g.position = Vector3(0.6 if id != "arc" else 0.85, 0.06, 0)

## Présentoir incliné vers la rue (largeur w, centre p) : trois exemplaires couchés à plat, face vers le haut.
## Vue d'en haut comme en jeu, une arme debout n'est qu'un trait : couchée, sa silhouette se lit de loin.
static func _stock(n: Node3D, id: String, p: Vector3, w: float, s := 0.72, col := 0xe8d6b0) -> void:
	fill(_board(n, p, w), id, 3, col, s)

## Présentoir vide (méta « felt » : le feutre recoloré selon la filière).
static func _board(n: Node3D, p: Vector3, w: float) -> Node3D:
	var b := Node3D.new()
	b.position = p
	b.rotation.x = 0.42
	n.add_child(b)
	b.set_meta("felt", P(b, Gfx.box(w, 0.05, 0.62), 0x9a948a, 0, 0.0, 0, {"outline": false, "tex": "plaster"}))
	P(b, Gfx.box(w + 0.06, 0.1, 0.05), BEAM, 0, 0.02, 0.33)
	return b

## Garnit un présentoir : cnt exemplaires de l'arme id (« bouclier » : boucliers), feutre (et bannière) de couleur col.
static func fill(b: Node3D, id: String, cnt: int, col: int, s := 0.74) -> void:
	for c in b.get_children():
		if c.has_meta("it"):
			c.queue_free()
	for k in ["felt", "banner"]:
		if b.has_meta(k):
			(b.get_meta(k) as MeshInstance3D).material_override = Gfx.mat(col, {"tex": "plaster"} if k == "felt" else {})
	if id == "":
		return
	for i in mini(cnt, 3):
		var e := Node3D.new()
		e.set_meta("it", true)
		e.position = Vector3(0, 0.05, -0.2 + i * 0.2)
		e.scale = Vector3(s, s, s)
		b.add_child(e)
		if id == "bouclier":
			var sh := Chars.build_shield("fer" if i % 2 == 0 else "bois")
			sh.rotation.z = PI / 2
			sh.position = Vector3((i - 1) * 0.42, 0.04, 0.0)
			e.position.z = 0.0
			e.add_child(sh)
			continue
		var g := Chars.build_weapon(id, 0)
		g.rotation = Vector3(-PI / 2, 0, PI / 2)
		var ln: float = {"epee": 1.2, "hache": 1.4, "arc": 1.6, "baton": 1.4, "noueux": 2.0, "lance": 2.3, "masse": 1.2}.get(id, 1.2)
		g.position = Vector3(ln * 0.5, 0, 0)
		e.add_child(g)

## Fanion d'étal à la couleur de la filière.
static func _pennant(n: Node3D, x: float, y: float, z: float, c: int) -> void:
	P(n, Gfx.cyl(0.03, 0.03, 0.9, 6), BEAM, x, y + 0.45, z)
	var f := P(n, Gfx.box(0.04, 0.32, 0.42), c, x, y + 0.72, z + 0.22, {"outline": false})
	f.rotation.x = 0.1

static func _sign(n: Node3D, y: float, z: float, w := 1.6, bg := "#7a4a26") -> void:
	Gfx.sign_board(n, "Boutique", w, 0.42, 0, y, z, 0, bg)

static func _vendor(n: Node3D, p: Vector3) -> void:
	var f := VLook.follet("")
	f.position = p
	n.add_child(f)

## Toit à deux pentes dont le faîte court de gauche à droite (pente vers la rue, pas de pignon en façade).
static func _roof_x(n: Node3D, w: float, h: float, d: float, c: int, x: float, y: float, z: float) -> void:
	var r := Node3D.new()
	r.position = Vector3(x, y, z)
	r.rotation.y = PI / 2
	n.add_child(r)
	Gfx.roof(r, d, h, w, c, 0, 0, 0)

## Bourse de cuir géante nouée d'or, pièces qui en débordent.
static func _purse(n: Node3D, x: float, y: float, z: float, s: float) -> void:
	var e := BLook._stand(n, x, y, z, s)
	P(e, Gfx.sph(0.62, 14), 0x8a5428, 0, 0.55, 0, {"tex": "wood"}).scale = Vector3(1, 0.9, 1)
	P(e, Gfx.cyl(0.22, 0.34, 0.3, 12), 0x8a5428, 0, 1.12, 0)
	P(e, Gfx.cyl(0.36, 0.36, 0.1, 12), 0xffc531, 0, 1.0, 0, {"em": 0xffa000, "emi": 0.3})
	for q in [[-0.2, 1.3, 0.05], [0.18, 1.33, -0.06], [0.0, 1.36, 0.15]]:
		var c := P(e, Gfx.cyl(0.13, 0.13, 0.04, 14), 0xffd447, q[0], q[1], q[2], {"em": 0xffa53a, "emi": 0.5})
		c.rotation = Vector3(0.6, 0, q[0] * 2)

## ----------------------------------------------------------------- 1. échoppe à étals

## Maison à colombages en retrait ; devant, sur le pavé, quatre étals sous des auvents rayés aux couleurs des filières.
## Vue d'en haut comme en jeu, le stock se lit sans passer sous le toit.
static func _echoppe(n: Node3D) -> void:
	P(n, Gfx.box(4.2, 0.22, 4.2), 0x9a948a, 0, 0.11, 0)
	P(n, Gfx.box(3.4, 2.0, 1.8), 0xf1dfb8, 0, 1.22, -1.1)
	for x in [-1.7, -0.6, 0.6, 1.7]:
		P(n, Gfx.box(0.16, 2.0, 0.16), BEAM, x, 1.22, -0.2)
	P(n, Gfx.box(3.5, 0.16, 0.18), BEAM, 0, 2.2, -0.2)
	_roof_x(n, 3.5, 1.2, 2.0, 0x3a6aa8, 0, 2.22, -1.1)
	for x in [-1.15, 1.15]:
		P(n, Gfx.box(0.62, 0.55, 0.08), BEAM, x, 1.4, -0.18)
		P(n, Gfx.box(0.5, 0.44, 0.1), 0xffd37a, x, 1.4, -0.17, {"em": 0xffa53a, "emi": 1.4, "outline": false})
	P(n, Gfx.box(0.8, 1.35, 0.1), 0x6b3f20, 0, 0.9, -0.16)
	for i in 4:
		var x := -1.5 + i * 1.0
		var sh: Array = SHELF[i]
		P(n, Gfx.box(0.9, 0.5, 0.62), 0xa0703a, x, 0.47, 1.45)
		_stock(n, sh[0], Vector3(x, 0.8, 1.45), 0.92, 0.74, sh[1])
		# auvent rayé en retrait, contre la façade : il ne couvre pas l'étal
		for k in 3:
			var a := P(n, Gfx.box(0.32, 0.04, 0.5), sh[1] if k % 2 == 0 else 0xf3ead6, x - 0.32 + k * 0.32, 1.85, 0.05)
			a.rotation.x = -0.5
	_vendor(n, Vector3(0.0, 0.22, 0.6))
	_sign(n, 2.55, -0.1)
	_purse(n, 1.0, 3.3, -1.1, 0.75)

## ----------------------------------------------------------------- 2. halle du marché

## Petite halle à piliers au fond (le vendeur et sa caisse) ; devant, quatre tréteaux en arc de cercle,
## chacun sous la bannière de sa filière.
static func _halle(n: Node3D) -> void:
	halle(n, false)

## Modèle de la Boutique en jeu (BMesh.make) et sur la planche. Rend les présentoirs des étals (méta « banner » :
## la bannière de l'étal) ; en jeu ils sont vides (Building._draw_shelves les garnit) et le vendeur reste à l'intérieur.
static func halle(n: Node3D, game := true) -> Array:
	P(n, Gfx.box(4.4, 0.22, 4.2), 0xb0a48e, 0, 0.11, 0)
	for x in [-1.3, 1.3]:
		for z in [-1.8, -0.2]:
			P(n, Gfx.box(0.22, 2.2, 0.22), BEAM, x, 1.3, z)
	P(n, Gfx.box(2.9, 0.18, 0.22), BEAM, 0, 2.35, -0.2)
	P(n, Gfx.box(2.9, 0.18, 0.22), BEAM, 0, 2.35, -1.8)
	# cloison de planches au fond (la porte de service s'y adosse)
	P(n, Gfx.box(2.4, 1.9, 0.12), 0x9a6a3a, 0, 1.17, -1.8)
	_roof_x(n, 3.3, 1.3, 2.3, 0xb8452f, 0, 2.42, -1.0)
	# caisse et coffre du vendeur
	P(n, Gfx.box(1.8, 0.75, 0.5), 0xa0703a, 0, 0.6, -0.6)
	P(n, Gfx.box(1.9, 0.08, 0.6), 0x6b4424, 0, 0.99, -0.6)
	P(n, Gfx.box(0.5, 0.35, 0.35), 0x7a4a26, 0.5, 1.2, -0.6)
	P(n, Gfx.box(0.52, 0.06, 0.37), 0xffc531, 0.5, 1.38, -0.6, {"outline": false})
	var boards := []
	for i in 4:
		var a := deg_to_rad(-54.0 + i * 36.0)
		var t := Node3D.new()
		t.position = Vector3(sin(a) * 1.75, 0.22, 0.0 + cos(a) * 1.25)
		t.rotation.y = a
		n.add_child(t)
		P(t, Gfx.box(1.0, 0.07, 0.5), 0xc89a5a, 0, 0.62, 0)
		for xx in [-0.4, 0.4]:
			P(t, Gfx.box(0.08, 0.6, 0.42), BEAM, xx, 0.31, 0).rotation.z = 0.15 * signf(xx)
		var b := _board(t, Vector3(0, 0.7, 0), 0.98)
		# bannière en hauteur, derrière l'étal
		P(t, Gfx.cyl(0.035, 0.035, 2.0, 6), BEAM, 0.5, 1.0, -0.25)
		P(t, Gfx.box(0.04, 0.04, 0.55), BEAM, 0.5, 1.95, -0.0)
		b.set_meta("banner", P(t, Gfx.box(0.03, 0.6, 0.45), 0x9a948a, 0.5, 1.62, 0.0, {"outline": false}))
		boards.append(b)
		if not game:
			var sh: Array = SHELF[i]
			fill(b, sh[0], 3, sh[1])
	if not game:
		_vendor(n, Vector3(-0.4, 0.22, -1.0))
	_sign(n, 2.2, -0.05, 1.6, "#5a2a1a")
	# balance géante sur le faîte
	var e := BLook._stand(n, 0, 3.6, -1.0, 1.0, 0.0)
	P(e, Gfx.cyl(0.06, 0.08, 1.0, 8), 0xd4a838, 0, 0.5, 0)
	P(e, Gfx.box(1.7, 0.08, 0.08), 0xd4a838, 0, 1.0, 0)
	for sx in [-0.8, 0.8]:
		P(e, Gfx.box(0.02, 0.5, 0.02), 0x3a2a1a, sx, 0.75, 0, {"outline": false})
		P(e, Gfx.cyl(0.32, 0.22, 0.1, 14), 0xffc531, sx, 0.48, 0, {"em": 0xffa000, "emi": 0.25})
	P(e, Gfx.cyl(0.13, 0.13, 0.05, 12), 0xffd447, -0.8, 0.56, 0, {"em": 0xffa53a, "emi": 0.5})
	return boards

## ----------------------------------------------------------------- 3. bazar aux tentures

## Grande tente ronde et quatre baldaquins de toile, tapis à même le sol, lanternes et guirlandes de fanions.
static func _bazar(n: Node3D) -> void:
	P(n, Gfx.cyl(2.3, 2.3, 0.2, 20), 0xc8b088, 0, 0.1, 0)
	P(n, Gfx.cyl(1.25, 1.35, 1.9, 16), 0xd4432c, 0, 1.15, -0.5)
	for i in 8:
		var a := i * TAU / 8
		P(n, Gfx.box(0.08, 1.9, 0.06), 0xf2c23a, cos(a) * 1.31, 1.15, -0.5 + sin(a) * 1.31, {"outline": false}).rotation.y = -a
	P(n, Gfx.cone(1.7, 1.6, 16), 0xf2c23a, 0, 2.9, -0.5)
	P(n, Gfx.cyl(1.72, 1.72, 0.14, 16), 0xd4432c, 0, 2.12, -0.5)
	# portière relevée
	P(n, Gfx.box(0.8, 1.3, 0.1), 0x3a1a1a, 0, 0.9, 0.82)
	# coupole à bulbe dorée au sommet
	P(n, Gfx.sph(0.32, 12), 0xffc531, 0, 3.85, -0.5, {"em": 0xffa000, "emi": 0.3}).scale = Vector3(1, 1.25, 1)
	P(n, Gfx.cone(0.1, 0.45, 8), 0xffc531, 0, 4.35, -0.5)
	var cols := [0x3a6aa8, 0x2f8a6a, 0x8a3a8a, 0xd88a28]
	var spots := [[-1.55, 0.95], [1.55, 0.95], [-1.75, -0.9], [1.75, -0.9]]
	for i in 4:
		var s: Array = spots[i]
		var sh: Array = SHELF[i]
		# tapis
		P(n, Gfx.box(1.1, 0.04, 0.9), sh[1], s[0], 0.22, s[1], {"outline": false})
		P(n, Gfx.box(0.95, 0.045, 0.75), 0xf3ead6, s[0], 0.22, s[1], {"outline": false}).scale = Vector3(1, 1, 0.2)
		_stock(n, sh[0], Vector3(s[0], 0.4, s[1] + 0.1), 0.9, 0.74, sh[1])
		# baldaquin sur quatre perches
		for dx in [-0.5, 0.5]:
			for dz in [-0.42, 0.42]:
				P(n, Gfx.cyl(0.03, 0.03, 1.6, 6), BEAM, s[0] + dx, 1.0, s[1] + dz)
		var c := P(n, Gfx.box(1.2, 0.06, 0.55), cols[i], s[0], 1.82, s[1] - 0.25)
		c.rotation.x = -0.25
		for dz in [-0.5, 0.5]:
			P(n, Gfx.box(1.2, 0.18, 0.03), cols[i], s[0], 1.72, s[1] + dz, {"outline": false})
		# lanterne
		P(n, Gfx.sph(0.1, 8), 0, s[0] + 0.45, 1.55, s[1] + 0.38, {"mat": Gfx.glow(Color(3.0, 1.8, 0.6)), "cast": false})
	# guirlande de fanions
	for i in 9:
		var x := -1.6 + i * 0.4
		var f := P(n, Gfx.box(0.18, 0.2, 0.02), [0xd4432c, 0xf2c23a, 0x3a6aa8][i % 3], x, 2.05 - 0.15 * sin(i * PI / 8), 1.45, {"outline": false})
		f.rotation.z = PI / 4
	_vendor(n, Vector3(0.0, 0.2, 1.1))
	_sign(n, 2.45, 1.0, 1.5, "#6a2a1a")

## ----------------------------------------------------------------- 4. comptoir aux vitrines

## Maison de pierre bourgeoise : quatre vitrines en arc éclairées, chacune montrant un objet debout ; enseigne à pièce d'or.
static func _vitrines(n: Node3D) -> void:
	P(n, Gfx.box(4.0, 0.3, 3.4), 0x8a847a, 0, 0.15, 0)
	P(n, Gfx.box(3.6, 2.6, 2.6), 0xcabda6, 0, 1.6, -0.4)
	P(n, Gfx.box(3.7, 0.18, 2.7), 0x8a847a, 0, 2.95, -0.4)
	P(n, Gfx.box(3.7, 0.2, 2.7), 0x8a847a, 0, 0.4, -0.4)
	_roof_x(n, 4.1, 1.3, 3.0, 0x4a5a78, 0, 3.0, -0.4)
	P(n, Gfx.box(0.5, 1.2, 0.5), 0x8a847a, -1.2, 3.9, -0.9)
	var xs := [-1.4, -0.75, 0.75, 1.4]
	for i in 4:
		var x: float = xs[i]
		var sh: Array = SHELF[i]
		# niche éclairée, vitre et arc de pierre
		P(n, Gfx.box(0.52, 1.25, 0.2), 0x3a2a24, x, 1.35, 0.85)
		P(n, Gfx.box(0.46, 1.2, 0.04), 0xffe6b0, x, 1.33, 0.78, {"em": 0xffb050, "emi": 0.6 if sh[0] != "" else 0.08, "outline": false})
		_item(n, sh[0], Vector3(x, 0.78, 0.86), true, 0.0, 0.68)
		P(n, Gfx.box(0.5, 0.06, 0.08), 0xe8e0d0, x, 0.72, 0.98)
		P(n, Gfx.box(0.06, 1.3, 0.06), 0xe8e0d0, x - 0.28, 1.37, 0.97)
		P(n, Gfx.box(0.06, 1.3, 0.06), 0xe8e0d0, x + 0.28, 1.37, 0.97)
		var arc := P(n, Gfx.arc_mesh(0.28, 0.05, PI, 10, 5), 0xe8e0d0, x, 2.02, 0.97)
		arc.rotation.z = 0.0
		# appui de vitrine en saillie : un présentoir garni, lisible de la rue comme du ciel
		P(n, Gfx.box(0.62, 0.42, 0.5), 0x8a847a, x, 0.5, 1.22)
		_stock(n, sh[0], Vector3(x, 0.76, 1.22), 0.6, 0.5, sh[1])
	# porte au milieu
	P(n, Gfx.box(0.8, 1.6, 0.1), BEAM, 0, 1.3, 0.92)
	P(n, Gfx.box(0.66, 1.48, 0.12), 0x6b3f20, 0, 1.25, 0.93)
	P(n, Gfx.sph(0.05, 6), 0xffd447, 0.22, 1.25, 1.0, {"outline": false})
	# étage : fenêtres
	for x in [-1.0, 0.0, 1.0]:
		P(n, Gfx.box(0.48, 0.4, 0.08), 0x8a847a, x, 2.55, 0.92)
		P(n, Gfx.box(0.38, 0.32, 0.1), 0xffd37a, x, 2.55, 0.93, {"em": 0xffa53a, "emi": 1.2, "outline": false})
	# enseigne en potence : pièce d'or pendue
	P(n, Gfx.box(0.08, 0.08, 0.8), 0x2a2a30, 1.9, 2.4, 0.7)
	P(n, Gfx.box(0.02, 0.25, 0.02), 0x2a2a30, 1.9, 2.25, 1.0, {"outline": false})
	P(n, Gfx.cyl(0.3, 0.3, 0.06, 18), 0xffc531, 1.9, 1.85, 1.0, {"em": 0xffa000, "emi": 0.35}).rotation.x = PI / 2
	_sign(n, 2.12, 1.0, 1.3, "#2a3a5a")
	_vendor(n, Vector3(0.0, 0.3, 1.25))
	# pièce d'or géante dressée sur le toit
	var e := BLook._stand(n, 0.3, 4.1, -0.4, 1.0, 0.0)
	var coin := P(e, Gfx.cyl(0.75, 0.75, 0.16, 24), 0xffc531, 0, 0.75, 0, {"em": 0xffa000, "emi": 0.35})
	coin.rotation.x = PI / 2
	P(e, Gfx.cyl(0.5, 0.5, 0.18, 24), 0xe8a820, 0, 0.75, 0, {"outline": false}).rotation.x = PI / 2

## ----------------------------------------------------------------- 5. boutique enchantée

## Tour ronde de mage-marchand : les étals sont des plateaux de pierre qui flottent en arc devant la façade,
## posés sur un cercle de runes ; le stock se voit de loin.
static func _enchantee(n: Node3D) -> void:
	P(n, Gfx.cyl(2.2, 2.3, 0.22, 20), 0x9a948a, 0, 0.11, 0)
	P(n, Gfx.cyl(1.15, 1.25, 2.6, 16), 0xd8ccb4, 0, 1.5, -0.7)
	P(n, Gfx.cyl(1.3, 1.3, 0.16, 16), 0x6a5a8a, 0, 2.85, -0.7)
	P(n, Gfx.cone(1.55, 2.0, 16), 0x4a3a8a, 0, 3.9, -0.7)
	# porte en ogive, fenêtres rondes
	P(n, Gfx.box(0.7, 1.3, 0.1), 0x4a2e5a, 0, 0.9, 0.5)
	P(n, Gfx.sph(0.36, 10), 0x4a2e5a, 0, 1.55, 0.48).scale = Vector3(1, 1, 0.2)
	for a in [-0.7, 0.7]:
		P(n, Gfx.sph(0.18, 10), 0, sin(a) * 1.18, 2.2, -0.7 + cos(a) * 1.18, {"mat": Gfx.glow(Color(1.2, 1.4, 3.0)), "cast": false})
	# étoile à la pointe
	var st := BLook._stand(n, 0, 5.2, -0.7, 1.0, 0.0)
	for i in 2:
		P(st, Gfx.box(0.55, 0.55, 0.12), 0, 0, 0.35, 0, {"mat": Gfx.glow(Color(3.0, 2.4, 0.8)), "cast": false}).rotation.z = i * PI / 4
	# plateaux flottants en arc
	for i in 4:
		var a := deg_to_rad(-63.0 + i * 42.0)
		var p := Vector3(sin(a) * 2.1, 0.0, -0.1 + cos(a) * 1.75)
		var sh: Array = SHELF[i]
		var ring := P(n, Gfx.cyl(0.42, 0.42, 0.02, 18), 0, p.x, 0.24, p.z, {"mat": Gfx.glow(Color(sh[1] >> 16 & 255, sh[1] >> 8 & 255, sh[1] & 255) / 255.0 * 0.9), "cast": false, "outline": false})
		ring.scale = Vector3(0.8, 1, 0.8)
		var h := 1.05 + 0.12 * (i % 2)
		P(n, Gfx.cyl(0.6, 0.3, 0.16, 14), 0x8a847a, p.x, h, p.z)
		P(n, Gfx.cone(0.18, 0.35, 6), 0x9fe8ff, p.x, h - 0.32, p.z, {"em": 0x6ad0ff, "emi": 0.8}).rotation.x = PI
		_stock(n, sh[0], Vector3(p.x, h + 0.12, p.z), 0.95, 0.74, sh[1])
	# comptoir à guichet devant la porte
	P(n, Gfx.box(0.9, 0.7, 0.4), 0x6a5a8a, 0, 0.57, 0.62)
	P(n, Gfx.box(1.0, 0.08, 0.5), 0x4a3a6a, 0, 0.95, 0.62)
	_vendor(n, Vector3(0, 0.22, 0.3))
	_sign(n, 2.3, 0.55, 1.4, "#3a2a5a")
