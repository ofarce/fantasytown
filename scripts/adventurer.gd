class_name Adventurer
extends RefCounted
## Aventurier : race, classe, équipement, cheval, besoins, expéditions.

var is_v := false
var cls: String
var race: String
var name: String
var level: int
var purse: int
var xp := 0
var sat := 60.0
var thirst := 0.0
var fatigue := 0.0
var injured := false
var wep = null
var shield = null
var aff: String
var party = null
var scene = null
var exped := 0
var wins := 0
var losses := 0
var state := "walk"
var action := "arrive"
var wait := 0.0
var speed := 3.0
var hp := 0.0
var max_hp := 0.0
var cd := 0.0
var t := 0.0
var tunic: int
var bt := 0.0
var skin: int
var c: Dictionary
var g: Node3D
var bucket: Node3D
var fork: Node3D
var eq: Node3D
var pouch: MeshInstance3D
var comp := false
var shorts: MeshInstance3D
var cloud: Node3D
var drops: Array = []
var bub: Lbl
var tag: Lbl
var ring: MeshInstance3D
var horse: Node3D = null
var horse_at = null
var horse_name: String
var target := Vector3.ZERO
var tb = null
var entered := false
var exiting := false
var final_arrive := Vector3.ZERO
var exit_dest := Vector3.ZERO
var depart_dest := Vector3.ZERO
var foe = null
var brawl = null
var bhp := 0.0
var regen := 0.0
var no_iron := false
var idle_to = null
var seat := -1
var hungry := false
var guild_tried := false
## vrai après un combat hors route, jusqu'au retour sur la route
var off_ok := false
## Héros de Renom : plus riche, plus fort, dépense plus
var renown := false

