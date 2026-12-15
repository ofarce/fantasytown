class_name BDetail
## Détails ajoutés aux bâtiments quand une direction artistique est active (Style.detail()) :
## tuiles, faîtage et rives sur les toits, volets et appuis aux fenêtres, perron et lanterne
## aux portes, colombages ou assises de maçonnerie sur les murs, souches de cheminée.

const BEAM := 0x5a3720
const STONE := [0x9a948a, 0x8a857b, 0xaaa59a]

static func _v(c: Color, i: int) -> Color:
	return [c, c.darkened(0.09), c.lightened(0.07)][i % 3]

## Toit : rangs de tuiles en escalier, faîtage, planches de rive, épis.
static func roof(r: MeshInstance3D, w: float, h: float, d: float, c: Color, o: Dictionary = {}) -> void:
	if h < 0.6 or d < 1.5 or w < 2.0:
		return
	var half := w * 0.5
	var L := sqrt(half * half + h * h)
	var a := atan2(h, half)
	var thatch: bool = o.get("tex", "") == "thatch"
	var k := maxi(3 if thatch else 4, int(round(L / (0.62 if thatch else (0.42 if Style.painted() else 0.3)))))
	var row := Gfx.box(snappedf(L / k + 0.09, 0.01), 0.2 if thatch else (0.12 if Style.painted() else 0.08), snappedf(d + 0.14, 0.01))
	var nx := h / L
	var ny := half / L
	for side in [-1.0, 1.0]:
		for i in k:
			var t := (i + 0.5) / k
			var p := Gfx.part(r, row, _v(c, i), side * (half * (1 - t) + nx * 0.03), h * t + ny * 0.03, 0, o)
			p.rotation.z = -side * (a - 0.1)
		for j in (0 if thatch else 5):
			var t := U.rnd(0.12, 0.88)
			var p := Gfx.part(r, Gfx.box(0.3, 0.1, 0.42), c.darkened(0.2), side * (half * (1 - t) + nx * 0.05), h * t + ny * 0.05, snappedf(U.rnd(-d * 0.42, d * 0.42), 0.05), {"outline": false})
			p.rotation.z = -side * (a - 0.1)
	Gfx.part(r, Gfx.box(0.22, 0.22, snappedf(d + 0.3, 0.01)), c.darkened(0.32), 0, h + 0.04, 0).rotation.z = PI / 4
	if Style.painted():
		_roof_rich(r, w, h, d, c, o, thatch)
	for zs in [-1.0, 1.0]:
		var z: float = zs * (d * 0.5 + 0.1)
		for side in [-1.0, 1.0]:
			Gfx.part(r, Gfx.box(snappedf(L + 0.25, 0.01), 0.16, 0.07), BEAM, side * half * 0.5, h * 0.5 + 0.02, z).rotation.z = -side * a
		Gfx.part(r, Gfx.box(0.1, 0.5, 0.1), BEAM, 0, h + 0.28, z)
		Gfx.part(r, Gfx.sph(0.09, 8), 0xf2c230, 0, h + 0.58, z, {"outline": false})

