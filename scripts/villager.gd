class_name Villager
extends RefCounted
## Habitant : ancien aventurier qui travaille, livre, dort.

var name: String
var first: String
var is_v := true
var job = null
var home = null
var state := "idle"
var pjob = null
var carry := 0
var kind := ""
var t := 0.0
var speed := 3.3
var scene = null
var wait := 0.5
var fatigue := 0.0
var sleep_t := 0.0
var tunic: int
var c: Dictionary
var g: Node3D
var pack: Node3D
var bed: MeshInstance3D
var bub: Lbl
var bt := 0.0
var tag: Lbl
var ring: MeshInstance3D
var idle_to = null
var bed_pos := Vector3.ZERO
## profil d'aventurier conservé : race, classe, niveau, équipement, palmarès
var prof := {}

const WORKS_OUTSIDE := ["mine", "bucheron", "carriere", "ferme", "champ"]

func _init(nm: String, tun: int, p: Vector3, intro: String = "", from = null) -> void:
	name = nm
	first = nm.split(" ")[0]
	tunic = tun
	t = U.rnd(0, 9)
	fatigue = U.rnd(0, 50)
	if from != null:
		prof = {"race": from.race, "cls": from.cls, "level": from.level, "power": from.power(), "equip": from.equip_text(),
			"aff": from.aff, "exped": from.exped, "wins": from.wins, "losses": from.losses, "purse": from.purse,
			"skin": from.skin, "horse": from.horse_name if from.horse != null else "", "xp": from.xp}
	else:
		prof = {"race": "humain", "cls": "apprenti", "level": 1, "power": 1.5, "equip": "une fourche", "aff": U.pick(D.WEAPONS.keys()),
			"exped": 0, "wins": 0, "losses": 0, "purse": U.rndi(3, 15), "skin": U.pick(D.RACES.humain.skin), "horse": "", "xp": 0}
	c = Chars.make_char(tun, prof.skin, D.RACES[prof.race].sc * 0.95)
	Adventurer.race_parts(c.b, prof.race, prof.skin)
	g = c.g
	g.position = p
	G.world.add_child(g)
	var hat := Gfx.part(c.b, Gfx.cyl(0.5, 0.5, 0.05, 16), 0xe0c070, 0, 1.38, 0)
	Gfx.part(hat, Gfx.cyl(0.24, 0.3, 0.24, 14), 0xe0c070, 0, 0.13, 0)
	Gfx.part(hat, Gfx.cyl(0.305, 0.305, 0.06, 14), 0xc84a3a, 0, 0.05, 0, {"outline": false})
	Gfx.part(c.b, Gfx.box(0.42, 0.42, 0.06), 0xf3ead6, 0, 0.5, 0.29, {"outline": false})
	pack = Node3D.new()
	pack.position = Vector3(0, 1.0, -0.36)
	c.b.add_child(pack)
	bed = Gfx.part(g, Gfx.box(0.7, 0.1, 1.5), 0x8a5a8a, 0, 0.05, 0, {"cast": false})
	bed.visible = false
	bub = Lbl.bubble(g, 2.6)
	tag = Lbl.tag(g, -0.35, nm)
	tag.show = false
	ring = Gfx.ring(0x9ad0ff)
	g.add_child(ring)
	if intro != "":
		say(intro, 4)

func spd() -> float:
	return speed * (1.0 if G.on_road(g.position) else 0.67)

func say(text: String, dur: float = 2.5, cls: String = "") -> void:
	bub.say(text, cls)
	bt = dur

func focus(on: bool) -> void:
	tag.show = on
	ring.visible = on

