class_name Parure
## Niveaux des bâtiments : la silhouette ne change pas, le bâtiment s'enrichit.
## Chaque niveau ajoute sa parure (cumulée) autour du corps de bâtiment (la plus grosse boîte de murs) :
##   2 : deux lanternes de part et d'autre de la porte ;
##   3 : guirlande de fanions sous l'avant-toit (couleur du toit, crème, or) ;
##   4 : tonneaux et caisses contre les flancs, girouette sur le toit ;
##   5 : deux bannières à la couleur du toit sur la façade, girouette dorée.
## Insigne : enseigne en potence à l'angle de la façade, une étoile d'or par niveau (dès le niveau 2).
## Sans corps de bâtiment (champ…), la parure se pose sur deux poteaux aux angles de la façade.
## Tout est rangé sous le nœud `Parure`, refait à chaque niveau, et fusionné par `Bake`.

const NAME := "Parure"
const IRON := 0x2e2a28
const GOLD := 0xe8b030
const CREAM := 0xf2e6c8
const WOOD := 0x7a4a26
const LAMP := {"em": 0xffa53a, "emi": 1.6, "outline": false}

static func apply(b, animate: bool) -> void:
	var g: Node3D = b.g
	var real := not (b is Dictionary)
	if real:
		Bake.unbake(b)
	var old := g.get_node_or_null(NAME)
	var had := 1
	if old != null:
		had = old.get_meta("lv", 1)
		g.remove_child(old)
		old.free()
	var lv: int = b.lv
	if lv <= 1:
		if real:
			Bake.bake(b)
		return
	var id: String = b.id if (real or b.has("id")) else ""
	var a := _anchors(g, float(D.half_of(id)))
	a.roof = Color(BLook.ROOF.get(id, "#9a4a2a"))
	var root := Node3D.new()
	root.name = NAME
	root.set_meta("lv", lv)
	g.add_child(root)
	var news := []
	if a.flat:
		var posts := Node3D.new()
		root.add_child(posts)
		_posts(posts, a)
		if animate and had <= 1:
			news.append(posts)
	for l in range(2, lv + 1):
		var grp := Node3D.new()
		root.add_child(grp)
		_level(grp, l, lv, a)
		if animate and l > had:
			news.append(grp)
	var badge := Node3D.new()
	root.add_child(badge)
	_badge(badge, lv, a)
	if animate:
		news.append(badge)
	_tag(root)
	if news.is_empty() or not real:
		if real:
			Bake.bake(b)
		return
	for n in news:
		n.scale = Vector3.ONE * 0.01
	var pop := func(k: float) -> void:
		var s: float = maxf(U.ease_back(k), 0.01)
		for n in news:
			if is_instance_valid(n):
				n.scale = Vector3.ONE * s
	G.anim(0.6, pop, func(): Bake.bake(b), g)
	Fx.puff(g.position + Vector3(0, 0.3, 0), "", 0xe8d8b8, 10)
	Fx.sfx("build", g.position)