## Toit ouvragé (styles peints) : égout retroussé, pignons enduits à œil-de-bœuf, lucarnes, souche.
static func _roof_rich(r: MeshInstance3D, w: float, h: float, d: float, c: Color, o: Dictionary, thatch: bool) -> void:
	var half := w * 0.5
	var a := atan2(h, half)
	var eave := Gfx.box(0.62, 0.2 if thatch else 0.13, snappedf(d + 0.2, 0.01))
	for side in [-1.0, 1.0]:
		var e := Gfx.part(r, eave, c.darkened(0.06), side * (half + 0.16), -0.05, 0, o)
		e.rotation.z = -side * a * 0.42
	# faîtière : tuiles de crête
	if not thatch:
		var nz := int(d / 0.45)
		for i in nz:
			Gfx.part(r, Gfx.box(0.3, 0.14, 0.3), _v(c.darkened(0.25), i), 0, h + 0.14, -d / 2 + (i + 0.5) * d / nz, {"outline": false}).rotation.z = PI / 4
	# pignons : enduit, poinçon et œil-de-bœuf
	if h >= 1.0 and w >= 2.6:
		var gw := snappedf(w * 0.84, 0.01)
		var gh := snappedf(h * 0.84, 0.01)
		for zs in [-1.0, 1.0]:
			var z: float = zs * (d * 0.5 + 0.012)
			Gfx.part(r, Gfx.roof_mesh(gw, gh, 0.05), 0xe9dcc0, 0, 0.02, z, {"tex": "plaster"})
			Gfx.part(r, Gfx.box(0.12, snappedf(gh - 0.1, 0.01), 0.06), BEAM, 0, gh * 0.5, z + zs * 0.02)
			Gfx.part(r, Gfx.box(snappedf(gw * 0.52, 0.01), 0.11, 0.06), BEAM, 0, gh * 0.46, z + zs * 0.02)
			var ow := Gfx.part(r, Gfx.cyl(0.2, 0.2, 0.07, 10), BEAM, 0, gh * 0.22, z + zs * 0.03)
			ow.rotation.x = PI / 2
			var og := Gfx.part(r, Gfx.cyl(0.14, 0.14, 0.09, 10), 0xffd37a, 0, gh * 0.22, z + zs * 0.035, {"em": 0xffa53a, "emi": 1.4, "outline": false})
			og.rotation.x = PI / 2
	# lucarnes sur les grands versants
	if not thatch and w >= 3.6 and d >= 3.2 and h >= 1.4:
		for side in [-1.0, 1.0]:
			var dz := snappedf(U.rnd(-d * 0.2, d * 0.2), 0.05)
			var holder := Node3D.new()
			holder.position = Vector3(side * half * 0.5, h * 0.5 - 0.12, dz)
			holder.rotation.y = side * PI / 2
			r.add_child(holder)
			Gfx.part(holder, Gfx.box(0.72, 0.62, 0.8), 0xe9dcc0, 0, 0.2, 0, {"tex": "plaster"})
			Gfx.part(holder, Gfx.box(0.46, 0.4, 0.06), BEAM, 0, 0.22, 0.4)
			Gfx.part(holder, Gfx.box(0.36, 0.3, 0.08), 0xffd37a, 0, 0.22, 0.41, {"em": 0xffa53a, "emi": 1.5, "outline": false})
			Gfx.part(holder, Gfx.roof_mesh(0.98, 0.42, 1.0), c.darkened(0.08), 0, 0.5, 0, o)
	# souche de cheminée en brique sur les toits de chaume
	if thatch and w >= 2.8 and d >= 2.4:
		var cx := half * 0.42
		var ch := snappedf(h * 0.55 + 0.7, 0.01)
		Gfx.part(r, Gfx.box(0.52, ch, 0.52), 0x9c5a42, cx, h * 0.45 + ch * 0.5 - 0.2, -d * 0.22, {"tex": "brick"})
		Gfx.part(r, Gfx.box(0.66, 0.12, 0.66), 0x7c4634, cx, h * 0.45 + ch - 0.16, -d * 0.22, {"tex": "brick"})

## Fenêtre (face +z du parent) : appui, linteau, croisillons, volets.
static func window(n: Node3D, x: float, y: float, z: float, w: float, h: float, shutter: int = 0x3f6f58) -> void:
	Gfx.part(n, Gfx.box(snappedf(w + 0.32, 0.01), 0.07, 0.18), 0xcfc6b4, x, y - h / 2 - 0.11, z + 0.07)
	Gfx.part(n, Gfx.box(snappedf(w + 0.28, 0.01), 0.1, 0.1), BEAM, x, y + h / 2 + 0.11, z + 0.03)
	Gfx.part(n, Gfx.box(0.04, h, 0.03), 0x4a2e18, x, y, z + 0.07, {"outline": false, "cast": false})
	Gfx.part(n, Gfx.box(w, 0.04, 0.03), 0x4a2e18, x, y, z + 0.07, {"outline": false, "cast": false})
	var sw := snappedf(w * 0.42, 0.01)
	for s in [-1.0, 1.0]:
		var sx: float = x + s * (w / 2 + sw / 2 + 0.1)
		Gfx.part(n, Gfx.box(sw, snappedf(h + 0.08, 0.01), 0.05), shutter, sx, y, z + 0.04)
		for q in [-0.25, 0.0, 0.25]:
			Gfx.part(n, Gfx.box(snappedf(sw - 0.05, 0.01), 0.025, 0.02), U.col(shutter).darkened(0.3), sx, y + q * h, z + 0.075, {"outline": false, "cast": false})

