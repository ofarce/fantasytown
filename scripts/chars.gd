class_name Chars
## Personnages, chevaux, armes et boucliers.

static func make_char(tunic: int, skin: int = 0xffcfa8, s: float = 1.0) -> Dictionary:
	var g := Node3D.new()
	var b := Node3D.new()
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
	var lf := Gfx.part(b, Gfx.box(0.16, 0.1, 0.26), 0x4a3020, -0.12, 0.05, 0.04)
	var rf := Gfx.part(b, Gfx.box(0.16, 0.1, 0.26), 0x4a3020, 0.12, 0.05, 0.04)
	g.scale = Vector3.ONE * s
	return {"g": g, "b": b, "body": body, "head": head, "lh": lh, "rh": rh, "lf": lf, "rf": rf, "lift": 0.0}

static func walk_anim(c: Dictionary, t: float, moving: bool) -> void:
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
	h.set_meta("legs", legs)
	return h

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
			for i in 3:
				Gfx.part(g, Gfx.sph(0.07, 6), 0x4f9a3a, 0.05 + cos(i * 2.1) * 0.12, 1.85, sin(i * 2.1) * 0.12, {"outline": false})
			Gfx.part(g, Gfx.sph(0.05, 6), 0x6b4424, 0.06, 0.6, 0.05, {"outline": false})
			Gfx.part(g, Gfx.sph(0.05, 6), 0x6b4424, -0.05, 1.2, 0.04, {"outline": false})
		"baton":
			Gfx.part(g, Gfx.cyl(0.035, 0.05, 1.75, 6), 0x3a2a5a if q else wood, 0, 0.88, 0)
			var col := Color(2.6, 1.0, 3.2) if q else Color(0.7, 1.6, 2.6)
			Gfx.part(g, Gfx.sph(0.15 if q else 0.12, 12), 0, 0, 1.86, 0, {"mat": Gfx.glow(col), "cast": false})
			for i in 3:
				var a := i * 2.1
				Gfx.part(g, Gfx.box(0.03, 0.22, 0.03), acc if q else wood, cos(a) * 0.1, 1.78, sin(a) * 0.1, {"outline": false}).rotation = Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4)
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
