class_name BLook
## Identité de chaque bâtiment (styles peints) : une couleur de toit fixe et une pièce géante
## visible de loin, pour les reconnaître d'un coup d'œil. Appelé par BMesh.make et Gfx.roof.

## Couleur de toit, aussi utilisée par l'icône de la barre de construction.
const ROOF := {
	"taverne": "#b83a26", "magetour": "#6b3fa8", "auberge": "#33609c", "guilde": "#6e2440", "poste": "#3d6b3a",
	"forgeron": "#43434c", "fonderie": "#6a3a30", "archerie": "#2a7a6c", "bucheron": "#66802e",
	"scierie": "#c08a4a", "ecurie": "#95603a", "fripier": "#c25a86", "comptoir": "#2c8a5c",
	"echoppe": "#57309a", "boutique": "#b8452f", "alambic": "#3c7d9e", "ciergerie": "#dca23a", "brasserie": "#c06a28",
	"mandragore": "#7a4a8a", "balayeur": "#7d8f58", "buvette": "#5a7a3a", "bains": "#3a9aa8", "maison": "#4a7ab0", "entrepot": "#8a6a3a", "ferme": "#e0a040", "camp": "#a8452a",
	"arbaleterie": "#5d6b3a", "forge_benie": "#d8b040", "fourbisseur": "#3a5a9a", "serre": "#4f8a5a", "tonnelier": "#7a4a3a", "funebre": "#4a3a5e",
	"lg_lame": "#2a3a8a", "lg_arba": "#4a5a2a", "lg_druide": "#2a7a7a", "lg_traqueur": "#5a4a6a", "lg_paladin": "#e8c050", "lg_necro": "#2a1a5a", "prison": "#4a4a5a",
}
const GOLD := 0xe8b030
const STEEL := 0xc4c9d2
const WOOD := 0x7a4a26
const NOL := {"outline": false}
## Pièces animables repérées par des métas (Activite) : seulement pour les bâtiments de Activite.ANIM,
## les autres gardent toutes leurs pièces dans la fusion de Bake. Vrai : toutes (planches).
static var tag_anim := false

static func _tag(n: Node3D, key: String, v: Node3D, many := false) -> void:
	if not tag_anim and not Activite.has(Style.bid):
		return
	if many:
		var l: Array = n.get_meta(key, [])
		l.append(v)
		n.set_meta(key, l)
	else:
		n.set_meta(key, v)

static func roof_color(id: String, c: Color) -> Color:
	return Color(ROOF[id]).darkened(U.rnd(0.0, 0.05)) if ROOF.has(id) else c

## Plaque découpée dans le plan XY (contour en unités), extrudée sur `depth`.
static func plate(key: String, pts: Array, depth: float) -> Mesh:
	return Gfx.gk("plate|%s|%s" % [key, depth], func():
		var poly := PackedVector2Array()
		for p in pts:
			poly.append(p if p is Vector2 else Vector2(p[0], p[1]))
		var area := 0.0
		for i in poly.size():
			area += poly[i].cross(poly[(i + 1) % poly.size()])
		if area < 0:
			poly.reverse()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var h := depth / 2
		var idx := Geometry2D.triangulate_polygon(poly)
		for i in range(0, idx.size(), 3):
			var a := poly[idx[i]]
			var b := poly[idx[i + 1]]
			var c := poly[idx[i + 2]]
			if (b - a).cross(c - a) > 0:
				var s := b
				b = c
				c = s
			for q in [a, b, c]:
				st.add_vertex(Vector3(q.x, q.y, h))
			for q in [a, c, b]:
				st.add_vertex(Vector3(q.x, q.y, -h))
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			for q in [Vector3(a.x, a.y, h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h), Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h)]:
				st.add_vertex(q)
		st.generate_normals()
		return st.commit())

## Support tourné vers la caméra par défaut.
static func _stand(n: Node3D, x: float, y: float, z: float, s: float = 1.0, ry: float = PI / 4) -> Node3D:
	var e := Node3D.new()
	e.position = Vector3(x, y, z)
	e.rotation.y = ry
	e.scale = Vector3(s, s, s)
	n.add_child(e)
	# pièce animable quand le bâtiment travaille (planche ActLook)
	_tag(n, "embleme", e)
	return e

static func _flame(n: Node3D, x: float, y: float, z: float, s: float) -> MeshInstance3D:
	var f := Gfx.part(n, Gfx.sph(0.16, 10), 0, x, y, z, {"mat": Gfx.glow(Color(3.0, 1.7, 0.4)), "cast": false})
	f.scale = Vector3(s, s * 1.9, s)
	return f

