class_name Building
extends RefCounted
## Un bâtiment posé : stocks, employé, production, défense, destruction.

var id: String
var d: Dictionary
var hp: float
var max_hp: float
var half: int
var cd := 0.0
var t := 0.0
var g: Node3D
var bar: Lbl
var stk: Lbl
var guard_slots := 0
var guards_hired := 0
var inp := 0
var out := 0
var res_in := 0
var res_out := 0
var prod := 0.0
var working := false
var needs := false
var worker = null
var res: Array = []
var horses: Array = []
var connected := false
var cells: Array = []
var _pile := -1
var is_v := false
var lvl := 1
## aventuriers attablés / logés / en route (taverne, auberge)
var guests: Array = []
## guilde : [aventurier, temps d'attente]
var queue: Array = []
var fights := 0
var formed := 0
## or payé à la construction (remboursé à la démolition)
var paid := 0
var door_pos = null
var flag_cloth: MeshInstance3D = null
var flag_state := ""
var sel_ring: MeshInstance3D
var food_t := 0.0

var pos: Vector3:
	get: return g.position

var name: String:
	get: return d.name

func _init(bid: String, x: float, z: float) -> void:
	id = bid
	d = D.B[id]
	max_hp = d.hp
	hp = max_hp
	half = D.half_of(id)
	t = U.rnd(0, 3)
	g = BMesh.make(id)
	Style.light_building(g, float(D.HALF.get(id, 2)))
	g.position = Vector3(x, 0, z)
	G.world.add_child(g)
	bar = Lbl.hp_bar(g, 7.6 if id == "tour" else 5.2, true)
	bar.show = false
	g.scale = Vector3(1, 0.02, 1)
	var gg := g
	G.anim(0.55, func(k: float): gg.scale = Vector3(1, maxf(0.02, U.ease_back(k)), 1), Callable(), gg)
	Fx.puff(Vector3(x, 0, z), "", 0xe8d8b8, 12)
	inp = 3 if (id == "forgeron" or id == "archerie") else (2 if id == "temple" else 0)
	needs = D.needs_worker(id)
	connected = G.linked(g.position, half)
	if id == "porte":
		var nb := func(dx: float, dz: float): return Nav.OCC.get(Nav.idx_of(Vector3(x + dx, 0, z + dz)))
		var wx := false
		var wz := false
		for b in [nb.call(2, 0), nb.call(-2, 0)]:
			if b != null and D.WALLISH.has(b.id): wx = true
		for b in [nb.call(0, 2), nb.call(0, -2)]:
			if b != null and D.WALLISH.has(b.id): wz = true
		var rx: bool = G.ROADS.has(G.rkey(Vector3(x + 2, 0, z))) or G.ROADS.has(G.rkey(Vector3(x - 2, 0, z)))
		if (wz and not wx) or (not wx and not wz and rx):
			g.rotation.y = PI / 2
	for ox in range(-half + 1, half, 2):
		for oz in range(-half + 1, half, 2):
			cells.append(Nav.idx_of(Vector3(x + ox, 0, z + oz)))
	for k in cells:
		Nav.set_occ(k, self)
	door_pos = G.road_door(g.position, half)
	if needs:
		_make_flag()
	sel_ring = Gfx.ring(0xffd447)
	sel_ring.scale = Vector3(half * 1.25, 0.15, half * 1.25)
	g.add_child(sel_ring)
	sel_ring.visible = false
	if not D.WALLISH.has(id):
		stk = Lbl.stock(g, 7.0 if id == "tour" else (2.2 if id == "arene" else 4.6))
		draw_stock()

## Petit drapeau d'activité : vert = employé au travail, orange = employé absent, rouge = pas d'employé.
func _make_flag() -> void:
	var f := Node3D.new()
	var h := 6.2 if id == "tour" else 3.6
	f.position = Vector3(half - 0.35, 0, half - 0.35)
	g.add_child(f)
	Gfx.part(f, Gfx.cyl(0.05, 0.06, h, 6), 0x5a3720, 0, h / 2, 0)
	Gfx.part(f, Gfx.sph(0.09, 6), 0xffd447, 0, h + 0.05, 0, {"outline": false})
	var pivot := Node3D.new()
	pivot.position = Vector3(0, h - 0.3, 0)
	f.add_child(pivot)
	flag_cloth = Gfx.part(pivot, Gfx.box(0.7, 0.45, 0.04), 0xd4432c, 0.37, 0, 0)
	f.set_meta("pivot", pivot)
	g.set_meta("wflag", f)