func _init(lv: int, pur: int, p: Vector3 = U.SPAWN, cl: String = "apprenti", ren: bool = false) -> void:
	cls = cl
	race = G.pick_race()
	renown = ren
	var R: Dictionary = D.RACES[race]
	name = "%s %s" % [U.pick(D.RNAMES.get(race, D.FIRST)), U.pick(D.TITLES)]
	if renown:
		name = "★ %s ★" % name
	level = lv
	purse = pur
	thirst = U.rnd(40, 80)
	match cls:
		"magicien": aff = "baton"
		"clerc": aff = "noueux"
		"ranger": aff = "arc"
		"guerrier": aff = U.pick(["epee", "hache", "masse", "lance"])
		_: aff = U.pick(D.WEAPONS.keys())
	speed = U.rnd(2.6, 3.4) * R.spd
	calc_hp()
	hp = max_hp
	t = U.rnd(0, 9)
	match cls:
		"magicien": tunic = U.pick([0x5a3aa0, 0x3a3a8a, 0x7a2a6a])
		"clerc": tunic = U.pick([0xf0ece0, 0xe8e0c8])
		"ranger": tunic = U.pick([0x6a8a3a, 0x7a5a3a, 0x3f6a5a])
		"guerrier": tunic = U.pick([0xb83a2a, 0x6a6a7a, 0x8a2a2a, 0x3a4a8a])
		_: tunic = U.pick(D.TUNICS)
	skin = U.pick(R.skin)
	c = Chars.make_char(tunic, skin, R.sc)
	g = c.g
	g.position = p
	G.world.add_child(g)
	var b: Node3D = c.b
	race_parts(b, race, skin)
	bucket = Node3D.new()
	b.add_child(bucket)
	match cls:
		"magicien":
			Gfx.part(bucket, Gfx.cyl(0.52, 0.52, 0.05, 16), 0x4a2a8a, 0, 1.33, 0)
			Gfx.part(bucket, Gfx.cone(0.36, 0.95, 14), 0x4a2a8a, 0, 1.8, -0.04).rotation.x = -0.18
			Gfx.part(bucket, Gfx.sph(0.06, 6), 0, 0.12, 1.75, 0.24, {"mat": Gfx.glow(Color(2.6, 2.2, 0.5))})
			Gfx.part(bucket, Gfx.cone(0.2, 0.45, 10), 0xf3f0ea, 0, 0.82, 0.26).rotation.x = PI - 0.25
		"clerc":
			Gfx.part(bucket, Gfx.hemi(0.38, 16), 0xf0ece0, 0, 1.12 + 0.1, -0.03)
			Gfx.part(bucket, Gfx.cyl(0.39, 0.39, 0.05, 16), 0xd9a632, 0, 1.13, -0.03, {"outline": false})
			Gfx.part(bucket, Gfx.box(0.06, 0.22, 0.04), 0xffd84a, 0, 0.62, 0.32, {"em": 0xffa000, "emi": 0.6, "outline": false})
			Gfx.part(bucket, Gfx.box(0.16, 0.06, 0.04), 0xffd84a, 0, 0.66, 0.32, {"em": 0xffa000, "emi": 0.6, "outline": false})
		"ranger":
			Gfx.part(bucket, Gfx.cone(0.42, 0.62, 14), 0x2f6a3a, 0, 1.4, -0.06).rotation.x = -0.12
			Gfx.part(bucket, Gfx.box(0.58, 0.8, 0.06), 0x2f6a3a, 0, 0.62, -0.31).rotation.x = 0.08
			Gfx.part(bucket, Gfx.sph(0.06, 6), 0xd9a632, 0, 0.98, 0.3, {"outline": false})
		"guerrier":
			Gfx.part(bucket, Gfx.hemi(0.37, 16), 0x9aa0aa, 0, 1.18 + 0.1, 0, {"em": 0x8aa0ff, "emi": 0.15})
			Gfx.part(bucket, Gfx.box(0.06, 0.22, 0.06), 0x9aa0aa, 0, 1.18, 0.35, {"outline": false})
			for x in [-0.3, 0.3]:
				Gfx.part(bucket, Gfx.cone(0.07, 0.32, 8), 0xf3ead6, x, 1.45, 0).rotation.z = -x * 2
				Gfx.part(bucket, Gfx.sph(0.17, 10), 0x9aa0aa, x * 1.15, 0.82, 0).scale = Vector3(1, 0.6, 1)
		_:
			var pail := Gfx.part(bucket, Gfx.cyl(0.33, 0.28, 0.34, 14), 0x9aa0a8, 0, 1.47, 0)
			Gfx.part(pail, Gfx.cyl(0.02, 0.02, 0.5, 6), 0x707070, 0, 0.05, 0.3, {"outline": false}).rotation.z = PI / 2
	if renown:
		# couronne dorée et halo : on les reconnaît de loin
		var cr := Node3D.new()
		cr.position.y = 1.95 if cls == "magicien" else 1.62
		b.add_child(cr)
		Gfx.part(cr, Gfx.cyl(0.24, 0.22, 0.14, 12), 0xffd447, 0, 0, 0, {"em": 0xffa000, "emi": 0.6})
		for i in 5:
			var a := i * TAU / 5
			Gfx.part(cr, Gfx.cone(0.05, 0.16, 4), 0xffd447, cos(a) * 0.21, 0.13, sin(a) * 0.21, {"em": 0xffa000, "emi": 0.6, "outline": false})
		var halo := Gfx.ring(0xffd447)
		halo.visible = true
		halo.scale = Vector3(1.3, 0.15, 1.3)
		g.add_child(halo)
	fork = Node3D.new()
	fork.position = Vector3(0.42, 0, 0.1)
	b.add_child(fork)
	Gfx.part(fork, Gfx.cyl(0.03, 0.03, 1.6, 6), 0x8a5a2a, 0, 0.8, 0)
	Gfx.part(fork, Gfx.box(0.38, 0.05, 0.05), 0xb8bcc4, 0, 1.6, 0)
	for x in [-0.16, 0, 0.16]:
		Gfx.part(fork, Gfx.box(0.035, 0.28, 0.035), 0xb8bcc4, x, 1.75, 0, {"outline": false})
	eq = Node3D.new()
	b.add_child(eq)
	pouch = Gfx.part(b, Gfx.sph(0.1, 8), 0, 0.26, 0.42, 0.22, {"mat": Gfx.glow(Color(1.8, 0.8, 3)), "cast": false})
	pouch.visible = false
	shorts = Gfx.part(b, Gfx.cyl(0.31, 0.31, 0.26, 14), 0xffffff, 0, 0.28, 0)
	shorts.visible = false
	for i in 5:
		var a := i * 1.25
		Gfx.part(shorts, Gfx.sph(0.05, 6), 0xff5a7a, cos(a) * 0.31, U.rnd(-0.05, 0.08), sin(a) * 0.31, {"outline": false, "cast": false})
	cloud = Node3D.new()
	cloud.position.y = 2.25
	cloud.visible = false
	g.add_child(cloud)
	for xr in [[-0.25, 0.24], [0.04, 0.32], [0.3, 0.22]]:
		Gfx.part(cloud, Gfx.sph(xr[1], 10), 0x8a909c, xr[0], 0, 0)
	for i in 4:
		var dr := Gfx.part(cloud, Gfx.box(0.03, 0.18, 0.03), 0x6aa8ff, U.rnd(-0.3, 0.3), -0.4, U.rnd(-0.1, 0.1), {"outline": false, "cast": false, "em": 0x2a68ff, "emi": 0.8})
		dr.set_meta("ph", U.rnd(0, 1))
		drops.append(dr)
	bub = Lbl.bubble(g, 2.95)
	tag = Lbl.tag(g, -0.35, name)
	tag.show = false
	ring = Gfx.ring(0xffd447)
	g.add_child(ring)
	set_shame(false)
	horse_name = U.pick(D.HORSE_NAMES)
	var mount: bool = G.force_mount if G.force_mount != null else (level >= 5 and randf() < 0.75)
	if mount:
		horse = Chars.make_horse(U.pick([0x8a5a32, 0x5a3a22, 0xd8d0c0, 0x3a3a3a, 0xb07a40]))
		g.add_child(horse)
		c.lift = 0.85
	say("En avant, %s !" % horse_name if horse != null else "Me voilà, la gloire !")
	go(U.TOWN_C + Vector3(U.rnd(-4, 4), 0, U.rnd(-2, 4)), "arrive")

