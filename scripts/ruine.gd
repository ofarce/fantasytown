class_name Ruine
## Dégâts et réparations : un bâtiment abîmé se répare contre de l'or (`repair`, prix `repair_cost` : part de sa
## valeur selon les dégâts, `D.REPAIR_K`) ; un bâtiment détruit laisse une ruine (`note`, appelé par `Building.hit`,
## liste `G.ruins` : id, place, façade, niveau, donc sauvegardée) qu'on rebâtit à prix réduit, niveaux compris
## (`rebuild`, `D.REBUILD_K`). Après une bataille (`ask`, `G.repair_ask`), l'interface propose « Tout réparer »
## et « Tout rebâtir » (`hud.render_repair`). Décombres dessinés par `sync` (`nodes`, refaits après un chargement).

static var nodes := {}

static func key(r: Dictionary) -> String:
	return "%d,%d" % [roundi(r.x), roundi(r.z)]

static func value(id: String, lv: int) -> int:
	return int(D.B[id].cost) * maxi(1, lv)

## ----------------------------------------------------------------- réparations
static func damaged() -> Array:
	return G.buildings.filter(func(b): return b.build_k >= 1.0 and b.hp > 0 and b.hp < b.max_hp)

static func repair_cost(b) -> int:
	if b.hp >= b.max_hp:
		return 0
	return maxi(1, ceili(value(b.id, b.lv) * D.REPAIR_K * (1.0 - b.hp / b.max_hp)))

static func repair(b, quiet := false) -> bool:
	var c := repair_cost(b)
	if c == 0 or not G.spend(c, "réparations"):
		return false
	b.hp = b.max_hp
	b.bar.set_hp(1.0)
	b.bar.show = false
	if not quiet:
		Lbl.float_text(b.pos + Vector3(0, 4, 0), "Comme neuf !", "g")
		Fx.sfx("build", b.pos)
	return true

static func repair_all_cost() -> int:
	return damaged().map(func(b): return repair_cost(b)).reduce(func(a, c): return a + c, 0)

## Répare tout ce que la caisse permet, les moins chers d'abord ; rend le nombre de bâtiments réparés.
static func repair_all() -> int:
	var list := damaged()
	list.sort_custom(func(a, b): return repair_cost(a) < repair_cost(b))
	var n := 0
	for b in list:
		if G.gold < repair_cost(b):
			break
		if repair(b, true):
			n += 1
			Fx.burst(b.pos + Vector3(0, 2.5, 0), 0xf2c23a, 0.6)
	if n > 0:
		Fx.sfx("build")
	G.message("%d bâtiment%s réparé%s." % [n, "s" if n > 1 else "", "s" if n > 1 else ""] if n > 0 else "Pas assez d'or pour réparer.", 4)
	return n

## ----------------------------------------------------------------- ruines
static func note(b) -> void:
	if b.build_k < 1.0:
		return
	var r := {"id": b.id, "x": b.pos.x, "z": b.pos.z, "face": b.face_a, "lv": b.lv}
	for o in G.ruins:
		if key(o) == key(r):
			return
	G.ruins.append(r)
	sync()

static func rebuild_cost(r: Dictionary) -> int:
	return ceili(value(r.id, r.lv) * D.REBUILD_K)

static func rebuild_why(r: Dictionary) -> String:
	if not G.can_place(Vector3(r.x, 0, r.z), r.id):
		return "La place est prise."
	if G.gold < rebuild_cost(r):
		return "Il manque %d or." % (rebuild_cost(r) - G.gold)
	return ""

static func rebuild(r: Dictionary, quiet := false) -> bool:
	if rebuild_why(r) != "" or not G.spend(rebuild_cost(r), "réparations"):
		return false
	G.ruins.erase(r)
	var nb := Building.new(r.id, r.x, r.z)
	nb.paid = rebuild_cost(r)
	if not Site.FIXED.has(r.id):
		nb.set_facing(r.face)
	nb.lv = r.lv
	G.buildings.append(nb)
	if nb.lv > 1:
		# la parure de niveau se pose une fois le chantier fini (`step`)
		_dress.append(nb)
	if not quiet:
		Fx.sfx("build", nb.pos)
		G.compute_net()
	sync()
	return true

static func rebuild_all_cost() -> int:
	return G.ruins.map(func(r): return rebuild_cost(r)).reduce(func(a, c): return a + c, 0)