func flag_kind() -> String:
	if worker == null:
		return "red"
	return "green" if is_open() else "orange"

func _update_flag() -> void:
	if flag_cloth == null:
		return
	var k := flag_kind() if connected else "red"
	if k != flag_state:
		flag_state = k
		flag_cloth.material_override = Gfx.mat({"green": 0x4cc23a, "orange": 0xf29a1e, "red": 0xd4432c}[k])
	(g.get_meta("wflag").get_meta("pivot") as Node3D).rotation.y = sin(t * 3.2) * 0.3

func room() -> int:
	return D.ROOM.get(id, 999)

func has_room(n: int = 1) -> bool:
	return guests.size() + n <= room()

func res_cap() -> int:
	return D.HOUSE_CAP + 2 * (lvl - 1)

func upgrade_cost() -> int:
	return 40 * lvl

func can_upgrade() -> bool:
	return id == "maison" and lvl < D.HOUSE_MAX_LVL

func upgrade() -> void:
	if not can_upgrade() or not G.spend(upgrade_cost()):
		return
	lvl += 1
	BMesh.house_level(g, lvl)
	Fx.puff(pos, "Niveau %d !" % lvl, 0xe8d8b8, 10)
	Fx.sfx("build")
	draw_stock()
	G.assign_homes()

func focus(on: bool) -> void:
	sel_ring.visible = on
	bar.show = on or hp < max_hp
	if on:
		bar.set_hp(hp / max_hp)

func status_text() -> String:
	if not connected:
		return "Non relié à la route"
	if not needs:
		return "En service"
	if worker == null:
		return "Sans employé"
	if is_open():
		return "%s travaille" % worker.first
	return "%s : %s" % [worker.first, worker.status_text().to_lower()]

func is_open() -> bool:
	return connected and (not needs or (worker != null and worker.job == self and worker.state == "work"))

func cap(k: String) -> int:
	return D.STOCK[id].get(k, 0) if D.STOCK.has(id) else 0

func draw_stock() -> void:
	if stk == null:
		return
	var rows := []
	if not connected:
		rows.append(["Non relié à la route", "no"])
	if id == "ecurie": rows.append(["Chevaux %d/4" % horses.size(), "ok"])
	if id == "maison": rows.append(["Habitants %d/%d%s" % [res.size(), res_cap(), (" · niv. %d" % lvl) if lvl > 1 else ""], "ok"])
	if id == "taverne": rows.append(["Attablés %d/%d" % [guests.size(), room()], "away" if guests.size() >= room() else "ok"])
	if id == "auberge": rows.append(["Clients %d/%d" % [guests.size(), room()], "away" if guests.size() >= room() else "ok"])
	if id == "guilde" and queue.size(): rows.append(["Cherchent un groupe : %d" % queue.size(), "ok"])
	if id == "arene" and fights: rows.append(["Bagarres : %d" % fights, "ok"])
	if id == "champ": rows.append(["Orge %d/%d" % [out, cap("out")], "", "orge"])
	if id == "brasserie": rows.append(["Orge %d/%d" % [inp, cap("inp")], "", "orge"])
	if id == "poste" and (guards_hired or guard_slots):
		rows.append(["Gardes %d%s" % [guards_hired, (" · %d à pourvoir" % guard_slots) if guard_slots else ""], "away" if guard_slots else "ok"])
	if id == "bucheron": rows.append(["Bois %d/%d" % [out, cap("out")], "", "wood"])
	if id == "carriere": rows.append(["Pierre %d/%d" % [out, cap("out")], "", "stone"])
	if id == "archerie" or id == "temple": rows.append(["Bois %d/%d" % [inp, cap("inp")], "", "wood"])
	if id == "mine": rows.append(["Minerai %d/%d" % [out, cap("out")], "", "ore"])
	if id == "fonderie":
		rows.append(["Minerai %d/%d" % [inp, cap("inp")], "", "ore"])
		rows.append(["Lingots %d/%d" % [out, cap("out")], "", "ing"])
	if id == "forgeron": rows.append(["Lingots %d/%d" % [inp, cap("inp")], "", "ing"])
	stk.set_rows(rows)
	stk.show = rows.size() > 0
	if _pile == out:
		return
	_pile = out
	if not g.has_meta("pile"):
		return
	var pile: Node3D = g.get_meta("pile")
	Gfx.clear_children(pile)
	for i in out:
		var nc := {"cast": false}
		if id == "carriere":
			Gfx.part(pile, Gfx.box(0.36, 0.3, 0.36), 0xc8c4b8 if i % 2 else 0xb4b0a4, (i % 3 - 1) * 0.4, 0.15 + (i / 6) * 0.3, ((i / 3) % 2) * 0.4 - 0.2, nc)
		elif id == "bucheron":
			Gfx.part(pile, Gfx.cyl(0.13, 0.13, 0.9, 8), 0x8a5a2a if i % 2 else 0x9a6434, 0, 0.13 + (i / 3) * 0.24, (i % 3 - 1) * 0.27, nc).rotation.z = PI / 2
		elif id == "mine":
			Gfx.part(pile, G.ore_mesh(), 0x4a4650, (i % 3 - 1) * 0.28, 0.15 + (i / 3) * 0.22, ((i * 7) % 3 - 1) * 0.15, nc)
		elif id == "champ":
			Gfx.part(pile, Gfx.cyl(0.14, 0.16, 0.6, 8), 0xf0cc50, (i % 3 - 1) * 0.32, 0.3, (i / 3) * -0.32, nc)
		else:
			Gfx.part(pile, Gfx.box(0.36, 0.12, 0.16), 0xd8dce6, (i % 2) * 0.4 - 0.2, 0.06 + (i / 4) * 0.13, ((i / 2) % 2) * 0.2 - 0.1, {"cast": false, "em": 0x8aa0ff, "emi": 0.2})

