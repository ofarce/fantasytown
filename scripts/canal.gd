class_name Canal
## Rus enchantés en jeu : canaux de grès creusés dans le sol (le sol est percé par l'alpha du masque des routes),
## en plus des routes des employés. Chaque case a un sens (`flow`) ; les feuilles de nénuphar chargées avancent
## de case en case jusqu'à un client (porte de service ou emprise) qui reçoit la matière.
## Source : un producteur de chaîne (D.CHAINS) dont un canal part d'un de ses côtés ; il y verse sa production.
## Tourniquet : case qui envoie les chargements tour à tour vers chacune de ses sorties.
## Une route (des héros ou des employés) tracée sur un canal le couvre : le canal passe dessous.
## État : G.CANALS (clé de case → {flow, turn, node, items, rot, spin}).
## Ponts et tunnels de ru (`add_link`) : une entrée et une sortie dans l'axe, jusqu'à D.RU_LINK_MAX cases entre les deux ;
## les cases enjambées (G.RU_SPAN : case → {sorte → clé du lien}) restent libres : une même case peut porter un ru
## normal, un pont de ru au-dessus et un tunnel de ru dessous. État : G.RU_LINKS (clé → {kind, a, b, d, n, top, items, node}) ;
## les cases d'entrée et de sortie sont des cases de canal marquées `link` (clé) et `mouth` ("in" / "out"), courant figé.

const W := 0.55
const BED := -0.62
const WY := -0.24
const STONE := 0xc09a72
const CAP := 0xd6b48a
const BEDC := 0x9a8a62
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## écart minimal entre deux chargements (en fraction de case)
const GAP := 0.5

static var _feed_t := 0.0

static func _v(d: Vector2i) -> Vector3:
	return Vector3(d.x * 2, 0, d.y * 2)

static func _dir_of(v: Vector3) -> Vector2i:
	if absf(v.x) > absf(v.z):
		return Vector2i(signi(roundi(v.x)), 0)
	return Vector2i(0, signi(roundi(v.z)))

static func cell_at(k: String):
	return G.CANALS.get(k)

static func covered(k: String) -> bool:
	return G.ROADS.has(k) or G.SROADS.has(k)

## ----------------------------------------------------------------- pose
static func can_place(c: Vector3) -> bool:
	if absf(c.x) > U.TOWN_R - 1 or absf(c.z) > U.TOWN_R - 1:
		return false
	var i := Nav.idx_of(c)
	if Nav.ENT.has(i) or Nav.OCC.get(i) != null:
		return false
	var k := G.rkey(c)
	if G.RAMPS.has(k):
		return false
	# sous un pont : seulement s'il n'enjambe pas déjà une route (put vérifie le sens)
	if G.BRIDGES.has(k) and (covered(k) or G.CANALS.has(k)):
		return false
	if U.fdist(c, U.CAVE_POS) < 9 or not U.land_ok(c, 1.0) or U.on_deposit(c, 1.0):
		return false
	for b in G.buildings:
		if absf(b.pos.x - c.x) < b.half and absf(b.pos.z - c.z) < b.half:
			return false
	return true

## Pose (ou réoriente) la case c, courant vers d.
static func put(c: Vector3, d: Vector2i) -> bool:
	c = G.cell_of(c)
	var k := G.rkey(c)
	if G.CANALS.has(k):
		var cc: Dictionary = G.CANALS[k]
		# entrée ou sortie d'un pont ou d'un tunnel de ru : toujours dans l'axe
		if cc.get("link") != null:
			return true
		# sous un pont : le courant ne peut que s'inverser
		if G.BRIDGES.has(k) and (d.x != 0) != (cc.flow.x != 0):
			return true
		if cc.flow != d:
			cc.flow = d
			_redraw_around(c)
		return true
	if not can_place(c):
		return false
	# sous un pont, le courant passe en travers du tablier
	if G.BRIDGES.has(k) and (d.x != 0) == (G.BRIDGES[k].axis == 0):
		G.message("Le ru doit passer sous le pont, en travers du tablier.")
		return false
	if G.gold < D.CANAL_COST:
		G.message("Pas assez d'or pour creuser (%d or la case)." % D.CANAL_COST)
		return false
	G.gold -= D.CANAL_COST
	G.outgo["bâtiments"] = G.outgo.get("bâtiments", 0) + D.CANAL_COST
	G.CANALS[k] = {"c": c, "flow": d, "turn": false, "node": null, "items": [], "rot": 0, "spin": null}
	if G.world.has_method("clear_flora"):
		G.world.clear_flora(c.x - 2.2, c.z - 2.2, c.x + 2.2, c.z + 2.2)
	_redraw_around(c)
	G.update_road_mask()
	Fx.sfx("road")
	return true

static func remove(c: Vector3) -> void:
	var k := G.rkey(c)
	if not G.CANALS.has(k):
		return
	var cc: Dictionary = G.CANALS[k]
	if cc.get("link") != null:
		remove_link(cc.link)
	for it in cc.items:
		if is_instance_valid(it.n):
			it.n.queue_free()
	if is_instance_valid(cc.node):
		cc.node.queue_free()
	G.gold += D.CANAL_COST + (D.TOURNIQUET_COST if cc.turn else 0)
	G.CANALS.erase(k)
	_redraw_around(c)
	G.update_road_mask()

## Tourniquet : posé sur une case de canal (ou retiré).
static func toggle_turn(c: Vector3) -> void:
	var k := G.rkey(c)
	if not G.CANALS.has(k):
		G.message("Le tourniquet se pose sur un canal.")
		return
	var cc: Dictionary = G.CANALS[k]
	if not cc.turn and G.BRIDGES.has(k):
		G.message("Pas de tourniquet sous un pont.")
		return
	if not cc.turn and cc.get("link") != null:
		G.message("Pas de tourniquet à l'entrée ni à la sortie d'un pont ou d'un tunnel de ru.")
		return
	if cc.turn:
		cc.turn = false
		G.gold += D.TOURNIQUET_COST
	else:
		if G.gold < D.TOURNIQUET_COST:
			G.message("Pas assez d'or (%d or)." % D.TOURNIQUET_COST)
			return
		G.gold -= D.TOURNIQUET_COST
		G.outgo["bâtiments"] = G.outgo.get("bâtiments", 0) + D.TOURNIQUET_COST
		cc.turn = true
	_redraw_around(c)
	Fx.sfx("build")