## Traits de race (barbe, oreilles, défenses, queue) : servent aussi aux habitants.
static func race_parts(b: Node3D, race: String, skin: int) -> void:
	if race == "nain":
		b.scale = Vector3(1.12, 0.84, 1.12)
		Gfx.part(b, Gfx.cone(0.27, 0.6, 10), U.pick([0x8a4a1a, 0xc86a2a, 0x4a3a2a, 0xd8d0c0]), 0, 0.86, 0.22).rotation.x = PI - 0.2
	if race == "elfe":
		for sx in [-1, 1]:
			Gfx.part(b, Gfx.cone(0.07, 0.34, 6), skin, sx * 0.34, 1.2, -0.02).rotation.z = -sx * 1.15
		b.scale = Vector3(0.95, 1.06, 0.95)
	if race == "orc":
		for sx in [-1, 1]:
			Gfx.part(b, Gfx.cone(0.035, 0.14, 6), 0xf3ead6, sx * 0.1, 1.02, 0.3, {"outline": false})
		Gfx.part(b, Gfx.box(0.4, 0.06, 0.1), 0x4a6a2a, 0, 1.26, 0.27, {"outline": false})
	if race == "elfe_bois" or race == "elfe_noir":
		for sx in [-1, 1]:
			Gfx.part(b, Gfx.cone(0.07, 0.38, 6), skin, sx * 0.34, 1.22, -0.02).rotation.z = -sx * 1.2
		b.scale = Vector3(0.95, 1.06, 0.95)
	if race == "elfe_bois":
		for i in 5:
			var a := -1.2 + i * 0.6
			Gfx.part(b, Gfx.sph(0.08, 6), U.pick([0x4a9a30, 0x6fbe3e]), sin(a) * 0.36, 1.32, cos(a) * 0.36 - 0.05, {"outline": false}).scale = Vector3(1, 0.5, 1.6)
	if race == "elfe_noir":
		Gfx.part(b, Gfx.sph(0.36, 12), 0xf0f0f8, 0, 1.1, -0.1).scale = Vector3(1, 0.9, 1)
		Gfx.part(b, Gfx.box(0.5, 0.6, 0.1), 0xf0f0f8, 0, 0.85, -0.3, {"outline": false})
	if race == "gnome":
		Gfx.part(b, Gfx.sph(0.1, 8), 0xff9a8a, 0, 1.0, 0.36, {"outline": false})
		for sx in [-1, 1]:
			Gfx.part(b, Gfx.sph(0.12, 8), 0xf0f0f0, sx * 0.2, 0.88, 0.24, {"outline": false})
	if race == "halfelin":
		for i in 6:
			var a := i * 1.05
			Gfx.part(b, Gfx.sph(0.12, 6), U.pick([0x6a3a1a, 0x8a4a22]), cos(a) * 0.26, 1.3, sin(a) * 0.26 - 0.05, {"outline": false})
		for sx in [-1, 1]:
			Gfx.part(b, Gfx.box(0.2, 0.1, 0.34), skin, sx * 0.15, 0.05, 0.08)
	if race == "goliath":
		for i in 3:
			Gfx.part(b, Gfx.box(0.05, 0.22, 0.02), 0x3a3a5a, -0.12 + i * 0.12, 1.05, 0.33, {"outline": false})
	if race == "lezard":
		Gfx.part(b, Gfx.sph(0.2, 12), skin, 0, 1.03, 0.3).scale = Vector3(1, 0.65, 1.3)
		Gfx.part(b, Gfx.cone(0.13, 0.85, 8), skin, 0, 0.38, -0.5).rotation.x = -1.25
		for i in 3:
			Gfx.part(b, Gfx.cone(0.05, 0.14, 4), 0xe8c040, 0, 1.38 - i * 0.12, -0.25 - i * 0.05, {"outline": false}).rotation.x = -0.4

func def() -> int:
	return D.SHIELDS[shield].def if shield != null else 0

func power() -> float:
	var p: float = level + D.RACES[race].pow
	if race == "elfe" and wep != null and (wep.id == "arc" or wep.id == "baton"): p += 1
	if race == "elfe_bois" and wep != null and wep.id == "arc": p += 2
	if race == "elfe_noir" and wep != null and wep.id == "baton": p += 1
	if race == "gnome" and wep != null and wep.id == "baton": p += 2
	if renown: p += 2
	if cls != "apprenti": p += 1
	if comp: p += 1
	if wep != null: p += D.TIERS[wep.tier].pow
	return p + def() * 0.5

func calc_hp() -> void:
	max_hp = 25 + 10 * level + 10 * def() + (15 if cls == "guerrier" else 0) + D.RACES[race].hp

func dmg() -> float:
	return (3 + 3 * power()) * (1.3 if race == "orc" else 1.0)

func cls_name() -> String:
	return D.CLASSES[cls].n