## Porte : perron de pierre, linteau, planches, pentures, lanterne.
static func door(n: Node3D, z: float, y: float) -> void:
	Gfx.part(n, Gfx.box(1.35, 0.14, 0.5), 0xb9b2a4, 0, y + 0.03, z + 0.27)
	Gfx.part(n, Gfx.box(1.0, 0.1, 0.3), 0xa39d91, 0, y - 0.08, z + 0.5)
	Gfx.part(n, Gfx.box(1.3, 0.17, 0.16), BEAM, 0, y + 1.5, z + 0.03)
	for px in [-0.2, 0.2]:
		Gfx.part(n, Gfx.box(0.03, 1.3, 0.02), 0x4a2a14, px, y + 0.66, z + 0.07, {"outline": false, "cast": false})
	for hy in [0.3, 1.05]:
		Gfx.part(n, Gfx.box(0.34, 0.06, 0.03), 0x2e2e34, -0.2, y + hy, z + 0.075, {"outline": false, "cast": false})
	Gfx.part(n, Gfx.box(0.05, 0.05, 0.34), 0x2e2e34, 0.72, y + 1.5, z + 0.18, {"outline": false})
	Gfx.part(n, Gfx.box(0.16, 0.22, 0.16), 0, 0.72, y + 1.33, z + 0.32, {"mat": Gfx.glow(Color(2.6, 1.7, 0.6)), "cast": false})
	Gfx.part(n, Gfx.cone(0.14, 0.14, 6), 0x2e2e34, 0.72, y + 1.52, z + 0.32, {"outline": false})

## Passe générale : repère les gros volumes (murs, soubassements, cheminées) et les habille.
static func walls(n: Node3D, id: String) -> void:
	if D.ACCESS.has(id) or ["muraille", "porte", "arene", "camp", "champ", "mandragore", "rucher", "carriere", "mine", "tour"].has(id) or D.DECOR.has(id):
		return
	_scan(n, id)
	for c in n.get_children():
		if c is Node3D and not (c is MeshInstance3D) and c.get_child_count() > 0 and c.has_meta("detail_ok"):
			_scan(c, id)

static func _scan(parent: Node3D, id: String) -> void:
	for c in parent.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is BoxMesh) or mi.rotation != Vector3.ZERO:
			continue
		var s: Vector3 = (mi.mesh as BoxMesh).size
		var p := mi.position
		var m := mi.material_override as StandardMaterial3D
		if m == null:
			continue
		var col := m.albedo_color
		if s.x >= 2.5 and s.y >= 1.6 and s.z >= 1.3:
			if col.v > 0.7 and col.s < 0.4:
				_timber(parent, p, s)
				if Style.painted():
					_stone_base(parent, p, s)
			else:
				_masonry(parent, p, s, col)
			_props(parent, p, s)
		elif s.y <= 0.45 and s.x >= 3.0 and s.z >= 2.5 and p.y < 0.3:
			_footing(parent, p, s)
		elif absf(s.x - s.z) < 0.01 and s.x >= 0.45 and s.x <= 0.95 and s.y >= 1.0 and p.y > 2.0:
			_chimney(parent, p, s, col)

