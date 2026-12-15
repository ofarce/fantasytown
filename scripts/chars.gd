class_name Chars
## Personnages, chevaux, armes et boucliers.

static func make_char(tunic: int, skin: int = 0xffcfa8, s: float = 1.0) -> Dictionary:
	var g := Node3D.new()
	var b := Node3D.new()
	var up := leg_raise()
	if up > 0:
		# jambes allongées : tout le corps est rehaussé, les pieds restent au sol
		var raise := Node3D.new()
		raise.position.y = up
		g.add_child(raise)
		raise.add_child(b)
	else:
		g.add_child(b)
	var body := Gfx.part(b, Gfx.cyl(0.22, 0.3, 0.72, 14), tunic, 0, 0.46, 0)
	Gfx.part(b, Gfx.cyl(0.31, 0.31, 0.08, 14), 0x5a3a1e, 0, 0.38, 0)
	var head := Gfx.part(b, Gfx.sph(0.34, 18), skin, 0, 1.12, 0)
	for x in [-0.12, 0.12]:
		Gfx.part(b, Gfx.sph(0.065, 8), 0x161010, x, 1.15, 0.3, {"outline": false, "cast": false})
		Gfx.part(b, Gfx.sph(0.022, 5), 0xffffff, x + 0.02, 1.18, 0.355, {"outline": false, "cast": false})
	Gfx.part(b, Gfx.sph(0.06, 8), 0xf4a88a, 0, 1.06, 0.33, {"outline": false, "cast": false})
	var lh := Gfx.part(b, Gfx.sph(0.12, 10), skin, -0.38, 0.52, 0.06)
	var rh := Gfx.part(b, Gfx.sph(0.12, 10), skin, 0.38, 0.52, 0.06)
	var lf := Gfx.part(b, Gfx.box(0.16, 0.1, 0.26), 0x4a3020, -0.12, 0.05 - up, 0.04)
	var rf := Gfx.part(b, Gfx.box(0.16, 0.1, 0.26), 0x4a3020, 0.12, 0.05 - up, 0.04)
	var cloth := []
	var legs := []
	if Style.painted():
		_figurine(b, tunic, skin, lf, rf, cloth, legs)
		s *= 1.1
	g.scale = Vector3.ONE * s
	return {"g": g, "b": b, "body": body, "head": head, "lh": lh, "rh": rh, "lf": lf, "rf": rf, "lift": 0.0, "cloth": cloth, "legs": legs}

## Figurine détaillée (styles peints) : épaules, manches, jupe de tunique, ceinture à boucle,
## jambes, col, cheveux, oreilles, sourcils. Les repères (tête, mains, pieds) ne bougent pas,
## si bien que chapeaux, casques et armes se posent comme avant.
static func leg_raise() -> float:
	return 0.24 if Style.painted() else 0.0

## Vêtements visibles ou non (héros détroussé) ; les jambes passent à la couleur de peau.
static func set_dressed(c: Dictionary, dressed: bool, skin: int) -> void:
	for m in c.get("cloth", []):
		m.visible = dressed
	for m in c.get("legs", []):
		(m as MeshInstance3D).material_override = Gfx.mat(0x4a3a2c if dressed else skin)