func rebuild_equip() -> void:
	Gfx.clear_children(eq)
	if wep != null:
		var w := Chars.build_weapon(wep.id, wep.tier)
		w.position = Vector3(0.42, 0, 0.1)
		w.scale = Vector3.ONE * 1.12
		eq.add_child(w)
	if shield != null:
		var sh := Chars.build_shield(shield)
		sh.position = Vector3(-0.48, 0.58, 0.12)
		sh.rotation.y = 0.35
		eq.add_child(sh)
	if wep != null and wep.id == "arc":
		var qv := Node3D.new()
		qv.position = Vector3(0.15, 0.75, -0.3)
		qv.rotation.x = -0.35
		eq.add_child(qv)
		Gfx.part(qv, Gfx.cyl(0.1, 0.09, 0.55, 8), 0x8a5428, 0, 0, 0)
		for x in [-0.04, 0.04]:
			Gfx.part(qv, Gfx.cone(0.04, 0.12, 4), 0xf3ead6, x, 0.34, 0, {"outline": false})

func equip_text() -> String:
	var a := []
	if wep != null: a.append(D.w_name(wep.id, wep.tier))
	elif cls == "apprenti": a.append("une fourche")
	else: a.append("les mains nues")
	if shield != null: a.append(D.SHIELDS[shield].n)
	return " et ".join(a)

func shop_list(shop: String = "", ing: int = 1 << 30) -> Array:
	if shop == "":
		shop = D.WEAPONS[aff].shop
	var budget := purse - 15
	var out := []
	var cur: int = wep.tier if wep != null else -1
	if D.WEAPONS[aff].shop == shop:
		var ti := D.TIERS.size() - 1
		while ti > cur:
			if not (D.WEAPONS[aff].has("only0") and ti > 0):
				var pr := D.w_price(aff, ti)
				if pr <= budget and D.ING_W[ti] <= ing:
					out.append({"k": "w", "t": ti, "pr": pr, "i": D.ING_W[ti]})
					budget -= pr
					ing -= D.ING_W[ti]
					break
			ti -= 1
	if shop == "forgeron" and not D.WEAPONS[aff].two:
		for sid in ["fer", "bois"]:
			var S: Dictionary = D.SHIELDS[sid]
			if S.def > def() and S.p <= budget and D.ING_S[sid] <= ing:
				out.append({"k": "s", "id": sid, "pr": S.p, "i": D.ING_S[sid]})
				break
	return out

func say(text: String, dur: float = 3.0, cl: String = "") -> void:
	bub.say(text, cl)
	bt = dur

func set_shame(on: bool) -> void:
	shorts.visible = on
	cloud.visible = on
	bucket.visible = not on
	fork.visible = not on and wep == null and cls == "apprenti"
	eq.visible = not on
	(c.body as MeshInstance3D).material_override = Gfx.mat(0xffcfa8 if on else tunic)

func go(p: Vector3, act: String) -> void:
	if act == "arrive" and not entered:
		final_arrive = p
		act = "enter"
		p = U.ROAD_IN + Vector3(0, 0, U.rnd(-0.6, 0.6))
	elif act == "leave" and entered and not exiting:
		exit_dest = p
		exiting = true
		act = "exit"
		p = U.ROAD_IN + Vector3(0, 0, U.rnd(-0.6, 0.6))
	target = p
	action = act
	state = "walk"
	# jamais de départ depuis l'intérieur d'un bâtiment (terrasse, chambre) : on ressort sur la route
	var k := Nav.idx_of(g.position)
	var ob = Nav.OCC.get(k)
	if ob != null and not Nav.PASSABLE.has(ob.id):
		g.visible = true
		g.position = Nav.cell_pos(Nav.nearest_free(k, Nav.WALK))
		g.set_meta("nav", {})

func service(b, o = null) -> void:
	step_out()
	tb = b
	seat = -1
	if D.ROOM.has(b.id) and not b.guests.has(self) and not b.has_room(1):
		say("C'est complet ! J'attends un peu.", 2.5, "sad")
		go(b.door() + Vector3(U.rnd(-3, 3), 0, U.rnd(-3, 3)), "wander")
		return
	if D.ROOM.has(b.id) and not b.guests.has(self):
		if b.id == "taverne":
			seat = b.free_seat()
		b.guests.append(self)
		b.draw_stock()
	go(b.door() + (o if o != null else Vector3(U.rnd(-1.4, 1.4), 0, U.rnd(0, 1))), "service")

## Quitte la terrasse ou la chambre : revient sur la route, devant la porte.
func step_out() -> void:
	if state == "inside" and tb != null and (tb.id == "taverne" or tb.id == "auberge" or tb.id == "guilde"):
		g.visible = true
		if G.buildings.has(tb):
			g.position = tb.door() + Vector3(U.rnd(-0.6, 0.6), 0, U.rnd(-0.6, 0.6))
		g.set_meta("nav", {})
	if tb != null and tb.guests.has(self):
		tb.guests.erase(self)
		tb.draw_stock()
	seat = -1

func lead() -> bool:
	return party == null or party.ms[0] == self

func riding() -> bool:
	return horse != null and horse.get_parent() == g

func spd_now() -> float:
	return speed * (1.6 if riding() else 1.0) * (1.5 if G.on_road(g.position) else 1.0)

