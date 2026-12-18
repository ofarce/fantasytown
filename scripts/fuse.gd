class_name Fuse
## Fusion des pièces fixes d'un personnage : sous chaque pivot (corps, bras, coiffe, arme, cheval…),
## les MeshInstance3D sans enfant deviennent un seul maillage à plusieurs surfaces (une par matériau).
## Un héros passe ainsi d'environ 85 nœuds à une vingtaine : moins de transformations à propager
## à chaque pas, moins d'objets à trier pour le rendu. Les pivots restent, les animations aussi.
## Restent à part : les nœuds de `keep`, ceux qui ont des enfants ou une méta, les pièces masquées
## ou transparentes, et le contenu des pivots masqués.
## `tags` (nœud → étiquette) fusionne un lot à part (vêtements qu'on masque d'un bloc) ; le résultat
## rend les maillages créés par étiquette.
## Les tableaux fusionnés et les maillages sont gardés en cache : deux héros de même allure les partagent.
## La couleur de chaque pièce passe dans les sommets (`_vc`) : les pièces qui ne diffèrent que par elle
## partagent le même matériau, donc la même surface.

const TAG := "_fz"
## « --sansfusion » : personnages pièce par pièce, comme avant (pour comparer l'aspect ou les performances)
static var on := not OS.get_cmdline_user_args().has("--sansfusion")
const CACHE_MAX := 3000

static var ARR := {}     # maillage d'origine (id) → [maillage, tableaux]
static var SURF := {}    # signature des pièces d'une surface → tableaux fusionnés
static var MESHES := {}  # signature complète (pièces et matériaux) → ArrayMesh
static var SRC := {}     # maillage fusionné (id) → [[tableaux, matériau], …] de ses surfaces
static var STATUES := {} # signature → figurine d'un seul bloc
static var IDX3 := {}   # indices d'un maillage → les mêmes en triplets de flottants
static var VC := {}      # traits d'un matériau hors couleur → variante à couleurs de sommets
static var VC_OF := {}   # matériau d'origine → [variante, couleur]
static var VC_SET := {}  # les variantes
static var FLAT := {}    # figurines : traits d'un matériau hors couleur, texture et relief → variante unie
static var FLAT_OF := {} # matériau → [variante unie, couleur ou null, teinte de la texture ou null]
static var MEAN := {}    # texture (id) → [texture, teinte moyenne]
const STATUE_MAX := 600

static func fuse(root: Node3D, keep: Dictionary = {}, tags: Dictionary = {}) -> Dictionary:
	var out := {}
	if on and is_instance_valid(root):
		_node(root, keep, tags, out)
	return out

## Personnage de Chars.make_char (ou équivalent) : garde les pièces que le jeu modifie (corps, pieds,
## jambes), fusionne les vêtements à part et met à jour `c.cloth`.
static func figure(c: Dictionary, also: Array = []) -> void:
	var keep := {}
	for k in ["body", "lf", "rf"]:
		if c.get(k) is Node:
			keep[c[k]] = true
	for n in c.get("legs", []) + also:
		keep[n] = true
	var tags := {}
	for n in c.get("cloth", []):
		tags[n] = "cloth"
	var out := fuse(c.g, keep, tags)
	if c.has("cloth"):
		c.cloth = c.cloth.filter(func(n): return is_instance_valid(n)) + out.get("cloth", [])
	for k in c.keys():
		if typeof(c[k]) == TYPE_OBJECT and not is_instance_valid(c[k]):
			c.erase(k)

static func _node(n: Node3D, keep: Dictionary, tags: Dictionary, out: Dictionary) -> void:
	var groups := {}
	for c in n.get_children():
		if not (c is Node3D) or c.is_queued_for_deletion():
			continue
		if c.get_child_count() > 0 or not (c is MeshInstance3D):
			_node(c, keep, tags, out)
			continue
		if not c.visible:
			continue
		if keep.has(c) or not _ok(c):
			continue
		var key := "%s|%d|%d" % [tags.get(c, ""), c.cast_shadow, c.layers]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(c)
	for key in groups:
		var parts: Array = groups[key]
		if parts.size() < 2:
			continue
		var mesh := _mesh(parts)
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = parts[0].cast_shadow
		mi.layers = parts[0].layers
		mi.set_meta(TAG, true)
		n.add_child(mi)
		var tag: String = tags.get(parts[0], "")
		if tag != "":
			if not out.has(tag):
				out[tag] = []
			out[tag].append(mi)
		for p in parts:
			n.remove_child(p)
			p.free()