## Pièces ajoutées après la première fusion : marquées pour que `Bake` les prenne aussi.
static func _tag(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.set_meta(Bake.TAG, true)
		_tag(c)

## Repères tirés du modèle (repère local, façade vers +z) : corps de bâtiment (plus grosse boîte
## ou tour de murs), sommet du toit.
static func _anchors(g: Node3D, half: float) -> Dictionary:
	var inv := g.global_transform.affine_inverse()
	var body: AABB
	var best := 0.0
	for c in g.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is BoxMesh or mi.mesh is CylinderMesh) or not mi.visible:
			continue
		# une tour de murs, pas un toit conique
		if mi.mesh is CylinderMesh and minf(mi.mesh.top_radius, mi.mesh.bottom_radius) < 0.8 * maxf(mi.mesh.top_radius, mi.mesh.bottom_radius):
			continue
		var bb: AABB = (inv * mi.global_transform) * mi.get_aabb()
		if bb.size.y < 0.9:
			continue
		var v := bb.size.x * bb.size.y * bb.size.z
		if v > best:
			best = v
			body = bb
	# un corps trop petit pour l'emprise (cabane au fond d'un champ) : poteaux
	var flat := best == 0.0 or body.size.x < half * 0.6
	if flat:
		var e := half - 0.4
		body = AABB(Vector3(-e, 0, -e), Vector3(2 * e, 1.9, 2 * e))
	var top := body.end.y
	if not flat:
		for c in g.get_children():
			if not (c is Node3D) or c.name == NAME or c is Light3D:
				continue
			var bb = _box(c, inv, null)
			if bb == null:
				continue
			var ctr: Vector3 = bb.get_center()
			if absf(ctr.x - body.get_center().x) < body.size.x / 2 and absf(ctr.z - body.get_center().z) < body.size.z / 2:
				top = maxf(top, bb.end.y)
	return {"body": body, "flat": flat, "top": top, "half": half,
		"cx": body.get_center().x, "cz": body.get_center().z, "fz": body.end.z,
		"lo": body.position.y, "h": body.size.y, "w": body.size.x}

static func _box(n: Node, inv: Transform3D, acc):
	if n is VisualInstance3D and not (n is Light3D) and not (n is Label3D) and n.visible:
		var bb: AABB = (inv * (n as Node3D).global_transform) * (n as VisualInstance3D).get_aabb()
		acc = bb if acc == null else acc.merge(bb)
	for c in n.get_children():
		acc = _box(c, inv, acc)
	return acc

## Deux poteaux aux angles de la façade, pour ce qui n'a pas de murs.
static func _posts(n: Node3D, a: Dictionary) -> void:
	for sx in [-1.0, 1.0]:
		var x: float = a.cx + sx * a.w / 2
		Gfx.part(n, Gfx.cyl(0.07, 0.09, a.h), WOOD, x, a.h / 2, a.fz)
		Gfx.part(n, Gfx.cyl(0.11, 0.11, 0.06), IRON, x, a.h, a.fz)

## Parure d'un niveau (lv : niveau actuel, pour les pièces qui changent avec lui).
static func _level(n: Node3D, l: int, lv: int, a: Dictionary) -> void:
	var cx: float = a.cx
	var fz: float = a.fz
	var w: float = a.w
	var lo: float = a.lo
	var h: float = a.h
	match l:
		2:
			if a.flat:
				for sx in [-1.0, 1.0]:
					_lantern(n, cx + sx * w / 2, lo + h + 0.22, fz, false)
			else:
				var y: float = lo + clampf(h * 0.55, 1.05, 1.7)
				var dx: float = minf(0.8, w / 2 - 0.3)
				for sx in [-1.0, 1.0]:
					_lantern(n, cx + sx * dx, y, fz + 0.02, true)
		3:
			var y: float = lo + h - (0.12 if a.flat else clampf(h * 0.18, 0.2, 0.4))
			_garland(n, cx - w / 2, cx + w / 2, y, fz + (0.0 if a.flat else 0.07), a.roof)
		4:
			for sx in [-1.0, 1.0]:
				var x: float = cx + sx * (w / 2 + 0.32)
				if absf(x) + 0.28 > a.half:
					x = cx + sx * (w / 2 - 0.3)
				var z: float = fz + (0.35 if a.flat else -0.3)
				_barrel(n, x, z)
				_crate(n, x - sx * (0.05 if a.flat else 0.0), z + (0.45 if a.flat else -0.5), sx)
			if not a.flat:
				_vane(n, cx, a.top, a.cz, lv >= 5)
		5:
			if a.flat:
				for sx in [-1.0, 1.0]:
					_banner(n, cx + sx * w / 2 - sx * 0.02, lo + h - 0.25, fz + 0.1, 0.9, a.roof)
			else:
				var dx: float = minf(w / 2 - 0.35, 1.35)
				for sx in [-1.0, 1.0]:
					_banner(n, cx + sx * dx, lo + h - 0.15, fz + 0.04, minf(h * 0.42, 1.1), a.roof)