## Porte : la case de route reliée la plus proche du bâtiment (on ne marche pas dans l'herbe).
func door() -> Vector3:
	if door_pos != null:
		return door_pos
	return pos + Vector3(0, 0, half + 0.9)

## Places assises en terrasse (taverne), en coordonnées du monde.
func seat(i: int) -> Dictionary:
	var ss: Array = g.get_meta("seats")
	var s: Array = ss[i % ss.size()]
	return {"p": g.to_global(Vector3(s[0], 0, s[1])), "look": g.to_global(Vector3(s[2], 0, s[3]))}

func free_seat() -> int:
	var used := guests.map(func(a): return a.seat)
	for i in room():
		if not used.has(i):
			return i
	return 0

func _produce(dt: float, every: float, text: String, cls: String, nsparks: int, spread: float, dz: float) -> void:
	prod += dt
	if prod >= every:
		prod = 0
		out += 1
		draw_stock()
		Lbl.float_text(pos + Vector3(0, 3.2, 1), text, cls)
		for i in nsparks:
			Fx.spark(pos + Vector3(U.rnd(-spread, spread), 0.8, dz))

func update(dt: float) -> void:
	t += dt
	if stk != null and randf() < dt * 4:
		draw_stock()
	if id == "mine" and is_open() and out < cap("out"):
		_produce(dt, 7, "+1 minerai", "w", 6, 0.4, 1)
	if id == "carriere" and is_open() and out < cap("out"):
		_produce(dt, 7, "+1 pierre", "w", 5, 0.5, 0.6)
	if id == "bucheron" and is_open() and out < cap("out"):
		_produce(dt, 6, "+1 bûche", "w", 0, 0, 0)
	if id == "champ" and is_open() and out < cap("out"):
		_produce(dt, 6, "+1 orge", "w", 0, 0, 0)
	if id == "ferme" and is_open():
		food_t += dt
		if food_t >= D.FOOD_CYCLE:
			food_t = 0
			G.food += 10
			Lbl.float_text(pos + Vector3(0, 3.4, 0.6), "+10 nourriture", "g")
	if id == "brasserie":
		working = is_open() and inp >= 1
		if working:
			prod += dt
			if prod >= 6:
				prod = 0
				inp -= 1
				G.beer += 6
				draw_stock()
				Lbl.float_text(pos + Vector3(0, 3.4, 0.6), "+6 bières", "g")
	if id == "taverne" or id == "auberge":
		var n := guests.size()
		guests = guests.filter(func(a): return G.advs.has(a) and a.tb == self and (a.state == "inside" or (a.state == "walk" and a.action == "service")))
		if n != guests.size():
			draw_stock()
	if id == "guilde":
		_match(dt)
	_update_flag()
	if id == "fonderie":
		working = is_open() and inp >= 2 and out < cap("out")
		if working:
			prod += dt
			if prod >= 6:
				prod = 0
				inp -= 2
				out += 1
				draw_stock()
				Lbl.float_text(pos + Vector3(0, 3.2, 1), "+1 lingot", "g")
		var f := 1 + sin(t * 9) * 0.15 + randf() * 0.1 if working else 0.25
		var gl: MeshInstance3D = g.get_meta("glow")
		(gl.material_override as StandardMaterial3D).emission_energy_multiplier = 3 * f
		(g.get_meta("light") as OmniLight3D).light_energy = 2 * f
	for f in g.get_meta("fx"):
		if f.get("work") and not working: continue
		if f.get("rare") and (not is_open() or out >= cap("out") or randf() > 0.15): continue
		if f.get("home") and res.is_empty(): continue
		if needs and f.has("smoke") and not is_open(): continue
		if f.has("smoke") and randf() < dt * 2.2:
			Fx.smoke(pos + f.smoke + Vector3(0, (lvl - 1) * 1.1, 0), 0x8c8580 if f.get("dark") else 0xe0dbd5, 1.2 if f.get("dark") else 0.9)
		if f.has("sparks") and randf() < dt * 6:
			Fx.spark(pos + f.sparks, f.get("magic", false))
	if g.has_meta("flag"):
		(g.get_meta("flag") as Node3D).rotation.y = sin(t * 3) * 0.25
	if id == "tour" and is_open():
		cd -= dt
		if cd <= 0:
			var e = G.nearest_enemy(pos, 11)
			if e != null:
				cd = 0.9
				Fx.shot(pos + Vector3(0, 4.8, 0), e.g.position + Vector3(0, 0.9, 0))
				e.hit(11)
			else:
				cd = 0.25