static func _ok(mi: MeshInstance3D) -> bool:
	return mi.get_meta_list().is_empty() and _plain(mi)

static func _plain(mi: MeshInstance3D) -> bool:
	var mesh: Mesh = mi.mesh
	if mesh == null or mi.get_class() != "MeshInstance3D" or mi.get_script() != null or mi.transparency > 0.0:
		return false
	if not (mesh is ArrayMesh or mesh is PrimitiveMesh) or mesh.get_surface_count() != 1:
		return false
	if mesh is ArrayMesh and ((mesh as ArrayMesh).get_blend_shape_count() > 0 or (mesh as ArrayMesh).surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES):
		return false
	var mat := mi.get_active_material(0)
	return mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED

## Un maillage pour le lot : une surface par matériau, dans l'ordre de première apparition.
static func _mesh(parts: Array) -> ArrayMesh:
	var items := []
	for p in parts:
		items.append([_arrays(p.mesh), p.transform, p.get_active_material(0), str(p.mesh.get_instance_id())])
	return _build(items, MESHES, CACHE_MAX)

## Figurine d'un seul bloc : tout ce qui est visible sous `root` (pose du moment), dans son repère.
## Sert de niveau de détail aux héros en foule ou vus de loin (Adventurer._lod). Null s'il n'y a rien.
static func statue(root: Node3D) -> ArrayMesh:
	if not on:
		return null
	var items := []
	_collect(root, Transform3D.IDENTITY, items)
	return _build(items, STATUES, STATUE_MAX, true) if not items.is_empty() else null

static func _collect(n: Node3D, xf: Transform3D, items: Array) -> void:
	for c in n.get_children():
		if not (c is Node3D) or not c.visible or c.is_queued_for_deletion():
			continue
		var x: Transform3D = xf * c.transform
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null:
			var id := mi.mesh.get_instance_id()
			if mi.has_meta(TAG):
				# maillage déjà fusionné : ses surfaces d'origine, ou relues sur le maillage si le cache a été vidé
				if SRC.has(id):
					for si in SRC[id].size():
						items.append([SRC[id][si][0], x, SRC[id][si][1], "%d#%d" % [id, si]])
				else:
					for si in mi.mesh.get_surface_count():
						items.append([mi.mesh.surface_get_arrays(si), x, mi.mesh.surface_get_material(si), "%d#%d" % [id, si]])
			elif _plain(mi):
				items.append([_arrays(mi.mesh), x, mi.get_active_material(0), str(id)])
		_collect(c, x, items)

## items : [tableaux, transformation, matériau, signature de la pièce]
static func _build(items: Array, cache: Dictionary, cache_max: int, flat := false) -> ArrayMesh:
	var mats := []
	var by := {}
	var lists := {}
	for it in items:
		# la couleur passe dans les sommets : les pièces qui ne diffèrent que par elle partagent matériau et surface
		var vc := _flat(it[2]) if flat else _vc(it[2])
		var mat: Material = vc[0]
		if not by.has(mat):
			by[mat] = []
			lists[mat] = []
			mats.append(mat)
		by[mat].append("%s@%s@%s" % [it[3], it[1], (vc[1] as Color).to_html() if vc[1] != null else ""])
		lists[mat].append([it[0], it[1], vc[1], vc[2] if vc.size() > 2 else null])
	var sigs := []
	var full := ""
	for mat in mats:
		var s: String = ("T" if _tangents(mat) else "") + "/".join(by[mat])
		sigs.append(s)
		full += "%d:%s;" % [mat.get_instance_id(), s]
	if cache.has(full):
		return cache[full]
	if cache.size() > cache_max:
		cache.clear()
		if is_same(cache, MESHES):
			SURF.clear()
			SRC.clear()
			IDX3.clear()
	# ImporterMesh : le maillage reçoit des niveaux de détail, choisis par le moteur selon la taille à l'écran
	# (un tiers de triangles en moins sur une ville pleine ; leur calcul fait l'essentiel du temps de fabrication)
	var m := ImporterMesh.new()
	var src := []
	for i in mats.size():
		var arr: Array
		if is_same(cache, MESHES) and SURF.has(sigs[i]):
			arr = SURF[sigs[i]]
		else:
			arr = _merge(lists[mats[i]], _tangents(mats[i]))
			if is_same(cache, MESHES):
				SURF[sigs[i]] = arr
		if arr.is_empty():
			continue
		m.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, mats[i])
		src.append([arr, mats[i]])
	if m.get_surface_count() == 0:
		return null
	m.generate_lods(25.0, 60.0, [])
	var am := m.get_mesh()
	cache[full] = am
	if is_same(cache, MESHES):
		SRC[am.get_instance_id()] = src
	return am