func show_load() -> void:
	Gfx.clear_children(pack)
	for i in carry:
		if kind == "ore":
			Gfx.part(pack, G.ore_mesh(), 0x4a4650, (i % 2) * 0.24 - 0.12, (i / 2) * 0.2, 0)
		elif kind == "orge":
			Gfx.part(pack, Gfx.cyl(0.1, 0.12, 0.45, 8), 0xf0cc50, 0, i * 0.2, 0)
		elif kind == "wood":
			Gfx.part(pack, Gfx.cyl(0.08, 0.08, 0.55, 8), 0x8a5a2a, 0, i * 0.15, 0).rotation.z = PI / 2
		else:
			Gfx.part(pack, Gfx.box(0.36, 0.11, 0.16), 0xd8dce6, 0, i * 0.12, 0, {"em": 0x8aa0ff, "emi": 0.2})

func release() -> void:
	var j = pjob
	if j == null:
		return
	if j.from != null and not carry:
		j.from.res_out = maxi(0, j.from.res_out - j.n)
	if j.to != null:
		j.to.res_in = maxi(0, j.to.res_in - j.n)
	pjob = null

func find_job(only = null):
	var bj = null
	var bs := -1e9
	for ch in D.CHAINS:
		var srcs: Array
		if only != null:
			srcs = [only] if only.id == ch[0] else []
		else:
			srcs = G.buildings.filter(func(b): return b.id == ch[0] and b.connected)
		for f in srcs:
			var a: int = f.out - f.res_out
			if a <= 0:
				continue
			for tb in G.buildings:
				if tb.id != ch[1] or not tb.connected:
					continue
				var r: int = tb.cap("inp") - tb.inp - tb.res_in
				if r <= 0:
					continue
				var n := mini(3, mini(a, r))
				var sc := n * 10 - U.fdist(g.position, f.pos) * 0.3 - U.fdist(f.pos, tb.pos) * 0.2 + (25 if ch[2] != "ore" and tb.inp < 4 else 0)
				if sc > bs:
					bs = sc
					bj = {"from": f, "to": tb, "n": n, "kind": ch[2]}
	if bj == null:
		return null
	bj.from.res_out += bj.n
	bj.to.res_in += bj.n
	return bj

func role() -> String:
	if job != null:
		var fem := first.ends_with("e") or first.ends_with("ette") or first.ends_with("ille")
		return "employé%s : %s" % ["e" if fem else "", job.d.name]
	return "transporteur (pas de poste libre)"

func race_name() -> String:
	return D.RACES[prof.race].n

func cls_name() -> String:
	return D.CLASSES[prof.cls].n

func status_text() -> String:
	match state:
		"sleep": return "Dort à la maison" if home != null else "Dort dehors"
		"work": return "Au travail"
		"toWork": return "Va au travail"
		"pick": return "Va chercher une livraison"
		"drop": return "Livre"
		"toSleep": return "Va se coucher"
	return "Attend"

func _ok(b) -> bool:
	return b != null and G.buildings.has(b)

