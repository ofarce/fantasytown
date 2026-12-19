class_name World
extends Node3D
## Le monde : terrain, étang, végétation instanciée, nuages (ombres seules), lucioles, canard.

var clouds: Array = []
var fireflies: Array = []
var duck: Node3D
var grass_mat: ShaderMaterial
## sol peint (null hors des styles peints) : reçoit la carte des terres fertiles (Fertile)
var ground_mat: ShaderMaterial = null
var fauna: Wildlife

const GRASS_SHADER := """
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
uniform float time = 0.0;
// masque des routes et bâtiments (G.update_road_mask) : r = route, b = bâtiment
uniform sampler2D mask : filter_linear, repeat_disable;
uniform bool has_mask = false;
global uniform float meteo_wind;
varying float crush;
void vertex() {
	vec3 ip = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sw = sin(time * 1.7 + ip.x * 0.35 + ip.z * 0.25) * 0.5 + sin(time * 3.1 + ip.x) * 0.2;
	crush = 0.0;
	if (has_mask) {
		vec4 m = textureLod(mask, (ip.xz + 176.0) / 352.0, 0.0);
		// sous un bâtiment : plus d'herbe ; tout autour et le long des chemins : herbe couchée, piétinée
		float b = smoothstep(0.08, 0.62, m.b);
		crush = max(b, smoothstep(0.15, 0.7, m.r) * 0.55);
		// sous un bâtiment ou au cœur d'une route (blés sauvages, hautes herbes) : plus rien
		if (m.b > 0.62 || m.r > 0.72 || m.a < 0.6) {
			VERTEX = vec3(0.0);
		}
		VERTEX.y *= 1.0 - crush * 0.75;
		sw = mix(sw, 0.9, crush * 0.6);
	}
	sw = sw * (1.0 + meteo_wind * 0.8) + meteo_wind * (1.1 + 0.4 * sin(time * 4.0 + ip.x * 0.6));
	VERTEX.x += sw * VERTEX.y * 0.35;
	VERTEX.z += sw * VERTEX.y * 0.18;
}
void fragment() {
	vec3 c = mix(COLOR.rgb, COLOR.rgb * vec3(1.18, 1.1, 0.72), crush * 0.6);
	ALBEDO = pow(c, vec3(2.2));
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
	fauna = Wildlife.new()
	add_child(fauna)
	fauna.build()

func build_terrain() -> void:
	var S := U.WORLD_R * 2
	var N := U.HN
	U.HGRID = PackedFloat32Array()
	var grid := PackedFloat32Array()
	grid.resize((N + 1) * (N + 1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cA := U.col(0x7fbf4d)
	var cB := U.col(0x5e9e3a)
	var cC := U.col(0xa7cf5a)
	var dirt := U.col(0xc79a62)
	var dirt2 := U.col(0xa77c4a)
	var rock := U.col(0x8d8b78)
	var cave_c := U.col(0x8a8f63)
	var sand := U.col(0xd8c48a)
	for j in N + 1:
		for i in N + 1:
			var x := -S / 2 + S * i / N
			var z := -S / 2 + S * j / N
			var h := U.height_raw(x, z)
			grid[j * (N + 1) + i] = h
			var sd := U.lake_sd(x, z)
			var hh := U.hill_h(x, z)
			var n := U.fbm(x * 0.09 + 10, z * 0.09)
			var c := cB.lerp(cA, clampf(n * 1.6 - 0.2, 0, 1))
			if U.fbm(x * 0.25, z * 0.25) > 0.68:
				c = c.lerp(cC, 0.6)
			if h > 5:
				c = c.lerp(rock, clampf((h - 5) / 5, 0, 0.8))
			if hh > 1.2:
				c = c.lerp(rock, clampf((hh - 1.2) / 3.5, 0, 0.55))
			if sd < 1.6 and not Style.painted():
				c = c.lerp(sand, clampf((1.6 - sd) / 1.4, 0, 0.85))
			if not Style.painted() and U.fert_sd(x, z) < 0:
				c = c.lerp(U.col(0x6a4a26), 0.45)
			var d := U.on_path(x, z)
			var dk := 0.0
			if Style.painted():
				dk = clampf((1.6 - d) / 0.8, 0, 1) if absf(x) < U.TOWN_R + 16 else clampf((4.4 - d) / 3.4, 0, 1)
			elif d < 1.9:
				c = c.lerp(dirt if U.noise(x * 1.3, z * 1.3) > 0.5 else dirt2, clampf((1.9 - d) / 0.6, 0, 1))
			var cd := Vector2(x - U.CAVE_POS.x, z - U.CAVE_POS.z).length()
			if cd < 12:
				c = c.lerp(cave_c, clampf((12 - cd) / 6, 0, 0.6))
			var gc := Style.ground(c)
			if Style.painted():
				gc.a = maxf(maxf(dk, clampf((7.0 - cd) / 5.0, 0, 0.75)), clampf((3.3 - sd) / 3.0, 0, 0.8))
			st.set_color(gc)
			st.add_vertex(Vector3(x, h, z))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			var b := a + 1
			var c2 := a + N + 1
			var d2 := c2 + 1
			st.add_index(a); st.add_index(b); st.add_index(c2)
			st.add_index(b); st.add_index(d2); st.add_index(c2)
	U.HGRID = grid
	st.generate_normals()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = Style.shader_code(VCOL_SHADER)
	sm.shader = sh
	if Style.painted():
		ground_mat = Style.ground_material()
		Fertile.build_mask(ground_mat)
	_ground_chunks(st.commit_to_arrays(), N, ground_mat if ground_mat != null else sm)
	# sol lointain
	var far := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	far.mesh = pm
	far.material_override = Gfx.mat(Style.ground(U.col(0x6ea648)), {"outline": false})
	far.position.y = -0.6
	add_child(far)
	build_lakes()

## Lacs : une nappe d'eau par lac au-dessus du creux du terrain, nénuphars et roseaux.
func build_lakes() -> void:
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(Color("#2f7fa8") if Style.painted() else U.col(0x3aa6d8), 0.88)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.15
	wmat.metallic = 0.1
	wmat.emission_enabled = true
	wmat.emission = U.col(0x0a3a55)
	wmat.emission_energy_multiplier = 0.4
	var reeds := []
	for l in U.LAKES:
		var bb: Rect2 = l.bb
		var water := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = bb.size
		water.mesh = pm
		water.material_override = wmat
		water.position = Vector3(bb.get_center().x, -0.12, bb.get_center().y)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(water)
		var pads := 0
		for t in int(l.r * 14):
			var x := U.rnd(bb.position.x, bb.end.x)
			var z := U.rnd(bb.position.y, bb.end.y)
			var sd := U.lake_sd(x, z)
			if sd < -1.6 and pads < int(l.r) and randf() < 0.3:
				pads += 1
				var p := Gfx.part(self, Gfx.cyl(0.45, 0.45, 0.05, 10), 0x4f9a3a, x, -0.08, z, {"outline": false})
				p.rotation.y = U.rnd(0, 6.28)
				if randf() < 0.3:
					Gfx.part(self, Gfx.sph(0.14, 6), U.pick([0xffffff, 0xff9ad5]), x + 0.1, -0.02, z, {"outline": false})
			elif sd > -0.5 and sd < 0.5 and randf() < 0.5:
				for q in 3:
					var s := U.rnd(0.6, 1.1)
					reeds.append({"p": Vector3(x + U.rnd(-0.3, 0.3), -0.1, z + U.rnd(-0.3, 0.3)), "s": Vector3(s, s * U.rnd(0.8, 1.4), s), "r": Vector3(U.rnd(-0.15, 0.15), 0, U.rnd(-0.15, 0.15)), "c": Style.flora(U.hsl(U.rnd(0.2, 0.27), 0.5, U.rnd(0.3, 0.4)), "crown")})
	var reed := CylinderMesh.new()
	reed.top_radius = 0.0
	reed.bottom_radius = 0.06
	reed.height = 1.3
	reed.radial_segments = 4
	reed.rings = 0
	var arr := reed.get_mesh_arrays()
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vv.size():
		vv[i].y += 0.65
	arr[Mesh.ARRAY_VERTEX] = vv
	var rm := ArrayMesh.new()
	rm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if reeds.size():
		instanced(rm, vcol_mat("leaf"), reeds, false, false)

## Découpe le terrain en dalles : celles qui sont hors champ (caméra ou ombres) ne sont pas dessinées.
func _ground_chunks(src: Array, n: int, mat: Material) -> void:
	const STEP := 22
	var vs: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var cs: PackedColorArray = src[Mesh.ARRAY_COLOR]
	for cj in range(0, n, STEP):
		for ci in range(0, n, STEP):
			var v := PackedVector3Array()
			var nr := PackedVector3Array()
			var c := PackedColorArray()
			var ix := PackedInt32Array()
			var w := mini(STEP, n - ci) + 1
			var h := mini(STEP, n - cj) + 1
			for j in h:
				var a := (cj + j) * (n + 1) + ci
				v.append_array(vs.slice(a, a + w))
				nr.append_array(ns.slice(a, a + w))
				c.append_array(cs.slice(a, a + w))
			for j in h - 1:
				for i in w - 1:
					var a := j * w + i
					ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nr
			arr[Mesh.ARRAY_COLOR] = c
			arr[Mesh.ARRAY_INDEX] = ix
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var m := MeshInstance3D.new()
			m.mesh = mesh
			m.material_override = mat
			add_child(m)

func build_duck() -> void:
	duck = Node3D.new()
	Gfx.part(duck, Gfx.sph(0.3, 12), 0xffd23a, 0, 0.12, 0).scale = Vector3(1.2, 0.8, 1)
	Gfx.part(duck, Gfx.sph(0.18, 12), 0xffd23a, 0.25, 0.42, 0)
	Gfx.part(duck, Gfx.cone(0.08, 0.2, 8), 0xff8a1e, 0.45, 0.4, 0, {"outline": false}).rotation.z = -PI / 2
	Gfx.part(duck, Gfx.sph(0.035, 6), 0x111111, 0.33, 0.48, 0.1, {"outline": false, "cast": false})
	Gfx.part(duck, Gfx.sph(0.035, 6), 0x111111, 0.33, 0.48, -0.1, {"outline": false, "cast": false})
	add_child(duck)

## Côté d'une zone de végétation : chaque zone est un MultiMesh à part, éliminé quand il est hors champ.
const ZONE := 40.0
## Végétation et rochers de la zone constructible, par case de 2 : [multimesh, indice, ancrage xz].
## Une route ou un bâtiment posé dessus les fait disparaître (`clear_flora`).
var flora_at := {}

## list : tableau de dictionnaires {p, s (Vector3), r (Vector3 rotation), c (Color)}
## proxy : maillage simplifié qui porte l'ombre à la place de `mesh` (ombres floues : la silhouette suffit).
func instanced(mesh: Mesh, material: Material, list: Array, outline: bool = true, shadow: bool = true, proxy: Mesh = null) -> void:
	var zones := {}
	for it in list:
		var k := Vector2i(floori(it.p.x / ZONE), floori(it.p.z / ZONE))
		if not zones.has(k):
			zones[k] = []
		zones[k].append(it)
	for k in zones:
		_instanced_zone(mesh, material, zones[k], outline, shadow, proxy)

func _instanced_zone(mesh: Mesh, material: Material, list: Array, outline: bool, shadow: bool, proxy: Mesh = null) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	var sm: MultiMesh = null
	if proxy != null and shadow:
		sm = MultiMesh.new()
		sm.transform_format = MultiMesh.TRANSFORM_3D
		sm.mesh = proxy
		sm.instance_count = list.size()
	for i in list.size():
		var it: Dictionary = list[i]
		var r: Vector3 = it.get("r", Vector3.ZERO)
		var b := Basis.from_euler(r).scaled(it.get("s", Vector3.ONE))
		mm.set_instance_transform(i, Transform3D(b, it.p))
		mm.set_instance_color(i, it.get("c", Color.WHITE))
		if sm != null:
			sm.set_instance_transform(i, Transform3D(b, it.p))
		var a: Vector2 = it.get("a", Vector2(it.p.x, it.p.z))
		if material != grass_mat and maxf(absf(a.x), absf(a.y)) < U.TOWN_R + 4:
			var k := Vector2i(floori(a.x / 2.0), floori(a.y / 2.0))
			if not flora_at.has(k):
				flora_at[k] = []
			flora_at[k].append([mm, i, a])
			if sm != null:
				flora_at[k].append([sm, i, a])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and sm == null else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# qualité « Rapide » : un brin d'herbe sur deux (Quality.apply ; les brins sont semés au hasard)
	if material == grass_mat:
		mi.add_to_group("veg_herbe")
	if sm != null:
		var si := MultiMeshInstance3D.new()
		si.multimesh = sm
		si.material_override = material
		si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(si)
	if outline and Style.outline_on():
		var ol := MultiMeshInstance3D.new()
		ol.multimesh = mm
		ol.material_override = Gfx.outline()
		ol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ol)
		# qualité « Rapide » : pas de contour sur la végétation
		ol.add_to_group("veg_contour")

## Efface arbres, buissons, fleurs et rochers ancrés dans le rectangle (x0, z0)-(x1, z1).
func clear_flora(x0: float, z0: float, x1: float, z1: float) -> void:
	for cx in range(floori(x0 / 2.0), floori(x1 / 2.0) + 1):
		for cz in range(floori(z0 / 2.0), floori(z1 / 2.0) + 1):
			var k := Vector2i(cx, cz)
			if not flora_at.has(k):
				continue
			var keep := []
			for e in flora_at[k]:
				var a: Vector2 = e[2]
				if a.x >= x0 and a.x <= x1 and a.y >= z0 and a.y <= z1:
					var mm: MultiMesh = e[0]
					mm.set_instance_transform(e[1], Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(a.x, -50, a.y)))
				else:
					keep.append(e)
			if keep.is_empty():
				flora_at.erase(k)
			else:
				flora_at[k] = keep

func vcol_mat(kind: String = "paint") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	Style.apply_mat(m)
	if Style.painted():
		Style.paint_mat(m, kind)
	return m

func build_flora() -> void:
	# herbe
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.075
	blade.height = 0.5
	blade.radial_segments = 3
	blade.rings = 0
	blade.cap_top = false
	blade.cap_bottom = false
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
	var gr := U.TOWN_R + 40
	for i in 50000:
		var x := U.rnd(-gr, gr)
		var z := U.rnd(-gr, gr)
		if U.blocked(x, z, -1) or U.fbm(x * 0.15, z * 0.15) < 0.38:
			continue
		var s := U.rnd(0.6, 1.4)
		if Style.painted() and U.on_path(x, z) < (2.5 if absf(x) < U.TOWN_R + 16 else 8.5):
			continue
		var bc = Fertile.blade(x, z, Style.blade(U.hsl(U.rnd(0.24, 0.3), U.rnd(0.55, 0.7), U.rnd(0.2, 0.3))))
		if bc != null:
			grass.append({"p": Vector3(x, U.height_at(x, z) - 0.05, z), "r": Vector3(U.rnd(-0.2, 0.2), U.rnd(0, 6.3), 0), "s": Vector3(s, s * U.rnd(0.7, 1.4), s), "c": bc})
	if Style.grass():
		instanced(bm, grass_mat, grass, false, false)
	Fertile.flora(self, bm)
	# fleurs
	var fl := []
	for i in 4200:
		var x := U.rnd(-U.TOWN_R - 20, U.TOWN_R + 20)
		var z := U.rnd(-U.TOWN_R - 20, U.TOWN_R + 20)
		if U.blocked(x, z) or U.fert_sd(x, z) < 0:
			continue
		fl.append({"p": Vector3(x, U.height_at(x, z) + (0.16 if Style.painted() else 0.28), z), "s": Vector3.ONE * (0.6 if Style.painted() else 1.0), "c": U.col(U.pick([0xff6b6b, 0xffd447, 0xffffff, 0xb48cff, 0xff9ad5]))})
	instanced(Gfx.sph(0.11, 6), vcol_mat(), fl, false, false)
	# arbres
	var trunks := []
	var crowns := []
	var pines := []
	# forêts : autour de la ville, des piémonts jusqu'aux montagnes
	var tr := U.WORLD_R - 30
	for i in 6000:
		if trunks.size() + pines.size() >= 1800:
			break
		var x := U.rnd(-tr, tr)
		var z := U.rnd(-tr, tr)
		if maxf(absf(x), absf(z)) < U.TOWN_R + 2 or U.blocked(x, z, 1):
			continue
		# plus de sapins en altitude, rien sur les cimes rocheuses
		if U.height_at(x, z) > 16 or (U.fbm(x * 0.03 + 5, z * 0.03) < 0.42 and randf() < 0.7):
			continue
		var y := U.height_at(x, z)
		var s := U.rnd(0.8, 1.5)
		if randf() < 0.45 + clampf(y / 14.0, 0, 0.5):
			pines.append({"p": Vector3(x, y, z), "s": Vector3(s, s * U.rnd(0.9, 1.3), s), "r": Vector3(0, U.rnd(0, 6), 0), "c": Style.flora(U.hsl(U.rnd(0.3, 0.36), 0.45, U.rnd(0.25, 0.33)), "pine")})
			continue
		trunks.append({"p": Vector3(x, y + 0.9 * s, z), "s": Vector3(s, s, s), "c": U.col(0x7a5030)})
		if Style.painted():
			var fc := Style.flora(Color.WHITE, "crown")
			for q in 3:
				var qa := U.rnd(0, 6.28)
				var qs := s * U.rnd(0.5, 0.72)
				crowns.append({"a": Vector2(x, z), "p": Vector3(x + cos(qa) * s * 0.85, y + s * U.rnd(1.9, 3.1), z + sin(qa) * s * 0.85), "s": Vector3(qs, qs * 0.9, qs), "r": Vector3(0, U.rnd(0, 6), 0), "c": fc.darkened(U.rnd(-0.08, 0.12)) if q > 0 else fc.lightened(0.1)})
			crowns.append({"p": Vector3(x, y + 2.5 * s, z), "s": Vector3(s, s * 0.95, s), "r": Vector3(0, U.rnd(0, 6), 0), "c": fc})
			continue
		crowns.append({"p": Vector3(x, y + 2.5 * s, z), "s": Vector3(s * U.rnd(0.9, 1.2), s * U.rnd(0.85, 1.1), s * U.rnd(0.9, 1.2)), "r": Vector3(0, U.rnd(0, 6), 0), "c": Style.flora(U.hsl(U.rnd(0.24, 0.32), U.rnd(0.45, 0.6), U.rnd(0.36, 0.46)), "crown")})
	# bosquets et rochers sur les collines de la ville
	var hill_rocks := []
	for c in U.HILLS:
		# couronne de rochers au sommet
		for q in U.rndi(4, 7):
			var a := U.rnd(0, 6.28)
			var d: float = U.rnd(0, c.r * 0.3)
			var x: float = c.c.x + cos(a) * d
			var z: float = c.c.z + sin(a) * d
			var rs := U.rnd(1.4, 3.0)
			hill_rocks.append({"p": Vector3(x, U.height_at(x, z) + rs * 0.25, z), "s": Vector3(rs * U.rnd(0.9, 1.4), rs * U.rnd(1.0, 1.8), rs), "r": Vector3(U.rnd(-0.3, 0.3), U.rnd(0, 6), U.rnd(-0.3, 0.3)), "c": U.hsl(U.rnd(0.07, 0.12), 0.1, U.rnd(0.45, 0.6))})
		for t in int(c.r * 10):
			var x: float = c.c.x + U.rnd(-c.r, c.r)
			var z: float = c.c.z + U.rnd(-c.r, c.r)
			var hh := U.hill_h(x, z)
			if hh < 0.5 or U.lake_sd(x, z) < 2:
				continue
			var y := U.height_at(x, z)
			var s := U.rnd(0.7, 1.25)
			var roll := randf()
			if roll < 0.35:
				pines.append({"p": Vector3(x, y, z), "s": Vector3(s, s * U.rnd(0.9, 1.3), s), "r": Vector3(0, U.rnd(0, 6), 0), "c": Style.flora(U.hsl(U.rnd(0.3, 0.36), 0.45, U.rnd(0.25, 0.33)), "pine")})
			elif roll < 0.55:
				trunks.append({"p": Vector3(x, y + 0.9 * s, z), "s": Vector3(s, s, s), "c": U.col(0x7a5030)})
				crowns.append({"p": Vector3(x, y + 2.5 * s, z), "s": Vector3(s, s * 0.95, s), "r": Vector3(0, U.rnd(0, 6), 0), "c": Style.flora(Color.WHITE, "crown") if Style.painted() else Style.flora(U.hsl(U.rnd(0.24, 0.32), U.rnd(0.45, 0.6), U.rnd(0.36, 0.46)), "crown")})
			elif roll < 0.75:
				var rs := U.rnd(0.5, 1.6)
				hill_rocks.append({"p": Vector3(x, y + rs * 0.2, z), "s": Vector3(rs * U.rnd(1, 1.5), rs * U.rnd(0.7, 1.3), rs), "r": Vector3(U.rnd(-0.3, 0.3), U.rnd(0, 6), 0), "c": U.hsl(U.rnd(0.07, 0.12), 0.1, U.rnd(0.45, 0.6))})
	if Style.lush():
		# buissons et bosquets près de la ville
		for i in 3200:
			var a := U.rnd(0, 6.28)
			var r := U.rnd(14, U.TOWN_R * 1.4)
			var x := 2 + cos(a) * r
			var z := sin(a) * r
			if U.blocked(x, z, 1) or U.fert_sd(x, z) < 1.0 or U.on_path(x, z) < 9.5 or U.fbm(x * 0.07 + 3, z * 0.07) < 0.5:
				continue
			var y := U.height_at(x, z)
			var fc := Style.flora(Color.WHITE, "crown").darkened(0.12)
			if randf() < 0.22:
				var s := U.rnd(0.7, 1.1)
				trunks.append({"p": Vector3(x, y + 0.9 * s, z), "s": Vector3(s, s, s), "c": U.col(0x7a5030)})
				for q in 4:
					var qa := U.rnd(0, 6.28)
					var qs := s * U.rnd(0.55, 0.8) if q > 0 else s
					var off := s * 0.8 if q > 0 else 0.0
					crowns.append({"a": Vector2(x, z), "p": Vector3(x + cos(qa) * off, y + s * U.rnd(2.1, 2.9), z + sin(qa) * off), "s": Vector3(qs, qs * 0.9, qs), "r": Vector3(0, U.rnd(0, 6), 0), "c": fc.lightened(U.rnd(0.0, 0.18))})
				continue
			for q in 3:
				var qs := U.rnd(0.28, 0.5)
				crowns.append({"a": Vector2(x, z), "p": Vector3(x + U.rnd(-0.8, 0.8), y + qs * 0.7, z + U.rnd(-0.8, 0.8)), "s": Vector3(qs * 1.2, qs * 0.8, qs * 1.2), "r": Vector3(0, U.rnd(0, 6), 0), "c": fc.lightened(U.rnd(-0.05, 0.12))})
	var blocks := []
	var ore := []
	_deposits(trunks, crowns, pines, hill_rocks, blocks, ore)
	instanced(Gfx.box(1, 1, 1), vcol_mat("rock"), blocks)
	instanced(Gfx.sph(0.3, 6), vcol_mat("rock"), ore)
	instanced(Gfx.cyl(0.22, 0.32, 1.8, 8), vcol_mat("wood"), trunks)
	var crown := SphereMesh.new()
	crown.radius = 1.35
	crown.height = 2.7
	crown.radial_segments = 10
	crown.rings = 6
	var crown_sh := SphereMesh.new()
	crown_sh.radius = 1.35
	crown_sh.height = 2.7
	crown_sh.radial_segments = 6
	crown_sh.rings = 3
	instanced(crown, vcol_mat("leaf"), crowns, true, true, crown_sh)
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
	if Style.painted():
		# sapin à étages
		var pst := SurfaceTool.new()
		pst.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in 4:
			var tier := CylinderMesh.new()
			tier.top_radius = 0.0
			tier.bottom_radius = 1.35 - q * 0.27
			tier.height = 1.9 - q * 0.2
			tier.radial_segments = 8
			tier.rings = 1
			pst.append_from(tier, 0, Transform3D(Basis.IDENTITY, Vector3(0, 1.6 + q * 1.0, 0)))
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.2
		trunk.bottom_radius = 0.3
		trunk.height = 1.4
		trunk.radial_segments = 6
		var pm2: ArrayMesh = pst.commit()
		pmesh = pm2
		var ptr := []
		for it in pines:
			ptr.append({"p": it.p + Vector3(0, 0.5, 0), "s": it.s, "c": U.col(0x6a4426)})
		instanced(trunk, vcol_mat("wood"), ptr)
	instanced(pmesh, vcol_mat("leaf"), pines)
	# rochers
	var rocks := hill_rocks
	for i in 900:
		var a := U.rnd(0, 6.28)
		var r := U.rnd(20, U.WORLD_R - 20)
		var x := 2 + cos(a) * r
		var z := sin(a) * r
		if U.blocked(x, z) or U.fert_sd(x, z) < 1.0 or (r < U.TOWN_R and randf() < 0.7):
			continue
		var s := U.rnd(0.3, 1.1)
		rocks.append({"p": Vector3(x, U.height_at(x, z) + 0.1, z), "s": Vector3(s * U.rnd(1, 1.6), s, s), "r": Vector3(0, U.rnd(0, 6), 0), "c": U.hsl(0.1, 0.06, U.rnd(0.5, 0.65))})
	if Style.lush():
		# chaos rocheux au loin
		for i in 140:
			var a := U.rnd(0, 6.28)
			var r := U.rnd(U.TOWN_R + 8, U.WORLD_R - 20)
			var x := 2 + cos(a) * r
			var z := sin(a) * r
			if U.blocked(x, z, 3) or U.on_path(x, z) < 12:
				continue
			for q in 5:
				var s := U.rnd(1.6, 4.2)
				var qx := x + U.rnd(-4, 4)
				var qz := z + U.rnd(-4, 4)
				rocks.append({"p": Vector3(qx, U.height_at(qx, qz) + s * 0.3, qz), "s": Vector3(s * U.rnd(0.8, 1.3), s * U.rnd(0.9, 1.8), s), "r": Vector3(U.rnd(-0.3, 0.3), U.rnd(0, 6), U.rnd(-0.3, 0.3)), "c": U.hsl(U.rnd(0.07, 0.12), 0.1, U.rnd(0.42, 0.58))})
	var rock := SphereMesh.new()
	rock.radius = 0.8
	rock.height = 1.6
	rock.radial_segments = 6
	rock.rings = 3
	instanced(rock, vcol_mat("rock"), rocks)
	# clôtures le long du chemin d'arrivée
	var t := 0.1
	while t < 0.95:
		var p := U.SPAWN.lerp(U.ROAD_W, t)
		for s in [-1, 1]:
			var q: Vector3 = p + Vector3(-0.6 * s, 0, -0.8 * s) * 2.6
			Gfx.part(self, Gfx.box(0.16, 0.9, 0.16), 0x8a5a32, q.x, U.height_at(q.x, q.z) + 0.45, q.z)
		t += 0.09

## Gisements (U.DEPOSITS) : amas de pierre claire et blocs taillés, bosquet serré, roche sombre veinée de rouille.
func _deposits(trunks: Array, crowns: Array, pines: Array, rocks: Array, blocks: Array, ore: Array) -> void:
	var rng := RandomNumberGenerator.new()
	for d in U.DEPOSITS:
		rng.seed = hash(Vector2(d.c.x, d.c.z))
		var cx: float = d.c.x
		var cz: float = d.c.z
		var r: float = d.r
		# points de récolte des employés (Work) : [pied de l'arbre ou de la roche, rayon de l'obstacle]
		d["spots"] = []
		var at := func(k: float) -> Vector3:
			var a := rng.randf_range(0, TAU)
			var q := sqrt(rng.randf()) * r * k
			var x := cx + cos(a) * q
			var z := cz + sin(a) * q
			return Vector3(x, U.height_at(x, z), z)
		match d.k:
			"pierre":
				# gros blocs clairs au centre, éclats autour, quelques pierres déjà taillées
				for i in int(r * 2.2):
					var p: Vector3 = at.call(0.75)
					var rs := rng.randf_range(1.0, 2.2) * (1.3 if i < 2 else 1.0)
					rocks.append({"p": p + Vector3(0, rs * 0.3, 0), "s": Vector3(rs * rng.randf_range(1.0, 1.5), rs * rng.randf_range(0.9, 1.6), rs), "r": Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.3, 0.3)), "c": U.hsl(rng.randf_range(0.08, 0.13), 0.07, rng.randf_range(0.66, 0.78))})
				for i in int(r * 3):
					var p: Vector3 = at.call(1.05)
					var rs := rng.randf_range(0.4, 0.75)
					rocks.append({"p": p + Vector3(0, rs * 0.25, 0), "s": Vector3(rs, rs * 0.7, rs), "r": Vector3(0, rng.randf_range(0, TAU), 0), "c": U.hsl(0.1, 0.06, rng.randf_range(0.62, 0.75))})
				for i in 5:
					var a := TAU * i / 5.0 + rng.randf_range(-0.4, 0.4)
					var q := r * rng.randf_range(0.95, 1.2)
					var p := Vector3(cx + cos(a) * q, U.height_at(cx + cos(a) * q, cz + sin(a) * q), cz + sin(a) * q)
					var bs := rng.randf_range(0.55, 0.8)
					blocks.append({"p": p + Vector3(0, bs * 0.45, 0), "s": Vector3(bs * 1.3, bs * 0.9, bs), "r": Vector3(0, rng.randf_range(0, TAU), 0), "c": U.col(0xd6d0c2)})
			"bois":
				# bosquet serré de feuillus et de sapins, buissons à la lisière
				var fc := Style.flora(Color.WHITE, "crown") if Style.painted() else Style.flora(U.hsl(0.27, 0.55, 0.38), "crown")
				for i in int(r * 2.6):
					var p: Vector3 = at.call(0.85)
					var s := rng.randf_range(0.85, 1.35)
					if rng.randf() < 0.35:
						pines.append({"p": p, "s": Vector3(s, s * rng.randf_range(1.0, 1.35), s), "r": Vector3(0, rng.randf_range(0, TAU), 0), "c": Style.flora(U.hsl(rng.randf_range(0.3, 0.36), 0.45, rng.randf_range(0.24, 0.3)), "pine")})
						continue
					trunks.append({"p": p + Vector3(0, 0.9 * s, 0), "s": Vector3(s, s, s), "c": U.col(0x7a5030)})
					d.spots.append([p, 0.35 * s])
					crowns.append({"p": p + Vector3(0, 2.5 * s, 0), "s": Vector3(s, s * 0.95, s), "r": Vector3(0, rng.randf_range(0, TAU), 0), "c": fc.darkened(rng.randf_range(-0.05, 0.15))})
				for i in 3:
					var a := TAU * i / 3.0 + rng.randf_range(-0.5, 0.5)
					var q := r * rng.randf_range(0.95, 1.15)
					var p := Vector3(cx + cos(a) * q, U.height_at(cx + cos(a) * q, cz + sin(a) * q), cz + sin(a) * q)
					trunks.append({"p": p + Vector3(0, 0.2, 0), "s": Vector3(1.3, 0.22, 1.3), "c": U.col(0xc89a62)})
					if i == 0:
						trunks.append({"p": p + Vector3(cos(a + 1.6) * 1.4, 0.3, sin(a + 1.6) * 1.4), "s": Vector3(1.0, 1.0, 1.0), "r": Vector3(PI / 2, -a, 0), "c": U.col(0x7a5030)})
				for i in int(r * 3):
					var p: Vector3 = at.call(1.1)
					var qs := rng.randf_range(0.3, 0.5)
					crowns.append({"p": p + Vector3(0, qs * 0.7, 0), "s": Vector3(qs * 1.2, qs * 0.8, qs * 1.2), "r": Vector3(0, rng.randf_range(0, TAU), 0), "c": fc.darkened(0.1).lightened(rng.randf_range(0.0, 0.12))})
			"fer":
				# roches sombres, certaines rouillées, hérissées de pépites de minerai
				for i in int(r * 3.2):
					var p: Vector3 = at.call(0.85)
					var rs := rng.randf_range(0.55, 1.15) * (1.35 if i < 2 else 1.0)
					var sc := Vector3(rs * rng.randf_range(0.9, 1.3), rs * rng.randf_range(0.9, 1.5), rs)
					var rusty := rng.randf() < 0.35
					d.spots.append([p, maxf(sc.x, sc.z) * 0.55])
					rocks.append({"p": p + Vector3(0, sc.y * 0.3, 0), "s": sc, "r": Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0, TAU), rng.randf_range(-0.35, 0.35)), "c": U.hsl(0.04, 0.4, 0.3) if rusty else U.hsl(rng.randf_range(0.6, 0.7), 0.08, rng.randf_range(0.24, 0.32))})
					for q in rng.randi_range(2, 3):
						var a := rng.randf_range(0, TAU)
						var e := rng.randf_range(0.35, 1.0)
						var dir := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
						var os := rng.randf_range(1.1, 1.7)
						var rust := rng.randf() < 0.6
						ore.append({"p": p + Vector3(0, sc.y * 0.3, 0) + dir * sc * 0.72, "s": Vector3(os, os * 0.8, os), "r": Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0, TAU), 0), "c": U.hsl(rng.randf_range(0.04, 0.07), 0.75, rng.randf_range(0.45, 0.52)) if rust else U.col(0x9aa2b4)})

func build_clouds() -> void:
	for i in 50:
		var g := Node3D.new()
		for j in 6:
			var m := MeshInstance3D.new()
			m.mesh = Gfx.sph(snappedf(U.rnd(2, 3.6), 0.2), 10)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			m.position = Vector3(U.rnd(-4, 4), U.rnd(-0.6, 0.6), U.rnd(-2, 2))
			g.add_child(m)
		g.position = Vector3(U.rnd(-U.WORLD_R, U.WORLD_R), 40, U.rnd(-U.WORLD_R, U.WORLD_R))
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
		if c.position.x > U.WORLD_R:
			c.position.x = -U.WORLD_R
	for f in fireflies:
		var c: Vector3 = f.get_meta("c")
		var ph: float = f.get_meta("ph")
		f.position = Vector3(c.x + sin(t * 0.7 + ph) * 1.2, c.y + sin(t * 1.3 + ph) * 0.3, c.z + cos(t * 0.6 + ph) * 1.2)
		f.scale = Vector3.ONE * (0.6 + 0.4 * sin(t * 3 + ph))
	var da := t * 0.25
	duck.position = Vector3(U.POND.x + cos(da) * 3, -0.1 + sin(t * 2) * 0.03, U.POND.z + sin(da) * 3)
	duck.rotation.y = -da
	fauna.step(dt, t)