## Toits refaits. Renvoie null si le bâtiment garde son toit à deux pentes.
static func roof(n: Node3D, w: float, h: float, d: float, x: float, y: float, z: float) -> MeshInstance3D:
	var c := Color(ROOF.get(Style.bid, "#ffffff"))
	match Style.bid:
		"echoppe":
			# chapeau de sorcier : large bord, cône cabossé, pointe repliée
			var o := {"tex": "tile"}
			var r := Gfx.part(n, Gfx.cyl(1.75, 2.25, 0.3, 14), c.darkened(0.12), x, y + 0.1, z, o)
			Gfx.part(r, Gfx.cyl(1.0, 1.6, 1.3, 14), c, 0, 0.75, 0, o)
			Gfx.part(r, Gfx.cyl(1.5, 1.64, 0.3, 14), GOLD, 0, 0.3, 0)
			Gfx.part(r, Gfx.cyl(0.5, 1.02, 1.2, 12), c, 0.12, 1.9, 0, o).rotation.z = -0.16
			Gfx.part(r, Gfx.cyl(0.0, 0.52, 1.2, 10), c.lightened(0.05), 0.62, 2.72, 0, o).rotation.z = -0.85
			return r
		"comptoir":
			# halle de marché : toile rayée à lambrequin
			h *= 1.15
			var half := w * 0.5 + 0.1
			var L := snappedf(sqrt(half * half + h * h), 0.01)
			var a := atan2(h, half)
			var r := Gfx.part(n, Gfx.box(0.16, 0.16, snappedf(d + 0.4, 0.01)), WOOD, x, y + h, z)
			var k := 7
			var sw := snappedf((d + 0.3) / k, 0.01)
			for i in k:
				var col := c if i % 2 == 0 else Color("#f4e8cc")
				var zz := -(d + 0.3) / 2 + (i + 0.5) * sw
				for side in [-1.0, 1.0]:
					Gfx.part(r, Gfx.box(L, 0.08, sw), col, side * half * 0.5, -h * 0.5, zz, {"tex": "plaster"}).rotation.z = -side * a
					Gfx.part(r, Gfx.cyl(sw / 2, sw / 2, 0.06, 10), col, side * (half + 0.02), -h - 0.02, zz, {"tex": "plaster"}).rotation.z = PI / 2
			return r
	return null