## Tenue de classe (styles peints), posée dans `n` (masqué quand le héros est détroussé).
static func outfit(n: Node3D, cls: String, tunic: int) -> void:
	if not Style.painted():
		return
	var up := leg_raise()
	var tc := U.col(tunic)
	match cls:
		"magicien", "clerc":
			# longue robe jusqu'aux pieds, galon doré
			var hh := snappedf(0.2 + up, 0.01)
			Gfx.part(n, Gfx.cyl(0.33, 0.44, hh, 14), tc.darkened(0.12), 0, 0.2 - hh / 2 + 0.04, 0)
			Gfx.part(n, Gfx.cyl(0.445, 0.445, 0.05, 14), 0xe8c040, 0, 0.09 - up, 0, {"outline": false})
			if cls == "clerc":
				for sx in [-1.0, 1.0]:
					Gfx.part(n, Gfx.box(0.09, 0.62, 0.03), 0xd9a632, sx * 0.12, 0.5, 0.29, {"outline": false}).rotation.x = -0.1
				Gfx.part(n, Gfx.sph(0.08, 8), 0xd9a632, 0, 0.84, 0.2, {"outline": false})
			else:
				for i in 6:
					var a := i * TAU / 6 + 0.4
					Gfx.part(n, Gfx.box(0.06, 0.06, 0.02), 0xffe070, cos(a) * 0.4, 0.2 - up * 0.5 + (i % 2) * 0.08, sin(a) * 0.4, {"em": 0xffc040, "emi": 0.8, "outline": false}).rotation = Vector3(0, PI / 2 - a, PI / 4)
				Gfx.part(n, Gfx.box(0.5, 0.07, 0.04), 0x2a1a4a, 0, 0.4, 0.29, {"outline": false})
		"guerrier":
			# plastron, tassettes, cape
			Gfx.part(n, Gfx.cyl(0.25, 0.31, 0.36, 14), 0xaab0ba, 0, 0.62, 0, {"em": 0x8aa0ff, "emi": 0.1})
			Gfx.part(n, Gfx.box(0.05, 0.3, 0.03), 0xd8dce6, 0, 0.62, 0.285, {"outline": false})
			for sx in [-1.0, 1.0]:
				Gfx.part(n, Gfx.box(0.2, 0.2, 0.05), 0x8a909c, sx * 0.14, 0.3, 0.3).rotation.x = 0.15
			var cape := Gfx.part(n, Gfx.box(0.6, snappedf(0.86 + up, 0.01), 0.05), 0xa82a22, 0, 0.42 - up / 2, -0.34)
			cape.rotation.x = 0.12
			Gfx.part(n, Gfx.box(0.62, 0.07, 0.06), 0xe8c040, 0, 0.84, -0.28, {"outline": false})
		"ranger":
			# carquois et flèches, bandoulière
			var q := Node3D.new()
			q.position = Vector3(0.16, 0.72, -0.36)
			q.rotation.z = -0.35
			n.add_child(q)
			Gfx.part(q, Gfx.cyl(0.09, 0.075, 0.5, 8), 0x7a4a26, 0, 0, 0, {"tex": "wood"})
			for i in 3:
				Gfx.part(q, Gfx.cyl(0.012, 0.012, 0.3, 4), 0xd8c8a0, -0.04 + i * 0.04, 0.36, 0, {"outline": false})
				Gfx.part(q, Gfx.box(0.05, 0.09, 0.012), [0xd4432c, 0xf2c230, 0xf3ead6][i], -0.04 + i * 0.04, 0.48, 0, {"outline": false})
			var st := Gfx.part(n, Gfx.box(0.07, 0.62, 0.03), 0x5a3a1e, 0, 0.6, 0.285, {"outline": false})
			st.rotation.z = 0.7
		_:
			# apprenti : besace en bandoulière, pièce rapportée
			Gfx.part(n, Gfx.box(0.06, 0.62, 0.03), 0x8a6a3a, 0, 0.6, 0.285, {"outline": false}).rotation.z = -0.7
			Gfx.part(n, Gfx.box(0.24, 0.22, 0.12), 0x9a7a44, -0.33, 0.36, 0.08)
			Gfx.part(n, Gfx.box(0.26, 0.08, 0.13), 0x7a5a30, -0.33, 0.45, 0.08, {"outline": false})
			Gfx.part(n, Gfx.box(0.12, 0.11, 0.02), tc.lightened(0.35), 0.13, 0.5, 0.29, {"outline": false}).rotation.z = 0.2