## Rebâtit tout ce que la caisse permet : la taverne et les murs d'abord, puis les moins chers.
static func rebuild_all() -> int:
	var list: Array = G.ruins.duplicate()
	list.sort_custom(func(a, b): return rebuild_cost(a) - (100000 if a.id == "taverne" else 0) < rebuild_cost(b) - (100000 if b.id == "taverne" else 0))
	var n := 0
	for r in list:
		if rebuild(r, true):
			n += 1
	if n > 0:
		G.compute_net()
		Fx.sfx("build")
	var left: int = G.ruins.size()
	G.message(("%d bâtiment%s rebâti%s.%s" % [n, "s" if n > 1 else "", "s" if n > 1 else "", " %d ruine%s en attente (or ou place)." % [left, "s" if left > 1 else ""] if left else ""]) if n > 0 else "Rien n'a pu être rebâti : pas assez d'or, ou la place est prise.", 5)
	return n

static func forget_all() -> void:
	G.ruins.clear()
	sync()

## Propose les réparations après une bataille, s'il y a quelque chose à réparer.
static func ask() -> void:
	G.repair_ask = damaged().size() > 0 or G.ruins.size() > 0
	if G.hud: G.hud.render_repair()

## ----------------------------------------------------------------- décombres
static var _t := 0.0
static var _dress := []
static func step(dt: float) -> void:
	for b in _dress.duplicate():
		if not G.buildings.has(b):
			_dress.erase(b)
		elif b.build_k >= 1.0:
			_dress.erase(b)
			Parure.apply(b, false)
	_t += dt
	if _t < 1.0:
		return
	_t = 0.0
	# une ruine recouverte par un nouveau bâtiment disparaît
	for r in G.ruins.duplicate():
		for b in G.buildings:
			if absf(b.pos.x - r.x) < b.half + 0.9 and absf(b.pos.z - r.z) < b.half + 0.9:
				G.ruins.erase(r)
				break
	sync()
	if G.repair_ask and G.hud:
		if damaged().is_empty() and G.ruins.is_empty():
			G.repair_ask = false
		G.hud.render_repair()

static func sync() -> void:
	if G.world == null:
		return
	var keep := {}
	for r in G.ruins:
		keep[key(r)] = true
		if not nodes.has(key(r)) or not is_instance_valid(nodes[key(r)]):
			nodes[key(r)] = _rubble(r)
	for k in nodes.keys():
		if not keep.has(k):
			if is_instance_valid(nodes[k]):
				nodes[k].queue_free()
			nodes.erase(k)

static func _rubble(r: Dictionary) -> Node3D:
	var n := Node3D.new()
	var h: float = D.half_of(r.id)
	n.position = Vector3(r.x, U.height_at(r.x, r.z), r.z)
	G.world.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key(r))
	var roof: int = Color(BLook.ROOF.get(r.id, "#8a5a3a")).to_rgba32() >> 8
	# pans de mur restés debout aux angles, gravats, poutres calcinées, tuiles
	for i in 3:
		var a := i * TAU / 3.0 + rng.randf_range(0, 1.0)
		var w := rng.randf_range(0.5, 0.9) * h
		var hh := rng.randf_range(0.5, 1.5)
		var p := Gfx.part(n, Gfx.box(w, hh, 0.35), 0xb8a890, cos(a) * h * 0.75, hh / 2, sin(a) * h * 0.75, {"tex": "stone"})
		p.rotation.y = -a + PI / 2 + rng.randf_range(-0.3, 0.3)
	for i in int(6 + h * 4):
		var s := rng.randf_range(0.22, 0.5)
		var p := Gfx.part(n, Gfx.box(s, s * 0.7, s * 0.9), [0xa89880, 0x8f8272, 0xc4b49a][i % 3], rng.randf_range(-h, h) * 0.8, s * 0.3, rng.randf_range(-h, h) * 0.8)
		p.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0, 3.1), rng.randf_range(-0.4, 0.4))
	for i in 4:
		var l := rng.randf_range(0.8, 1.4) * h
		var p := Gfx.part(n, Gfx.box(l, 0.16, 0.16), 0x3a2a1e, rng.randf_range(-h, h) * 0.5, rng.randf_range(0.15, 0.6), rng.randf_range(-h, h) * 0.5)
		p.rotation = Vector3(0, rng.randf_range(0, 3.1), rng.randf_range(-0.5, 0.5))
	for i in 5:
		var p := Gfx.part(n, Gfx.box(0.5, 0.06, 0.4), roof, rng.randf_range(-h, h) * 0.7, 0.12, rng.randf_range(-h, h) * 0.7, {"outline": false})
		p.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, 3.1), 0)
	return n