static func dress(n: Node3D, id: String) -> void:
	if not Style.painted():
		return
	var P := Gfx.part
	var box := Gfx.box
	var cyl := Gfx.cyl
	var sph := Gfx.sph
	match id:
		"taverne":
			# chope géante qui déborde de mousse
			var e := _stand(n, 0, 5.05, -1.5, 1.15)
			P.call(e, cyl.call(0.62, 0.56, 1.25, 14), 0xd88a28, 0, 0.62, 0, {"tex": "wood"})
			for y in [0.2, 0.95]:
				P.call(e, cyl.call(0.65, 0.64, 0.12, 14), 0x4a4a52, 0, y, 0)
			P.call(e, Gfx.arc_mesh(0.36, 0.1, PI, 12), 0x8a5428, 0.6, 0.6, 0).rotation.z = -PI / 2
			for q in [[0, 1.32, 0, 0.5], [0.36, 1.28, 0.2, 0.32], [-0.36, 1.3, 0.18, 0.34], [0.05, 1.28, 0.42, 0.3], [-0.1, 1.28, -0.38, 0.32], [-0.5, 1.05, 0.36, 0.17]]:
				P.call(e, sph.call(q[3], 12), 0xfff8e8, q[0], q[1], q[2], {"tex": "plaster"})
		"auberge":
			# croissant de lune doré et « Z » de ronfleur
			var e := _stand(n, 0, 5.7, 0, 1.2)
			P.call(e, cyl.call(0.06, 0.08, 0.6, 6), 0x3a2a1a, 0, 0.2, 0)
			var pts := []
			for i in 17:
				var a := deg_to_rad(50 + i * 260.0 / 16)
				pts.append(Vector2(cos(a), sin(a)) * 0.95)
			for i in 15:
				var a := deg_to_rad(302 - i * 244.0 / 14)
				pts.append(Vector2(0.34 + cos(a) * 0.74, sin(a) * 0.74))
			P.call(e, plate("lune", pts, 0.28), 0xf6cf5a, 0, 1.3, 0, {"em": 0xffc040, "emi": 0.5, "tex": "plaster"})
			var zp := [[-0.5, 0.5], [0.5, 0.5], [0.5, 0.28], [-0.12, -0.28], [0.5, -0.28], [0.5, -0.5], [-0.5, -0.5], [-0.5, -0.28], [0.12, 0.28], [-0.5, 0.28]]
			for q in [[0.62, 1.35, 0.36], [1.02, 1.85, 0.52]]:
				P.call(e, plate("z", zp, 0.3), 0xeaf2ff, q[0], q[1], 0, {"tex": "plaster"}).scale = Vector3(q[2], q[2], q[2])
		"guilde":
			# tourelle d'angle, longues bannières et dé à vingt faces
			P.call(n, cyl.call(0.78, 0.86, 6.0, 12), 0xb0a898, 1.35, 3.0, -1.25, {"tex": "brick"})
			P.call(n, cyl.call(0.98, 0.8, 0.4, 12), 0x8f877c, 1.35, 6.1, -1.25, {"tex": "brick"})
			P.call(n, Gfx.cone(1.2, 2.2, 12), Color(ROOF.guilde), 1.35, 7.4, -1.25, {"tex": "tile"})
			P.call(n, sph.call(0.14, 8), GOLD, 1.35, 8.55, -1.25)
			P.call(n, box.call(0.1, 0.7, 0.3), 0x2a1a10, 2.15, 4.9, -1.25, NOL)
			for z in [-0.35, 0.75]:
				P.call(n, box.call(0.06, 2.2, 0.7), 0x8e2a4a, 1.78, 2.3, z, {"tex": "plaster"})
				P.call(n, box.call(0.08, 0.12, 0.84), GOLD, 1.8, 3.42, z)
				P.call(n, sph.call(0.17, 8), GOLD, 1.82, 2.5, z).scale = Vector3(0.4, 1, 1)
			var e := _stand(n, -0.1, 6.35, 0.5, 1.0)
			P.call(e, cyl.call(0.3, 0.45, 0.35, 8), GOLD, 0, 0.1, 0)
			var die := P.call(e, _icosa(0.82), 0xc8342c, 0, 0.95, 0, {"tex": "plaster"}) as MeshInstance3D
			die.rotation = Vector3(0.36, 0, 0)
			var l := Label3D.new()
			l.text = "20"
			l.font = Registre.tit
			l.font_size = 80
			l.pixel_size = 0.0055
			l.modulate = Color("#fff3d0")
			l.outline_modulate = Color("#4a1008")
			l.outline_size = 14
			l.position = Vector3(0, 1.36, 0.8)
			e.add_child(l)
		"poste":
			# grand écu et lances croisées
			var e := _stand(n, 0, 4.0, 0, 1.1)
			for s in [-1.0, 1.0]:
				var sp := Node3D.new()
				sp.position = Vector3(0, 0.8, -0.14)
				sp.rotation.z = s * 0.6
				e.add_child(sp)
				P.call(sp, cyl.call(0.05, 0.05, 2.7, 6), WOOD, 0, 0.1, 0)
				P.call(sp, Gfx.cone(0.15, 0.5, 4), STEEL, 0, 1.65, 0)
			var sh := [[-0.75, 0.8], [0, 0.95], [0.75, 0.8], [0.72, 0.05], [0.45, -0.5], [0, -0.9], [-0.45, -0.5], [-0.72, 0.05]]
			P.call(e, plate("ecu", sh, 0.16), STEEL, 0, 0.85, 0).scale = Vector3(1.13, 1.13, 1)
			P.call(e, plate("ecu", sh, 0.16), 0x2e7a3e, 0, 0.85, 0.06, {"tex": "plaster"})
			P.call(e, box.call(0.24, 1.5, 0.1), 0xf4e8cc, 0, 0.9, 0.13, {"tex": "plaster"})
			P.call(e, box.call(1.3, 0.24, 0.1), 0xf4e8cc, 0, 1.05, 0.13, {"tex": "plaster"})
		"prison":
			# grosse clé de geôlier dorée
			var e := _stand(n, 0.2, 4.15, -0.7, 1.1)
			P.call(e, Gfx.arc_mesh(0.32, 0.09, TAU, 16, 6), GOLD, 0, 1.25, 0)
			P.call(e, cyl.call(0.08, 0.08, 1.2, 8), GOLD, 0, 0.35, 0)
			P.call(e, box.call(0.36, 0.14, 0.1), GOLD, 0.18, -0.12, 0)
			P.call(e, box.call(0.26, 0.12, 0.1), GOLD, 0.13, 0.1, 0)
			P.call(e, cyl.call(0.13, 0.13, 0.08, 10), 0xb88a20, 0, 0.93, 0)
		"forgeron":
			# enclume géante et marteau
			var e := _stand(n, -0.1, 3.95, -0.2, 1.25)
			var an := [[-1.15, 0.98], [-0.6, 0.6], [-0.28, 0.55], [-0.25, 0.3], [-0.6, 0.12], [-0.6, -0.1], [0.6, -0.1], [0.6, 0.12], [0.25, 0.3], [0.28, 0.55], [0.75, 0.62], [0.75, 1.0]]
			P.call(e, plate("enclume", an, 0.62), 0xa4aab8, 0, 0.15, 0, {"tex": "plaster"})
			P.call(e, box.call(0.7, 0.07, 0.5), 0, 0.15, 1.18, 0, {"mat": Gfx.glow(Color(3.0, 1.1, 0.15)), "cast": false})
			var m := Node3D.new()
			m.position = Vector3(0.3, 1.35, 0)
			m.rotation.z = -0.75
			e.add_child(m)
			P.call(m, cyl.call(0.07, 0.07, 1.3, 8), WOOD, 0, 0.75, 0)
			P.call(m, box.call(0.75, 0.4, 0.42), 0x8a8f9a, 0, 1.35, 0, {"tex": "plaster"})
			_tag(n, "marteau", m)
		"fonderie":
			# deux hautes cheminées cerclées et lingots rougeoyants
			for q in [[-0.2, -1.1, 4.9, 0.42], [1.05, -0.9, 5.6, 0.5]]:
				P.call(n, cyl.call(q[3], q[3] + 0.2, q[2], 12), 0x98492f, q[0], q[2] / 2, q[1], {"tex": "brick"})
				for k in 2:
					P.call(n, cyl.call(q[3] + 0.05, q[3] + 0.07, 0.3, 12), 0xf0e2c4, q[0], q[2] - 0.75 - k * 0.65, q[1], {"tex": "plaster"})
				P.call(n, cyl.call(q[3] + 0.14, q[3] + 0.1, 0.25, 12), 0x4a3430, q[0], q[2], q[1])
				P.call(n, cyl.call(q[3] - 0.04, q[3] - 0.04, 0.05, 12), 0, q[0], q[2] + 0.12, q[1], {"mat": Gfx.glow(Color(2.8, 1.0, 0.15)), "cast": false})
			var ing := [[-0.52, 0], [0.52, 0], [0.36, 0.42], [-0.36, 0.42]]
			var e := _stand(n, -0.35, 3.75, 0.9, 1.0)
			for q in [[-0.56, 0.0], [0.56, 0.0], [0.0, 0.44]]:
				P.call(e, plate("lingot", ing, 0.8), 0xffa040, q[0], q[1], 0, {"em": 0xff5a10, "emi": 0.9, "tex": "plaster"})
		"archerie":
			# cible géante percée d'une flèche
			var e := _stand(n, 0, 4.0, -0.1, 1.0)
			e.rotation.x = -0.12
			var rings := [[1.15, 0xf6ecd4], [0.88, 0xc8362a], [0.6, 0xf6ecd4], [0.32, 0xc8362a]]
			P.call(e, cyl.call(1.25, 1.25, 0.22, 24), WOOD, 0, 1.05, -0.1).rotation.x = PI / 2
			for i in 4:
				P.call(e, cyl.call(rings[i][0], rings[i][0], 0.1, 24), rings[i][1], 0, 1.05, 0.03 + i * 0.035, {"tex": "plaster"}).rotation.x = PI / 2
			var ar := Node3D.new()
			ar.position = Vector3(0.05, 1.1, 0.1)
			ar.rotation = Vector3(-0.35, 0.75, 0)
			e.add_child(ar)
			_tag(n, "fleche", ar)
			P.call(ar, cyl.call(0.055, 0.055, 1.7, 6), 0xb8824a, 0, 0, 0.8).rotation.x = PI / 2
			for k in 3:
				var f := P.call(ar, box.call(0.04, 0.42, 0.5), 0x2a9a80, 0, 0, 1.5) as MeshInstance3D
				f.rotation.z = k * TAU / 6
		"bucheron":
			# cognée géante plantée dans le faîtage
			var e := _stand(n, -0.1, 3.9, -0.4, 1.2)
			e.rotation.z = -0.5
			P.call(e, cyl.call(0.1, 0.13, 2.6, 8), 0xa8703a, 0, 1.45, 0)
			P.call(e, plate("cognee", [[-0.2, 0.28], [0.22, 0.3], [0.85, 0.66], [1.02, 0.05], [0.85, -0.6], [0.22, -0.28], [-0.2, -0.26], [-0.42, 0]], 0.24), 0xa8aebc, -0.02, 0.5, 0, {"tex": "plaster"})
			P.call(e, plate("fil", [[0.85, 0.66], [1.02, 0.05], [0.85, -0.6], [0.7, -0.5], [0.82, 0.05], [0.7, 0.56]], 0.27), 0xeef2f8, -0.02, 0.5, 0, {"tex": "plaster"})
		"scierie":
			# lame circulaire géante qui fend le toit
			var pts := []
			for i in 18:
				var a := i * TAU / 18
				pts.append(Vector2(cos(a), sin(a)) * 1.2)
				pts.append(Vector2(cos(a + 0.1), sin(a + 0.1)) * 1.5)
			var e := _stand(n, 0, 4.1, 0, 1.1)
			P.call(e, plate("lame", pts, 0.12), 0xccd2dc, 0, 0.35, 0, {"tex": "plaster"})
			P.call(e, cyl.call(0.42, 0.42, 0.2, 14), 0xc8442f, 0, 0.35, 0).rotation.x = PI / 2
			P.call(e, cyl.call(0.14, 0.14, 0.28, 8), 0x3a3a40, 0, 0.35, 0).rotation.x = PI / 2
		"ecurie":
			# tête de cheval
			var e := _stand(n, 0, 2.85, 0, 1.0)
			var hd := [[-0.55, -0.1], [-0.6, 0.6], [-0.35, 1.25], [0.0, 1.62], [0.06, 1.95], [0.22, 1.68], [0.5, 1.45], [1.08, 0.92], [1.1, 0.68], [0.9, 0.55], [0.5, 0.78], [0.3, 0.6], [0.5, -0.1]]
			P.call(e, plate("cheval", hd, 0.42), 0xf0e4d0, 0, 0, 0, {"tex": "plaster"})
			P.call(e, plate("criniere", [[-0.6, -0.1], [-0.82, 0.3], [-0.72, 0.5], [-0.82, 0.8], [-0.62, 0.95], [-0.62, 1.25], [-0.36, 1.35], [-0.28, 1.65], [0.02, 1.72], [-0.12, 1.4], [-0.35, 0.9], [-0.42, 0.4], [-0.38, -0.1]], 0.5), 0x4a2a16, 0, 0, 0, {"tex": "plaster"})
			P.call(e, sph.call(0.08, 8), 0x1a1008, 0.36, 1.22, 0.2, NOL)
			P.call(e, box.call(0.09, 0.46, 0.46), 0xb83a26, 0.72, 0.92, 0, {"tex": "plaster"}).rotation.z = 0.7
			P.call(e, sph.call(0.05, 6), 0x3a2010, 1.0, 0.84, 0.2, NOL)
		"fripier":
			# pantalon géant pendu à sa corde
			var e := _stand(n, 0, 4.6, -0.4, 1.05)
			for x in [-1.15, 1.15]:
				P.call(e, cyl.call(0.07, 0.08, 2.4, 6), WOOD, x, 1.1, 0)
				P.call(e, sph.call(0.12, 8), GOLD, x, 2.32, 0)
			P.call(e, box.call(2.3, 0.05, 0.05), 0xe8e0d0, 0, 2.15, 0, NOL)
			P.call(e, plate("culotte", [[-0.55, 2.12], [0.55, 2.12], [0.78, 0.3], [0.22, 0.3], [0.0, 1.35], [-0.22, 0.3], [-0.78, 0.3]], 0.26), 0x3f6ec0, 0, 0, 0, {"tex": "plaster"})
			P.call(e, box.call(1.14, 0.2, 0.32), 0x6a3a1e, 0, 2.02, 0)
			P.call(e, box.call(0.24, 0.24, 0.36), GOLD, 0, 2.02, 0)
			P.call(e, box.call(0.32, 0.32, 0.3), 0xf2c84a, 0.42, 0.85, 0, {"tex": "plaster"}).rotation.z = 0.2
			P.call(e, box.call(0.28, 0.28, 0.3), 0xd8506a, -0.42, 1.25, 0, {"tex": "plaster"}).rotation.z = -0.3
			for x in [-0.4, 0.4]:
				P.call(e, box.call(0.1, 0.34, 0.36), 0xd8b880, x, 2.2, 0)
		"comptoir":
			# pièce d'or géante
			var e := _stand(n, 0, 4.4, 0, 1.0)
			P.call(e, cyl.call(0.95, 0.95, 0.26, 24), GOLD, 0, 1.0, 0, {"em": 0xb07a00, "emi": 0.35, "tex": "plaster"}).rotation.x = PI / 2
			P.call(e, cyl.call(0.74, 0.74, 0.3, 24), 0xffd45a, 0, 1.0, 0, {"em": 0xb07a00, "emi": 0.4, "tex": "plaster"}).rotation.x = PI / 2
			var cr := [[-0.46, -0.32], [0.46, -0.32], [0.56, 0.36], [0.24, 0.06], [0.0, 0.46], [-0.24, 0.06], [-0.56, 0.36]]
			P.call(e, plate("couronne", cr, 0.4), 0xb87a18, 0, 0.98, 0, {"tex": "plaster"})
		"echoppe":
			# boucle et étoiles du chapeau
			for q in [[1.35, 2.75, 0.95, 0.5], [0.35, 3.55, 0.85, 0.34], [1.15, 3.5, -0.35, 0.3]]:
				var st := P.call(n, plate("etoile", _star(), 0.2), 0xffe070, q[0], q[1], q[2], {"em": 0xffc040, "emi": 0.9, "tex": "plaster"}) as MeshInstance3D
				st.scale = Vector3(q[3], q[3], 0.8)
				st.rotation = Vector3(-0.3, PI / 4, 0)
				_tag(n, "etoiles", st, true)
		"alambic":
			# fiole géante sur le toit, serpentin de cuivre
			var e := _stand(n, 0.2, 4.35, -0.6, 1.15)
			P.call(e, cyl.call(0.62, 0.75, 0.3, 14), 0xb8703a, 0, 0.1, 0)
			P.call(e, sph.call(0.82, 18), 0, 0, 0.9, 0, {"mat": Gfx.glow(Color(1.05, 0.5, 2.1)), "cast": true})
			P.call(e, sph.call(0.14, 8), 0, -0.34, 1.25, 0.6, {"mat": Gfx.glow(Color(2.2, 1.9, 2.6)), "cast": false})
			P.call(e, cyl.call(0.24, 0.3, 0.75, 12), 0xcfe4ee, 0, 1.95, 0, {"tex": "plaster"})
			P.call(e, cyl.call(0.33, 0.33, 0.12, 12), 0xcfe4ee, 0, 2.3, 0, {"tex": "plaster"})
			P.call(e, cyl.call(0.22, 0.18, 0.35, 10), 0xa8703a, 0, 2.5, 0)
			for i in 3:
				P.call(e, Gfx.arc_mesh(0.86, 0.06, TAU, 20), 0xd88a4a, 0, 0.5 + i * 0.36, 0).rotation.x = PI / 2 + 0.12
		"ciergerie":
			# trois cierges géants en guise de tourelles
			for q in [[-0.75, -0.6, 2.0, 0.34], [0.1, -0.6, 2.9, 0.42], [0.95, -0.6, 1.6, 0.32]]:
				var y0: float = 3.4
				P.call(n, cyl.call(q[3], q[3] + 0.04, q[2], 12), 0xfbf0d4, q[0], y0 + q[2] / 2, q[1], {"tex": "plaster"})
				P.call(n, cyl.call(q[3] + 0.07, q[3] + 0.02, 0.22, 12), 0xfff8e6, q[0], y0 + q[2], q[1], {"tex": "plaster"})
				for k in 3:
					var a := 0.2 + k * 0.8
					P.call(n, sph.call(0.12, 8), 0xfff8e6, q[0] + cos(a) * q[3], y0 + q[2] - 0.2 - k * 0.1, q[1] + sin(a) * q[3], {"tex": "plaster"}).scale.y = 2.6
				_tag(n, "flammes", _flame(n, q[0], y0 + q[2] + 0.42, q[1], 1.5), true)
		"rucher":
			# ruche géante et son abeille
			for i in 6:
				var r: float = [1.0, 1.08, 1.02, 0.86, 0.62, 0.32][i]
				P.call(n, cyl.call(r * 0.94, r, 0.44, 14), 0xe8b840 if i % 2 == 0 else 0xcf962c, 0, 0.35 + i * 0.42, -0.95, {"tex": "thatch"})
			P.call(n, sph.call(0.3, 10), 0x2a1a10, 0.5, 0.75, -0.18, NOL).scale = Vector3(1, 1, 0.6)
			var e := _stand(n, 0.5, 3.35, -0.5, 1.15)
			for i in 4:
				P.call(e, sph.call([0.26, 0.34, 0.34, 0.24][i], 12), 0xffc830 if i % 2 == 0 else 0x2a1a10, -0.45 + i * 0.28, 0, 0, {"tex": "plaster"})
			for s in [-1.0, 1.0]:
				var wg := P.call(e, sph.call(0.36, 10), 0xf4fbff, 0.0, 0.42, s * 0.24, {"tex": "plaster"}) as MeshInstance3D
				wg.scale = Vector3(0.7, 1.1, 0.2)
				wg.rotation.x = s * 0.5
			P.call(e, sph.call(0.05, 6), 0xffffff, 0.5, 0.08, 0.2, NOL)
		"mandragore":
			# mandragore géante qui hurle
			var e := _stand(n, 0.85, 0.1, -0.95, 1.15)
			P.call(e, sph.call(0.78, 16), 0xc8925a, 0, 0.95, 0, {"tex": "plaster"}).scale = Vector3(1, 1.2, 0.9)
			for s in [-1.0, 1.0]:
				var arm := P.call(e, cyl.call(0.08, 0.2, 0.95, 8), 0xb8824c, s * 0.9, 1.15, 0, {"tex": "plaster"}) as MeshInstance3D
				arm.rotation.z = -s * 0.9
				P.call(e, sph.call(0.17, 10), 0xfff4dc, s * 0.27, 1.3, 0.6, NOL)
				P.call(e, sph.call(0.09, 8), 0x1a1008, s * 0.27, 1.3, 0.74, NOL)
			P.call(e, sph.call(0.27, 12), 0x4a1010, 0, 0.82, 0.58, NOL).scale = Vector3(0.9, 1.25, 0.6)
			for i in 7:
				var a := i * TAU / 7
				var lf := P.call(e, sph.call(0.3, 10), [0x4f9a3a, 0x3f8232, 0x68b048][i % 3], cos(a) * 0.45, 2.35, sin(a) * 0.45) as MeshInstance3D
				lf.scale = Vector3(0.55, 2.2, 0.35)
				lf.rotation = Vector3(sin(a) * 0.6, 0, -cos(a) * 0.6)
			P.call(e, sph.call(0.2, 10), 0xb84ad0, 0, 2.95, 0, {"tex": "plaster"})
		"brasserie":
			# foudre géant couché sur le toit
			var e := _stand(n, 0.1, 4.45, -0.4, 1.1, PI / 4)
			var br := Node3D.new()
			br.position.y = 0.75
			br.rotation.x = PI / 2
			e.add_child(br)
			_tag(n, "foudre", br)
			P.call(br, cyl.call(0.88, 0.76, 0.7, 16), 0xa8682e, 0, -0.35, 0, {"tex": "wood"})
			P.call(br, cyl.call(0.76, 0.88, 0.7, 16), 0xa8682e, 0, 0.35, 0, {"tex": "wood"})
			for q in [[-0.66, 0.81], [-0.2, 0.89], [0.2, 0.89], [0.66, 0.81]]:
				P.call(br, cyl.call(q[1], q[1], 0.1, 16), 0x4a4a52, 0, q[0], 0)
			P.call(e, cyl.call(0.64, 0.64, 0.06, 16), 0xd8a050, 0, 0.75, 0.71, {"tex": "wood"}).rotation.x = PI / 2
			P.call(e, cyl.call(0.1, 0.1, 0.4, 8), GOLD, 0, 0.42, 0.85).rotation.x = PI / 2
			P.call(e, box.call(0.36, 0.1, 0.1), GOLD, 0, 0.62, 0.95)
			P.call(e, box.call(0.3, 0.4, 1.3), WOOD, -0.6, 0.0, 0)
			P.call(e, box.call(0.3, 0.4, 1.3), WOOD, 0.6, 0.0, 0)
		"ferme":
			# citrouille géante au milieu du potager, coq girouette sur la cabane
			var pk := _stand(n, 0.95, 0, -1.25, 1.0)
			for q in [[0, 0.62, 0, 0.7, 1.0], [0.38, 0.6, 0, 0.5, 0.92], [-0.38, 0.6, 0, 0.5, 0.92], [0, 0.6, 0.36, 0.5, 0.9], [0, 0.6, -0.36, 0.5, 0.9]]:
				P.call(pk, sph.call(q[3], 14), 0xf08a24, q[0], q[1], q[2], {"tex": "plaster"}).scale = Vector3(1, q[4] * 0.85, 1)
			P.call(pk, cyl.call(0.08, 0.12, 0.4, 6), 0x5a7a2a, 0.05, 1.3, 0).rotation.z = -0.3
			P.call(pk, box.call(0.55, 0.05, 0.4), 0x5aa83a, -0.3, 1.2, 0.1, NOL).rotation.z = 0.35
			var e := _stand(n, -1.15, 2.1, -1.3, 0.6)
			P.call(e, cyl.call(0.05, 0.06, 0.7, 6), 0x3a2a1a, 0, 0.25, 0)
			P.call(e, plate("coq", [[-0.95, 1.25], [-0.7, 0.8], [-0.35, 0.5], [0.15, 0.48], [0.45, 0.75], [0.5, 1.15], [0.82, 1.2], [0.52, 1.4], [0.3, 1.5], [0.12, 1.3], [0.02, 1.02], [-0.3, 0.98], [-0.5, 1.5], [-0.85, 1.6]], 0.26), 0xf6ecd8, 0, 0.1, 0, {"tex": "plaster"})
			P.call(e, plate("crete", [[0.12, 1.4], [0.1, 1.75], [0.24, 1.62], [0.34, 1.8], [0.44, 1.62], [0.58, 1.68], [0.52, 1.4], [0.3, 1.48]], 0.3), 0xd03a2a, 0, 0.1, 0, {"tex": "plaster"})
			P.call(e, plate("queue", [[-1.0, 1.2], [-1.2, 1.5], [-0.95, 1.85], [-0.6, 1.8], [-0.42, 1.5], [-0.5, 1.1], [-0.7, 0.85]], 0.2), 0x2e7a5a, 0, 0.1, 0, {"tex": "plaster"})
		"champ":
			# gerbe géante nouée de rouge
			var e := _stand(n, -1.05, 0, -1.05, 1.0)
			P.call(e, cyl.call(0.4, 0.75, 1.3, 12), 0xe0ac3a, 0, 0.65, 0, {"tex": "thatch"})
			P.call(e, cyl.call(0.95, 0.4, 1.1, 12), 0xecc04a, 0, 1.8, 0, {"tex": "thatch"})
			P.call(e, cyl.call(0.47, 0.47, 0.24, 12), 0xc83a2a, 0, 1.28, 0, {"tex": "plaster"})
			for i in 9:
				var a := i * TAU / 9
				var ep := P.call(e, sph.call(0.17, 8), 0xf6d468, cos(a) * 0.85, 2.5, sin(a) * 0.85, {"tex": "thatch"}) as MeshInstance3D
				ep.scale = Vector3(0.8, 2.1, 0.8)
				ep.rotation = Vector3(sin(a) * 0.45, 0, -cos(a) * 0.45)
		"mine":
			# chevalement à grande roue, filons d'or rouge
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var leg := P.call(n, box.call(0.17, 3.6, 0.17), WOOD, sx * 0.62, 2.9, -0.7 + sz * 0.62) as MeshInstance3D
					leg.rotation = Vector3(-sz * 0.13, 0, sx * 0.13)
			for y in [2.6, 3.7]:
				P.call(n, box.call(1.4, 0.13, 1.4), 0x5a3720, 0, y, -0.7)
			P.call(n, box.call(1.2, 0.2, 1.2), 0x5a3720, 0, 4.65, -0.7)
			var e := _stand(n, 0, 5.2, -0.7, 1.0)
			P.call(e, Gfx.arc_mesh(0.8, 0.1, TAU, 22), 0x54565e, 0, 0.3, 0)
			P.call(e, cyl.call(0.16, 0.16, 0.3, 10), 0xc8442f, 0, 0.3, 0).rotation.x = PI / 2
			for k in 3:
				P.call(e, box.call(0.08, 1.5, 0.08), 0x54565e, 0, 0.3, 0).rotation.z = k * PI / 3
			for q in [[1.5, 1.2, -0.1, 0.36], [-1.45, 1.05, -0.1, 0.32], [0.85, 2.0, 0.1, 0.28], [1.75, 0.5, 0.15, 0.3]]:
				var cr := P.call(n, _icosa(q[3]), 0xc8602e, q[0], q[1], q[2], {"em": 0x8a2a08, "emi": 0.4, "tex": "plaster"}) as MeshInstance3D
				cr.scale = Vector3(0.8, 1.4, 0.8)
				cr.rotation = Vector3(0.4, 0.3, q[0] * -0.35)
		"carriere":
			# grue de levage et bloc taillé
			P.call(n, box.call(0.3, 4.6, 0.3), WOOD, -1.3, 2.3, -1.2)
			var e := _stand(n, -1.3, 4.3, -1.2, 1.0, -0.6)
			P.call(e, box.call(3.4, 0.24, 0.24), 0x8a5a32, 1.0, 0.25, 0).rotation.z = 0.12
			var br := P.call(e, box.call(0.16, 1.7, 0.16), WOOD, 0.6, -0.4, 0) as MeshInstance3D
			br.rotation.z = -0.9
			P.call(e, box.call(0.6, 0.6, 0.6), 0x6e6a62, -0.7, 0.0, 0, {"tex": "rock"})
			P.call(e, cyl.call(0.03, 0.03, 1.3, 5), 0x2a1a10, 2.5, -0.25, 0, NOL)
			P.call(e, box.call(0.95, 0.8, 0.95), 0xe8e2d2, 2.5, -1.2, 0, {"tex": "plaster"})
			for k in 2:
				P.call(e, box.call([1.0, 0.1][k], 0.84, [0.1, 1.0][k]), 0x6a4a2a, 2.5, -1.2, 0)
			for q in [[0.1, 0.45, 1.4, 0.9], [1.0, 0.45, 1.45, 0.8], [0.5, 1.2, 1.35, 0.7]]:
				P.call(n, box.call(q[3], 0.7, q[3]), 0xe4decc, q[0] - 0.6, q[1], q[2] - 0.2, {"tex": "plaster"})
		"balayeur":
			# balai géant dressé contre le toit
			var e := _stand(n, 0.1, 3.3, -0.6, 1.1)
			e.rotation.z = 0.22
			P.call(e, cyl.call(0.08, 0.08, 1.9, 8), 0xa8703a, 0, 0.75, 0)
			P.call(e, cyl.call(0.2, 0.24, 0.32, 10), 0xc83a2a, 0, 1.6, 0, {"tex": "plaster"})
			P.call(e, cyl.call(0.78, 0.24, 1.1, 12), 0xecc04a, 0, 2.25, 0, {"tex": "thatch"}).scale.z = 0.5
		"camp":
			# épée d'entraînement géante en bois, plantée près de la cabane
			var e := _stand(n, -0.9, 0.1, -3.4, 1.0, 0.0)
			e.rotation.z = -0.12
			P.call(e, box.call(0.42, 3.2, 0.12), 0xc89a5a, 0, 1.9, 0, {"tex": "wood"})
			P.call(e, box.call(1.3, 0.2, 0.24), 0x7a4a26, 0, 3.55, 0, {"tex": "wood"})
			P.call(e, cyl.call(0.1, 0.1, 0.8, 8), 0x8a2a1a, 0, 4.05, 0, {"tex": "plaster"})
			P.call(e, sph.call(0.17, 10), GOLD, 0, 4.5, 0)
		"temple":
			# auréole au-dessus du dôme
			var au := P.call(n, Gfx.arc_mesh(0.75, 0.09, TAU, 24), 0xffe27a, 0, 5.0, -0.35, {"em": 0xffc040, "emi": 1.2, "tex": "plaster"}) as MeshInstance3D
			au.rotation.x = PI / 2
			_tag(n, "embleme", au)