static func _figurine(b: Node3D, tunic: int, skin: int, lf: Node3D, rf: Node3D, cloth: Array, legs: Array) -> void:
	var n0 := b.get_child_count()
	var up := leg_raise()
	var tc := U.col(tunic)
	var dark := tc.darkened(0.28)
	var hair: int = U.pick([0x3a2414, 0x5a3a1e, 0x8a5a2a, 0xc79a4a, 0x2a2a2e, 0x9a4a2a, 0xd8d2c4])
	# carrure et col
	Gfx.part(b, Gfx.cyl(0.2, 0.33, 0.16, 14), tc.lightened(0.06), 0, 0.8, 0)
	Gfx.part(b, Gfx.cyl(0.17, 0.2, 0.07, 12), dark, 0, 0.87, 0, {"outline": false})
	# pan de tunique et liseré
	Gfx.part(b, Gfx.cyl(0.31, 0.37, 0.2, 14), tc.darkened(0.1), 0, 0.26, 0)
	Gfx.part(b, Gfx.cyl(0.375, 0.375, 0.04, 14), tc.lightened(0.3), 0, 0.17, 0, {"outline": false})
	# boucle de ceinture, boutons
	Gfx.part(b, Gfx.box(0.12, 0.1, 0.04), 0xe8c040, 0, 0.38, 0.3, {"outline": false})
	for y in [0.52, 0.64]:
		Gfx.part(b, Gfx.sph(0.03, 6), dark, 0, y, 0.265 - (y - 0.52) * 0.18, {"outline": false, "cast": false})
	# épaules et manches jusqu'aux mains
	for sx in [-1.0, 1.0]:
		Gfx.part(b, Gfx.sph(0.14, 10), tc.lightened(0.04), sx * 0.29, 0.76, 0.0).scale = Vector3(1, 0.85, 1)
		var arm := Gfx.part(b, Gfx.cyl(0.085, 0.1, 0.26, 8), tc, sx * 0.335, 0.645, 0.03)
		arm.rotation = Vector3(-0.22, 0, sx * 0.36)
		Gfx.part(b, Gfx.cyl(0.1, 0.1, 0.05, 8), tc.lightened(0.3), sx * 0.372, 0.555, 0.05, {"outline": false}).rotation = Vector3(-0.22, 0, sx * 0.36)
		# oreille, sourcil
		Gfx.part(b, Gfx.sph(0.07, 6), skin, sx * 0.33, 1.1, 0.0, {"outline": false}).scale = Vector3(0.6, 1, 0.8)
		Gfx.part(b, Gfx.box(0.11, 0.025, 0.03), hair, sx * 0.125, 1.245, 0.3, {"outline": false, "cast": false}).rotation.z = -sx * 0.18
	for i in range(n0, b.get_child_count()):
		var ch := b.get_child(i)
		if ch is MeshInstance3D and ch.position.y < 0.95:
			cloth.append(ch)
	# joues, bouche
	for sx in [-1.0, 1.0]:
		Gfx.part(b, Gfx.sph(0.05, 6), 0xf09a86, sx * 0.21, 1.03, 0.25, {"outline": false, "cast": false}).scale = Vector3(1, 0.7, 0.5)
	Gfx.part(b, Gfx.box(0.09, 0.02, 0.02), 0x8a4a3a, 0, 0.97, 0.315, {"outline": false, "cast": false})
	# cheveux : calotte et nuque
	var cap := Gfx.part(b, Gfx.hemi(0.352, 16), hair, 0, 1.16, -0.03)
	cap.rotation.x = -0.32
	Gfx.part(b, Gfx.sph(0.2, 10), hair, 0, 1.0, -0.24).scale = Vector3(1.4, 1.1, 0.7)
	# jambes solidaires des pieds (elles suivent la marche)
	for f in [lf, rf]:
		var lh := snappedf(0.22 + up, 0.01)
		legs.append(Gfx.part(f, Gfx.cyl(0.095, 0.085, lh, 8), 0x4a3a2c, 0, 0.04 + lh / 2, -0.03))
		Gfx.part(f, Gfx.box(0.17, 0.05, 0.1), 0x2e1e14, 0, 0.0, 0.11, {"outline": false})

## Bras articulés (employés au travail) : main et manche de chaque côté passent sous un pivot
## d'épaule (c.la, c.ra) ; rotation.x négative = bras levé vers l'avant.
static func rig_arms(c: Dictionary) -> void:
	if c.has("ra"):
		return
	var b: Node3D = c.b
	for sx in [-1.0, 1.0]:
		var pv := Node3D.new()
		pv.position = Vector3(sx * 0.3, 0.74, 0.02)
		b.add_child(pv)
		for ch in b.get_children():
			if ch is MeshInstance3D and ch.position.x * sx > 0.3 and ch.position.y > 0.45 and ch.position.y < 0.7:
				var tr: Transform3D = pv.transform.affine_inverse() * ch.transform
				b.remove_child(ch)
				pv.add_child(ch)
				ch.transform = tr
		c["ra" if sx > 0 else "la"] = pv