static func _lantern(n: Node3D, x: float, y: float, z: float, wall: bool) -> void:
	var p := Node3D.new()
	p.position = Vector3(x, y, z)
	n.add_child(p)
	var dz := 0.0
	if wall:
		# potence de fer
		Gfx.part(p, Gfx.box(0.05, 0.05, 0.32), IRON, 0, 0.12, 0.16)
		Gfx.part(p, Gfx.box(0.04, 0.2, 0.04), IRON, 0, 0.03, 0.02)
		dz = 0.3
	Gfx.part(p, Gfx.box(0.2, 0.04, 0.2), IRON, 0, 0.04 if wall else -0.12, dz)
	Gfx.part(p, Gfx.box(0.14, 0.2, 0.14), 0xffd37a, 0, -0.08 if wall else 0.0, dz, LAMP)
	Gfx.part(p, Gfx.box(0.2, 0.03, 0.2), IRON, 0, -0.2 if wall else 0.11, dz)
	Gfx.part(p, Gfx.cone(0.13, 0.12, 4), IRON, 0, 0.12 if wall else 0.18, dz)

## Fanions sur une corde qui pend entre deux points.
static func _garland(n: Node3D, x0: float, x1: float, y: float, z: float, roof: Color) -> void:
	var cnt := maxi(4, int((x1 - x0) / 0.32))
	var sag := clampf((x1 - x0) * 0.06, 0.1, 0.28)
	var pts := []
	for i in cnt + 1:
		var t := float(i) / cnt
		pts.append(Vector2(lerpf(x0, x1, t), y - sag * sin(PI * t)))
	for i in cnt:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		var d := p1 - p0
		var c := Gfx.part(n, Gfx.box(d.length() + 0.01, 0.018, 0.018), 0x4a3a2a, (p0.x + p1.x) / 2, (p0.y + p1.y) / 2, z, {"outline": false})
		c.rotation.z = d.angle()
		var col = [roof, CREAM, GOLD][i % 3]
		var m := (p0 + p1) / 2
		var f := Gfx.part(n, BLook.plate("fanion", [[-0.1, 0.0], [0.1, 0.0], [0.0, -0.22]], 0.02), col, m.x, m.y - 0.005, z + 0.01)
		f.rotation.z = d.angle()

static func _barrel(n: Node3D, x: float, z: float) -> void:
	Gfx.part(n, Gfx.cyl(0.2, 0.2, 0.5, 10), 0x8a5a2e, x, 0.25, z)
	for y in [0.1, 0.4]:
		Gfx.part(n, Gfx.cyl(0.215, 0.215, 0.04, 10), IRON, x, y, z, {"outline": false})
	Gfx.part(n, Gfx.cyl(0.17, 0.17, 0.02, 10), 0x6a4020, x, 0.505, z, {"outline": false})

static func _crate(n: Node3D, x: float, z: float, sx: float) -> void:
	var c := Gfx.part(n, Gfx.box(0.38, 0.34, 0.38), 0xb08a52, x, 0.17, z)
	c.rotation.y = 0.25 * sx
	var t := Gfx.part(n, Gfx.box(0.4, 0.05, 0.08), 0x7a5a32, x, 0.3, z, {"outline": false})
	t.rotation.y = 0.25 * sx

## Girouette au faîte : mât, flèche et coq (dorés au niveau 5).
static func _vane(n: Node3D, x: float, y: float, z: float, gold: bool) -> void:
	var col := GOLD if gold else IRON
	var p := Node3D.new()
	p.position = Vector3(x, y - 0.05, z)
	p.rotation.y = 0.6
	n.add_child(p)
	Gfx.part(p, Gfx.cyl(0.025, 0.035, 0.7), IRON, 0, 0.35, 0)
	Gfx.part(p, Gfx.sph(0.06, 8), col, 0, 0.5, 0)
	Gfx.part(p, Gfx.box(0.6, 0.03, 0.03), col, 0, 0.62, 0)
	var tip := Gfx.part(p, Gfx.cone(0.06, 0.14, 4), col, 0.32, 0.62, 0)
	tip.rotation.z = -PI / 2
	Gfx.part(p, BLook.plate("coq", [[-0.2, 0.0], [0.12, 0.0], [0.16, 0.12], [0.08, 0.2], [0.02, 0.1], [-0.12, 0.1], [-0.24, 0.24]], 0.03), col, 0, 0.7, 0)