static func _star() -> Array:
	var pts := []
	for i in 10:
		var a := PI / 2 + i * PI / 5
		pts.append(Vector2(cos(a), sin(a)) * (1.0 if i % 2 == 0 else 0.45))
	return pts

## Dé à vingt faces (facettes nettes).
static func _icosa(r: float) -> Mesh:
	return Gfx.gk("ico%s" % r, func():
		var t := (1.0 + sqrt(5.0)) / 2.0
		var v := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
		var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for q in f:
			for i in [0, 2, 1]:
				st.add_vertex((v[q[i]] as Vector3).normalized() * r)
		st.generate_normals()
		return st.commit())

## Planche de tous les bâtiments, pour les comparer (capture « --catalogue »).
static func catalogue(at: Vector3) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	Gfx.part(G.world, Gfx.box(120, 0.1, 120), Color("#56802e"), at.x, -0.05, at.z, {"tex": "grass"})
	var ids := ["taverne", "auberge", "guilde", "poste", "tour", "ferme", "champ", "brasserie", "comptoir", "fripier", "ecurie", "mine", "fonderie", "forgeron", "bucheron", "scierie", "archerie", "arbaleterie", "forge_benie", "fourbisseur", "serre", "tonnelier", "funebre", "lg_lame", "lg_arba", "lg_druide", "lg_traqueur", "lg_paladin", "lg_necro", "mandragore", "alambic", "echoppe", "rucher", "ciergerie", "temple", "carriere", "balayeur", "entrepot", "prison"]
	for i in ids.size():
		var b := BMesh.make(ids[i])
		var u := float(i % 5) - 2.0
		var w := float(i / 5) - 2.0
		# rangées parallèles à l'écran (caméra iso à 45°)
		b.position = at + Vector3(u * 5.0 + w * 8.0, 0, w * 8.0 - u * 5.0)
		G.world.add_child(b)
		var l := Label3D.new()
		l.text = D.B[ids[i]].name
		l.font = Registre.tit
		l.font_size = 64
		l.pixel_size = 0.009
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.outline_size = 16
		l.position = b.position + Vector3(2.4, 0.2, 2.4)
		G.world.add_child(l)
