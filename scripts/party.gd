class_name Party
extends RefCounted
## Groupe d'aventuriers : décide ensemble, entre ensemble dans le donjon.

const OFF := [Vector3(0, 0, 0), Vector3(1.1, 0, 0.4), Vector3(-1.1, 0, 0.4), Vector3(0.6, 0, 1.2), Vector3(-0.6, 0, 1.2)]

var ms: Array = []
var name: String
var color: int
var done := {}
var in_cave := {}
var act := "arrive"
var b = null
var exped := 0
var timer := 0.0
var meet: Vector3
## délai avant d'accepter une nouvelle file d'attente
var line_cd := 0.0
## flânerie de la compagnie (G.stroll_spot) et délai avant la suivante
var spot := {}
var stroll_cd := 0.0

func _init(members: Array) -> void:
	ms = members.duplicate()
	name = U.pick(D.PARTY_NAMES)
	color = U.pick(D.PARTY_COLORS)
	meet = U.TOWN_C + Vector3(U.rnd(-4, 4), 0, U.rnd(-1, 4))
	var sp := 1e9
	for m in ms:
		sp = minf(sp, m.speed)
	for m in ms:
		m.party = self
		m.speed = sp
		Gfx.part(m.c.b, Gfx.cyl(0.25, 0.3, 0.1, 14), color, 0, 0.84, 0)
	var L: Node3D = ms[0].c.b
	Gfx.part(L, Gfx.cyl(0.025, 0.025, 1.7, 6), 0x5a3720, -0.18, 1.1, -0.34)
	Gfx.part(L, Gfx.box(0.04, 0.42, 0.6), color, -0.18, 1.72, -0.64)
	G.parties.append(self)
	for m in ms:
		order(m)
	ms[0].say("%s, au complet !" % name, 3.5, "win")

func order(m) -> void:
	if m.brawl != null:
		return
	var o: Vector3 = OFF[ms.find(m) % 5]
	match act:
		"service": m.service(b, o)
		"queue": m.enqueue(b)
		"cave": m.go(G.cave.entrance + o * 0.5, "cave")
		"leave": m.depart(U.SPAWN + o)
		"arrive": m.go(meet + o, "arrive")
		"stroll": m.stroll(_spot_for(o))
		_: ready(m, true)

func ready(m, fin: bool) -> void:
	if not fin:
		order(m)
		return
	done[m] = true
	if ms.all(func(x): return done.has(x)):
		next()

func go(a: String, bb, line = null) -> void:
	act = a
	b = bb
	if line != null:
		ms[0].say(line, 3)
	for m in ms.duplicate():
		order(m)

## Place d'un membre autour du coin de flânerie, face à ce qu'on regarde.
func _spot_for(o: Vector3) -> Dictionary:
	var p: Vector3 = spot.p
	var fw: Vector3 = U.flat(spot.look - p).normalized()
	var rt := Vector3(fw.z, 0, -fw.x)
	var q: Vector3 = p + rt * o.x * 1.2 - fw * o.z * 1.2
	if not G._stroll_cell_ok(q, spot.kind == "lac"):
		q = p + Vector3(U.rnd(-0.6, 0.6), 0, U.rnd(-0.6, 0.6))
	return {"p": q, "kind": spot.kind, "look": spot.look}

func _avg(k: String) -> float:
	var s := 0.0
	for m in ms:
		s += m.get(k)
	return s / ms.size()