## Variante du matériau qui prend sa couleur dans les sommets, et cette couleur : [matériau, couleur].
## Deux matériaux de même texture, relief, émission et contour donnent la même variante.
## Couleur nulle : le matériau est déjà une variante (les tableaux portent leurs couleurs) ou ne s'y prête pas.
static func _vc(mat: Material) -> Array:
	if VC_SET.has(mat):
		return [mat, null]
	if VC_OF.has(mat):
		return VC_OF[mat]
	var b := mat as BaseMaterial3D
	var r: Array = [mat, null]
	if b != null and not b.vertex_color_use_as_albedo:
		var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [_id(b.albedo_texture), b.uv1_scale, b.uv1_triplanar, b.texture_filter,
			b.normal_enabled, _id(b.normal_texture), b.normal_scale, b.emission_enabled, b.emission if b.emission_enabled else Color.BLACK,
			b.emission_energy_multiplier if b.emission_enabled else 0.0, _id(b.next_pass), b.shading_mode, b.diffuse_mode, b.specular_mode,
			b.cull_mode, "%s/%s" % [b.roughness, b.metallic]]
		if not VC.has(key):
			var v: BaseMaterial3D = b.duplicate()
			v.albedo_color = Color.WHITE
			v.vertex_color_use_as_albedo = true
			v.vertex_color_is_srgb = true
			VC[key] = v
			VC_SET[v] = true
		r = [VC[key], Color(b.albedo_color, 1.0)]
	VC_OF[mat] = r
	return r

## Figurines (vues de loin, en foule) : matériau sans texture ni relief, la teinte moyenne de la texture passe
## dans la couleur des sommets ; une figurine tient alors en deux ou trois surfaces au lieu d'une dizaine.
static func _flat(mat: Material) -> Array:
	if FLAT_OF.has(mat):
		return FLAT_OF[mat]
	var b := mat as BaseMaterial3D
	var r: Array = _vc(mat)
	if b != null:
		var key := "%s|%s|%s|%s|%s|%s|%s" % [b.emission_enabled, b.emission if b.emission_enabled else Color.BLACK,
			b.emission_energy_multiplier if b.emission_enabled else 0.0, _id(b.next_pass), b.shading_mode, b.diffuse_mode, b.cull_mode]
		if not FLAT.has(key):
			var v: BaseMaterial3D = b.duplicate()
			v.albedo_color = Color.WHITE
			v.albedo_texture = null
			v.normal_enabled = false
			v.emission_texture = null
			v.roughness = 0.9
			v.metallic = 0.0
			v.vertex_color_use_as_albedo = true
			v.vertex_color_is_srgb = true
			FLAT[key] = v
		var tint := _mean(b.albedo_texture)
		if b.vertex_color_use_as_albedo:
			# pièce déjà fusionnée : ses couleurs sont dans les sommets, la teinte les multiplie (_merge)
			r = [FLAT[key], null, tint if not tint.is_equal_approx(Color.WHITE) else null]
		else:
			r = [FLAT[key], Color(b.albedo_color.r * tint.r, b.albedo_color.g * tint.g, b.albedo_color.b * tint.b, 1.0)]
	FLAT_OF[mat] = r
	return r