func dismount() -> void:
	g.remove_child(horse)
	c.lift = 0.0
	c.b.position.y = 0

func to_stable() -> void:
	for st in G.buildings:
		if st.id == "ecurie" and st.is_open() and st.horses.size() < 4:
			tb = st
			go(st.door() + Vector3(U.rnd(-1, 1), 0, U.rnd(0.2, 1)), "stable")
			return
	tie_outside("L'écurie est pleine (ou fermée) ? J'attache " if G.find_b("ecurie") != null else "Pas d'écurie ? J'attache ")

func tie_outside(pre: String) -> void:
	dismount()
	var p := g.position + Vector3(U.rnd(-1, 1), 0, 1.2)
	horse.position = p
	horse.rotation = Vector3(0, U.rnd(0, 6.28), 0)
	G.world.add_child(horse)
	horse_at = {"pos": p}
	sat -= 6
	say("%s%s au poteau…" % [pre, horse_name], 3, "sad")
	decide()

func stable_horse() -> void:
	var st = tb
	if not G.buildings.has(st) or not st.is_open() or st.horses.size() >= 4:
		tie_outside("Fermé ? J'attache ")
		return
	if not pay(10 + 2 * level):
		tie_outside("Trop cher ! J'attache ")
		return
	dismount()
	var slot := 0
	for i in 4:
		if not st.horses.any(func(h): return h.slot == i):
			slot = i
			break
	var sp: Array = st.g.get_meta("stalls")[slot]
	horse.position = Vector3(sp[0], 0, sp[1])
	horse.rotation = Vector3.ZERO
	horse.scale = Vector3.ONE * 0.9
	st.g.add_child(horse)
	st.horses.append({"adv": self, "slot": slot})
	horse_at = {"b": st}
	st.draw_stock()
	sat += 3
	say("Prenez bien soin de %s !" % horse_name, 3)
	decide()

func release_horse() -> void:
	var h = horse_at
	if h == null:
		return
	if h.has("b"):
		h.b.horses = h.b.horses.filter(func(x): return x.adv != self)
		if horse.get_parent() == h.b.g:
			h.b.g.remove_child(horse)
		h.b.draw_stock()
	elif horse.get_parent() != null:
		horse.get_parent().remove_child(horse)
	horse_at = null

func depart(dest: Vector3) -> void:
	var h = horse_at
	if h != null:
		if h.has("b") and not G.buildings.has(h.b):
			horse_at = null
			horse = null
			say("%s ! L'écurie a disparu !" % horse_name, 3, "sad")
			go(dest, "leave")
			return
		depart_dest = dest
		go(h.b.door() + Vector3(U.rnd(-1, 1), 0, 0.5) if h.has("b") else h.pos + Vector3(0.8, 0, 0), "fetch")
		return
	go(dest, "leave")

func remount() -> void:
	release_horse()
	horse.scale = Vector3.ONE
	horse.position = Vector3.ZERO
	horse.rotation = Vector3.ZERO
	g.add_child(horse)
	c.lift = 0.85
	say("En selle, %s !" % horse_name, 2.5)
	go(depart_dest, "leave")

func leave(text: String) -> void:
	say(text)
	depart(U.SPAWN)

func update(dt: float) -> void:
	t += dt
	thirst += 1.6 * dt
	fatigue += 0.9 * dt
	if bt > 0:
		bt -= dt
		if bt <= 0:
			bub.show = false
	if injured and race == "lezard" and state != "dungeon" and state != "dungeonWait":
		regen += dt
		if regen > 25:
			regen = 0
			injured = false
			hp = max_hp
			set_shame(false)
			say("Ma peau a repoussé. Comme neuve !", 3, "win")
	if cloud.visible:
		cloud.rotation.y += dt
		for d in drops:
			var ph: float = fmod(d.get_meta("ph") + dt * 1.6, 1.0)
			d.set_meta("ph", ph)
			d.position.y = -0.3 - ph * 1.1
	if (state == "walk" or state == "inside") and not injured and action != "leave" and action != "exit" and action != "enter" and G.enemies.size():
		var e = G.nearest_enemy(g.position, 9)
		if e != null:
			step_out()
			off_ok = true
			foe = e
			state = "fight"
			say(U.pick(["Pour la bière !", "Pas touche à ma taverne !", "Enfin de l'action !"]))
	if off_ok and state != "fight" and Nav.walkable(Nav.idx_of(g.position)):
		off_ok = false
	var moving := false
	match state:
		"walk":
			moving = not Nav.move_to(g, target, spd_now(), dt)
			if not moving:
				arrive()
		"inside":
			if scene == null:
				wait -= dt
			if wait <= 0:
				finish_service()
		"dungeon":
			wait -= dt
			if wait <= 0:
				finish_dungeon()
		"brawl":
			if brawl != null and brawl.get("gather", false):
				var sp: Vector3 = brawl.spots[(brawl.am + brawl.bm).find(self)]
				moving = not Nav.move_to(g, sp, spd_now(), dt)
				if not moving:
					U.face(g, brawl.arena.pos)
			else:
				moving = _brawl_step(dt)
		"fight":
			if foe == null or foe.hp <= 0:
				foe = null
				decide(false)
			elif U.fdist(foe.g.position, g.position) > 1.3:
				moving = true
				Nav.move_to(g, foe.g.position, speed * 1.2, dt, true)
			else:
				U.face(g, foe.g.position)
				cd -= dt
				if cd <= 0:
					cd = 1
					foe.hit(dmg())
					_swing()
	Chars.walk_anim(c, t, moving)
	if riding():
		Chars.horse_anim(horse, t, moving)