static func walk_anim(c: Dictionary, t: float, moving: bool) -> void:
	# à l'intérieur d'un bâtiment ou de la grotte : rien à animer
	if not (c.g as Node3D).visible:
		return
	var b: Node3D = c.b
	var lf: Node3D = c.lf
	var rf: Node3D = c.rf
	var lift: float = c.lift
	if lift > 0:
		b.position.y = lift + (absf(sin(t * 12)) * 0.06 if moving else 0.0)
		b.rotation.z = 0
		lf.position.z = 0.04
		rf.position.z = 0.04
		return
	if moving:
		b.position.y = absf(sin(t * 10)) * 0.09
		b.rotation.z = sin(t * 10) * 0.07
		lf.position.z = 0.04 + sin(t * 10) * 0.12
		rf.position.z = 0.04 - sin(t * 10) * 0.12
	else:
		b.position.y = sin(t * 2) * 0.015
		b.rotation.z *= 0.9
		lf.position.z = 0.04
		rf.position.z = 0.04

static func make_horse(col: int) -> Node3D:
	var h := Node3D.new()
	var dark := 0x2a1a10
	Gfx.part(h, Gfx.box(0.55, 0.55, 1.2), col, 0, 0.95, 0)
	Gfx.part(h, Gfx.box(0.3, 0.62, 0.3), col, 0, 1.35, 0.52).rotation.x = 0.5
	Gfx.part(h, Gfx.box(0.3, 0.3, 0.58), col, 0, 1.62, 0.8)
	Gfx.part(h, Gfx.box(0.07, 0.42, 0.32), dark, 0, 1.5, 0.44).rotation.x = 0.5
	for x in [-0.09, 0.09]:
		Gfx.part(h, Gfx.cone(0.05, 0.14, 4), col, x, 1.84, 0.62, {"outline": false})
	for x in [-0.16, 0.16]:
		Gfx.part(h, Gfx.sph(0.04, 6), 0x111111, x, 1.68, 0.92, {"outline": false, "cast": false})
	var legs := []
	for xz in [[-0.18, 0.45], [0.18, 0.45], [-0.18, -0.45], [0.18, -0.45]]:
		var l := Node3D.new()
		l.position = Vector3(xz[0], 0.75, xz[1])
		h.add_child(l)
		Gfx.part(l, Gfx.cyl(0.07, 0.06, 0.72, 6), col, 0, -0.36, 0)
		Gfx.part(l, Gfx.cyl(0.08, 0.08, 0.08, 6), dark, 0, -0.7, 0, {"outline": false})
		legs.append(l)
	Gfx.part(h, Gfx.cone(0.1, 0.6, 6), dark, 0, 0.95, -0.72).rotation.x = -2.4
	Gfx.part(h, Gfx.box(0.6, 0.12, 0.5), 0xb83a2a, 0, 1.28, -0.02)
	Gfx.part(h, Gfx.box(0.62, 0.3, 0.06), 0xb83a2a, 0, 1.1, -0.02, {"outline": false})
	if Style.painted():
		_horse_rich(h, col, dark)
	h.set_meta("legs", legs)
	return h

