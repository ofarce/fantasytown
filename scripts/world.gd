class_name World
extends Node3D
## Le monde : terrain, étang, végétation instanciée, nuages (ombres seules), lucioles, canard.

var clouds: Array = []
var fireflies: Array = []
var duck: Node3D
var grass_mat: ShaderMaterial

const GRASS_SHADER := """
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
uniform float time = 0.0;
void vertex() {
	vec3 ip = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sw = sin(time * 1.7 + ip.x * 0.35 + ip.z * 0.25) * 0.5 + sin(time * 3.1 + ip.x) * 0.2;
	VERTEX.x += sw * VERTEX.y * 0.35;
	VERTEX.z += sw * VERTEX.y * 0.18;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
}
"""

const VCOL_SHADER := """
shader_type spatial;
render_mode diffuse_toon, specular_disabled;
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
}
"""

func build() -> void:
	build_terrain()
	build_flora()
	build_clouds()
	build_fireflies()
	build_duck()

func build_terrain() -> void:
	var S := 400.0
	var N := 220
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cA := U.col(0x7fbf4d)
	var cB := U.col(0x5e9e3a)
	var cC := U.col(0xa7cf5a)
	var dirt := U.col(0xc79a62)
	var dirt2 := U.col(0xa77c4a)
	var rock := U.col(0x8d8b78)
	var cave_c := U.col(0x8a8f63)
	for j in N + 1:
		for i in N + 1:
			var x := -S / 2 + S * i / N
			var z := -S / 2 + S * j / N
			var h := U.height_at(x, z)
			var pd := Vector2(x - U.POND.x, z - U.POND.z).length()
			if pd < 6:
				h -= (1 - pd / 6) * 0.9
			var n := U.fbm(x * 0.09 + 10, z * 0.09)
			var c := cB.lerp(cA, clampf(n * 1.6 - 0.2, 0, 1))
			if U.fbm(x * 0.25, z * 0.25) > 0.68:
				c = c.lerp(cC, 0.6)
			if h > 5:
				c = c.lerp(rock, clampf((h - 5) / 5, 0, 0.8))
			var d := U.on_path(x, z)
			if d < 1.9:
				c = c.lerp(dirt if U.noise(x * 1.3, z * 1.3) > 0.5 else dirt2, clampf((1.9 - d) / 0.6, 0, 1))
			var cd := Vector2(x - U.CAVE_POS.x, z - U.CAVE_POS.z).length()
			if cd < 12:
				c = c.lerp(cave_c, clampf((12 - cd) / 6, 0, 0.6))
			st.set_color(c)
			st.add_vertex(Vector3(x, h, z))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			var b := a + 1
			var c2 := a + N + 1
			var d2 := c2 + 1
			st.add_index(a); st.add_index(b); st.add_index(c2)
			st.add_index(b); st.add_index(d2); st.add_index(c2)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = Style.shader_code(VCOL_SHADER)
	sm.shader = sh
	m.material_override = sm
	add_child(m)
	# sol lointain
	var far := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	far.mesh = pm
	far.material_override = Gfx.mat(0x6ea648, {"outline": false})
	far.position.y = -0.6
	add_child(far)
	# étang
	var water := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 5.3
	wm.bottom_radius = 5.3
	wm.height = 0.02
	wm.radial_segments = 40
	water.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(U.col(0x3aa6d8), 0.88)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.15
	wmat.metallic = 0.1
	wmat.emission_enabled = true
	wmat.emission = U.col(0x0a3a55)
	wmat.emission_energy_multiplier = 0.4
	water.material_override = wmat
	water.position = Vector3(U.POND.x, -0.12, U.POND.z)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 5.0
	tm.outer_radius = 5.4
	tm.rings = 40
	tm.ring_segments = 4
	rim.mesh = tm
	rim.scale = Vector3(1, 0.05, 1)
	rim.material_override = Gfx.flat_mat(U.col(0xcfeeff), 0.6)
	rim.position = Vector3(U.POND.x, -0.08, U.POND.z)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rim)
	for i in 5:
		var a := U.rnd(0, 6.28)
		var r := U.rnd(1, 4)
		var p := Gfx.part(self, Gfx.cyl(0.45, 0.45, 0.05, 10), 0x4f9a3a, U.POND.x + cos(a) * r, -0.08, U.POND.z + sin(a) * r, {"outline": false})
		p.rotation.y = a