## Colombages sur les pignons latéraux et l'arrière, avec une petite fenêtre de côté.
static func _timber(n: Node3D, p: Vector3, s: Vector3) -> void:
	var y0 := p.y - s.y / 2
	for sx in [-1.0, 1.0]:
		var X: float = p.x + sx * (s.x / 2 + 0.02)
		for yy in [y0 + 0.08, p.y, y0 + s.y - 0.08]:
			Gfx.part(n, Gfx.box(0.1, 0.14, snappedf(s.z + 0.06, 0.01)), BEAM, X, yy, p.z)
		for zz in [p.z - s.z / 2 + 0.08, p.z, p.z + s.z / 2 - 0.08]:
			Gfx.part(n, Gfx.box(0.1, s.y, 0.14), BEAM, X, p.y, zz)
		var pw := s.z / 2 - 0.16
		var ph := s.y / 2 - 0.1
		var ln := snappedf(sqrt(pw * pw + ph * ph), 0.01)
		for zs in [-1.0, 1.0]:
			var b := Gfx.part(n, Gfx.box(0.08, ln, 0.1), BEAM, X, y0 + s.y * 0.25, p.z + zs * s.z * 0.25, {"outline": false})
			b.rotation.x = zs * atan2(pw, ph)
		var holder := Node3D.new()
		holder.position = Vector3(X, y0 + s.y * 0.75, p.z + s.z * 0.25)
		holder.rotation.y = sx * PI / 2
		n.add_child(holder)
		var ww := 0.42
		var wh := minf(0.45, ph - 0.25)
		Gfx.part(holder, Gfx.box(ww + 0.12, snappedf(wh + 0.12, 0.01), 0.06), BEAM, 0, 0, 0.02)
		Gfx.part(holder, Gfx.box(ww, snappedf(wh, 0.01), 0.08), 0xffd37a, 0, 0, 0.03, {"em": 0xffa53a, "emi": 1.6, "outline": false})
		window(holder, 0, 0, 0.02, ww, snappedf(wh, 0.01))
	var Zb := p.z - s.z / 2 - 0.02
	for yy in [y0 + 0.08, p.y, y0 + s.y - 0.08]:
		Gfx.part(n, Gfx.box(snappedf(s.x + 0.06, 0.01), 0.14, 0.1), BEAM, p.x, yy, Zb)
	for xx in [-s.x / 2 + 0.08, -s.x / 6, s.x / 6, s.x / 2 - 0.08]:
		Gfx.part(n, Gfx.box(0.14, s.y, 0.1), BEAM, p.x + xx, p.y, Zb)

## Soubassement de pierre au pied des murs à colombages (ouvert devant la porte), poteaux d'angle.
static func _stone_base(n: Node3D, p: Vector3, s: Vector3) -> void:
	var hh := snappedf(minf(0.6, s.y * 0.3), 0.01)
	var y := p.y - s.y / 2 + hh / 2
	var o := {"tex": "brick"}
	for sx in [-1.0, 1.0]:
		Gfx.part(n, Gfx.box(0.14, hh, snappedf(s.z + 0.2, 0.01)), STONE[0], p.x + sx * (s.x / 2 + 0.04), y, p.z, o)
		if s.x > 2.6:
			var fw := snappedf((s.x - 1.5) / 2, 0.01)
			Gfx.part(n, Gfx.box(fw, hh, 0.14), STONE[1], p.x + sx * (0.75 + fw / 2), y, p.z + s.z / 2 + 0.04, o)
		for zs in [-1.0, 1.0]:
			Gfx.part(n, Gfx.box(0.24, snappedf(s.y + 0.04, 0.01), 0.24), BEAM, p.x + sx * s.x / 2, p.y, p.z + zs * s.z / 2)
	Gfx.part(n, Gfx.box(snappedf(s.x + 0.2, 0.01), hh, 0.14), STONE[2], p.x, y, p.z - s.z / 2 - 0.04, o)

## Assises de maçonnerie (lits horizontaux) et quelques pierres en saillie.
static func _masonry(n: Node3D, p: Vector3, s: Vector3, col: Color) -> void:
	var y := p.y - s.y / 2 + 0.3
	var slab := Gfx.box(snappedf(s.x + 0.04, 0.01), 0.04, snappedf(s.z + 0.04, 0.01))
	while y < p.y + s.y / 2 - 0.1:
		Gfx.part(n, slab, col.darkened(0.28), p.x, y, p.z, {"outline": false, "cast": false})
		y += 0.3
	for i in 14:
		var yy := p.y - s.y / 2 + 0.15 + (randi() % maxi(1, int(s.y / 0.3))) * 0.3
		if yy > p.y + s.y / 2 - 0.15:
			continue
		var f := randi() % 3
		var cc := _v(col, i + 1)
		if f == 0:
			Gfx.part(n, Gfx.box(0.45, 0.22, 0.06), cc, p.x + snappedf(U.rnd(-s.x * 0.4, s.x * 0.4), 0.05), yy, p.z - s.z / 2 - 0.02, {"outline": false})
		else:
			var sx := -1.0 if f == 1 else 1.0
			Gfx.part(n, Gfx.box(0.06, 0.22, 0.45), cc, p.x + sx * (s.x / 2 + 0.02), yy, p.z + snappedf(U.rnd(-s.z * 0.4, s.z * 0.4), 0.05), {"outline": false})

