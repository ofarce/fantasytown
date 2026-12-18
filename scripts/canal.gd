class_name Canal
## Rus enchantés en jeu : canaux de grès creusés dans le sol (le sol est percé par l'alpha du masque des routes),
## en plus des routes des employés. Chaque case a un sens (`flow`) ; les feuilles de nénuphar chargées avancent
## de case en case jusqu'à un client (porte de service ou emprise) qui reçoit la matière.
## Source : un producteur de chaîne (D.CHAINS) dont un canal part d'un de ses côtés ; il y verse sa production.
## Tourniquet : case qui envoie les chargements tour à tour vers chacune de ses sorties.
## Une route (des héros ou des employés) tracée sur un canal le couvre : le canal passe dessous.
## État : G.CANALS (clé de case → {flow, turn, node, items, rot, spin}).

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

static func clear_all() -> void:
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
	for d in DIRS:
		if _open(cc, d):
			conn.append(d)
	for d in conn:
		var a := Vector3(d.x, 0, d.y)
		var mid := a * (W + 1.0) * 0.5
		var arm := Gfx.part(root, Gfx.box(absf(d.x) * t + absf(d.y) * W * 2, 0.04, absf(d.y) * t + absf(d.x) * W * 2), 0, mid.x, WY, mid.z, {"mat": wm, "cast": false})
		arm.set_instance_shader_parameter("flow", Vector2(-d if _inflow(cc, d) else d))
	seed(hash(G.rkey(c)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_stone(root, sx * (W + t / 2), sz * (W + t / 2), t, t)
	for d in DIRS:
		if conn.has(d):
			continue
		var a := Vector3(d.x, 0, d.y)
		var lat := Vector3(-d.y, 0, d.x)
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
		var p: Vector3 = cur.c + _v(cur.flow)
		var n = G.CANALS.get(G.rkey(p))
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
		var p: Vector3 = cc.c + _v(d)
		var n = G.CANALS.get(G.rkey(p))
		if n != null:
			if n.flow == -d and not n.turn:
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
		if n != null and (n.flow != -d or n.turn):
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
	n.position = Vector3(p.x, U.height_at(c.x, c.z) + WY, p.z)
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