func hit(dmg: float) -> void:
	if hp <= 0:
		return
	hp -= dmg
	bar.show = true
	bar.set_hp(hp / max_hp)
	var p0 := pos.x
	var gg := g
	G.anim(0.12, func(k: float): gg.position.x = p0 + sin(k * 30) * 0.06 * (1 - k), func(): gg.position.x = p0, gg)
	if hp <= 0:
		Fx.puff(pos, "CRAC !", 0xb8a890, 8 if D.WALLISH.has(id) else 16)
		remove()
		if id == "taverne" and G.taverne() == null:
			G.game_over()
		elif not D.WALLISH.has(id):
			G.message("%s détruite ! Les assurances ne couvrent pas les gobelins." % d.name)

func remove() -> void:
	if not G.buildings.has(self):
		return
	G.buildings.erase(self)
	for k in cells:
		if Nav.OCC.get(k) == self:
			Nav.set_occ(k, null)
	hp = 0
	var gg := g
	G.anim(0.5, func(k: float): gg.scale = Vector3(1, maxf(0.01, 1 - k), 1), gg.queue_free)
	if worker != null:
		worker.job = null
		worker = null
	for v in res:
		v.home = null
		v.say("Ma maison ! Je dormirai dehors…", 3)
	res = []
	for a in guests + queue.map(func(q): return q[0]):
		if G.advs.has(a) and a.tb == self and a.state == "inside":
			a.step_out()
			a.decide()
	guests = []
	queue = []
	if G.focus == self:
		G.set_focus(null)
	G.compute_net()

## Guilde : regroupe les inscrits en compagnies.
func _match(dt: float) -> void:
	var n := queue.size()
	queue = queue.filter(func(q): return G.advs.has(q[0]) and q[0].tb == self and q[0].state == "inside" and q[0].party == null)
	for q in queue:
		q[1] += dt
	if queue.size() >= 2 and (queue.size() >= 4 or queue[0][1] > 8):
		var ms := []
		for q in queue.slice(0, 5):
			ms.append(q[0])
		queue = queue.slice(ms.size())
		for m in ms:
			m.step_out()
		var p := Party.new(ms)
		formed += 1
		Lbl.float_text(pos + Vector3(0, 4, 0), "Nouvelle compagnie : %s !" % p.name, "lvl")
		G.message("La guilde forme « %s » (%d membres)." % [p.name, ms.size()], 4)
		n = -1
	if n != queue.size():
		draw_stock()