func _swing() -> void:
	var b: Node3D = c.b
	b.rotation.x = -0.35
	G.anim(0.2, func(k: float): b.rotation.x = -0.35 * (1 - k), Callable(), b)

func _brawl_step(dt: float) -> bool:
	var br = brawl
	if br == null:
		decide(false)
		return false
	if br.t > br.dur - 2.5:
		return false
	var foes: Array = (br.bm if br.a == party else br.am).filter(func(m): return m.bhp > 0 and G.advs.has(m))
	var f = null
	var fd := 1e9
	for m in foes:
		var dd := U.fdist(m.g.position, g.position)
		if dd < fd:
			fd = dd
			f = m
	if f == null:
		return false
	if fd > 1.2:
		Nav.move_to(g, f.g.position, speed * 1.1, dt)
		return true
	U.face(g, f.g.position)
	cd -= dt
	if cd <= 0:
		cd = 0.9
		_swing()
		if randf() < D.DODGE.get(f.race, 0.0):
			Lbl.float_text(f.g.position + Vector3(0, 2, 0), "Esquive !", "w")
		else:
			f.bhp -= 2 + power() * (1.4 if race == "orc" else 1.0)
			if randf() < 0.35:
				Lbl.float_text(f.g.position + Vector3(0, 2, 0), U.pick(["PAF !", "BAM !", "BONK !", "Aïe !"]), "r")
			if f.bhp <= 0:
				f.state = "dazed"
				f.c.b.rotation.z = 1.2
				f.c.b.position.y = 0.25
				f.say("@_@", 30)
	return false

func arrive() -> void:
	match action:
		"enter":
			entered = true
			go(final_arrive, "arrive")
		"exit":
			go(exit_dest, "leave")
		"arrive":
			if riding(): to_stable()
			else: decide()
		"stable":
			stable_horse()
		"fetch":
			remount()
		"service":
			if not G.buildings.has(tb):
				decide()
				return
			state = "inside"
			U.face(g, tb.pos)
			wait = 5.0 if tb.id == "auberge" else U.rnd(2, 3.2)
			if tb.id == "taverne" and seat >= 0:
				wait = U.rnd(4, 6)
				var st: Dictionary = tb.seat(seat)
				var p0 := g.position
				var gg := g
				var p1: Vector3 = st.p
				G.anim(0.35, func(k: float): gg.position = p0.lerp(p1, k), func(): U.face(gg, st.look), gg)
			elif tb.id == "auberge":
				g.visible = false
				wait = 8.0
			elif tb.id == "guilde":
				if party != null or not pay(D.B.guilde.price):
					guild_tried = true
					decide()
					return
				guild_tried = true
				tb.queue.append([self, 0.0])
				tb.draw_stock()
				wait = 22.0
				say(U.pick(["Cherche compagnons, pas trop bavards.", "Héros cherche groupe. Sait porter les sacs.", "Je m'inscris ! Pour la gloire (et le butin)."]), 3)
				return
			var L := {"taverne": "Une tournée pour la compagnie !" if party != null else "Une bière, patron !", "temple": "Aïe… c'est par où les soins ?", "forgeron": "Je veux %s." % D.WEAPONS[aff].want, "archerie": "Je veux %s." % D.WEAPONS[aff].want, "auberge": "Zzz…"}
			if lead() or ((tb.id == "forgeron" or tb.id == "archerie") and shop_list(tb.id, tb.inp).size()):
				say(L.get(tb.id, "…"), 5.0 if tb.id == "auberge" else 3.0)
		"wander":
			state = "inside"
			tb = null
			wait = 3.0
		"cave":
			g.visible = false
			if party != null:
				state = "dungeonWait"
				party.enter(self)
			else:
				state = "dungeon"
				wait = U.rnd(5, 8)
		"leave":
			G.remove_adv(self)
		_:
			decide()

func pay(price: int) -> bool:
	if renown:
		price *= 2
	if purse >= price:
		purse -= price
		G.add_gold(price, g.position + Vector3(0, 2, 0))
		return true
	sat -= 5
	say("Trop cher pour ma bourse…", 3, "sad")
	return false

func _heal() -> void:
	injured = false
	hp = max_hp
	set_shame(false)