## Cheval étoffé (styles peints) : croupe et poitrail arrondis, crinière, queue fournie, harnachement.
static func _horse_rich(h: Node3D, col: int, dark: int) -> void:
	var c := U.col(col)
	Gfx.part(h, Gfx.sph(0.36, 12), col, 0, 0.98, -0.5).scale = Vector3(0.9, 0.9, 1)
	Gfx.part(h, Gfx.sph(0.34, 12), col, 0, 1.0, 0.48).scale = Vector3(0.9, 0.95, 1)
	Gfx.part(h, Gfx.sph(0.3, 10), c.lightened(0.12), 0, 0.76, 0).scale = Vector3(0.85, 0.5, 1.9)
	Gfx.part(h, Gfx.box(0.26, 0.22, 0.24), c.lightened(0.25), 0, 1.57, 1.06)
	for sx in [-1.0, 1.0]:
		Gfx.part(h, Gfx.sph(0.025, 5), 0x1a1010, sx * 0.07, 1.6, 1.19, {"outline": false, "cast": false})
		Gfx.part(h, Gfx.box(0.03, 0.34, 0.04), 0x3a2414, sx * 0.31, 0.92, -0.02, {"outline": false})
		Gfx.part(h, Gfx.box(0.06, 0.05, 0.14), 0xc8ccd6, sx * 0.31, 0.74, -0.02, {"outline": false})
	for i in 6:
		Gfx.part(h, Gfx.box(0.1, 0.2, 0.14), dark, 0, 1.72 - i * 0.09, 0.62 - i * 0.07).rotation.x = 0.5
	Gfx.part(h, Gfx.box(0.12, 0.14, 0.16), dark, 0, 1.82, 0.72).rotation.x = -0.3
	for i in 4:
		Gfx.part(h, Gfx.sph(0.11 - i * 0.012, 8), dark, 0, 1.02 - i * 0.16, -0.74 - i * 0.07)
	Gfx.part(h, Gfx.box(0.34, 0.04, 0.04), 0x3a2414, 0, 1.66, 0.98, {"outline": false})
	Gfx.part(h, Gfx.box(0.34, 0.04, 0.04), 0x3a2414, 0, 1.72, 0.78, {"outline": false})
	Gfx.part(h, Gfx.box(0.5, 0.1, 0.42), 0x6a4426, 0, 1.37, -0.02, {"tex": "wood"})
	Gfx.part(h, Gfx.box(0.3, 0.14, 0.08), 0x5a3a1e, 0, 1.46, -0.22)
	Gfx.part(h, Gfx.box(0.3, 0.1, 0.08), 0x5a3a1e, 0, 1.44, 0.18)
	Gfx.part(h, Gfx.box(0.64, 0.05, 0.52), 0xe8c040, 0, 1.2, -0.02, {"outline": false})

static func horse_anim(h: Node3D, t: float, moving: bool) -> void:
	var legs: Array = h.get_meta("legs")
	for i in legs.size():
		legs[i].rotation.x = sin(t * 13 + (0.0 if i % 2 else PI) + (PI / 2 if i > 1 else 0.0)) * 0.55 if moving else 0.0

