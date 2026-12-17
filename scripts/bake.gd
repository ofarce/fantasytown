class_name Bake
## Fusion des pièces fixes d'un bâtiment achevé : un maillage par matériau (et réglage d'ombre)
## au lieu de 150 MeshInstance3D, pour diviser les appels de dessin.
## Restent à part : tout nœud référencé ailleurs (métas du modèle, variables du bâtiment), qui peut
## bouger, changer de matériau ou disparaître, et tout ce qui est ajouté après coup (chevaux…).
## Les pièces fusionnées gardent leur nœud, sans maillage (`mesh` rendu par `unbake`).
## `Site.grow` défait la fusion le temps d'ajouter un étage, puis la refait.

const META := "_bake"
const TAG := "_bk"
## métas ignorées pour la recherche de références : la fusion elle-même et les étages (refaits par Site.grow)
const OWN := [META, "grow"]

static func bake(b) -> void:
	var g: Node3D = b.g
	if not is_instance_valid(g) or not g.is_inside_tree() or b.build_k < 1.0:
		return
	unbake(b)
	var skip := {}
	for p in b.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v = b.get(p.name)
			if v is Node and v != g:
				skip[v] = true
	_meta_refs(g, skip)
	var first := not g.has_meta(TAG)
	g.set_meta(TAG, true)
	var inv := g.global_transform.affine_inverse()
	var groups := {}
	var taken := []
	_walk(g, skip, inv, groups, taken, first)
	if taken.size() < 2:
		return
	var made := []
	for k in groups:
		var gr: Dictionary = groups[k]
		var mesh := _merge(gr.parts)
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "_bake"
		mi.mesh = mesh
		mi.material_override = gr.mat
		mi.cast_shadow = gr.cast
		g.add_child(mi)
		made.append(mi)
	for e in taken:
		e[0].mesh = null
	g.set_meta(META, {"mi": made, "parts": taken})

## Rend leurs maillages aux pièces et supprime les maillages fusionnés.
static func unbake(b) -> void:
	var g: Node3D = b.g
	if not is_instance_valid(g) or not g.has_meta(META):
		return
	var bk: Dictionary = g.get_meta(META)
	for e in bk.parts:
		if is_instance_valid(e[0]):
			e[0].mesh = e[1]
	for mi in bk.mi:
		if is_instance_valid(mi):
			g.remove_child(mi)
			mi.queue_free()
	g.remove_meta(META)

## Tous les nœuds rangés dans les métas du modèle (et de ses descendants).
static func _meta_refs(root: Node, out: Dictionary) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for m in n.get_meta_list():
			if not OWN.has(m):
				_refs(n.get_meta(m), out)
		stack.append_array(n.get_children())

static func _refs(v, out: Dictionary) -> void:
	if v is Node:
		out[v] = true
	elif v is Array:
		for x in v:
			_refs(x, out)
	elif v is Dictionary:
		for k in v:
			_refs(v[k], out)

static func _walk(n: Node, skip: Dictionary, inv: Transform3D, groups: Dictionary, taken: Array, first: bool) -> void:
	for c in n.get_children():
		if skip.has(c) or c.is_queued_for_deletion() or c.name.begins_with("_bake"):
			continue
		if c is Node3D and not c.visible:
			continue
		if c is MeshInstance3D:
			if first:
				c.set_meta(TAG, true)
			if c.has_meta(TAG) and _add(c, inv, groups):
				taken.append([c, c.mesh])
		if c is Node3D or c.get_child_count() > 0:
			_walk(c, skip, inv, groups, taken, first)

static func _add(mi: MeshInstance3D, inv: Transform3D, groups: Dictionary) -> bool:
	var mesh: Mesh = mi.mesh
	if mesh == null or mi.get_class() != "MeshInstance3D" or mi.transparency > 0.0 or mi.skeleton != NodePath("") and mi.skeleton != NodePath(".."):
		return false
	if mesh.get_surface_count() != 1:
		return false
	if mesh is ArrayMesh and ((mesh as ArrayMesh).get_blend_shape_count() > 0 or (mesh as ArrayMesh).surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES):
		return false
	if not (mesh is ArrayMesh or mesh is PrimitiveMesh):
		return false
	var mat := mi.get_active_material(0)
	if not (mat is BaseMaterial3D) or (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	if mat.next_pass != null and not (mat.next_pass is BaseMaterial3D):
		return false
	var key := "%d|%d" % [mat.get_instance_id(), mi.cast_shadow]
	if not groups.has(key):
		groups[key] = {"mat": mat, "cast": mi.cast_shadow, "parts": []}
	groups[key].parts.append([mesh, inv * mi.global_transform])
	return true

## Un seul jeu de tableaux pour toutes les pièces d'un groupe (normales corrigées des échelles non uniformes).
static func _merge(parts: Array) -> ArrayMesh:
	var has_t := true
	var has_c := false
	var has_uv := true
	var has_uv2 := false
	var all := []
	for p in parts:
		var a: Array = p[0].surface_get_arrays(0)
		if a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_NORMAL] == null:
			continue
		has_t = has_t and a[Mesh.ARRAY_TANGENT] != null
		has_uv = has_uv and a[Mesh.ARRAY_TEX_UV] != null
		has_c = has_c or a[Mesh.ARRAY_COLOR] != null
		has_uv2 = has_uv2 or a[Mesh.ARRAY_TEX_UV2] != null
		all.append([a, p[1]])
	if all.is_empty():
		return null
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var C := PackedColorArray()
	var UV := PackedVector2Array()
	var UV2 := PackedVector2Array()
	var I := PackedInt32Array()
	for e in all:
		var a: Array = e[0]
		var xf: Transform3D = e[1]
		var nb := xf.basis.inverse().transposed()
		var base := V.size()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var cnt := v.size()
		for i in cnt:
			V.append(xf * v[i])
			N.append((nb * nn[i]).normalized())
		if has_t:
			var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			for i in cnt:
				var tv := (xf.basis * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])).normalized()
				T.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		if has_c:
			if a[Mesh.ARRAY_COLOR] != null:
				C.append_array(a[Mesh.ARRAY_COLOR])
			else:
				for i in cnt:
					C.append(Color.WHITE)
		if has_uv:
			UV.append_array(a[Mesh.ARRAY_TEX_UV])
		if has_uv2:
			if a[Mesh.ARRAY_TEX_UV2] != null:
				UV2.append_array(a[Mesh.ARRAY_TEX_UV2])
			else:
				for i in cnt:
					UV2.append(Vector2.ZERO)
		var flip := xf.basis.determinant() < 0.0
		var idx = a[Mesh.ARRAY_INDEX]
		if idx == null:
			idx = PackedInt32Array(range(cnt))
		for i in range(0, idx.size() - 2, 3):
			if flip:
				I.append_array([base + idx[i], base + idx[i + 2], base + idx[i + 1]])
			else:
				I.append_array([base + idx[i], base + idx[i + 1], base + idx[i + 2]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	if has_t:
		arr[Mesh.ARRAY_TANGENT] = T
	if has_c:
		arr[Mesh.ARRAY_COLOR] = C
	if has_uv:
		arr[Mesh.ARRAY_TEX_UV] = UV
	if has_uv2:
		arr[Mesh.ARRAY_TEX_UV2] = UV2
	arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