## Teinte moyenne d'une texture (blanc si elle ne se lit pas).
static func _mean(tex: Texture2D) -> Color:
	if tex == null:
		return Color.WHITE
	var id := tex.get_instance_id()
	if not MEAN.has(id):
		var c := Color.WHITE
		var img := tex.get_image()
		if img != null and not img.is_empty():
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.clear_mipmaps()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(32, 32, Image.INTERPOLATE_BILINEAR)
			var sum := Vector3.ZERO
			for y in 32:
				for x in 32:
					var px := img.get_pixel(x, y)
					sum += Vector3(px.r, px.g, px.b)
			c = Color(sum.x / 1024.0, sum.y / 1024.0, sum.z / 1024.0)
		MEAN[id] = [tex, c]
	return MEAN[id][1]

static func _id(o: Object) -> int:
	return o.get_instance_id() if o != null else 0

static func _tangents(mat: Material) -> bool:
	var b := mat as BaseMaterial3D
	return b != null and (b.normal_enabled or b.anisotropy_enabled or b.heightmap_enabled)

static func _arrays(mesh: Mesh) -> Array:
	var id := mesh.get_instance_id()
	if not ARR.has(id):
		ARR[id] = [mesh, (mesh as PrimitiveMesh).get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(0)]
	return ARR[id][1]

static func _merge(parts: Array, with_t: bool) -> Array:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var UV := PackedVector2Array()
	var C := PackedColorArray()
	# indices : triplets en flottants, décalés par une transformation (tout se fait dans le moteur, sans boucle de script)
	var I3 := PackedVector3Array()
	var has_uv := true
	for p in parts:
		var a: Array = p[0]
		if a[Mesh.ARRAY_TEX_UV] == null:
			has_uv = false
		if a[Mesh.ARRAY_TANGENT] == null:
			with_t = false
	for p in parts:
		var a: Array = p[0]
		var xf: Transform3D = p[1]
		if a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_NORMAL] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var base := V.size()
		var cnt := v.size()
		V.append_array(xf * v)
		var nn: PackedVector3Array = Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		var sc := xf.basis.get_scale()
		if absf(sc.x - 1.0) > 0.001 or absf(sc.y - 1.0) > 0.001 or absf(sc.z - 1.0) > 0.001:
			for i in cnt:
				nn[i] = nn[i].normalized()
		N.append_array(nn)
		if with_t:
			var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			for i in cnt:
				var tv := (xf.basis * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])).normalized()
				T.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		if has_uv:
			UV.append_array(a[Mesh.ARRAY_TEX_UV])
		if p[2] == null and a[Mesh.ARRAY_COLOR] != null:
			var pc: PackedColorArray = a[Mesh.ARRAY_COLOR]
			if p.size() > 3 and p[3] != null:
				var k: Color = p[3]
				pc = pc.duplicate()
				for i in cnt:
					pc[i] = pc[i] * k
			C.append_array(pc)
		else:
			var cc := PackedColorArray()
			cc.resize(cnt)
			cc.fill(p[2] if p[2] != null else Color.WHITE)
			C.append_array(cc)
		var idx = a[Mesh.ARRAY_INDEX]
		if idx == null:
			idx = PackedInt32Array(range(cnt))
		# déterminant négatif (pièce en miroir) : le sens des triangles s'inverse
		I3.append_array(Transform3D(SWAP if xf.basis.determinant() < 0.0 else Basis.IDENTITY, Vector3(base, base, base)) * _idx3(idx))
	if V.is_empty():
		return []
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	if with_t:
		arr[Mesh.ARRAY_TANGENT] = T
	if has_uv:
		arr[Mesh.ARRAY_TEX_UV] = UV
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(I3.to_byte_array().to_float32_array()))
	return arr

const SWAP := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))

## Indices d'un maillage en triplets de flottants (gardés en cache).
static func _idx3(idx: PackedInt32Array) -> PackedVector3Array:
	if not IDX3.has(idx):
		IDX3[idx] = PackedFloat32Array(Array(idx)).to_byte_array().to_vector3_array()
	return IDX3[idx]
