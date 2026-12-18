class_name Chaland
## Zones de chalandise : un bâtiment qui produit une matière ne la livre qu'à moins de D.REACH (centre à centre),
## et le bâtiment qui la reçoit (D.CHAINS) ne se pose que dans la zone d'un de ses fournisseurs.
## Quand la matière du fournisseur se récolte à la main (D.HARVEST), les gisements en tiennent lieu aussi, sur un rayon réduit (D.REACH_HAND) : la mine posée ensuite du même côté du gisement couvre la fonderie
## (à l'opposé, elle peut être trop loin : l'anneau doré le montre pendant la pose).
## Entrepôt (D.STAFF_ONLY) : sa propre zone (D.DEPOT_R). Il reçoit le surplus des producteurs de sa zone et sert de relais :
## un client et son fournisseur tous deux dans la zone d'un même entrepôt sont reliés, même loin l'un de l'autre
## (le fournisseur y dépose, le client vient y chercher : `relay`, `Villager.find_job`, `Villager._fetch`).

## nom avec article, pour les messages
const NOMS := {"champ": "un champ d'orge", "mine": "une mine", "fonderie": "une fonderie", "bucheron": "un bûcheron", "scierie": "une scierie",
	"mandragore": "un jardin de mandragores", "alambic": "un alambic", "rucher": "un rucher", "ciergerie": "une ciergerie",
	"fourbisseur": "un fourbisseur runique", "arbaleterie": "une arbalèterie", "serre": "une serre druidique", "tonnelier": "un tonnelier de pieux",
	"forge_benie": "une forge bénie", "funebre": "une officine funèbre"}

## clients livrés sans zone, qui se posent où l'on veut : la bière va à n'importe quelle taverne ;
## la Boutique et les ateliers hybrides (classes de niveau 2) reçoivent de toute la ville, par porteurs ou par rus
const FREE := ["taverne", "boutique", "arbaleterie", "forge_benie", "fourbisseur", "serre", "tonnelier", "funebre"]

## anneau du bâtiment sélectionné, et celui qui suit le fantôme de pose
static var focus_ring: MeshInstance3D = null
static var ghost_ring: MeshInstance3D = null
static var _mat: StandardMaterial3D = null

## Fournisseurs d'un bâtiment et bâtiments qu'il livre (un atelier à deux entrées, D.RECIPE, en a deux ;
## une fonderie livre la forge et les ateliers hybrides).
static func suppliers(id: String) -> Array:
	var out := []
	for ch in D.CHAINS:
		if ch[1] == id and not out.has(ch[0]):
			out.append(ch[0])
	return out

static func clients(id: String) -> Array:
	var out := []
	for ch in D.CHAINS:
		if ch[0] == id and not out.has(ch[1]):
			out.append(ch[1])
	return out

## Premier fournisseur ("" : aucun) et premier client ("" : aucun).
static func supplier(id: String) -> String:
	var s := suppliers(id)
	return s[0] if s.size() else ""

static func client(id: String) -> String:
	var c := clients(id)
	return c[0] if c.size() else ""

## Rayon de la zone à montrer autour du bâtiment id : livraisons, ou terrain du balai enchanté (0 : aucune zone).
static func radius(id: String) -> float:
	if id == "balayeur":
		return D.BROOM_R
	if id == "auberge":
		return D.INN_R
	if id == "maison":
		return D.HOUSE_R
	if id == "poste":
		return D.PATROL_R
	if D.STAFF_ONLY.has(id):
		return D.DEPOT_R
	return D.REACH if client(id) != "" and not FREE.has(client(id)) else 0.0

static func in_reach(a: Vector3, b: Vector3) -> bool:
	return U.fdist(a, b) <= D.REACH

## Entrepôts posés.
static func depots() -> Array:
	return G.buildings.filter(func(b): return D.STAFF_ONLY.has(b.id))

static func in_depot(dp, p: Vector3) -> bool:
	return U.fdist(dp.pos, p) <= D.DEPOT_R

## f et c sont-ils reliés par un entrepôt qui les couvre tous les deux ?
static func relay(f, c) -> bool:
	return depots().any(func(dp): return in_depot(dp, f.pos) and in_depot(dp, c.pos))