## Bannière à queue d'aronde, bordée d'or, pendue à une tringle.
static func _banner(n: Node3D, x: float, y: float, z: float, len: float, roof: Color) -> void:
	var rod := Gfx.part(n, Gfx.cyl(0.025, 0.025, 0.5), IRON, x, y + 0.04, z + 0.02)
	rod.rotation.z = PI / 2
	for sx in [-1.0, 1.0]:
		Gfx.part(n, Gfx.sph(0.04, 6), GOLD, x + sx * 0.26, y + 0.04, z + 0.02)
	var hw := 0.2
	var pts := [[-hw, 0.0], [hw, 0.0], [hw, -len], [0.0, -len + 0.16], [-hw, -len]]
	Gfx.part(n, BLook.plate("bann%.2f" % len, pts, 0.02), GOLD, x, y, z)
	var ins := [[-hw + 0.04, -0.03], [hw - 0.04, -0.03], [hw - 0.04, -len + 0.06], [0.0, -len + 0.21], [-hw + 0.04, -len + 0.06]]
	Gfx.part(n, BLook.plate("bann_in%.2f" % len, ins, 0.02), roof, x, y, z + 0.012, {"outline": false})
	var s := Gfx.part(n, BLook.plate("etoile", BLook._star(), 0.02), GOLD, x, y - len * 0.4, z + 0.025, {"outline": false})
	s.scale = Vector3.ONE * 0.09

## Insigne : enseigne en potence à l'angle de la façade, une étoile d'or par niveau.
static func _badge(n: Node3D, lv: int, a: Dictionary) -> void:
	var x: float
	var y: float
	var z: float = a.fz
	if a.flat:
		x = a.cx - a.w / 2
		y = a.lo + a.h - 0.15
	else:
		x = a.cx - a.w / 2 + 0.18
		y = a.lo + clampf(a.h * 0.72, 1.5, 2.3)
	var p := Node3D.new()
	p.position = Vector3(x, y, z)
	n.add_child(p)
	var arm := 1.05
	Gfx.part(p, Gfx.box(0.05, 0.05, arm), IRON, 0, 0, arm / 2)
	var st := Gfx.part(p, Gfx.box(0.03, 0.03, 0.42), IRON, 0, -0.14, 0.17)
	st.rotation.x = -0.75
	Gfx.part(p, Gfx.sph(0.04, 6), GOLD, 0, 0, arm)
	var pw := 0.86
	var ph := 0.52
	var cz := arm / 2 + 0.06
	for dz in [-0.3, 0.3]:
		Gfx.part(p, Gfx.box(0.02, 0.1, 0.02), IRON, 0, -0.06, cz + dz, {"outline": false})
	Gfx.part(p, Gfx.box(0.06, ph + 0.06, pw + 0.06), GOLD, 0, -0.11 - ph / 2, cz)
	Gfx.part(p, Gfx.box(0.08, ph, pw), a.roof.darkened(0.25), 0, -0.11 - ph / 2, cz, {"outline": false})
	var r := 0.085 if lv <= 4 else 0.075
	var gap := r * 2.15
	for i in lv:
		var dz := (i - (lv - 1) / 2.0) * gap
		for side in [-1.0, 1.0]:
			var s := Gfx.part(p, BLook.plate("etoile", BLook._star(), 0.02), GOLD, side * 0.045, -0.11 - ph / 2, cz + dz, {"outline": false})
			s.rotation.y = side * PI / 2
			s.scale = Vector3.ONE * r