func update(dt: float) -> void:
	t += dt
	var moving := false
	if bt > 0:
		bt -= dt
		if bt <= 0:
			bub.show = false
	if job != null and not _ok(job): job = null
	if home != null and not _ok(home): home = null
	if state != "sleep":
		fatigue += dt * 0.75
	if pjob != null and ((not _ok(pjob.from) and state == "pick") or not _ok(pjob.to)):
		release()
		carry = 0
		show_load()
		state = "idle"
	# fatigue : on va dormir (sauf en pleine livraison)
	if fatigue > 100 and not carry and state != "sleep" and state != "toSleep":
		release()
		state = "toSleep"
		bed_pos = home.door() if home != null else U.TOWN_C + Vector3(U.rnd(-5, 5), 0, U.rnd(4, 8))
		if home == null:
			say("Pas de maison… je dors dehors.", 3)
	match state:
		"toSleep":
			moving = not Nav.move_to(g, bed_pos, spd(), dt)
			if not moving:
				state = "sleep"
				sleep_t = 10 if home != null else 14
				if home != null:
					g.visible = false
				else:
					c.b.rotation.z = PI / 2
					c.b.position = Vector3(0.6, 0.3, 0)
					bed.visible = true
					say("Zzz… (dehors, il fait froid)", 4)
		"sleep":
			sleep_t -= dt
			if home == null and randf() < dt * 0.3:
				say("Zzz…", 2)
			if sleep_t <= 0:
				fatigue = 0
				g.visible = true
				c.b.rotation.z = 0
				c.b.position = Vector3.ZERO
				bed.visible = false
				state = "idle"
				wait = 0.2
		"idle":
			if job != null:
				state = "toWork"
			else:
				wait -= dt
				if wait <= 0 and scene == null:
					pjob = find_job()
					if pjob != null:
						state = "pick"
						kind = pjob.kind
					else:
						wait = 1.5
						var base: Vector3 = home.door() if home != null else U.TOWN_C
						var dd := base + Vector3(U.rnd(-2.5, 2.5), 0, U.rnd(0.3, 2.5))
						if U.fdist(dd, g.position) > 2:
							idle_to = dd
				if idle_to != null and scene == null:
					moving = not Nav.move_to(g, idle_to, spd() * 0.5, dt)
					if not moving:
						idle_to = null
		"toWork":
			if job == null:
				state = "idle"
			else:
				moving = not Nav.move_to(g, job.door(), spd(), dt)
				if not moving:
					state = "work"
					if not WORKS_OUTSIDE.has(job.id):
						g.visible = false
					job.draw_stock()
		"work":
			if job == null:
				g.visible = true
				state = "idle"
			else:
				if WORKS_OUTSIDE.has(job.id):
					U.face(g, job.pos)
					c.b.rotation.x = -0.4 if sin(t * 6) > 0.6 else 0.0
				if (job.id == "mine" or job.id == "fonderie" or job.id == "bucheron" or job.id == "champ") and job.out - job.res_out >= 3 and randf() < dt and not G.vills.any(func(v): return v.job == null):
					var pj = find_job(job)
					if pj != null and pj.from == job:
						pjob = pj
						kind = pj.kind
						state = "pick"
						g.visible = true
						c.b.rotation.x = 0
						say("Personne pour livrer ? J'y vais moi-même.", 2.5)
						job.draw_stock()
					elif pj != null:
						pj.from.res_out -= pj.n
						pj.to.res_in -= pj.n
		"pick":
			moving = not Nav.move_to(g, pjob.from.door(), spd(), dt)
			if not moving:
				var j = pjob
				var n := mini(j.n, j.from.out)
				j.from.out -= n
				j.from.res_out = maxi(0, j.from.res_out - j.n)
				j.from.draw_stock()
				carry = n
				show_load()
				if n == 0:
					j.to.res_in = maxi(0, j.to.res_in - j.n)
					pjob = null
					state = "idle"
				else:
					state = "drop"
					if randf() < 0.3:
						if kind == "ore": say(U.pick(["Ouf, c'est lourd.", "Du bon caillou !"]))
						elif kind == "wood": say(U.pick(["Attention, ça pique !", "Du bon bois sec."]))
						elif kind == "orge": say(U.pick(["De quoi brasser une bonne cuvée !", "Ça gratte, l'orge."]))
						else: say(U.pick(["Livraison de lingots !", "Attention, ça brille."]))
		"drop":
			moving = not Nav.move_to(g, pjob.to.door(), spd() * (0.85 if kind == "ore" else 1.0), dt)
			if not moving:
				var j = pjob
				j.to.inp = mini(j.to.cap("inp"), j.to.inp + carry)
				j.to.res_in = maxi(0, j.to.res_in - j.n)
				j.to.draw_stock()
				Lbl.float_text(j.to.pos + Vector3(0, 3.4, 1.4), "+%d %s" % [carry, D.KIND[kind][1 if carry > 1 else 0]], "g" if kind == "ing" else "w")
				carry = 0
				show_load()
				pjob = null
				state = "idle"
				wait = 0.3
	if state != "sleep":
		Chars.walk_anim(c, t, moving)
		if carry and moving:
			c.b.rotation.x = 0.12