func finish_service() -> void:
	var b = tb
	step_out()
	if not G.buildings.has(b):
		decide()
		return
	if b.id == "guilde":
		sat -= 3
		say("Personne ne veut de moi… J'irai seul.", 3, "sad")
		decide()
		return
	if not b.is_open():
		sat -= 3
		say("Fermé ?! Personne pour servir…", 3, "sad")
		decide()
		return
	if b.id == "taverne" and G.beer <= 0:
		sat -= 6
		thirst = maxf(0, thirst - 20)
		say(U.pick(["Plus de bière locale ?! C'est un scandale.", "De l'eau ? Vous vous moquez de moi ?"]), 3, "sad")
	elif b.id == "taverne" and pay(D.B.taverne.price):
		G.beer -= 1
		thirst = 0
		sat += 4
		if injured and G.open_b("temple") == null:
			_heal()
			sat -= 6
			say("Ça va mieux… hic ! (pas de temple ?!)")
		else:
			say(U.pick(["Glou glou glou !", "Elle est bonne, ta bière.", "Hic !", "Encore une !"]))
	elif b.id == "temple" and injured and pay(D.B.temple.price):
		_heal()
		sat += 6
		say("Comme neuf ! Ma dignité aussi.", 3, "win")
		Fx.puff(g.position, "", 0xfff2a8, 6)
	if b.id == "echoppe" and cls == "magicien" and not comp and pay(D.B.echoppe.price):
		comp = true
		pouch.visible = true
		sat += 4
		say(U.pick(["Poudre de perlimpinpin : check !", "Trois yeux de triton, s'il vous plaît.", "Ça sent la magie… et le soufre."]), 3, "win")
		for i in 8:
			Fx.spark(g.position + Vector3(U.rnd(-0.4, 0.4), U.rnd(0.5, 1.6), U.rnd(-0.4, 0.4)), true)
	if b.id == "forgeron" or b.id == "archerie" or b.id == "temple":
		var got := []
		for it in shop_list(b.id, b.inp):
			if not pay(it.pr):
				break
			b.inp -= it.i
			b.draw_stock()
			if it.k == "w":
				var uc: String = {"archerie": "ranger", "forgeron": "guerrier"}.get(b.id, "")
				if uc != "" and not G.unlocked[uc]:
					G.unlock_class(uc)
				wep = {"id": aff, "tier": it.t}
				got.append("%s %s" % ["ma" if D.WEAPONS[aff].f else "mon", D.w_name(aff, it.t).to_lower()])
			else:
				shield = it.id
				got.append("mon %s" % D.SHIELDS[it.id].n)
		if got.size():
			calc_hp()
			hp = max_hp
			rebuild_equip()
			set_shame(injured)
			sat += 6
			say("Regardez %s !" % " et ".join(got), 3.5, "win")
			for i in 8:
				Fx.spark(g.position + Vector3(U.rnd(-0.4, 0.4), U.rnd(0.5, 1.6), U.rnd(-0.4, 0.4)))
	elif b.id == "auberge" and fatigue > 30 and pay(D.B.auberge.price):
		fatigue = 0
		sat += 8
		say("Le lit grince, mais quelle nuit !")
	decide()

func decide(fin: bool = true) -> void:
	state = "idle"
	sat = clampf(sat, 0, 100)
	if party != null:
		party.ready(self, fin)
		return
	if sat < 15:
		leave("Cette ville est nulle !")
		return
	if G.open_b("taverne") == null:
		leave("La taverne n'est même pas accessible ?!" if G.taverne() != null else "Plus de taverne ?! Je m'en vais.")
		return
	var tav = G.room_b("taverne", 1, g.position)
	var max_exp := 2 + (2 if G.open_b("auberge") != null else 0)
	if injured:
		var tp = G.open_b("temple")
		if tp != null and purse >= D.B.temple.price:
			service(tp)
		elif purse >= D.B.taverne.price and tav != null:
			service(tav)
		elif purse >= D.B.taverne.price:
			go(g.position + Vector3(U.rnd(-3, 3), 0, U.rnd(-3, 3)), "wander")
			say("Toutes les tables sont prises… j'attends.", 2.5, "sad")
		else:
			leave("Je rentre chez maman…")
		return
	if thirst > 50 and purse >= D.B.taverne.price:
		if tav != null:
			service(tav)
			return
		if bt <= 0 and randf() < 0.4:
			say("Toutes les tables sont prises !", 2.5, "sad")
	var shops: Array = G.buildings.filter(func(x): return (x.id == "forgeron" or x.id == "archerie" or x.id == "temple") and x.is_open())
	for fg in shops:
		if shop_list(fg.id, fg.inp).size():
			no_iron = false
			service(fg)
			return
	var my: String = D.WEAPONS[aff].shop
	if shops.any(func(x): return x.id == my) and shop_list(my).size() and not no_iron:
		no_iron = true
		sat -= 3
		if my == "archerie" or my == "temple":
			say("Le temple n'a plus de bois béni… Bon." if my == "temple" else "L'archerie n'a plus de bois… Bon.", 3, "sad")
			if not G.wood_warned:
				G.wood_warned = true
				G.message("L'archerie manque de bois ! Un bûcheron et des habitants pour livrer.", 6)
		else:
			say("La forge n'a plus de fer… Bon.", 3, "sad")
			if not G.iron_warned:
				G.iron_warned = true
				G.message("La forge manque de lingots ! Mine de fer, fonderie et des habitants pour livrer.", 6)
	if fatigue > 70:
		var inn = G.room_b("auberge", 1, g.position)
		if inn != null and purse >= D.B.auberge.price:
			service(inn)
			return
		if G.open_b("auberge") != null:
			sat -= 2
			say("L'auberge est complète…", 2.5, "sad")
		else:
			sat -= 8
			say("Pas d'auberge ? Je dors dans la paille…", 3, "sad")
			fatigue = 35
	var ech = G.open_b("echoppe")
	if exped < max_exp and cls == "magicien" and not comp and ech != null and purse >= D.B.echoppe.price:
		service(ech)
		return
	var gu = G.open_b("guilde")
	if exped < max_exp and gu != null and not guild_tried and purse >= D.B.guilde.price + 10:
		service(gu)
		return
	if exped < max_exp:
		go(G.cave.entrance + Vector3(U.rnd(-0.6, 0.6), 0, U.rnd(-0.6, 0.6)), "cave")
		if bt <= 0:
			say(U.pick(["À l'aventure !", "Cette fois, c'est la bonne.", "J'ai même pas peur."]))
		return
	leave("J'ai eu ma dose d'aventure. Salut !")