## Chaînes que l'entrepôt dp relaie : [fournisseur, client] dont un de chaque est dans sa zone.
static func relays_of(dp) -> Array:
	var out := []
	for ch in D.CHAINS:
		if FREE.has(ch[1]):
			continue
		var has := func(id): return G.buildings.any(func(b): return b.id == id and in_depot(dp, b.pos))
		if has.call(ch[0]) and has.call(ch[1]):
			out.append([ch[0], ch[1]])
	return out

## La livraison de f à c est-elle possible (zone de chalandise, sauf client sans zone) ?
static func serves(f, c) -> bool:
	return FREE.has(c.id) or in_reach(f.pos, c.pos)

## Sorte de gisement qui remplace le fournisseur pas encore débloqué ("" : aucun).
static func hand_kind(src: String) -> String:
	var k: String = D.DEPOSIT.get(src, "")
	# la recherche de classe débloque mine et fonderie ensemble : le gisement reste une source à la main
	return k if D.HARVEST.has(k) else ""

## Zones où le bâtiment id peut être livré : [[centre, rayon]], tous fournisseurs confondus.
static func zones(id: String) -> Array:
	var out := []
	if id == "prison":
		# la prison se bâtit dans le secteur de patrouille d'un poste de garde
		return G.buildings.filter(func(b): return b.id == "poste").map(func(b): return [b.pos, D.PATROL_R])
	if FREE.has(id):
		return out
	for src in suppliers(id):
		out.append_array(zones_of(id, src))
	return out

## Zones où le fournisseur src peut livrer le bâtiment id.
static func zones_of(id: String, src: String) -> Array:
	var out: Array = G.buildings.filter(func(b): return b.id == src).map(func(b): return [b.pos, D.REACH])
	# entrepôts dont la zone couvre un fournisseur : relais
	for dp in depots():
		if G.buildings.any(func(b): return b.id == src and in_depot(dp, b.pos)):
			out.append([dp.pos, D.DEPOT_R])
	var k := hand_kind(src)
	if k != "":
		for d in U.DEPOSITS:
			if d.k == k:
				out.append([d.c, D.REACH_HAND])
	return out

## Le bâtiment id, posé en p, serait-il livré ? Dans la zone de chacun de ses fournisseurs (vrai s'il n'en a pas).
static func covered(p: Vector3, id: String) -> bool:
	return missing(p, id) == ""

## Premier fournisseur dont la zone ne couvre pas p ("" : tous le couvrent).
static func missing(p: Vector3, id: String) -> String:
	if id == "prison":
		return "" if G.post_near(p) != null else "poste"
	if FREE.has(id):
		return ""
	for src in suppliers(id):
		if not zones_of(id, src).any(func(z): return U.fdist(z[0], p) <= z[1]):
			return src
	return ""

## Bâtiments que b livre, ou qui le livrent.
static func clients_of(b) -> Array:
	var cs := clients(b.id)
	return G.buildings.filter(func(x): return cs.has(x.id) and (serves(b, x) or relay(b, x)))

static func suppliers_of(b) -> Array:
	var ss := suppliers(b.id)
	return G.buildings.filter(func(x): return ss.has(x.id) and (serves(x, b) or relay(x, b)))

## Sortes de fournisseurs (ids) qui n'ont aucun bâtiment à portée de b.
static func lacking(b) -> Array:
	var have: Array = suppliers_of(b).map(func(x): return x.id)
	return suppliers(b.id).filter(func(s): return not have.has(s))

## Où bâtir id : une phrase pour la fiche et les messages (vide : n'importe où).
static func rule(id: String) -> String:
	if id == "prison":
		return "Se bâtit dans le secteur d'un poste de garde, reliée par une route des employés."
	if D.FERTILE.has(id):
		return "Se bâtit sur une terre fertile."
	if D.DEPOSIT.has(id):
		return "Se bâtit à côté d'%s." % D.DEPOSIT_N[D.DEPOSIT[id]]
	var ss := suppliers(id)
	if ss.is_empty() or FREE.has(id):
		return ""
	if ss.size() > 1:
		return "Se bâtit dans la zone de chalandise %s à la fois, ou d'entrepôts qui les couvrent." % " et ".join(ss.map(func(x): return "d'" + NOMS[x]))
	var s: String = ss[0]
	var k := hand_kind(s)
	return "Se bâtit près d'%s." % D.DEPOSIT_N[k] if k != "" else "Se bâtit dans la zone de chalandise d'%s, ou d'un entrepôt qui la couvre aussi." % NOMS[s]