## Soubassement : moellons irréguliers sur le pourtour.
static func _footing(n: Node3D, p: Vector3, s: Vector3) -> void:
	var hh := snappedf(s.y + 0.08, 0.01)
	var i := 0
	for e in 4:
		var along := s.x if e < 2 else s.z
		var cnt := int(along / 0.62)
		for j in cnt:
			i += 1
			if i % 3 == 0:
				continue
			var t := -along / 2 + (j + 0.5) * along / cnt
			var sg := -1.0 if e % 2 == 0 else 1.0
			var ln: float = [0.5, 0.38, 0.44][i % 3]
			if e < 2:
				Gfx.part(n, Gfx.box(ln, hh, 0.12), STONE[i % 3], p.x + t, p.y, p.z + sg * s.z / 2)
			else:
				Gfx.part(n, Gfx.box(0.12, hh, ln), STONE[i % 3], p.x + sg * s.x / 2, p.y, p.z + t)

## Souche de cheminée : lits de briques, couronnement, mitrons.
static func _chimney(n: Node3D, p: Vector3, s: Vector3, col: Color) -> void:
	var top := p.y + s.y / 2
	var slab := Gfx.box(snappedf(s.x + 0.03, 0.01), 0.035, snappedf(s.z + 0.03, 0.01))
	for i in 3:
		Gfx.part(n, slab, col.darkened(0.3), p.x, top - 0.25 - i * 0.25, p.z, {"outline": false, "cast": false})
	Gfx.part(n, Gfx.box(snappedf(s.x + 0.2, 0.01), 0.13, snappedf(s.z + 0.2, 0.01)), col.darkened(0.15), p.x, top + 0.05, p.z)
	for dx in [-0.13, 0.13]:
		Gfx.part(n, Gfx.cyl(0.09, 0.11, 0.3, 8), 0x9a4a30, p.x + dx, top + 0.26, p.z)

## Vie autour du bâtiment : buissons à l'arrière, caisse et sac sur le côté.
static func _props(n: Node3D, p: Vector3, s: Vector3) -> void:
	for sx in [-1.0, 1.0]:
		var b := Gfx.part(n, Gfx.sph(0.42, 10), [0x4f9a3a, 0x3f8a3a][int(sx > 0)], p.x + sx * (s.x / 2 - 0.1), 0.3, p.z - s.z / 2 - 0.15)
		b.scale = Vector3(1.0, 0.8, 0.9)
	Gfx.part(n, Gfx.box(0.36, 0.36, 0.36), 0x9a6a3a, p.x - s.x / 2 - 0.24, 0.18, p.z + 0.2).rotation.y = 0.3
	Gfx.part(n, Gfx.box(0.4, 0.03, 0.03), 0x5a3720, p.x - s.x / 2 - 0.24, 0.37, p.z + 0.2, {"outline": false}).rotation.y = 0.3
	Gfx.part(n, Gfx.sph(0.2, 8), 0xd8c49a, p.x - s.x / 2 - 0.22, 0.24, p.z - 0.3).scale = Vector3(1, 1.25, 1)
	if Style.painted():
		# tonneau cerclé et tas de bûches
		var bx := p.x + s.x / 2 + 0.34
		Gfx.part(n, Gfx.cyl(0.24, 0.24, 0.6, 10), 0x8a5a32, bx, 0.3, p.z + s.z * 0.2, {"tex": "wood"})
		for by in [0.14, 0.46]:
			Gfx.part(n, Gfx.cyl(0.255, 0.255, 0.05, 10), 0x3a3a40, bx, by, p.z + s.z * 0.2, {"outline": false})
		for i in 6:
			var lg := Gfx.part(n, Gfx.cyl(0.09, 0.09, 0.7, 6), [0x8a6238, 0x9a7040][i % 2], bx + 0.02, 0.1 + (i / 3) * 0.17, p.z - s.z * 0.25 + (i % 3) * 0.19 - (i / 3) * 0.09, {"tex": "wood"})
			lg.rotation.z = PI / 2