func finish_dungeon() -> void:
	g.position = G.cave.entrance
	after_dungeon(G.cave.resolve(self))

func after_dungeon(r: Dictionary) -> void:
	g.visible = true
	exped += 1
	if comp:
		comp = false
		pouch.visible = false
	var ld := lead()
	if r.empty:
		sat -= 8
		purse += r.loot
		if ld:
			say("Y'a personne là-dedans ?!", 3, "sad")
	elif r.win:
		wins += 1
		if race == "halfelin":
			r = r.duplicate()
			r.loot = ceili(r.loot * 1.25)
		purse += r.loot
		xp += 1
		sat += 12
		thirst += 35
		Lbl.float_text(g.position + Vector3(0, 2.4, 0), "Butin +%d" % r.loot)
		if xp >= level * 2:
			xp = 0
			level += 1
			calc_hp()
			hp = max_hp
			say("NIVEAU %d ! Je suis une légende." % level, 3, "win")
			Fx.puff(g.position, "", 0xfff2a8, 8)
		elif ld:
			if party != null:
				say(U.pick(["Victoire de la compagnie !", "Ensemble, on est invincibles !", "Personne n'a perdu son pantalon !"]), 3, "win")
			else:
				say(U.pick(["Victoire !", "Trop facile.", "J'ai eu chaud, mais victoire !"]), 3, "win")
		G.rep = clampf(G.rep + 0.6, 0, 100)
	else:
		losses += 1
		if race == "nain" and randf() < 0.4:
			sat -= 6
			thirst += 40
			say("Même pas mal ! (Enfin… un peu.)", 3)
			decide()
			return
		injured = true
		set_shame(true)
		sat -= 12
		thirst += 50
		say(U.pick(["J'ai honte…", "Ils m'ont pris mon pantalon.", "On ne parle pas de ça."]), 4, "sad")
		G.rep = clampf(G.rep - 0.4, 0, 100)
		if G.vacancies() > 0 and randf() < 0.3:
			settle()
			return
	decide()

func hit(d: float) -> void:
	if injured or not g.visible:
		return
	if randf() < D.DODGE.get(race, 0.0):
		Lbl.float_text(g.position + Vector3(0, 2, 0), "Esquive !", "w")
		return
	hp -= d * (1 - 0.15 * def())
	if hp <= 0:
		injured = true
		set_shame(true)
		sat -= 5
		say("Aïe, ma dignité !", 3, "sad")
		foe = null
		decide(false)

func focus(on: bool) -> void:
	tag.show = on
	ring.visible = on

func settle() -> void:
	if party != null:
		party.remove(self)
	if horse_at != null:
		release_horse()
		G.message("%s vend %s pour s'installer." % [name, horse_name], 3)
	G.advs.erase(self)
	var p := g.position
	g.queue_free()
	if G.focus == self:
		G.set_focus(null)
	var free: bool = G.buildings.any(func(b): return b.id == "maison" and b.connected and b.res.size() < b.res_cap())
	G.add_villager(name, tunic, p, "J'arrête l'aventure. Je m'installe ici !" if free else "J'arrête l'aventure… Je dormirai dehors.", self)
	G.message("%s raccroche sa fourche et s'installe en ville." % name, 4)

func status_text() -> String:
	if state == "walk":
		return {"enter": "Arrive par la route", "exit": "Repart par la route", "cave": "Va à la grotte", "leave": "Quitte la ville", "service": "Va consommer"}.get(action, "Se promène")
	if state == "inside":
		if scene != null:
			return "Discute"
		return {"taverne": "Attablé en terrasse", "auberge": "Dort à l'auberge", "guilde": "Cherche un groupe à la guilde"}.get(tb.id if tb != null else "", "Consomme")
	return {"brawl": "Bagarre de rue !", "dazed": "Assommé", "dungeon": "Dans la grotte", "dungeonWait": "Dans la grotte (en groupe)", "fight": "Défend la ville !"}.get(state, "Réfléchit")
