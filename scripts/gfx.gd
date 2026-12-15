class_name Gfx
## Matériaux toon avec contour (coque inversée), formes de base et pièces.

static var MC := {}
static var GC := {}
static var outline_mat: StandardMaterial3D

static func outline() -> StandardMaterial3D:
	if outline_mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_FRONT
		m.grow = true
		m.grow_amount = Style.outline_grow()
		m.albedo_color = Style.outline_color()
		outline_mat = m
	return outline_mat

## Matériau toon (mis en cache). o : em (couleur émissive), emi (intensité), op (opacité), outline (bool)
static func mat(color, o: Dictionary = {}) -> StandardMaterial3D:
	var c: Color = color if color is Color else U.col(color)
	var ol: bool = o.get("outline", true)
	var k := "%s|%s|%s|%s|%s|%s%s" % [c.to_html(), o.get("em", -1), o.get("emi", 0), o.get("op", 1), ol, o.get("tex", ""), Style.mat_key()]
	if MC.has(k):
		return MC[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Style.tint(c)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	Style.apply_mat(m)
	if Style.painted() and not o.has("op"):
		Style.paint_mat(m, o.get("tex", Tex.kind_for(m.albedo_color)))
	if o.has("em"):
		m.emission_enabled = true
		m.emission = U.col(o["em"])
		m.emission_energy_multiplier = o.get("emi", 1.0)
	if o.has("op"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = o["op"]
		ol = false
	if ol and Style.outline_on():
		m.next_pass = outline()
	MC[k] = m
	return m

## Matériau lumineux non éclairé (couleurs HDR > 1 pour le bloom).
static func glow(c: Color) -> StandardMaterial3D:
	var k := "glow|" + str(c)
	if MC.has(k):
		return MC[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mx := maxf(1.0, maxf(c.r, maxf(c.g, c.b)))
	var base := Color(c.r / mx, c.g / mx, c.b / mx)
	m.albedo_color = base
	m.emission_enabled = true
	m.emission = base
	m.emission_energy_multiplier = mx
	MC[k] = m
	return m

static func flat_mat(c: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = false
	return m

static func gk(k: String, f: Callable) -> Mesh:
	if not GC.has(k):
		GC[k] = f.call()
	return GC[k]

static func box(w: float, h: float, d: float) -> Mesh:
	return gk("b%s,%s,%s" % [w, h, d], func():
		var m := BoxMesh.new()
		m.size = Vector3(w, h, d)
		return m)

static func sph(r: float, s: int = 16) -> Mesh:
	return gk("s%s,%s" % [r, s], func():
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2
		m.radial_segments = s
		m.rings = maxi(4, int(s * 0.5))
		return m)

static func hemi(r: float, s: int = 16) -> Mesh:
	return gk("h%s,%s" % [r, s], func():
		var m := SphereMesh.new()
		m.radius = r
		m.height = r
		m.is_hemisphere = true
		m.radial_segments = s
		m.rings = maxi(4, int(s * 0.4))
		return m)

static func cyl(t: float, b: float, h: float, s: int = 16) -> Mesh:
	return gk("c%s,%s,%s,%s" % [t, b, h, s], func():
		var m := CylinderMesh.new()
		m.top_radius = t
		m.bottom_radius = b
		m.height = h
		m.radial_segments = s
		m.rings = 0
		return m)

static func cone(r: float, h: float, s: int = 16) -> Mesh:
	return cyl(0.0, r, h, s)

## Prisme triangulaire (toit) : base en y = 0, sommet en y = h.
static func roof_mesh(w: float, h: float, d: float) -> Mesh:
	return gk("r%s,%s,%s" % [w, h, d], func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(-w / 2, 0, d / 2)
		var b := Vector3(w / 2, 0, d / 2)
		var c := Vector3(0, h, d / 2)
		var a2 := Vector3(-w / 2, 0, -d / 2)
		var b2 := Vector3(w / 2, 0, -d / 2)
		var c2 := Vector3(0, h, -d / 2)
		var tris := [[a, c, b], [a2, b2, c2], [a, a2, c2], [a, c2, c], [b, c, c2], [b, c2, b2], [a, b, b2], [a, b2, a2]]
		for t in tris:
			st.add_vertex(t[0])
			st.add_vertex(t[1])
			st.add_vertex(t[2])
		st.generate_normals()
		return st.commit())

## Tube en arc de cercle dans le plan XY (arc de 0 à `arc` radians).
static func arc_mesh(r: float, tube: float, arc: float, seg: int = 18, rs: int = 6) -> Mesh:
	return gk("a%s,%s,%s" % [r, tube, arc], func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := []
		for i in seg + 1:
			var u := arc * i / seg
			var ring := []
			var cen := Vector3(cos(u) * r, sin(u) * r, 0)
			var n1 := cen.normalized()
			for j in rs:
				var v := TAU * j / rs
				ring.append(cen + (n1 * cos(v) + Vector3(0, 0, 1) * sin(v)) * tube)
			pts.append(ring)
		for i in seg:
			for j in rs:
				var p00: Vector3 = pts[i][j]
				var p01: Vector3 = pts[i][(j + 1) % rs]
				var p10: Vector3 = pts[i + 1][j]
				var p11: Vector3 = pts[i + 1][(j + 1) % rs]
				for p in [p00, p01, p10, p10, p01, p11]:
					st.add_vertex(p)
		st.generate_normals()
		return st.commit())

## Sphère bosselée par le bruit (rochers de la grotte).
static func lump_mesh(r: float, ox: float, oz: float) -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2
	sm.radial_segments = 28
	sm.rings = 16
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var n := 1.0 + (U.fbm(p.x * 0.5 + ox, p.z * 0.5 + p.y * 0.4 + oz) - 0.5) * 0.45
		v[i] = p * n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		st.add_vertex(v[i])
	st.generate_normals()
	return st.commit()

## En dessous de cette taille, l'ombre portée d'une pièce ne se voit pas : on ne la dessine pas.
const MIN_CAST := 0.2

## Ajoute une pièce maillée à un parent. o : cast (bool), outline (bool), mat (Material), em, emi, op
static func part(parent: Node3D, mesh: Mesh, color, x: float = 0, y: float = 0, z: float = 0, o: Dictionary = {}) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = o["mat"] if o.has("mat") else mat(color, o)
	m.position = Vector3(x, y, z)
	var cast: bool = o.get("cast", true) and mesh.get_aabb().get_longest_axis_size() >= MIN_CAST
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

static func roof(parent: Node3D, w: float, h: float, d: float, color, x: float, y: float, z: float) -> MeshInstance3D:
	h = snappedf(h * Style.roof_k(), 0.01)
	if Style.painted():
		var own := BLook.roof(parent, w, h, d, x, y, z)
		if own != null:
			return own
	var rc: Color = color if color is Color else U.col(color)
	var o := {}
	if Style.painted():
		var ov: float = Style.pv("over", 1.1)
		w = snappedf(w * ov, 0.01)
		d = snappedf(d * (1.0 + (ov - 1.0) * 0.6), 0.01)
		rc = Style.roof_color(rc)
		o = {"tex": "thatch" if Style.bid == "ferme" or (not BLook.ROOF.has(Style.bid) and Tex.kind_for(rc) == "thatch") else "tile"}
	var r := part(parent, roof_mesh(w, h, d), rc, x, y, z, o)
	if Style.detail():
		BDetail.roof(r, w, h, d, Style.tint(rc), o)
	return r

## Pancarte en bois avec texte (Label3D posé sur une planche).
static func sign_board(parent: Node3D, text: String, w: float, h: float, x: float, y: float, z: float, ry: float = 0.0, bg: String = "#7a4a26") -> Node3D:
	var g := Node3D.new()
	g.position = Vector3(x, y, z)
	g.rotation.y = ry
	parent.add_child(g)
	part(g, box(w + 0.12, h + 0.12, 0.08), 0x3a2314, 0, 0, -0.02)
	part(g, box(w, h, 0.02), Color(bg), 0, 0, 0.025, {"outline": false})
	var l := Label3D.new()
	l.text = text
	l.font = Registre.tit
	l.modulate = Color("#fbe9c4")
	l.outline_modulate = Color("#2a160a")
	l.outline_size = 10
	l.pixel_size = 0.004
	l.font_size = 64
	l.position.z = 0.04
	l.width = w / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	# réduit la taille pour tenir dans la planche
	var fs := 64
	while fs > 12 and Registre.tit.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * l.pixel_size > w * 0.9:
		fs -= 2
	l.font_size = fs
	l.shaded = false
	g.add_child(l)
	return g

static func ring(color: int) -> MeshInstance3D:
	var r := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.5
	t.outer_radius = 0.64
	t.rings = 28
	t.ring_segments = 4
	r.mesh = t
	r.scale = Vector3(1, 0.15, 1)
	var c := U.col(color)
	r.material_override = glow(Color(c.r * 1.6, c.g * 1.6, c.b * 1.6))
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.position.y = 0.04
	r.visible = false
	return r

static func clear_children(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