func build_duck() -> void:
	duck = Node3D.new()
	Gfx.part(duck, Gfx.sph(0.3, 12), 0xffd23a, 0, 0.12, 0).scale = Vector3(1.2, 0.8, 1)
	Gfx.part(duck, Gfx.sph(0.18, 12), 0xffd23a, 0.25, 0.42, 0)
	Gfx.part(duck, Gfx.cone(0.08, 0.2, 8), 0xff8a1e, 0.45, 0.4, 0, {"outline": false}).rotation.z = -PI / 2
	Gfx.part(duck, Gfx.sph(0.035, 6), 0x111111, 0.33, 0.48, 0.1, {"outline": false, "cast": false})
	Gfx.part(duck, Gfx.sph(0.035, 6), 0x111111, 0.33, 0.48, -0.1, {"outline": false, "cast": false})
	add_child(duck)

## list : tableau de dictionnaires {p, s (Vector3), r (Vector3 rotation), c (Color)}
func instanced(mesh: Mesh, material: Material, list: Array, outline: bool = true, shadow: bool = true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Style.fix_mesh(mesh)
	mm.instance_count = list.size()
	for i in list.size():
		var it: Dictionary = list[i]
		var r: Vector3 = it.get("r", Vector3.ZERO)
		var b := Basis.from_euler(r).scaled(it.get("s", Vector3.ONE))
		mm.set_instance_transform(i, Transform3D(b, it.p))
		mm.set_instance_color(i, it.get("c", Color.WHITE))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if outline and Style.outline_on():
		var ol := MultiMeshInstance3D.new()
		ol.multimesh = mm
		ol.material_override = Gfx.outline()
		ol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ol)
	return mi

func vcol_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	Style.apply_mat(m)
	return m

func build_flora() -> void:
	# herbe
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.075
	blade.height = 0.5
	blade.radial_segments = 3
	blade.rings = 1
	var arr := blade.get_mesh_arrays()
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vv.size():
		vv[i].y += 0.25
	arr[Mesh.ARRAY_VERTEX] = vv
	var bm := ArrayMesh.new()
	bm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	grass_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = Style.shader_code(GRASS_SHADER)
	grass_mat.shader = sh
	var grass := []
	for i in 32000:
		var x := U.rnd(-140, 148)
		var z := U.rnd(-144, 144)
		if U.blocked(x, z, -1) or U.fbm(x * 0.15, z * 0.15) < 0.38:
			continue
		var s := U.rnd(0.6, 1.4)
		grass.append({"p": Vector3(x, U.height_at(x, z) - 0.05, z), "r": Vector3(U.rnd(-0.2, 0.2), U.rnd(0, 6.3), 0), "s": Vector3(s, s * U.rnd(0.7, 1.4), s), "c": U.hsl(U.rnd(0.24, 0.3), U.rnd(0.55, 0.7), U.rnd(0.2, 0.3))})
	if Style.grass():
		instanced(bm, grass_mat, grass, false, false)
	# fleurs
	var fl := []
	for i in 2600:
		var x := U.rnd(-124, 128)
		var z := U.rnd(-124, 124)
		if U.blocked(x, z):
			continue
		fl.append({"p": Vector3(x, U.height_at(x, z) + 0.28, z), "c": U.col(U.pick([0xff6b6b, 0xffd447, 0xffffff, 0xb48cff, 0xff9ad5]))})
	instanced(Gfx.sph(0.11, 6), vcol_mat(), fl, false, false)
	# arbres
	var trunks := []
	var crowns := []
	var pines := []
	for i in 3000:
		if trunks.size() + pines.size() >= 800:
			break
		var a := U.rnd(0, 6.28)
		var r := U.rnd(60, 170)
		var x := 2 + cos(a) * r
		var z := sin(a) * r
		if U.blocked(x, z, 1):
			continue
		var y := U.height_at(x, z)
		var s := U.rnd(0.8, 1.5)
		if randf() < 0.45:
			pines.append({"p": Vector3(x, y, z), "s": Vector3(s, s * U.rnd(0.9, 1.3), s), "r": Vector3(0, U.rnd(0, 6), 0), "c": U.hsl(U.rnd(0.3, 0.36), 0.45, U.rnd(0.25, 0.33))})
			continue
		trunks.append({"p": Vector3(x, y + 0.9 * s, z), "s": Vector3(s, s, s), "c": U.col(0x7a5030)})
		crowns.append({"p": Vector3(x, y + 2.5 * s, z), "s": Vector3(s * U.rnd(0.9, 1.2), s * U.rnd(0.85, 1.1), s * U.rnd(0.9, 1.2)), "r": Vector3(0, U.rnd(0, 6), 0), "c": U.hsl(U.rnd(0.24, 0.32), U.rnd(0.45, 0.6), U.rnd(0.36, 0.46))})
	instanced(Gfx.cyl(0.22, 0.32, 1.8, 8), vcol_mat(), trunks)
	var crown := SphereMesh.new()
	crown.radius = 1.35
	crown.height = 2.7
	crown.radial_segments = 10
	crown.rings = 6
	instanced(crown, vcol_mat(), crowns)
	var pine := CylinderMesh.new()
	pine.top_radius = 0
	pine.bottom_radius = 1.2
	pine.height = 3.8
	pine.radial_segments = 7
	pine.rings = 1
	var parr := pine.get_mesh_arrays()
	var pv: PackedVector3Array = parr[Mesh.ARRAY_VERTEX]
	for i in pv.size():
		pv[i].y += 2.3
	parr[Mesh.ARRAY_VERTEX] = pv
	var pmesh := ArrayMesh.new()
	pmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parr)
	instanced(pmesh, vcol_mat(), pines)
	# rochers
	var rocks := []
	for i in 320:
		var a := U.rnd(0, 6.28)
		var r := U.rnd(20, 150)
		var x := 2 + cos(a) * r
		var z := sin(a) * r
		if U.blocked(x, z) or (r < 58 and randf() < 0.7):
			continue
		var s := U.rnd(0.3, 1.1)
		rocks.append({"p": Vector3(x, U.height_at(x, z) + 0.1, z), "s": Vector3(s * U.rnd(1, 1.6), s, s), "r": Vector3(0, U.rnd(0, 6), 0), "c": U.hsl(0.1, 0.06, U.rnd(0.5, 0.65))})
	var rock := SphereMesh.new()
	rock.radius = 0.8
	rock.height = 1.6
	rock.radial_segments = 6
	rock.rings = 3
	instanced(rock, vcol_mat(), rocks)
	# clôtures le long du chemin d'arrivée
	var t := 0.1
	while t < 0.95:
		var p := U.SPAWN.lerp(U.ROAD_W, t)
		for s in [-1, 1]:
			var q: Vector3 = p + Vector3(-0.6 * s, 0, -0.8 * s) * 2.6
			Gfx.part(self, Gfx.box(0.16, 0.9, 0.16), 0x8a5a32, q.x, U.height_at(q.x, q.z) + 0.45, q.z)
		t += 0.09