## Pourquoi l'emplacement p est refusé, côté chalandise (sans p : le premier fournisseur qui manque).
static func why(id: String, p = null) -> String:
	if id == "prison":
		if not G.buildings.any(func(b): return b.id == "poste"):
			return "Prison : il faut d'abord un poste de garde. Les gardes n'y mènent leurs prisonniers que dans leur secteur."
		return "Prison : hors du secteur des gardes. À bâtir à %d cases au plus d'un poste de garde (cerclé de vert)." % roundi(D.PATROL_R / 2)
	if suppliers(id).is_empty() or FREE.has(id):
		return ""
	var s: String = missing(p, id) if p != null else ""
	if s == "":
		s = supplier(id)
		for x in suppliers(id):
			if zones_of(id, x).is_empty():
				s = x
				break
	var two := suppliers(id).size() > 1
	var k := hand_kind(s)
	if k != "":
		return "%s : trop loin. À bâtir près d'%s (zone cerclée de vert) : c'est là que viendra s'installer %s." % [D.B[id].name, D.DEPOSIT_N[k], NOMS[s]]
	if zones_of(id, s).is_empty():
		return "%s : il faut d'abord bâtir %s. On ne livre que dans sa zone de chalandise." % [D.B[id].name, NOMS[s]]
	if two:
		return "%s : hors de la zone de chalandise d'%s. Il faut être à portée de ses deux fournisseurs à la fois (cercles verts), ou d'entrepôts qui les couvrent." % [D.B[id].name, NOMS[s]]
	return "%s : hors de la zone de chalandise (cerclée de vert) d'%s, ou d'un entrepôt qui la couvre. Personne ne livrera jusqu'ici." % [D.B[id].name, NOMS[s]]

## ----------------------------------------------------------- anneaux au sol
## Bande qui épouse le relief : trait net au bord, voile qui s'efface vers l'intérieur.
static func ring(c: Vector3, r: float, col: Color) -> MeshInstance3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := MeshInstance3D.new()
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.mesh = _ring_mesh(c, r, col)
	G.world.add_child(m)
	return m

static func _ring_mesh(c: Vector3, r: float, col: Color) -> ArrayMesh:
	const N := 120
	# [rayon, opacité] de l'intérieur vers le bord
	var rows := [[r - 4.0, 0.0], [r - 0.45, 0.22], [r - 0.45, 0.85], [r, 0.85]]
	var v := PackedVector3Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	for i in N + 1:
		var a := TAU * i / N
		for q in rows:
			var x: float = c.x + cos(a) * q[0]
			var z: float = c.z + sin(a) * q[0]
			v.append(Vector3(x, maxf(U.height_at(x, z), -0.1) + 0.16, z))
			cs.append(Color(col, q[1]))
	var w := rows.size()
	for i in N:
		for j in [0, 2]:
			var a: int = i * w + j
			ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

const VERT := Color("#7dff86")
const OR := Color("#ffd24a")

## Pose de id : zones des fournisseurs en vert (sous parent).
static func mark(parent: Node3D, id: String) -> void:
	for z in zones(id):
		ring(z[0], z[1], VERT).reparent(parent)

## Zone qu'aura le bâtiment en cours de pose, en or, autour du fantôme (p nul : on la retire).
static func follow(id: String, p) -> void:
	var r := radius(id)
	if p == null or r <= 0.0:
		if ghost_ring != null and is_instance_valid(ghost_ring):
			ghost_ring.queue_free()
		ghost_ring = null
		return
	if ghost_ring == null or not is_instance_valid(ghost_ring):
		ghost_ring = ring(p, r, OR)
	elif ghost_ring.get_meta("p", Vector3.INF) != p:
		ghost_ring.mesh = _ring_mesh(p, r, OR)
	ghost_ring.set_meta("p", p)

## Zone du bâtiment sélectionné.
static func focus(a) -> void:
	if focus_ring != null and is_instance_valid(focus_ring):
		focus_ring.queue_free()
	focus_ring = null
	if a is Building and radius(a.id) > 0.0:
		focus_ring = ring(a.pos, radius(a.id), OR)
