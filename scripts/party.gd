class_name Party
extends RefCounted
## Groupe d'aventuriers : décide ensemble, entre ensemble dans la grotte.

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
		"cave": m.go(G.cave.entrance + o * 0.5, "cave")
		"leave": m.depart(U.SPAWN + o)
		"arrive": m.go(meet + o, "arrive")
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
			m.leave("Je vous quitte, ce groupe est nul !")
	if ms.is_empty():
		return
	if G.open_b("taverne") == null:
		go("leave", null, "Plus de taverne ? On s'en va !")
		return
	var tav = G.room_b("taverne", ms.size(), ms[0].g.position)
	var bb = null
	var inj := ms.filter(func(m): return m.injured)
	if inj.size():
		var tp = G.open_b("temple")
		if tp != null and inj.any(func(m): return m.purse >= D.B.temple.price):
			bb = tp
		elif tav != null and inj.any(func(m): return m.purse >= D.B.taverne.price):
			bb = tav
		else:
			go("leave", null, "On rentre panser nos plaies…")
			return
	if bb == null and tav != null and _avg("thirst") > 50 and ms.any(func(m): return m.purse >= D.B.taverne.price):
		bb = tav
	if bb == null:
		for f in G.buildings:
			if (f.id == "forgeron" or f.id == "archerie" or f.id == "temple") and f.is_open() and ms.any(func(m): return m.shop_list(f.id, f.inp).size() > 0):
				bb = f
				break
	if bb == null and _avg("fatigue") > 70:
		var inn = G.room_b("auberge", ms.size(), ms[0].g.position)
		if inn != null:
			bb = inn
		elif G.open_b("auberge") != null:
			ms[0].say("L'auberge est complète pour nous tous…", 3, "sad")
		else:
			for m in ms:
				m.sat -= 8
				m.fatigue = 35
			ms[0].say("Pas d'auberge… on dort dans la paille.", 3, "sad")
	if bb != null:
		go("service", bb)
		return
	var max_exp := 2 + (2 if G.open_b("auberge") != null else 0)
	var ech = G.open_b("echoppe")
	if exped < max_exp and ech != null and ms.any(func(m): return m.cls == "magicien" and not m.comp and m.purse >= D.B.echoppe.price):
		go("service", ech, "Un détour par l'échoppe pour notre magicien.")
		return
	if exped < max_exp:
		go("cave", null, U.pick(["%s, en avant !" % name, "Formation ! … Enfin, à peu près.", "Tous ensemble, cette fois !"]))
		return
	go("leave", null, "On a eu notre dose. En route, la compagnie !")

func enter(m) -> void:
	in_cave[m] = true
	if ms.all(func(x): return in_cave.has(x)) and timer == 0:
		timer = U.rnd(6, 9)

func update(dt: float) -> void:
	if timer > 0:
		timer -= dt
		if timer <= 0:
			resolve()

func resolve() -> void:
	exped += 1
	act = "debrief"
	var r: Dictionary = G.cave.resolve_party(ms)
	var arr := ms.duplicate()
	for i in arr.size():
		arr[i].g.position = G.cave.entrance + OFF[i % 5] * 0.6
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
	if act == "cave":
		if in_cave.size() and ms.all(func(x): return in_cave.has(x)) and timer == 0:
			timer = U.rnd(4, 6)
	elif act != "leave" and ms.all(func(x): return done.has(x)):
		next()