func next() -> void:
	done.clear()
	in_cave.clear()
	timer = 0
	for m in ms.duplicate():
		if m.sat < 15:
			remove(m, true)
			m.leave("Je vous quitte, ce groupe est nul !", "mecontent")
	if ms.is_empty():
		return
	if G.open_b("taverne") == null:
		for m in ms: m.left_why = "taverne"
		go("leave", null, "Plus de taverne ? On s'en va !")
		return
	var tav = G.room_b("taverne", ms.size(), ms[0].g.position)
	var bb = null
	var fr = G.open_b("fripier")
	if fr != null and ms.any(func(m): return m.naked and m.purse >= D.B.fripier.price):
		go("service", fr, "Personne ne bouge : on passe d'abord chez le fripier.")
		return
	var inj := ms.filter(func(m): return m.injured)
	if inj.size():
		var tp = G.open_b("temple")
		if tp != null and inj.any(func(m): return m.purse >= D.B.temple.price):
			bb = tp
		elif tav != null and inj.any(func(m): return m.purse >= D.B.taverne.price):
			bb = tav
		else:
			var lt = _line("taverne") if inj.any(func(m): return m.purse >= D.B.taverne.price) else null
			if lt != null:
				go("queue", lt, "On fait la queue. En boitant, mais on fait la queue.")
				return
			for m in ms: m.left_why = "soins"
			go("leave", null, "On rentre panser nos plaies…")
			for m in inj:
				m.gripe("soins")
			return
	if bb == null and tav != null and _avg("thirst") > 50 and ms.any(func(m): return m.purse >= D.B.taverne.price):
		bb = tav
	if bb == null and _avg("thirst") > 50 and ms.any(func(m): return m.purse >= D.B.taverne.price):
		var lt = _line("taverne")
		if lt != null:
			go("queue", lt, U.pick(["Une table pour %d ! … On attend." % ms.size(), "Tous en rang, la compagnie !"]))
			return
		if line_cd <= 0:
			ms[0].gripe("taverne_pleine", G.open_b("taverne"))
	if bb == null:
		for f in G.buildings:
			if D.SHOPS.has(f.id) and f.is_open() and ms.any(func(m): return m.shop_list(f.id, f.out).size() > 0):
				bb = f
				break
	if bb == null and _avg("fatigue") > D.BATH_TIRED:
		var bath = G.room_b("bains", ms.size(), ms[0].g.position)
		if bath != null and ms.all(func(m): return m.purse >= D.B.bains.price):
			bb = bath
	if bb == null and _avg("fatigue") > 70:
		var inn = G.room_b("auberge", ms.size(), ms[0].g.position)
		if inn != null:
			bb = inn
		elif G.open_b("auberge") != null:
			var la = _line("auberge")
			if la != null:
				go("queue", la, "On attend que des lits se libèrent.")
				return
			ms[0].say("L'auberge est complète pour nous tous…", 3, "sad")
			ms[0].gripe("auberge_pleine", G.open_b("auberge"))
		else:
			for m in ms:
				m.mood(-8, "pas_auberge")
				m.fatigue = 35
			ms[0].say("Pas d'auberge… on dort dans la paille.", 3, "sad")
			for m in ms:
				m.gripe("pas_auberge")
	if bb != null:
		go("service", bb)
		return
	var max_exp := 2 + (2 if G.open_b("auberge") != null else 0)
	var ech = G.open_b("echoppe")
	if exped < max_exp and ech != null and ms.any(func(m): return m.cls == "magicien" and not m.comp and m.purse >= D.B.echoppe.price):
		go("service", ech, "Un détour par l'échoppe pour notre magicien.")
		return
	if exped < max_exp and line_cd <= 0 and ms.any(func(m): return m.wants_camp()) and randf() < 0.5:
		var cp = G.room_b("camp", ms.size(), ms[0].g.position)
		if cp != null:
			go("service", cp, U.pick(["Un petit échauffement au camp, la compagnie !", "Tout le monde au camp : on révise les bases.", "Avant la grotte : les mannequins !"]))
			return
	# la compagnie s'offre un détour au bord de l'eau ou dans les prés
	if stroll_cd <= 0 and not ms.any(func(m): return m.riding()) and randf() < 0.3:
		stroll_cd = U.rnd(40, 80)
		var sp: Dictionary = G.stroll_spot(ms[0], false)
		if not sp.is_empty():
			spot = sp
			stroll_cd = U.rnd(120, 200)
			go("stroll", null, U.pick(["Une petite pause au bord de l'eau, la compagnie !", "On va jeter des cailloux dans le lac."] if sp.kind == "lac" else ["Halte dans les prés ! Le donjon attendra.", "Pique-nique, tout le monde !"]))
			return
	if exped < max_exp and not ms.all(func(m): return G.fee_accepts(m)):
		ms[0].say(U.pick(["%d or chacun pour entrer ?! On s'en va, la compagnie." % G.entry_fee, "À ce prix-là, on trouvera un donjon plus honnête."]), 3, "sad")
		for m in ms:
			m.refuse_fee(true)
		go("leave", null)
		return
	if exped < max_exp:
		var ac: Dictionary = G.pick_access(ms, line_cd <= 0)
		var dact := "cave"
		if ac.b != null:
			dact = "service" if ac.b.line.is_empty() and ac.b.has_room(ms.size()) else "queue"
		go(dact, ac.b, U.pick(["%s, en avant !" % name, "Formation ! … Enfin, à peu près.", "Tous ensemble, cette fois !"]))
		return
	go("leave", null, "On a eu notre dose. En route, la compagnie !")

## File d'attente possible pour toute la compagnie (null si aucune, ou si elle vient d'en quitter une).
func _line(id: String):
	return G.line_b(id, ms.size(), ms[0].g.position) if line_cd <= 0 else null

## La compagnie perd patience et passe à autre chose.
func quit_line() -> void:
	act = "debrief"
	line_cd = 40
	next()

## Niveau du donjon visé : celui du bâtiment d'accès, sinon le premier (par la grotte).
func floor_i() -> int:
	return b.floor_i if b != null and b.floor_i > 0 else 0

func _stay() -> float:
	var st: Array = D.FLOORS[floor_i()].stay
	return U.rnd(st[0] + 1, st[1] + 1) * G.access_stay(b if floor_i() > 0 else null)

func enter(m) -> void:
	in_cave[m] = true
	if ms.all(func(x): return in_cave.has(x)) and timer == 0:
		timer = _stay()

func update(dt: float) -> void:
	line_cd = maxf(0, line_cd - dt)
	stroll_cd -= dt
	if timer > 0:
		timer -= dt
		if timer <= 0:
			resolve()

func resolve() -> void:
	exped += 1
	act = "debrief"
	var f := floor_i()
	var out: Vector3 = G.cave.entrance
	if f > 0:
		out = b.door()
		b.guests = b.guests.filter(func(a): return not ms.has(a))
	var r: Dictionary = G.cave.resolve_party(ms, f, G.access_bonus(b, ms) if f > 0 else 0.0)
	if f > 0:
		r = G.access_result(b, ms, r)
	var arr := ms.duplicate()
	for i in arr.size():
		arr[i].g.position = out + OFF[i % 5] * 0.6
		arr[i].after_dungeon(r)

func remove(m, silent: bool = false) -> void:
	var i := ms.find(m)
	if i < 0:
		return
	ms.remove_at(i)
	m.party = null
	done.erase(m)
	in_cave.erase(m)
	if ms.is_empty():
		G.parties.erase(self)
		return
	if silent:
		return
	if act == "cave" or (act == "service" and floor_i() > 0):
		if in_cave.size() and ms.all(func(x): return in_cave.has(x)) and timer == 0:
			timer = _stay()
	elif act != "leave" and ms.all(func(x): return done.has(x)):
		next()