static func build_weapon(id: String, t: int) -> Node3D:
	var g := Node3D.new()
	var q := t > 0
	var metal := 0xe8eef8 if q else 0x9c8f84
	var acc := 0xffc531 if q else 0x6b4a2a
	var wood := 0x7a5030
	var mo := {"em": 0x8aa0ff, "emi": 0.3} if q else {}
	match id:
		"epee":
			Gfx.part(g, Gfx.box(0.1, 1.15 if q else 0.95, 0.03), metal, 0, 1.1 if q else 1.0, 0, mo)
			Gfx.part(g, Gfx.box(0.42, 0.07, 0.1), acc, 0, 0.5, 0)
			Gfx.part(g, Gfx.cyl(0.04, 0.04, 0.3, 6), 0x5a3720, 0, 0.32, 0)
			Gfx.part(g, Gfx.sph(0.06, 8), acc, 0, 0.15, 0)
		"hache":
			Gfx.part(g, Gfx.cyl(0.035, 0.035, 1.35, 6), wood, 0, 0.7, 0)
			Gfx.part(g, Gfx.box(0.07, 0.55, 0.42), metal, 0, 1.2, 0.22, mo).rotation.x = 0.1
			if q:
				Gfx.part(g, Gfx.box(0.07, 0.55, 0.42), metal, 0, 1.2, -0.22, mo).rotation.x = -0.1
				Gfx.part(g, Gfx.sph(0.06, 8), acc, 0, 1.4, 0)
		"masse":
			Gfx.part(g, Gfx.cyl(0.035, 0.04, 0.95, 6), wood, 0, 0.5, 0)
			Gfx.part(g, Gfx.sph(0.2 if q else 0.18, 12), acc if q else 0x7d7f88, 0, 1.05, 0, {"em": 0xffa000, "emi": 0.3} if q else {})
			var n := 8 if q else 5
			for i in n:
				var a := float(i) / n * TAU
				var s := Gfx.part(g, Gfx.cone(0.045, 0.16, 5), metal, cos(a) * 0.19, 1.05 + (0.06 if i % 2 else -0.06), sin(a) * 0.19, {"outline": false})
				s.rotation = Vector3(sin(a) * 1.57, 0, -cos(a) * 1.57)
		"lance":
			Gfx.part(g, Gfx.cyl(0.03, 0.03, 2.0, 6), wood, 0, 1.0, 0)
			Gfx.part(g, Gfx.cone(0.07, 0.32, 6), metal, 0, 2.15, 0, mo)
			if q:
				Gfx.part(g, Gfx.box(0.02, 0.22, 0.35), 0xd4432c, 0, 1.82, -0.17, {"outline": false})
				Gfx.part(g, Gfx.sph(0.05, 6), acc, 0, 1.98, 0)
		"arc":
			var outer := Node3D.new()
			outer.position = Vector3(0.05, 0.95, 0)
			outer.scale.x = 0.55
			g.add_child(outer)
			var bow := Gfx.part(outer, Gfx.arc_mesh(0.62, 0.05 if q else 0.045, PI), 0x5a2a1a if q else 0x9a6434, 0, 0, 0)
			bow.rotation.z = -PI / 2
			Gfx.part(g, Gfx.box(0.015, 1.24, 0.015), 0xf3ead6, 0.05, 0.95, 0, {"outline": false, "cast": false})
			if q:
				Gfx.part(g, Gfx.sph(0.05, 6), acc, 0, 1.55, 0)
				Gfx.part(g, Gfx.sph(0.05, 6), acc, 0, 0.35, 0)
		"noueux":
			Gfx.part(g, Gfx.cyl(0.05, 0.07, 1.7, 7), 0x6b4424, 0, 0.85, 0).rotation.z = 0.06
			Gfx.part(g, Gfx.sph(0.13, 8), 0x5a3a1e, 0.05, 1.75, 0).scale = Vector3(1.2, 0.9, 1)
			# trois cierges allumés plantés dans la tête du bâton
			for i in 3:
				var cx := 0.05 + cos(i * 2.1) * 0.09
				var cz := sin(i * 2.1) * 0.09
				Gfx.part(g, Gfx.cyl(0.03, 0.035, 0.16 + i * 0.05, 6), 0xf6ecd0, cx, 1.9, cz, {"outline": false})
				Gfx.part(g, Gfx.sph(0.04, 6), 0, cx, 2.02 + i * 0.03, cz, {"mat": Gfx.glow(Color(3, 1.8, 0.5)), "cast": false, "outline": false}).scale.y = 1.6
			Gfx.part(g, Gfx.sph(0.05, 6), 0x6b4424, 0.06, 0.6, 0.05, {"outline": false})
			Gfx.part(g, Gfx.sph(0.05, 6), 0x6b4424, -0.05, 1.2, 0.04, {"outline": false})
		"baton":
			# baguette courte, étoile lumineuse au bout
			Gfx.part(g, Gfx.cyl(0.022, 0.045, 0.75, 6), 0x3a2a5a if q else wood, 0, 0.88, 0)
			Gfx.part(g, Gfx.cyl(0.05, 0.05, 0.05, 8), acc, 0, 0.66, 0, {"outline": false})
			var col := Color(2.6, 1.0, 3.2) if q else Color(0.7, 1.6, 2.6)
			for i in 2:
				Gfx.part(g, Gfx.box(0.17, 0.17, 0.06), 0, 0, 1.32, 0, {"mat": Gfx.glow(col), "cast": false, "outline": false}).rotation.z = i * PI / 4
	return g

static func build_shield(id: String) -> Node3D:
	var g := Node3D.new()
	var fer := id == "fer"
	var d := Gfx.part(g, Gfx.cyl(0.34 if fer else 0.3, 0.34 if fer else 0.3, 0.07, 16), 0xc8ccd6 if fer else 0x9a6434, 0, 0, 0, {"em": 0x8aa0ff, "emi": 0.15} if fer else {})
	d.rotation.z = PI / 2
	if fer:
		Gfx.part(g, Gfx.box(0.05, 0.42, 0.1), 0xd4432c, -0.04, 0, 0, {"outline": false})
		Gfx.part(g, Gfx.box(0.05, 0.1, 0.42), 0xd4432c, -0.04, 0, 0, {"outline": false})
		Gfx.part(g, Gfx.sph(0.07, 8), 0xffc531, -0.06, 0, 0, {"outline": false})
	else:
		for z in [-0.12, 0.12]:
			Gfx.part(g, Gfx.box(0.05, 0.5, 0.04), 0x6b4424, -0.03, 0, z, {"outline": false})
		Gfx.part(g, Gfx.sph(0.06, 8), 0x8a8a92, -0.05, 0, 0, {"outline": false})
	return g