## Redessine la case c (route posée ou retirée par-dessus).
static func refresh(c: Vector3) -> void:
	var cc = G.CANALS.get(G.rkey(c))
	if cc != null:
		_draw(cc)
	# piles du pont de ru, regards du tunnel : seulement sur les cases libres
	for lk in G.RU_SPAN.get(G.rkey(c), {}).values():
		if G.RU_LINKS.has(lk):
			_draw_link(G.RU_LINKS[lk])

static func clear_all() -> void:
	for lk in G.RU_LINKS:
		var L: Dictionary = G.RU_LINKS[lk]
		if is_instance_valid(L.node):
			L.node.queue_free()
		for it in L.items:
			if is_instance_valid(it.n):
				it.n.queue_free()
	G.RU_LINKS = {}
	G.RU_SPAN = {}
	for k in G.CANALS:
		var cc: Dictionary = G.CANALS[k]
		if is_instance_valid(cc.node):
			cc.node.queue_free()
		for it in cc.items:
			if is_instance_valid(it.n):
				it.n.queue_free()
	G.CANALS = {}

## ----------------------------------------------------------------- liaisons
## La case k est-elle ouverte vers son voisin dans la direction d ?
static func _open(cc: Dictionary, d: Vector2i) -> bool:
	var n = G.CANALS.get(G.rkey(cc.c + _v(d)))
	if n == null:
		return false
	if _sealed(cc, d) or _sealed(n, -d):
		return false
	return cc.flow == d or n.flow == -d or cc.turn or n.turn

static func _redraw_around(c: Vector3) -> void:
	for d in [Vector2i.ZERO] + DIRS:
		var cc = G.CANALS.get(G.rkey(c + _v(d)))
		if cc != null:
			_draw(cc)

## Masque du sol : alpha 0 sous chaque canal (le sol y est percé).
static func mask(img: Image) -> void:
	for k in G.CANALS:
		var c: Vector3 = G.CANALS[k].c
		var tx := (roundi(c.x) + Nav.GH - 1) / 2
		var tz := (roundi(c.z) + Nav.GH - 1) / 2
		if tx >= 0 and tz >= 0 and tx < Nav.GN and tz < Nav.GN:
			var p := img.get_pixel(tx, tz)
			p.a = 0.0
			img.set_pixel(tx, tz, p)