func build_clouds() -> void:
	for i in 26:
		var g := Node3D.new()
		for j in 6:
			var m := MeshInstance3D.new()
			m.mesh = Gfx.sph(snappedf(U.rnd(2, 3.6), 0.2), 10)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			m.position = Vector3(U.rnd(-4, 4), U.rnd(-0.6, 0.6), U.rnd(-2, 2))
			g.add_child(m)
		g.position = Vector3(U.rnd(-170, 150), 34, U.rnd(-150, 150))
		add_child(g)
		clouds.append(g)

func build_fireflies() -> void:
	var m := Gfx.glow(Color(2.4, 2.6, 0.8))
	for i in 40:
		var f := MeshInstance3D.new()
		f.mesh = Gfx.sph(0.06, 6)
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := U.rnd(0, 6.28)
		var r := U.rnd(0, 6)
		f.set_meta("c", Vector3(U.POND.x + cos(a) * r, U.rnd(0.4, 1.6), U.POND.z + sin(a) * r))
		f.set_meta("ph", U.rnd(0, 9))
		add_child(f)
		fireflies.append(f)

func step(dt: float, t: float) -> void:
	grass_mat.set_shader_parameter("time", t)
	for c in clouds:
		c.position.x += dt * 1.6
		if c.position.x > 180:
			c.position.x = -180
	for f in fireflies:
		var c: Vector3 = f.get_meta("c")
		var ph: float = f.get_meta("ph")
		f.position = Vector3(c.x + sin(t * 0.7 + ph) * 1.2, c.y + sin(t * 1.3 + ph) * 0.3, c.z + cos(t * 0.6 + ph) * 1.2)
		f.scale = Vector3.ONE * (0.6 + 0.4 * sin(t * 3 + ph))
	var da := t * 0.25
	duck.position = Vector3(U.POND.x + cos(da) * 3, -0.1 + sin(t * 2) * 0.03, U.POND.z + sin(da) * 3)
	duck.rotation.y = -da