## ----------------------------------------------------------------- dessin
static func _draw(cc: Dictionary) -> void:
	if is_instance_valid(cc.node):
		cc.node.queue_free()
	var c: Vector3 = cc.c
	var root := Node3D.new()
	G.world.add_child(root)
	root.position = Vector3(c.x, U.height_at(c.x, c.z), c.z)
	cc.node = root
	var t := 1.0 - W
	Gfx.part(root, Gfx.box(2, 0.1, 2), BEDC, 0, BED - 0.05, 0, {"cast": false})
	var wm := water_mat()
	var wc := Gfx.part(root, Gfx.box(W * 2, 0.04, W * 2), 0, 0, WY, 0, {"mat": wm, "cast": false})
	# courant animé : sens de l'eau passé au shader (immobile sous un tourniquet, qui fait des ronds)
	wc.set_instance_shader_parameter("flow", Vector2.ZERO if cc.turn else Vector2(cc.flow))
	var conn := []
	var seal := Vector2i.ZERO
	for d in DIRS:
		if _open(cc, d):
			conn.append(d)
		elif _sealed(cc, d):
			seal = d
	var L = G.RU_LINKS.get(cc.get("link", ""))
	for d in conn + ([seal] if seal != Vector2i.ZERO and L != null and L.kind == "ru_tunnel" else []):
		var a := Vector3(d.x, 0, d.y)
		var mid := a * (W + 1.0) * 0.5
		var arm := Gfx.part(root, Gfx.box(absf(d.x) * t + absf(d.y) * W * 2, 0.04, absf(d.y) * t + absf(d.x) * W * 2), 0, mid.x, WY, mid.z, {"mat": wm, "cast": false})
		arm.set_instance_shader_parameter("flow", Vector2(cc.flow) if d == seal else Vector2(-d if _inflow(cc, d) else d))
	seed(hash(G.rkey(c)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_stone(root, sx * (W + t / 2), sz * (W + t / 2), t, t)
	for d in DIRS:
		if conn.has(d):
			continue
		var a := Vector3(d.x, 0, d.y)
		var lat := Vector3(-d.y, 0, d.x)
		if d == seal and L != null:
			_link_end(root, cc, L, a, lat)
			continue
		for i in [-1.0, 1.0]:
			var q: Vector3 = a * (W + t / 2) + lat * i * W / 2
			_stone(root, q.x, q.z, absf(a.x) * t + absf(lat.x) * W, absf(a.z) * t + absf(lat.z) * W)
		# bout du canal qui se déverse chez un client ou vient d'un producteur : bouche voûtée dans la margelle
		if d == cc.flow or _producer_at(c - _v(cc.flow)) != null and d == -cc.flow:
			_mouth(root, a, lat)
	# chevrons : galets clairs en V au fond, vus à travers l'eau
	var f := Vector3(cc.flow.x, 0, cc.flow.y)
	var lf := Vector3(-f.z, 0, f.x)
	if not cc.turn:
		for i in 5:
			var j := i - 2
			var q := f * (0.18 - absf(j) * 0.14) + lf * j * 0.14
			Gfx.part(root, Gfx.sph(0.09, 8), 0xfff6e0, q.x, WY - 0.1, q.z, {"cast": false, "outline": false}).scale.y = 0.5
	else:
		_tourniquet(root, cc)
	# canal couvert par une route : deux balustres de grès au bord de la dalle
	if covered(G.rkey(c)):
		for d in conn:
			var a := Vector3(d.x, 0, d.y)
			var lat := Vector3(-d.y, 0, d.x)
			for i in 4:
				var q: Vector3 = a * 0.92 + lat * (-0.6 + i * 0.4)
				Gfx.part(root, Gfx.cyl(0.05, 0.07, 0.38, 8), CAP, q.x, 0.24, q.z, {"tex": "stone"})
			var rail := Gfx.part(root, Gfx.box(0.12, 0.07, 1.5), CAP, a.x * 0.92, 0.46, a.z * 0.92, {"tex": "stone"})
			rail.rotation.y = atan2(lat.x, lat.z)

static func _stone(root: Node3D, x: float, z: float, sx: float, sz: float) -> void:
	var top := 0.04 + U.rnd(-0.015, 0.015)
	var h := top - BED
	var col := U.col(STONE).lerp(Color.WHITE if randf() < 0.5 else Color.BLACK, U.rnd(0.0, 0.08))
	Gfx.part(root, Gfx.box(sx - 0.02, h, sz - 0.02), col, x, BED + h / 2, z, {"tex": "stone"})

## Bouche voûtée (dans la margelle du côté d) : arrivée chez un client ou départ d'un producteur.
static func _mouth(root: Node3D, a: Vector3, lat: Vector3) -> void:
	var q := a * (W + 0.02)
	var m := Gfx.part(root, Gfx.box(absf(lat.x) * 0.7 + 0.04, 0.34, absf(lat.z) * 0.7 + 0.04), 0x1a1820, q.x, WY + 0.14, q.z, {"outline": false, "cast": false})
	m.position += a * 0.0
	var arc := Gfx.part(root, Gfx.arc_mesh(0.36, 0.06, PI, 10, 5), CAP, q.x, WY + 0.14, q.z, {"tex": "stone"})
	arc.rotation.y = atan2(lat.x, lat.z) + PI / 2

static func _tourniquet(root: Node3D, cc: Dictionary) -> void:
	Gfx.part(root, Gfx.cyl(0.16, 0.2, 2.3, 10), 0xa8a39a, 0, BED + 1.15, 0, {"tex": "stone"})
	var spin := Node3D.new()
	root.add_child(spin)
	spin.rotation.y = cc.rot * PI / 2
	for i in 4:
		var a := TAU * i / 4 + 0.35
		var pd := Gfx.part(spin, Gfx.box(0.72, 0.5, 0.06), 0xb8903a, cos(a) * 0.42, WY + 0.08, sin(a) * 0.42, {"tex": "wood"})
		pd.rotation.y = -a
	cc.spin = spin
	var top := BED + 2.3
	Gfx.part(root, Gfx.hemi(0.5, 14), 0x5aa090, 0, top - 0.05, 0, {"em": 0x1a4a40, "emi": 0.2})
	Gfx.part(root, Gfx.cyl(0.03, 0.03, 0.4, 6), 0x8a6a2a, 0, top + 0.6, 0, {"cast": false})
	Gfx.part(root, Gfx.box(0.42, 0.04, 0.04), 0x8a6a2a, 0.21, top - 0.2, 0, {"cast": false})
	var lan := Gfx.part(root, Gfx.sph(0.13, 10), 0, 0.42, top - 0.4, 0, {"mat": Gfx.glow(Color(2.6, 1.8, 0.8)), "cast": false})
	lan.scale.y = 1.3

## Vrai si l'eau arrive par le côté d (canal voisin qui se jette ici, ou producteur qui y verse).
static func _inflow(cc: Dictionary, d: Vector2i) -> bool:
	var n: Vector3 = cc.c + _v(d)
	var nc = cell_at(G.rkey(n))
	if nc != null:
		return nc.flow == -d
	return d == -cc.flow or _producer_at(n) != null

## Eau des rus : traînées claires et vaguelettes qui filent dans le sens du courant (`flow`, par instance),
## ronds dans l'eau là où le courant est nul (tourniquet). Vitesse `spd` (unités par seconde) réglée par `update`.
const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_toon, specular_disabled, depth_draw_opaque;
uniform vec4 base : source_color;
uniform vec3 glow : source_color;
uniform float spd = 1.6;
instance uniform vec2 flow = vec2(0.0);
varying vec3 wp;
float h1(float x) { return fract(sin(x * 12.9898) * 43758.5453); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz;
	float on = length(flow);
	float foam = 0.0;
	float wave = 0.0;
	if (on > 0.0) {
		vec2 f = flow / on;
		vec2 l = vec2(-f.y, f.x);
		float s = dot(p, f);
		float t = dot(p, l) * 5.0;
		float lane = floor(t);
		float r = h1(lane + 0.37);
		float ph = fract(s * 0.8 - TIME * spd * 0.8 * (0.85 + r * 0.3) + r);
		float dash = smoothstep(0.0, 0.06, ph) * (1.0 - smoothstep(0.16, 0.28, ph));
		float mid = 1.0 - abs(fract(t) - 0.5) * 2.0;
		foam = dash * smoothstep(0.35, 0.85, mid) * step(0.35, r);
		wave = sin(s * 6.0 - TIME * spd * 6.0 + sin(t * 1.3) * 1.5) * 0.5 + 0.5;
	} else {
		float d = length(p - NODE_POSITION_WORLD.xz);
		wave = sin(d * 14.0 - TIME * 4.0) * 0.5 + 0.5;
		foam = smoothstep(0.8, 1.0, wave) * (1.0 - smoothstep(0.2, 0.55, d)) * 0.6;
	}
	vec3 c = base.rgb * (0.9 + wave * 0.18);
	ALBEDO = mix(c, vec3(0.92, 1.0, 0.96), foam * 0.55);
	ALPHA = base.a + foam * 0.3;
	EMISSION = glow * (0.45 + foam * 0.5);
}
"""
static var _water: ShaderMaterial = null
static var _spd := -1.0

static func water_mat() -> Material:
	if _water == null:
		var sh := Shader.new()
		sh.code = WATER_SHADER
		_water = ShaderMaterial.new()
		_water.shader = sh
		var c := Style.tint(Color("#2f9a8e"))
		c.a = 0.55
		_water.set_shader_parameter("base", c)
		_water.set_shader_parameter("glow", Color("#1c5c55"))
	return _water

## ----------------------------------------------------------------- matières
## Sorte produite par un bâtiment de chaîne (fournisseur), "" sinon.
static func kind_of(id: String) -> String:
	for ch in D.CHAINS:
		if ch[0] == id:
			return ch[2]
	return ""

## Producteur (ou entrepôt, par son emprise ou son entrée des employés) d'où part un canal en p.
static func _producer_at(p: Vector3):
	var i := Nav.idx_of(p)
	var b = Nav.OCC.get(i)
	if b == null:
		b = Nav.ENT.get(i)
		if b != null and not D.STAFF_ONLY.has(b.id):
			b = null
	if b != null and b.build_k >= 1.0 and (kind_of(b.id) != "" or D.STAFF_ONLY.has(b.id)):
		return b
	return null

## Entrepôt : sorte à verser dans le canal, chacune à son tour parmi celles en stock ("" : rien).
## Seulement ce que le client au bout du canal accepte (n'importe quoi si un tourniquet partage le courant).
static func _depot_kind(b, cc: Dictionary) -> String:
	var end = _end_of(cc)
	var ks: Array = b.store.keys().filter(func(k): return b.depot_avail(k) > 0 and (end is bool or end != null and end != b and _client_at(_end_p, k) == end))
	if ks.is_empty():
		return ""
	ks.sort()
	cc.dk = (cc.get("dk", -1) + 1) % ks.size()
	return ks[cc.dk]

## Bout du canal parti de cc, en suivant le courant : le bâtiment qui s'y trouve (null : aucun),
## vrai si un tourniquet partage le courant en route. `_end_p` : la case du bout.
static var _end_p := Vector3.ZERO
static func _end_of(cc: Dictionary):
	var cur := cc
	for i in 400:
		if cur.turn:
			return true
		if cur.get("mouth") == "in" and G.RU_LINKS.has(cur.link):
			var o = G.CANALS.get(G.rkey(G.RU_LINKS[cur.link].b))
			if o == null:
				return null
			cur = o
			continue
		var p: Vector3 = cur.c + _v(cur.flow)
		var n = G.CANALS.get(G.rkey(p))
		if n != null and _sealed(n, -cur.flow):
			return null
		if n == null:
			_end_p = p
			var j := Nav.idx_of(p)
			var b = Nav.OCC.get(j)
			return b if b != null else Nav.ENT.get(j)
		if n.flow == -cur.flow:
			return null
		cur = n
	return null

## Client au bout du canal (emprise ou entrée des employés en p) qui accepte la sorte k ; null sinon.
static func _client_at(p: Vector3, k: String):
	var i := Nav.idx_of(p)
	var b = Nav.OCC.get(i)
	if b == null:
		b = Nav.ENT.get(i)
	if b == null or b.build_k < 1.0:
		return null
	if D.STAFF_ONLY.has(b.id):
		return b if b.depot_room(k) > 0 else null
	for ch in D.CHAINS:
		if ch[2] == k and ch[1] == b.id:
			return b if b.room_in(k) > 0 else null
	return null

static func _deliver(b, k: String) -> void:
	b.receive(k, 1)
	if G.seen(b.pos):
		Lbl.float_text(b.pos + Vector3(0, 3.4, 1.4), "+1 %s" % D.KIND[k][0], "w")

## ----------------------------------------------------------------- écoulement
static func update(dt: float) -> void:
	if G.CANALS.is_empty():
		return
	var step := D.CANAL_SPD * G.canal_fast() * dt
	# le courant dessiné suit celui des chargements (une case = 2 unités)
	var v := D.CANAL_SPD * G.canal_fast() * 2.0
	if v != _spd and _water != null:
		_spd = v
		_water.set_shader_parameter("spd", v)
	for k in G.CANALS:
		var cc: Dictionary = G.CANALS[k]
		if cc.turn and is_instance_valid(cc.spin):
			cc.spin.rotation.y += dt * 1.2
		var items: Array = cc.items
		# le plus avancé d'abord
		items.sort_custom(func(a, b): return a.t > b.t)
		var limit := 1.0
		var left := false
		for i in items.size():
			var it: Dictionary = items[i]
			var nt: float = minf(it.t + step, limit)
			if nt >= 1.0 and i == 0:
				# l'objet passé à la case suivante y est déjà rangé : on ne le retire que d'ici
				if _exit(cc, it):
					left = true
					limit = 1.0
					continue
				nt = 1.0
			it.t = maxf(it.t, nt)
			limit = it.t - GAP
		if left:
			items.remove_at(0)
	for lk in G.RU_LINKS:
		_link_step(G.RU_LINKS[lk], step)
	for k in G.CANALS:
		for it in G.CANALS[k].items:
			_place_item(G.CANALS[k], it)
	_feed_t -= dt
	if _feed_t <= 0:
		_feed_t = D.CANAL_FEED / G.canal_fast()
		_feed()

## Le chargement en bout de case passe à la suivante ou chez le client ; vrai s'il a quitté la case.
static func _exit(cc: Dictionary, it: Dictionary) -> bool:
	var outs: Array = [it.out]
	if cc.turn:
		outs = _turn_outs(cc, it)
	for d in outs:
		# entrée d'un pont ou d'un tunnel de ru : le chargement y passe s'il y a de la place
		if _sealed(cc, d):
			var L = G.RU_LINKS.get(cc.link)
			if L == null or not _room(L):
				continue
			it.t -= 1.0
			L.items.append(it)
			return true
		var p: Vector3 = cc.c + _v(d)
		var n = G.CANALS.get(G.rkey(p))
		if n != null:
			if n.flow == -d and not n.turn or _sealed(n, -d):
				continue
			if not _room(n):
				continue
			it.t -= 1.0
			it.inn = -d
			it.out = n.flow
			if n.turn:
				var o: Array = _turn_outs(n, it)
				if o.size():
					it.out = o[0]
			n.items.append(it)
			if cc.turn:
				cc.rot = (cc.rot + 1) % 4
			return true
		var b = _client_at(p, it.k)
		if b != null:
			_deliver(b, it.k)
			if is_instance_valid(it.n):
				it.n.queue_free()
			return true
	return false

## Sorties d'un tourniquet, en commençant par la suivante dans le tour.
static func _turn_outs(cc: Dictionary, it: Dictionary) -> Array:
	var outs := []
	for j in 4:
		var d: Vector2i = DIRS[(cc.rot + j) % 4]
		if d == it.inn:
			continue
		var p: Vector3 = cc.c + _v(d)
		var n = G.CANALS.get(G.rkey(p))
		if n != null and (n.flow != -d or n.turn) and not _sealed(n, -d):
			outs.append(d)
		elif n == null and (Nav.OCC.get(Nav.idx_of(p)) != null or Nav.ENT.has(Nav.idx_of(p))):
			outs.append(d)
	return outs if outs.size() else [cc.flow]

static func _room(cc: Dictionary) -> bool:
	for it in cc.items:
		if it.t < GAP:
			return false
	return true

## Les producteurs versent leur production dans les canaux qui partent de leurs côtés.
static func _feed() -> void:
	for k in G.CANALS:
		var cc: Dictionary = G.CANALS[k]
		var back: Vector3 = cc.c - _v(cc.flow)
		var b = _producer_at(back)
		if b == null or not _room(cc):
			continue
		var kd := ""
		if D.STAFF_ONLY.has(b.id):
			kd = _depot_kind(b, cc)
			if kd == "":
				continue
			b.store[kd] -= 1
		else:
			if b.out - b.res_out <= 0:
				continue
			b.out -= 1
			kd = kind_of(b.id)
		b.draw_stock()
		var it := {"k": kd, "t": 0.0, "inn": -cc.flow, "out": cc.flow, "n": _pad(kd)}
		cc.items.append(it)
		_place_item(cc, it)

static func _place_item(cc: Dictionary, it: Dictionary) -> void:
	var n: Node3D = it.n
	if not is_instance_valid(n):
		return
	var c: Vector3 = cc.c
	var a: Vector3 = c + _v(it.inn) * 0.5
	var e: Vector3 = c + _v(it.out) * 0.5
	var p: Vector3 = a.lerp(c, it.t * 2) if it.t < 0.5 else c.lerp(e, (it.t - 0.5) * 2)
	var y := U.height_at(c.x, c.z) + WY
	n.visible = true
	var L = G.RU_LINKS.get(cc.get("link", ""))
	if L != null:
		# moitié de case côté lien : le chargement monte au pont de ru ou plonge dans le tunnel
		var u: float = clampf((it.t - 0.5) * 2 if cc.mouth == "in" else (0.5 - it.t) * 2, 0.0, 1.0)
		if L.kind == "ru_pont":
			y = lerpf(y, L.top, smoothstep(0.0, 0.45, u))
		else:
			y -= u * 0.5
			n.visible = u < 0.9
	n.position = Vector3(p.x, y, p.z)
	var dv: Vector3 = (c - a) if it.t < 0.5 else (e - c)
	if dv.length_squared() > 0.001:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(dv.x, dv.z), 0.2)

## Feuille de nénuphar chargée.
static func _pad(k: String) -> Node3D:
	var n := Node3D.new()
	G.world.add_child(n)
	n.scale = Vector3.ONE * 1.25
	Gfx.part(n, Gfx.cyl(0.38, 0.38, 0.03, 14), 0x4f8a3a, 0, 0.03, 0, {"cast": false})
	Gfx.part(n, Gfx.box(0.03, 0.035, 0.3), 0x3a6a2a, 0.0, 0.035, -0.22, {"outline": false, "cast": false})
	var y := 0.05
	if Villager.ITEM_OF.has(k):
		var w := Chars.build_weapon(Villager.ITEM_OF[k], 0)
		w.scale = Vector3.ONE * 0.4
		w.rotation = Vector3(-PI / 2, 0, PI / 2)
		w.position = Vector3(0.3, y + 0.03, 0)
		n.add_child(w)
	match k:
		"ore":
			for i in 3:
				Gfx.part(n, G.ore_mesh(), 0x4a4650, (i - 1) * 0.12, y + 0.06, (i % 2) * 0.08 - 0.04).scale = Vector3.ONE * 0.6
		"orge":
			for i in 3:
				Gfx.part(n, Gfx.cyl(0.07, 0.09, 0.32, 8), 0xf0cc50, (i - 1) * 0.15, y + 0.06, 0).rotation.x = PI / 2
		"wood":
			for i in 3:
				Gfx.part(n, Gfx.cyl(0.07, 0.07, 0.48, 8), 0x8a5a2a, (i - 1) * 0.14, y + 0.07, 0).rotation.x = PI / 2
		"plank":
			for i in 3:
				Gfx.part(n, Gfx.box(0.1, 0.05, 0.44), 0xd8a860, (i - 1) * 0.105, y + 0.03 + (i % 2) * 0.05, 0)
		"mandra":
			Gfx.part(n, Gfx.sph(0.13, 8), 0xc89a6a, 0, y + 0.1, 0)
			Gfx.part(n, Gfx.cone(0.09, 0.22, 5), 0x4f9a3a, 0, y + 0.28, 0)
		"ess":
			Gfx.part(n, Gfx.cyl(0.05, 0.11, 0.3, 8), 0, 0, y + 0.15, 0, {"mat": Gfx.glow(Color(1.1, 0.6, 2.0)), "cast": false})
		"wax":
			Gfx.part(n, Gfx.cyl(0.16, 0.16, 0.12, 6), 0xf2c040, 0, y + 0.06, 0)
		"candle":
			for i in 2:
				Gfx.part(n, Gfx.cyl(0.05, 0.06, 0.4, 8), 0xf6ecd0, i * 0.14 - 0.07, y + 0.2, 0)
		"beer":
			Gfx.part(n, Gfx.cyl(0.14, 0.14, 0.3, 10), 0x8a5a2a, 0, y + 0.15, 0, {"tex": "wood"})
			Gfx.part(n, Gfx.cyl(0.155, 0.155, 0.04, 10), 0x4a4650, 0, y + 0.08, 0, {"cast": false})
			Gfx.part(n, Gfx.cyl(0.155, 0.155, 0.04, 10), 0x4a4650, 0, y + 0.24, 0, {"cast": false})
		_:
			for i in 2:
				Gfx.part(n, Gfx.box(0.3, 0.09, 0.13), 0xd98a3a, 0, y + 0.05 + i * 0.09, 0, {"em": 0x5a2a0a, "emi": 0.2})
	return n

## ----------------------------------------------------------------- ponts et tunnels de ru
## Le côté d de la case cc donne-t-il sur son pont ou son tunnel de ru ? (fermé aux rus voisins)
static func _sealed(cc, d: Vector2i) -> bool:
	if cc == null or cc.get("link") == null:
		return false
	var L = G.RU_LINKS.get(cc.link)
	if L == null:
		return false
	return d == (L.d if cc.mouth == "in" else -L.d)

static func is_mouth(k: String) -> bool:
	var cc = G.CANALS.get(k)
	return cc != null and cc.get("link") != null

static func link_name(kind: String) -> String:
	return "pont de ru" if kind == "ru_pont" else "tunnel de ru"

## Peut-on creuser là l'entrée ou la sortie d'un lien de cette sorte ? (vide si oui)
static func mouth_why(kind: String, c: Vector3) -> String:
	var k := G.rkey(c)
	var cc = G.CANALS.get(k)
	if cc != null:
		if cc.get("link") != null:
			return "Cette case est déjà l'entrée ou la sortie d'un pont ou d'un tunnel de ru."
		if cc.turn:
			return "Pas sur un tourniquet."
		if covered(k) or G.BRIDGES.has(k):
			return "Pas sous une route ni sous un pont."
	elif covered(k) or G.BRIDGES.has(k) or not can_place(c):
		return "L'entrée et la sortie se creusent sur une case libre ou sur un ru (ni route, ni bâtiment, ni eau)."
	if G.RU_SPAN.get(k, {}).has(kind):
		return "Un autre %s passe déjà ici." % link_name(kind)
	return ""

## Une case enjambée (ou traversée par-dessous) par un lien de cette sorte : vide si possible.
static func span_why(kind: String, s: Vector3) -> String:
	if absf(s.x) > U.TOWN_R - 1 or absf(s.z) > U.TOWN_R - 1:
		return "Hors de la ville."
	var i := Nav.idx_of(s)
	# plus tard : par-dessus (et sous) les bâtiments
	if Nav.OCC.get(i) != null or Nav.ENT.has(i):
		return "Le %s ne passe pas encore %s un bâtiment." % [link_name(kind), "par-dessus" if kind == "ru_pont" else "sous"]
	if U.fdist(s, U.CAVE_POS) < 9:
		return "Trop près de la grotte."
	var k := G.rkey(s)
	if G.RU_SPAN.get(k, {}).has(kind):
		return "Un autre %s passe déjà sur ce trajet." % link_name(kind)
	var cc = G.CANALS.get(k)
	if cc != null and cc.get("link") != null and G.RU_LINKS.has(cc.link) and G.RU_LINKS[cc.link].kind == kind:
		return "Un autre %s commence ou finit sur ce trajet." % link_name(kind)
	if kind == "ru_pont" and (G.BRIDGES.has(k) or G.RAMPS.has(k)):
		return "Le pont de ru ne passe pas au-dessus d'un pont."
	return ""

## Nombre de cases entre a et b (dans l'axe), -1 sinon.
static func _gap(a: Vector3, b: Vector3) -> int:
	if absf(a.x - b.x) > 0.1 and absf(a.z - b.z) > 0.1:
		return -1
	return roundi((absf(b.x - a.x) + absf(b.z - a.z)) / 2.0) - 1

static func link_cost(kind: String, a: Vector3, b: Vector3) -> int:
	var cost: int = maxi(_gap(a, b), 0) * D.RU_LINK_COST[kind]
	for c in [a, b]:
		if not G.CANALS.has(G.rkey(c)):
			cost += D.CANAL_COST
	return cost

## Pourquoi on ne peut pas poser ce lien de a à b (vide si on peut).
static func link_why(kind: String, a: Vector3, b: Vector3, pay := true) -> String:
	var n := _gap(a, b)
	if n < 0:
		return "Le %s va tout droit : la sortie se pose dans l'axe de l'entrée." % link_name(kind)
	if n < 1:
		return "Laissez au moins une case entre l'entrée et la sortie."
	if n > D.RU_LINK_MAX:
		return "Trop long : %d cases au plus entre l'entrée et la sortie." % D.RU_LINK_MAX
	for c in [a, b]:
		var w := mouth_why(kind, c)
		if w != "":
			return w
	var d := _dir_of(b - a)
	for i in range(1, n + 1):
		var w := span_why(kind, a + _v(d) * i)
		if w != "":
			return w
	if pay and G.gold < link_cost(kind, a, b):
		return "Pas assez d'or (%d)." % link_cost(kind, a, b)
	return ""

## Pose un pont (kind "ru_pont") ou un tunnel de ru ("ru_tunnel") de l'entrée a à la sortie b ; vrai si posé.
static func add_link(kind: String, a: Vector3, b: Vector3, pay := true) -> bool:
	a = G.cell_of(a)
	b = G.cell_of(b)
	var why := link_why(kind, a, b, pay)
	if why != "":
		G.message(why)
		return false
	var d := _dir_of(b - a)
	var n := _gap(a, b)
	var gold0: int = G.gold
	if not pay:
		G.gold += 2 * D.CANAL_COST
	for c in [a, b]:
		var cc = G.CANALS.get(G.rkey(c))
		if cc == null:
			if not put(c, d):
				G.gold = gold0
				return false
		elif cc.flow != d:
			cc.flow = d
	if pay:
		var cost: int = n * D.RU_LINK_COST[kind]
		G.gold -= cost
		G.outgo["bâtiments"] = G.outgo.get("bâtiments", 0) + cost
	else:
		G.gold = gold0
	var key := "%s:%s" % [kind, G.rkey(a)]
	var top := -INF
	for i in n + 2:
		var q: Vector3 = a + _v(d) * i
		top = maxf(top, U.height_at(q.x, q.z))
	var L := {"key": key, "kind": kind, "a": a, "b": b, "d": d, "n": n, "top": top + D.RU_PONT_H, "items": [], "node": null}
	G.RU_LINKS[key] = L
	G.CANALS[G.rkey(a)].link = key
	G.CANALS[G.rkey(a)].mouth = "in"
	G.CANALS[G.rkey(b)].link = key
	G.CANALS[G.rkey(b)].mouth = "out"
	for i in range(1, n + 1):
		var sk := G.rkey(a + _v(d) * i)
		if not G.RU_SPAN.has(sk):
			G.RU_SPAN[sk] = {}
		G.RU_SPAN[sk][kind] = key
	_draw_link(L)
	_redraw_around(a)
	_redraw_around(b)
	Fx.sfx("build")
	return true

## Retire le lien (les cases d'entrée et de sortie restent des rus) ; prix rendu.
static func remove_link(key: String, refund := true) -> void:
	var L = G.RU_LINKS.get(key)
	if L == null:
		return
	for it in L.items:
		if is_instance_valid(it.n):
			it.n.queue_free()
	if is_instance_valid(L.node):
		L.node.queue_free()
	G.RU_LINKS.erase(key)
	for c in [L.a, L.b]:
		var cc = G.CANALS.get(G.rkey(c))
		if cc != null and cc.get("link") == key:
			cc.erase("link")
			cc.erase("mouth")
	for i in range(1, L.n + 1):
		var sk := G.rkey(L.a + _v(L.d) * i)
		if G.RU_SPAN.has(sk):
			G.RU_SPAN[sk].erase(L.kind)
			if G.RU_SPAN[sk].is_empty():
				G.RU_SPAN.erase(sk)
	if refund:
		G.gold += L.n * D.RU_LINK_COST[L.kind]
	_redraw_around(L.a)
	_redraw_around(L.b)

## Lien sous la pioche de démolition en c : entrée ou sortie d'abord, puis pont de ru (dessus) ;
## le tunnel seulement s'il n'y a plus de ru sur la case (on démolit de haut en bas). "" : aucun.
static func link_at(c: Vector3) -> String:
	var k := G.rkey(c)
	var cc = G.CANALS.get(k)
	if cc != null and cc.get("link") != null:
		return cc.link
	var sp: Dictionary = G.RU_SPAN.get(k, {})
	if sp.has("ru_pont"):
		return sp.ru_pont
	if sp.has("ru_tunnel") and cc == null:
		return sp.ru_tunnel
	return ""

## Un lien passe-t-il sous l'emprise (centre p, demi-côté h) ? Les bâtiments ne s'y posent pas encore.
static func spans(p: Vector3, h: float) -> bool:
	for k in G.RU_SPAN:
		var xz: PackedStringArray = k.split(",")
		if absf(float(xz[0]) - p.x) < h and absf(float(xz[1]) - p.z) < h:
			return true
	return false

## Avance les chargements dans le lien (t : de 0 à n cases) ; au bout, ils passent dans la case de sortie.
static func _link_step(L: Dictionary, step: float) -> void:
	var items: Array = L.items
	items.sort_custom(func(a, b): return a.t > b.t)
	var limit := float(L.n)
	var left := false
	for i in items.size():
		var it: Dictionary = items[i]
		var nt: float = minf(it.t + step, limit)
		if nt >= L.n and i == 0:
			var ex = G.CANALS.get(G.rkey(L.b))
			if ex != null and _room(ex):
				it.t = nt - L.n
				it.inn = -L.d
				it.out = ex.flow
				ex.items.append(it)
				left = true
				limit = float(L.n)
				continue
			nt = float(L.n)
		it.t = maxf(it.t, nt)
		limit = it.t - GAP
	if left:
		items.remove_at(0)
	for it in items:
		var n: Node3D = it.n
		if not is_instance_valid(n):
			continue
		var p: Vector3 = L.a + _v(L.d) * (0.5 + it.t)
		if L.kind == "ru_pont":
			n.visible = true
			n.position = Vector3(p.x, L.top, p.z)
			n.rotation.y = lerp_angle(n.rotation.y, atan2(L.d.x, L.d.y), 0.2)
		else:
			n.visible = false
			n.position = Vector3(p.x, U.height_at(p.x, p.z) - 1.5, p.z)

## Case enjambée libre (ni route, ni ru, ni pont) : on peut y poser une pile ou un regard.
static func _free_cell(s: Vector3) -> bool:
	var k := G.rkey(s)
	return not (G.ROADS.has(k) or G.SROADS.has(k) or G.CANALS.has(k) or G.BRIDGES.has(k) or G.RAMPS.has(k))

## Bout du lien dans la case d'entrée ou de sortie (côté a, latéral lat).
static func _link_end(root: Node3D, cc: Dictionary, L: Dictionary, a: Vector3, lat: Vector3) -> void:
	var gy := U.height_at(cc.c.x, cc.c.z)
	if L.kind == "ru_tunnel":
		# fronton de grès au bord de la case, voûte noire où l'eau s'engouffre
		var q := a * 0.86
		Gfx.part(root, Gfx.box(absf(lat.x) * 2.0 + absf(a.x) * 0.28, 1.25, absf(lat.z) * 2.0 + absf(a.z) * 0.28), STONE, q.x, BED + 0.62, q.z, {"tex": "stone"})
		Gfx.part(root, Gfx.box(absf(lat.x) * 2.15 + absf(a.x) * 0.4, 0.12, absf(lat.z) * 2.15 + absf(a.z) * 0.4), CAP, q.x, BED + 1.3, q.z, {"tex": "stone"})
		var hole := a * 0.7
		var hy := WY + 0.25
		Gfx.part(root, Gfx.box(absf(lat.x) * 0.84 + absf(a.x) * 0.06, 0.7, absf(lat.z) * 0.84 + absf(a.z) * 0.06), 0x14121a, hole.x, hy, hole.z, {"outline": false, "cast": false})
		var arc := Gfx.part(root, Gfx.arc_mesh(0.42, 0.08, PI, 12, 6), CAP, hole.x, hy, hole.z, {"tex": "stone"})
		arc.rotation.y = atan2(lat.x, lat.z) + PI / 2
		# clef de voûte : une rune turquoise
		Gfx.part(root, Gfx.box(0.14, 0.14, 0.14), 0, hole.x, hy + 0.5, hole.z, {"mat": Gfx.glow(Color(0.6, 2.0, 1.8)), "cast": false})
		return
	# pont de ru : colonne d'eau enchantée qui monte jusqu'à l'auge, tour de grès derrière
	var h: float = L.top - gy
	var col := a * 0.3
	var wcol := Gfx.part(root, Gfx.cyl(0.33, 0.33, h - WY, 14), 0, col.x, WY + (h - WY) / 2, col.z, {"mat": water_mat(), "cast": false})
	wcol.set_instance_shader_parameter("flow", Vector2.ZERO)
	for i in 3:
		var ry: float = WY + (h - WY) * (0.25 + i * 0.28)
		var ring := Gfx.part(root, Gfx.arc_mesh(0.42, 0.045, TAU, 20, 6), 0, col.x, ry, col.z, {"mat": Gfx.glow(Color(0.6, 2.0, 1.8)), "cast": false, "outline": false})
		ring.rotation.x = PI / 2
	var tw := a * 0.8
	Gfx.part(root, Gfx.box(absf(lat.x) * 1.6 + absf(a.x) * 0.4, h + 0.3 - BED, absf(lat.z) * 1.6 + absf(a.z) * 0.4), STONE, tw.x, BED + (h + 0.3 - BED) / 2, tw.z, {"tex": "stone"})

## Le pont de ru (auge de grès sur piles, de colonne à colonne) ; le tunnel : regards sur les cases libres.
static func _draw_link(L: Dictionary) -> void:
	if is_instance_valid(L.node):
		L.node.queue_free()
	var root := Node3D.new()
	G.world.add_child(root)
	L.node = root
	var a: Vector3 = L.a
	var dv := Vector3(L.d.x, 0, L.d.y)
	var lat := Vector3(-dv.z, 0, dv.x)
	if L.kind == "ru_tunnel":
		for i in range(1, L.n + 1):
			var s: Vector3 = a + _v(L.d) * i
			if not _free_cell(s):
				continue
			var y := U.height_at(s.x, s.z)
			Gfx.part(root, Gfx.cyl(0.42, 0.46, 0.14, 12), CAP, s.x, y + 0.05, s.z, {"tex": "stone"})
			Gfx.part(root, Gfx.cyl(0.3, 0.3, 0.02, 12), 0x2a2830, s.x, y + 0.125, s.z, {"cast": false})
			for j in 3:
				var g := Gfx.part(root, Gfx.box(0.56, 0.03, 0.05), 0x6a6460, s.x, y + 0.14, s.z + (j - 1) * 0.15, {"cast": false})
				g.rotation.y = atan2(lat.x, lat.z) - PI / 2
			if G.world.has_method("clear_flora"):
				G.world.clear_flora(s.x - 0.6, s.z - 0.6, s.x + 0.6, s.z + 0.6)
		return
	var top: float = L.top
	var p0: Vector3 = a + dv * 0.8
	var p1: Vector3 = L.b - dv * 0.8
	var mid := (p0 + p1) / 2
	var ln := p0.distance_to(p1)
	var sx := absf(dv.x) * ln + absf(lat.x) * 1.5
	var sz := absf(dv.z) * ln + absf(lat.z) * 1.5
	# fond et bords de l'auge
	Gfx.part(root, Gfx.box(sx, 0.3, sz), STONE, mid.x, top - 0.35, mid.z, {"tex": "stone"})
	for i in [-1.0, 1.0]:
		var e: Vector3 = mid + lat * i * 0.66
		Gfx.part(root, Gfx.box(absf(dv.x) * ln + absf(lat.x) * 0.2, 0.42, absf(dv.z) * ln + absf(lat.z) * 0.2), CAP, e.x, top - 0.05, e.z, {"tex": "stone"})
	var wm := Gfx.part(root, Gfx.box(absf(dv.x) * (ln + 0.8) + absf(lat.x) * 1.1, 0.04, absf(dv.z) * (ln + 0.8) + absf(lat.z) * 1.1), 0, mid.x, top - 0.02, mid.z, {"mat": water_mat(), "cast": false})
	wm.set_instance_shader_parameter("flow", Vector2(L.d))
	# piles sur les cases libres, arceau sous l'auge partout ailleurs
	for i in range(1, L.n + 1):
		var s: Vector3 = a + _v(L.d) * i
		var y := U.height_at(s.x, s.z)
		if _free_cell(s):
			var h: float = top - 0.5 - y
			Gfx.part(root, Gfx.box(absf(dv.x) * 0.6 + absf(lat.x) * 1.2, h + 0.3, absf(dv.z) * 0.6 + absf(lat.z) * 1.2), STONE, s.x, y - 0.3 + (h + 0.3) / 2, s.z, {"tex": "stone"})
			if G.world.has_method("clear_flora"):
				G.world.clear_flora(s.x - 0.8, s.z - 0.8, s.x + 0.8, s.z + 0.8)
