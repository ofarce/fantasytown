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
## raison du départ (clé de D.LEAVES), fixée quand il s'en va
var left_why := ""
var thirst := 0.0
var fatigue := 0.0
var injured := false
var naked := false  # détroussé par les monstres : en caleçon jusqu'au fripier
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
## Compagnie : a fini mais attend les autres sans quitter sa table ni l'intérieur du bâtiment.
var hold := false
## gestes et poses (HAnim)
var anim: HAnim
var hungry := false
var guild_tried := false
## séances suivies au camp d'entraînement
var trained := 0
## vrai après un combat hors route, jusqu'au retour sur la route
var off_ok := false
## Héros de Renom : plus riche, plus fort, dépense plus
var renown := false
## file d'attente : place occupée, tour venu au comptoir, délai avant d'accepter une nouvelle file
var slot := Vector3.ZERO
var turn := false
var line_cd := 0.0
## prochaines sensations (horloge de City) : saleté, décor
var dirt_cd := 0.0
var amb_cd := 0.0
var feel_t := 0.0
## chope emportée, jetée dans la rue au bout de ce délai
var litter_t := 0.0
## flânerie hors des routes : "lac", "pre" ou "" ; délai avant la prochaine ; point regardé
var outing := ""
var stroll_cd := 0.0
var out_look := Vector3.ZERO
## ivresse : verres d'avance (éméché à partir de D.TIPSY), minuterie des bousculades
var tipsy := 0.0
var bump_t := 0.0

## histoire rapportée du donjon, racontée à la prochaine table de taverne : "rare" (exploit : récit peu commun),
## "defaite" (déroute racontée quand même : récit ordinaire), "" (rien à raconter)
var exploit := ""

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
		"guerrier": aff = U.pick(G.weapons_known("forgeron"))
		_: aff = U.pick(G.weapons_known())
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
	c = Chars.make_char(tunic, skin, R.sc * D.HERO_SCALE)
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
	Chars.outfit(bucket, cls, tunic)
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
	bub.alt_only = true
	tag = Lbl.tag(g, -0.35, name)
	tag.show = false
	ring = Gfx.ring(0xffd447)
	g.add_child(ring)
	anim = HAnim.new(self)
	anim.hold_fork(fork)
	set_shame()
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
			Gfx.part(b, Gfx.box(0.2, 0.1, 0.34), skin, sx * 0.15, 0.05 - Chars.leg_raise(), 0.08)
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
	Gfx.clear_children(anim.gear_r)
	Gfx.clear_children(anim.gear_l)
	if wep != null:
		var w := Chars.build_weapon(wep.id, wep.tier)
		w.scale = Vector3.ONE * 1.12
		anim.hold(w, false, Vector3(0.42, 0, 0.1))
	if shield != null:
		var sh := Chars.build_shield(shield)
		sh.rotation.y = 0.35
		anim.hold(sh, true, Vector3(-0.48, 0.58, 0.12))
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

## Achats possibles. shop "boutique" : toute arme (ing : pièces de son arme en rayon, ing_s : boucliers en rayon) ;
## shop "" : ce qu'il achèterait si tout était en rayon.
func shop_list(shop: String = "", ing: int = 1 << 30, ing_s: int = -1) -> Array:
	if shop == "":
		shop = "boutique"
	if ing_s < 0:
		ing_s = ing
	var budget := purse - 15
	var out := []
	var cur: int = wep.tier if wep != null else -1
	if shop == "boutique" or D.WEAPONS[aff].shop == shop:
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
	if (shop == "boutique" or shop == "forgeron") and not D.WEAPONS[aff].two and G.has_research("arsenal"):
		for sid in ["fer", "bois"]:
			var S: Dictionary = D.SHIELDS[sid]
			if S.def > def() and S.p <= budget and D.ING_S[sid] <= ing_s:
				out.append({"k": "s", "id": sid, "pr": S.p, "i": D.ING_S[sid]})
				break
	return out

## Ce qu'il peut acheter dans cette boutique, d'après ses étals.
func wants_at(b) -> Array:
	return shop_list("boutique", b.units(aff), b.units("bouclier"))

## Composants de magicien (vendus à la Boutique).
func wants_comp() -> bool:
	return cls == "magicien" and not comp and purse >= D.B.boutique.price

func say(text: String, dur: float = 3.0, cl: String = "") -> void:
	bub.say(text, cl)
	bt = dur
	if anim != null:
		anim.on_say(cl, dur)

## Temps passé dans la file de son bâtiment (-1 : pas dans une file).
func line_wait() -> float:
	if tb == null:
		return -1.0
	for e in tb.line:
		if e.ms.has(self):
			return e.t
	return -1.0

## Note une plainte dans le registre des doléances (b : bâtiment en cause).
## Variation de satisfaction, consignée avec sa cause (clé de D.MOODS) pour l'écran TAB.
func mood(d: float, why: String) -> void:
	var s0 := sat
	sat = clampf(sat + d, 0, 100)
	G.city.mood(why, sat - s0)

func gripe(kind: String, b = null) -> void:
	G.city.gripe(kind, self, b)

## Prend place dans la file d'attente de b.
func enqueue(b) -> void:
	step_out()
	tb = b
	turn = false
	b.join_line(self)
	go(slot, "queue")

## A-t-il quelque chose à faire au comptoir de b ? (les compagnons qui patientent n'occupent pas de place)
func needs_counter(b) -> bool:
	if b.id == "fripier":
		return naked and purse >= D.B.fripier.price
	if b.id == "temple" and injured:
		return true
	if b.id == "boutique":
		return wants_comp() or wants_at(b).size() > 0
	return false

## Apparence selon l'état : caleçon si détroussé, nuage de honte si blessé ou détroussé.
func set_shame() -> void:
	shorts.visible = naked
	cloud.visible = naked or injured
	bucket.visible = not naked
	fork.visible = not naked and wep == null and cls == "apprenti"
	eq.visible = not naked
	anim.gear_r.visible = not naked
	anim.gear_l.visible = not naked
	(c.body as MeshInstance3D).material_override = Gfx.mat(0xffcfa8 if naked else tunic)
	Chars.set_dressed(c, not naked, skin)

func go(p: Vector3, act: String) -> void:
	if hold:
		step_out()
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
	turn = false
	seat = -1
	if D.ROOM.has(b.id) and not b.guests.has(self) and not b.has_room(1):
		say("C'est complet ! J'attends un peu.", 2.5, "sad")
		go(b.door() + Vector3(U.rnd(-3, 3), 0, U.rnd(-3, 3)), "wander")
		return
	if D.ROOM.has(b.id) and not b.guests.has(self):
		if b.id == "taverne" or b.id == "camp":
			seat = b.free_seat()
		b.guests.append(self)
		b.draw_stock()
	go(b.door() + (o if o != null else Vector3(U.rnd(-1.4, 1.4), 0, U.rnd(0, 1))), "service")

## Quitte la terrasse ou la chambre : revient sur la route, devant la porte.
func step_out() -> void:
	if (state == "inside" or hold) and tb != null and (not g.visible or seat >= 0):
		g.visible = true
		if G.buildings.has(tb):
			g.position = tb.door() + Vector3(U.rnd(-0.6, 0.6), 0, U.rnd(-0.6, 0.6))
		g.set_meta("nav", {})
	if tb != null and tb.guests.has(self):
		tb.guests.erase(self)
		tb.draw_stock()
	seat = -1
	hold = false

func lead() -> bool:
	return party == null or party.ms[0] == self

func riding() -> bool:
	return horse != null and horse.get_parent() == g

func spd_now() -> float:
	return speed * (1.6 if riding() else 1.0) * (1.5 if G.on_road(g.position) else 1.0) * (0.85 if drunk() else 1.0)

func drunk() -> bool:
	return tipsy >= D.TIPSY

## Ramassé par un garde : 20 s au poste pour dégriser, et une amende.
func arrest() -> void:
	step_out()
	tipsy = 0.0
	G.city.arrests += 1
	var fine := mini(purse, D.FINE)
	if fine > 0:
		purse -= fine
		G.add_gold(fine, g.position + Vector3(0, 2, 0), false, "amende")
	mood(-6, "arrest")
	gripe("arrest")
	say(U.pick(["Lâchez-moi, je suis un héros !", "J'ai rien fait ! … Presque rien.", "Hic ! Monsieur l'agent…"]), 2.5, "sad")
	Fx.puff(g.position, "", 0xc8e8ff, 4)
	tb = null
	turn = false
	action = "cell"
	state = "cell"
	wait = D.CELL
	g.visible = false

## Peut-on l'embarquer ? Seuls les solitaires éméchés, dehors, dans la rue.
func arrestable() -> bool:
	return drunk() and party == null and g.visible and entered and not exiting and brawl == null and (state == "walk" or state == "queue") and action != "leave" and action != "exit"

## Éméché, il titube et bouscule les habitants qu'il croise (les chargements tombent).
func _stagger(dt: float) -> void:
	bump_t -= dt
	if bump_t > 0:
		return
	bump_t = 0.5
	if bt <= 0 and randf() < 0.08:
		say(U.pick(["♪ Hic ! ♪", "Je t'aime, toi. Qui que tu sois.", "Qui a déplacé la rue ?", "Encore une petite… hic !", "Je suis pas saoul, c'est le sol qui bouge."]), 2.5)
	for v in G.vills:
		if v.magic or v.gone or not v.g.visible or v.bump_cd > G.city.clock or U.fdist(v.g.position, g.position) > 1.1:
			continue
		# sous un pont, le follet ne croise pas l'ivrogne qui passe dessus
		if G.bridge_at(v.g.position) != null and absf(v.g.position.y - g.position.y) > 0.5:
			continue
		if randf() > D.BUMP_RATE * 0.5:
			return
		v.bump_cd = G.city.clock + D.BUMP_CD
		G.city.bumps += 1
		v.mood(-8, "bouscule")
		v.gripe("bouscule")
		say(U.pick(["Oups ! Hic !", "Pardon, l'ami… hic.", "T'étais pas là, avant !", "Hé, tu fais tomber des trucs !"]), 2.5)
		v.say(U.pick(["Hé ! Regardez où vous marchez !", "Mon chargement !", "Ivrogne !", "Ça sent la bière à dix pas…"]), 2.5, "sad")
		v.spill()
		G.report_drunk(self, v)
		return

func dismount() -> void:
	g.remove_child(horse)
	c.lift = 0.0
	c.b.position.y = 0

func to_stable() -> void:
	for st in G.buildings:
		if st.id == "ecurie" and st.is_open() and st.horses.size() < st.stable_slots():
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
	mood(-6, "cheval")
	say("%s%s au poteau…" % [pre, horse_name], 3, "sad")
	gripe("cheval", G.find_b("ecurie"))
	decide()

func stable_horse() -> void:
	var st = tb
	if not G.buildings.has(st) or not st.is_open() or st.horses.size() >= st.stable_slots():
		tie_outside("Fermé ? J'attache ")
		return
	if not pay(10 + 2 * level, "ecurie"):
		tie_outside("Trop cher ! J'attache ")
		return
	dismount()
	var slot := 0
	for i in st.stable_slots():
		if not st.horses.any(func(h): return h.slot == i):
			slot = i
			break
	var stalls: Array = st.g.get_meta("stalls")
	var sp: Array = stalls[slot % stalls.size()]
	# stalles en plus (niveaux) : une rangée plus loin du râtelier
	var row: int = slot / stalls.size()
	horse.position = Vector3(sp[0], 0.2, sp[1] + signf(sp[1]) * 1.0 * row)
	horse.rotation = Vector3(0, sp[2], 0)
	horse.scale = Vector3.ONE * 0.78
	st.g.add_child(horse)
	st.horses.append({"adv": self, "slot": slot})
	horse_at = {"b": st}
	st.draw_stock()
	mood(3, "ecurie")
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

func leave(text: String, why: String = "") -> void:
	left_why = why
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
			set_shame()
			say("Ma peau a repoussé. Comme neuve !", 3, "win")
	if cloud.visible:
		cloud.rotation.y += dt
		for d in drops:
			var ph: float = fmod(d.get_meta("ph") + dt * 1.6, 1.0)
			d.set_meta("ph", ph)
			d.position.y = -0.3 - ph * 1.1
	line_cd = maxf(0, line_cd - dt)
	stroll_cd -= dt
	feel_t -= dt
	if feel_t <= 0:
		feel_t = 1.0
		if g.visible and entered and not exiting:
			G.city.feel(self)
	if litter_t > 0 and state == "walk":
		litter_t -= dt
		if litter_t <= 0:
			G.city.add_dirt(g.position, "chope")
	if riding() and state == "walk" and randf() < dt * 0.05:
		G.city.add_dirt(g.position, "crottin")
	if tipsy > 0:
		tipsy = maxf(0, tipsy - D.SOBER_RATE * dt)
		if drunk() and state == "walk" and g.visible and entered and not exiting:
			_stagger(dt)
	if (state == "walk" or state == "inside" or state == "queue" or hold) and not injured and action != "leave" and action != "exit" and action != "enter" and G.enemies.size():
		var e = G.nearest_enemy(g.position, 9)
		if e != null:
			step_out()
			off_ok = true
			foe = e
			state = "fight"
			say(U.pick(["Pour la bière !", "Pas touche à ma taverne !", "Enfin de l'action !"]))
	if off_ok and state != "fight" and outing == "" and Nav.walkable(Nav.idx_of(g.position)):
		off_ok = false
	var moving := false
	match state:
		"queue":
			moving = not Nav.move_to(g, slot, spd_now() * 0.6, dt)
			if not moving and tb != null:
				U.face(g, tb.line_look(self))
		"walk":
			if action == "queue":
				target = slot
			moving = not Nav.move_to(g, target, spd_now(), dt, action == "stroll")
			if not moving:
				arrive()
		"inside":
			if tb != null and tb.id == "camp" and seat >= 0 and scene == null:
				cd -= dt
				if cd <= 0:
					cd = U.rnd(0.7, 1.1)
					_swing(tb.whack(seat))
					if randf() < 0.15:
						Lbl.float_text(g.position + Vector3(0, 2.2, 0), U.pick(["Hah !", "Tchac !", "Prends ça !", "Hiyaa !"]), "w")
			if scene == null:
				wait -= dt
			if wait <= 0:
				finish_service()
		"dungeon":
			wait -= dt
			if wait <= 0:
				finish_dungeon()
		"cell":
			wait -= dt
			if wait <= 0:
				var po = G.find_b("poste")
				g.position = po.door() if po != null else g.position
				g.visible = true
				g.set_meta("nav", {})
				say(U.pick(["J'ai la tête qui tourne… mais je suis sobre.", "Plus jamais. Enfin, pas avant ce soir.", "Ils servent de l'eau, au poste. De l'EAU."]), 3, "sad")
				decide()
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
					_swing(foe.g.position + Vector3(0, 1.0, 0))
	# hors champ : pas d'animation (les gestes reprennent en revenant à l'écran)
	if g.visible and not G.seen(g.position):
		return
	Chars.walk_anim(c, t, moving)
	if drunk() and g.visible and not riding():
		(c.b as Node3D).rotation.z = sin(t * 2.3) * 0.14 + (sin(t * 10) * 0.07 if moving else 0.0)
	anim.step(dt, t, moving)
	if riding():
		Chars.horse_anim(horse, t, moving)

## Coup porté (camp, bagarre, défense) : élan du corps et effet propre à la classe vers `to`.
func _swing(to = null) -> void:
	anim.strike()
	if to == null or not g.visible:
		Fx.sfx("swing", g.position)
		return
	var fwd: Vector3 = (to - g.position) * Vector3(1, 0, 1)
	var from: Vector3 = g.position + Vector3(0, 1.15, 0) + (fwd.normalized() * 0.35 if fwd.length() > 0.01 else Vector3.ZERO)
	Fx.class_hit(cls, from, to)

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
		_swing(f.g.position + Vector3(0, 1.0, 0))
		if randf() < D.DODGE.get(f.race, 0.0):
			Lbl.float_text(f.g.position + Vector3(0, 2, 0), "Esquive !", "w")
		else:
			f.bhp -= 2 + power() * (1.4 if race == "orc" else 1.0)
			f.anim.flinch()
			if randf() < 0.35:
				Lbl.float_text(f.g.position + Vector3(0, 2, 0), U.pick(["PAF !", "BAM !", "BONK !", "Aïe !"]), "r")
			if f.bhp <= 0:
				f.state = "dazed"
				f.say("@_@", 30)
	return false

func arrive() -> void:
	match action:
		"enter":
			entered = true
			G.hero_entered(self)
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
			if D.COUNTER.has(tb.id) and not turn and needs_counter(tb):
				if tb.line.size() or tb.busy() >= tb.counter():
					enqueue(tb)
					return
				turn = true
			if tb.floor_i > 0:
				g.visible = false
				G.entry_pay(self, tb.pos + Vector3(0, 3, 0))
				G.access_enter(tb, self)
				if party != null:
					state = "dungeonWait"
					party.enter(self)
				else:
					state = "dungeon"
					wait = U.rnd(D.FLOORS[tb.floor_i].stay[0], D.FLOORS[tb.floor_i].stay[1]) * G.access_stay(tb)
				return
			state = "inside"
			U.face(g, tb.pos)
			wait = 5.0 if tb.id == "auberge" else U.rnd(2, 3.2)
			if (tb.id == "taverne" or tb.id == "camp") and seat >= 0:
				wait = U.rnd(7, 9) if tb.id == "camp" else U.rnd(4, 6)
				var st: Dictionary = tb.seat(seat)
				var p0 := g.position
				var gg := g
				var p1: Vector3 = st.p
				G.anim(0.35, func(k: float): gg.position = p0.lerp(p1, k), func(): U.face(gg, st.look), gg)
				if tb.id == "taverne" and exploit != "":
					_tell_exploit(tb)
			elif tb.id == "auberge" or tb.id == "bains":
				g.visible = false
				wait = 8.0 if tb.id == "auberge" else 6.0
			else:
				# on entre : personne ne consomme debout sur la route
				var b0 = tb
				G.later(0.6, func():
					if is_instance_valid(g) and state == "inside" and tb == b0 and G.advs.has(self):
						g.visible = false)
			if tb.id == "guilde":
				if party != null or not pay(D.B.guilde.price, "guilde"):
					guild_tried = true
					decide()
					return
				guild_tried = true
				tb.queue.append([self, 0.0])
				tb.draw_stock()
				wait = 22.0
				say(U.pick(["Cherche compagnons, pas trop bavards.", "Héros cherche groupe. Sait porter les sacs.", "Je m'inscris ! Pour la gloire (et le butin)."]), 3)
				return
			var L := {"taverne": "Une tournée pour la compagnie !" if party != null else "Une bière, patron !", "temple": "Aïe… c'est par où les soins ?", "boutique": "Je veux %s." % D.WEAPONS[aff].want, "auberge": "Zzz…", "bains": U.pick(["Ahhh, l'eau chaude…", "Je ne ressors plus.", "Quelqu'un a vu mon savon ?"]), "camp": "Montrez-moi par quel bout on tient ce truc !", "fripier": "Un pantalon, vite ! N'importe lequel !"}
			if lead() or (tb.id == "boutique" and wants_at(tb).size()):
				say(L.get(tb.id, "…"), 5.0 if tb.id == "auberge" else 3.0)
		"queue":
			state = "queue"
		"wander":
			state = "inside"
			tb = null
			wait = 3.0
		"stroll":
			state = "inside"
			tb = null
			wait = U.rnd(12, 18)
			U.face(g, out_look)
			mood(3, "balade")
		"cave":
			g.visible = false
			G.entry_pay(self, G.cave.entrance + Vector3(0, 3, 0))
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

func pay(price: int, src: String = "") -> bool:
	if renown:
		price *= 2
	# ivre ou mécontent : « mettez ça sur mon ardoise », et il file. L'employé encaisse… le coup.
	if price > 0 and tb != null and tb.needs and tb.floor_i <= 0 and tb.worker != null and not tb.worker.magic \
			and (drunk() or sat < D.TAB_SAT) and randf() < D.TAB_CHANCE:
		G.city.tabs += 1
		G.city.unpaid += price
		say(U.pick(["Mettez ça sur mon ardoise !", "Je paierai au retour du donjon. Promis.", "Oh, regardez, un dragon ! … *file*", "Le patron m'a dit que c'était offert."]), 3)
		Lbl.float_text(tb.pos + Vector3(0, 3.6, 0), "Ardoise : −%d or" % price, "r")
		tb.worker.mood(-6, "ardoise")
		tb.worker.gripe("ardoise")
		return true
	# prix « tête de client » : l'employé heureux fait une remise, l'employé à bout surtaxe
	var face := 0
	if price > 0 and tb != null and tb.needs and tb.floor_i <= 0 and tb.worker != null and not tb.worker.magic:
		if tb.worker.morale >= D.PRICE_KIND:
			face = 1
			price = maxi(1, roundi(price * D.PRICE_KIND_K))
		elif tb.worker.morale < D.PRICE_SOUR:
			face = -1
			price = ceili(price * D.PRICE_SOUR_K)
	if face != 0 and purse >= price:
		if face > 0:
			mood(1, "accueil")
			if randf() < 0.25:
				Lbl.float_text(tb.pos + Vector3(0, 3.6, 0), U.pick(["Remise, l'ami !", "Pour vous, c'est moins cher.", "Prix d'ami !"]), "g")
		else:
			mood(-2, "surtaxe")
			if randf() < 0.3:
				Lbl.float_text(tb.pos + Vector3(0, 3.6, 0), U.pick(["Taxe ivrogne !", "Supplément mauvaise humeur", "+25 %, et ne discutez pas."]), "r")
	if purse >= price:
		purse -= price
		if src == "":
			src = tb.id if tb != null else "?"
		G.add_gold(price, g.position + Vector3(0, 2, 0), true, src)
		return true
	mood(-5, "cher")
	say("Trop cher pour ma bourse…", 3, "sad")
	gripe("cher", tb)
	return false

func _heal() -> void:
	injured = false
	hp = max_hp
	if G.open_b("fripier") == null:
		naked = false  # sans fripier en ville, on se rhabille comme on peut
	set_shame()

func finish_service() -> void:
	var b = tb
	if party != null and party.ms.size() > 1 and G.buildings.has(b) and b.id != "guilde":
		hold = true
	else:
		step_out()
	if not G.buildings.has(b):
		decide()
		return
	if b.id == "guilde":
		mood(-3, "guilde")
		say("Personne ne veut de moi… J'irai seul.", 3, "sad")
		gripe("guilde", b)
		decide()
		return
	if not b.is_open():
		mood(-3, "ferme")
		say("Fermé ?! Personne pour servir…", 3, "sad")
		gripe("ferme", b)
		decide()
		return
	# personnel à bout : service exécrable
	if b.needs and b.worker != null and not b.worker.magic and b.worker.morale < D.MORALE_RUDE and randf() < 0.6:
		mood(-3, "service")
		gripe("service", b)
		Lbl.float_text(b.pos + Vector3(0, 3.4, 0.6), U.pick(["Quoi encore ?", "C'est pour quoi ?!", "On ferme. Enfin, presque.", "Servez-vous, je regarde."]), "w")
		if bt <= 0:
			say(U.pick(["Quel accueil…", "Il m'a regardé comme un slime.", "Charmant, le personnel."]), 2.5, "sad")
	if b.id == "taverne" and b.beer_left() <= 0:
		mood(-6, "biere")
		thirst = maxf(0, thirst - 20)
		say(U.pick(["Plus de bière locale ?! C'est un scandale.", "De l'eau ? Vous vous moquez de moi ?"]), 3, "sad")
		gripe("biere", b)
	elif b.id == "taverne" and G.dry_t > 0:
		mood(-3, "sec")
		thirst = maxf(0, thirst - 20)
		say(U.pick(["Réservée au personnel ?! Depuis quand ?", "Les tabliers ont gagné… de l'eau, alors."]), 3, "sad")
	elif b.id == "taverne" and drunk() and G.has_research("couvre"):
		thirst = maxf(0, thirst - 30)
		say(U.pick(["Comment ça, j'ai assez bu ?!", "Couvre-feu, couvre-feu… hic.", "Un dernier pour la route ? Non ?"]), 3, "sad")
	elif b.id == "taverne" and pay(D.B.taverne.price):
		b.take_beer(1)
		tipsy += 1.3 if renown or race == "nain" or race == "orc" or race == "goliath" else 1.0
		Fx.sfx("burp" if randf() < (0.3 if drunk() else 0.05) else "drink", g.position)
		if randf() < (0.5 if drunk() else 0.2):
			litter_t = U.rnd(0.5, 4)
		thirst = 0
		mood(4, "chope")
		Meteo.on_chope(self, b)
		if injured and G.open_b("temple") == null:
			_heal()
			mood(-6, "pas_temple")
			say("Ça va mieux… hic ! (pas de temple ?!)")
			gripe("pas_temple")
		else:
			say(U.pick(["Glou glou glou !", "Elle est bonne, ta bière.", "Hic !", "Encore une !"]))
	elif b.id == "fripier":
		if naked and pay(D.B.fripier.price):
			naked = false
			set_shame()
			mood(6, "fripier")
			say(U.pick(["Un pantalon ! Ma dignité est de retour.", "Il gratte un peu, mais il est à moi.", "Personne n'a rien vu, d'accord ?", "Il appartenait à qui, avant ? … Non, ne dites rien."]), 3.5, "win")
			Fx.puff(g.position, "", 0xf3ead6, 5)
	elif b.id == "temple" and injured and pay(D.B.temple.price):
		_heal()
		mood(6, "temple")
		say("Comme neuf ! Ma dignité aussi.", 3, "win")
		Fx.puff(g.position, "", 0xfff2a8, 6)
	if b.id == "boutique" and wants_comp() and pay(D.B.boutique.price):
		comp = true
		pouch.visible = true
		mood(4, "achat")
		say(U.pick(["Poudre de perlimpinpin : check !", "Trois yeux de triton, s'il vous plaît.", "Ça sent la magie… et le soufre."]), 3, "win")
		for i in 8:
			Fx.spark(g.position + Vector3(U.rnd(-0.4, 0.4), U.rnd(0.5, 1.6), U.rnd(-0.4, 0.4)), true)
	if b.id == "boutique":
		var got := []
		var ens: String = b.enseigne()
		for it in wants_at(b):
			# enseigne de sa classe : plus cher, mais il est ravi
			if not pay(roundi(it.pr * (D.ENSEIGNE_K if ens == cls else 1.0))):
				break
			b.take(aff if it.k == "w" else "bouclier", it.i)
			if it.k == "w":
				wep = {"id": aff, "tier": it.t}
				got.append("%s %s" % ["ma" if D.WEAPONS[aff].f else "mon", D.w_name(aff, it.t).to_lower()])
			else:
				shield = it.id
				got.append("mon %s" % D.SHIELDS[it.id].n)
		if got.size():
			calc_hp()
			hp = max_hp
			rebuild_equip()
			set_shame()
			mood(6 + (D.ENSEIGNE_SAT if ens == cls else 0) + (D.BAZAR_SAT if ens == "bazar" and party != null else 0), "achat")
			say("Regardez %s !" % " et ".join(got), 3.5, "win")
			for i in 8:
				Fx.spark(g.position + Vector3(U.rnd(-0.4, 0.4), U.rnd(0.5, 1.6), U.rnd(-0.4, 0.4)))
	elif b.id == "camp":
		if not wants_camp(false):
			say("Je regarde, je prends des notes.", 2.5)
		elif pay(D.B.camp.price):
			trained += 1
			b.fights += 1
			mood(3, "entrainement")
			thirst += 20
			if not gain_xp(2):
				say(U.pick(["Le mannequin a perdu. Je crois.", "Je sens que je progresse !", "J'ai des ampoules partout. C'est bon signe ?", "Encore une séance et je descends !"]), 3, "win")
	elif b.id == "bains" and pay(D.B.bains.price):
		fatigue = maxf(0, fatigue - D.BATH_REST)
		mood(5, "bains")
		say(U.pick(["Je suis tout fripé, mais reposé !", "Neuf comme un slime !", "Ça détend les épaules."]), 2.5, "win")
	elif b.id == "auberge" and fatigue > 30 and pay(D.B.auberge.price):
		fatigue = 0
		mood(8, "auberge")
		say("Le lit grince, mais quelle nuit !")
	decide()

func decide(fin: bool = true) -> void:
	state = "idle"
	outing = ""
	sat = clampf(sat, 0, 100)
	if party != null:
		party.ready(self, fin)
		return
	if sat < 15:
		leave("Cette ville est nulle !", "mecontent")
		return
	if G.open_b("taverne") == null:
		leave("La taverne n'est même pas accessible ?!" if G.taverne() != null else "Plus de taverne ?! Je m'en vais.", "taverne")
		return
	var tav = G.room_b("taverne", 1, g.position)
	var max_exp := 2 + (2 if G.open_b("auberge") != null else 0)
	# détroussé : on se rhabille avant de se montrer à la taverne
	var fr = G.open_b("fripier")
	if naked and fr != null and purse >= D.B.fripier.price:
		service(fr)
		if bt <= 0:
			say(U.pick(["Vite, un pantalon…", "Ne me regardez pas !", "Je rase les murs jusqu'au fripier."]), 2.5, "sad")
		return
	if injured:
		var tp = G.open_b("temple")
		if tp != null and purse >= D.B.temple.price:
			service(tp)
		elif purse >= D.B.taverne.price and tav != null:
			service(tav)
		elif purse >= D.B.taverne.price and _queue_for("taverne"):
			pass
		elif purse >= D.B.taverne.price:
			go(g.position + Vector3(U.rnd(-3, 3), 0, U.rnd(-3, 3)), "wander")
			say("Toutes les tables sont prises… j'attends.", 2.5, "sad")
			gripe("taverne_pleine", G.open_b("taverne"))
		else:
			leave("Je rentre chez maman…", "soins")
			gripe("soins")
		return
	if thirst > 50 and purse >= D.B.taverne.price:
		if tav != null:
			service(tav)
			return
		if _queue_for("taverne"):
			return
		if line_cd <= 0:
			if bt <= 0:
				say("Toutes les tables sont prises, et même la file !", 2.5, "sad")
			gripe("taverne_pleine", G.open_b("taverne"))
	# boutique : la plus proche qui a de quoi le servir
	var shops: Array = G.buildings.filter(func(x): return x.id == "boutique" and x.is_open())
	shops.sort_custom(func(x, y): return U.fdist(x.pos, g.position) < U.fdist(y.pos, g.position))
	for fg in shops:
		if line_cd <= 0 and wants_at(fg).size():
			no_iron = false
			service(fg)
			return
	var my: String = D.WEAPONS[aff].shop
	# un héros de classe sans rien à acheter : sa classe le fait savoir (réputation en baisse)
	if line_cd <= 0 and shop_list().size() and not no_iron:
		no_iron = true
		if D.SHOPS.get(my, "") == cls:
			G.class_rep(cls, D.CREP_EMPTY, g.position)
		if shops.size() and G.bld_known(my) and G.weapons_known(my).has(aff):
			mood(-3, "rayon_vide")
			say({"archerie": "Pas un seul arc en rayon… Bon.", "temple": "Plus un seul bâton étrange ? Étrange.", "echoppe": "Plus de baguettes ? Même pas une tradition ?"}.get(my, "Pas d'arme pour moi en rayon… Bon."), 3, "sad")
			gripe("rayon_vide", shops[0])
			if not G.shop_warned.has(my) and G.bld_known(my):
				G.shop_warned[my] = true
				G.message({"archerie": "La Boutique manque d'arcs ! Il faut une archerie, et des porteurs ou un ru jusqu'à la Boutique.",
					"temple": "La Boutique manque de bâtons étranges ! Il faut un temple, et des porteurs ou un ru jusqu'à la Boutique.",
					"echoppe": "La Boutique manque de baguettes ! Il faut un atelier d'enchanteur, et des porteurs ou un ru jusqu'à la Boutique.",
					"forgeron": "La Boutique manque d'armes ! Il faut une forge, et des porteurs ou un ru jusqu'à la Boutique."}[my], 6)
	# fourbu : un bain d'abord, s'il y a des thermes avec de la place
	if fatigue > D.BATH_TIRED and line_cd <= 0 and purse >= D.B.bains.price:
		var bath = G.room_b("bains", 1, g.position)
		if bath != null and (fatigue > 70 or randf() < 0.6):
			service(bath)
			return
	if fatigue > 70:
		var inn = G.room_b("auberge", 1, g.position)
		if inn != null and purse >= D.B.auberge.price:
			service(inn)
			return
		if G.open_b("auberge") != null:
			if purse >= D.B.auberge.price:
				if _queue_for("auberge"):
					return
				if line_cd <= 0:
					mood(-2, "auberge_pleine")
					say("L'auberge est complète…", 2.5, "sad")
					gripe("auberge_pleine", G.open_b("auberge"))
		else:
			mood(-8, "pas_auberge")
			say("Pas d'auberge ? Je dors dans la paille…", 3, "sad")
			gripe("pas_auberge")
			fatigue = 35
	var ech = G.open_b("boutique")
	if exped < max_exp and line_cd <= 0 and wants_comp() and ech != null:
		service(ech)
		return
	if exped < max_exp and line_cd <= 0 and wants_camp() and randf() < 0.6:
		var cp = G.room_b("camp", 1, g.position)
		if cp != null:
			service(cp)
			if bt <= 0:
				say(U.pick(["Un peu d'entraînement avant la grotte.", "Je vais taper sur de la paille, c'est moins dangereux.", "On m'a dit que le mannequin ne riposte pas."]), 2.5)
			return
	var gu = G.open_b("guilde")
	if exped < max_exp and gu != null and not guild_tried and purse >= D.B.guilde.price + 10:
		service(gu)
		return
	# un détour par le lac ou les prés, avant de descendre (ou de repartir)
	if stroll_cd <= 0 and not riding() and randf() < 0.3:
		var sp: Dictionary = G.stroll_spot(self)
		stroll_cd = U.rnd(40, 80)
		if not sp.is_empty():
			stroll(sp)
			return
	if exped < max_exp and not G.fee_accepts(self):
		refuse_fee()
		return
	if exped < max_exp:
		var ac: Dictionary = G.pick_access([self], line_cd <= 0)
		if ac.b == null:
			go(G.cave.entrance + Vector3(U.rnd(-0.6, 0.6), 0, U.rnd(-0.6, 0.6)), "cave")
		elif ac.b.line.is_empty() and ac.b.has_room():
			service(ac.b)
		else:
			enqueue(ac.b)
		if bt <= 0:
			say(U.pick(["À l'aventure !", "Cette fois, c'est la bonne.", "J'ai même pas peur."]))
		return
	leave("J'ai eu ma dose d'aventure. Salut !")

## Refuse le droit d'entrée du donjon : il râle et quitte la ville (silent : la compagnie parle pour lui).
func refuse_fee(silent: bool = false) -> void:
	mood(-6, "entree")
	var poor := purse < G.entry_fee
	if not silent:
		say(U.pick(["%d or ? Je n'ai pas ça sur moi." % G.entry_fee, "Même pas de quoi payer l'entrée…"]) if poor else U.pick(["%d or l'entrée ?! Il y a des grottes gratuites, ailleurs." % G.entry_fee, "À ce prix-là, les monstres pourraient venir me chercher.", "%d or pour se faire taper dessus ? Non merci." % G.entry_fee]), 3, "sad")
	gripe("entree")
	left_why = "entree"
	if not silent:
		depart(U.SPAWN)

## Quitte la route pour flâner au bord d'un lac ou dans un pré (sp : G.stroll_spot).
func stroll(sp: Dictionary) -> void:
	step_out()
	tb = null
	outing = sp.kind
	G.outings[outing] += 1
	out_look = sp.look
	stroll_cd = U.rnd(90, 160)
	off_ok = true
	go(sp.p, "stroll")
	if bt <= 0 and randf() < 0.5:
		say(U.pick(["Un peu d'air frais avant le donjon.", "Je vais voir si l'eau est bonne.", "Je reviens, je vais regarder les canards."] if outing == "lac" else ["L'herbe a l'air moelleuse, par là.", "Une petite pause au vert.", "Je vais compter les nuages."]), 2.5)

## Plus de place : rejoint une file d'attente si l'une d'elles n'est pas trop longue.
func _queue_for(id: String) -> bool:
	if line_cd > 0:
		return false
	var b = G.line_b(id, 1, g.position)
	if b == null:
		return false
	enqueue(b)
	if bt <= 0:
		say(U.pick(["C'est la queue pour la bière, ici ?", "Encore une file…", "Je suis après vous ?"] if id == "taverne" else ["Il reste un lit ? Non ? J'attends.", "Je dors debout, littéralement."]), 2.5)
	return true

## Attablé à la taverne, le héros raconte ce qu'il a vécu en bas : la taverne transforme l'exploit en récit.
func _tell_exploit(b) -> void:
	var kind := exploit
	exploit = ""
	var lines := {"rare": ["Et là, d'un seul coup, j'ai tranché le slime en deux !", "Trois monstres, une flèche. Si, si.", "Vous auriez dû voir sa tête quand j'ai chargé !", "J'ai sauvé le butin ET mon pantalon."],
		"defaite": ["Bon. Ils étaient très nombreux. Au moins douze.", "Je les ai bien eus… jusqu'à ce qu'ils m'aient.", "On ne parle pas du pantalon, d'accord ?"]}
	G.later(1.2, func():
		if not G.advs.has(self) or state != "inside" or tb != b:
			exploit = kind
			return
		bub.alt_only = false
		say(U.pick(lines[kind]), 3.5, "win" if kind == "rare" else "")
		G.later(3.6, func():
			if is_instance_valid(g):
				bub.alt_only = true)
		if kind == "rare":
			G.add_rare(g.position, name)
		else:
			G.add_tale(g.position))

func finish_dungeon() -> void:
	var f := floor_i()
	g.position = G.cave.entrance
	if f > 0:
		tb.guests.erase(self)
		g.position = tb.door()
		after_dungeon(G.access_result(tb, [self], G.cave.resolve(self, f, G.access_bonus(tb, [self]))))
		return
	after_dungeon(G.cave.resolve(self, f))

## Niveau du donjon où le héros se trouve ou se rend.
func floor_i() -> int:
	return tb.floor_i if _by_access() else 0

func _by_access() -> bool:
	return tb != null and tb.floor_i > 0 and (action == "service" or action == "queue") and G.buildings.has(tb)

func going_floor() -> bool:
	return action == "cave" or _by_access()

func after_dungeon(r: Dictionary) -> void:
	g.visible = true
	exped += 1
	if comp:
		comp = false
		pouch.visible = false
	var ld := lead()
	if r.empty:
		mood(-8, "grotte")
		purse += r.loot
		if ld:
			say("Y'a personne là-dedans ?!", 3, "sad")
		gripe("grotte")
	elif r.win:
		wins += 1
		if race == "halfelin":
			r = r.duplicate()
			r.loot = ceili(r.loot * 1.25)
		purse += r.loot
		mood(12, "butin")
		if D.CLASS_TALE.has(cls):
			exploit = D.CLASS_TALE[cls]
		thirst += 35
		Lbl.float_text(g.position + Vector3(0, 2.4, 0), "Butin +%d" % r.loot)
		if gain_xp((2 if randf() < r.get("xp", 0.0) else 1) * roundi(Meteo.loot_k())):
			pass
		elif ld:
			if party != null:
				say(U.pick(["Victoire de la compagnie !", "Ensemble, on est invincibles !", "Personne n'a perdu son pantalon !"]), 3, "win")
			else:
				say(U.pick(["Victoire !", "Trop facile.", "J'ai eu chaud, mais victoire !"]), 3, "win")
		G.rep = clampf(G.rep + 0.6, 0, 100)
	else:
		losses += 1
		if D.CLASS_TALE.has(cls) and exploit == "":
			exploit = "defaite"
		# certaines entrées ramènent les vaincus ailleurs (temple, taverne)
		if r.has("to"):
			g.position = r.to
		# entrée prudente : repli à temps, pantalon compris
		if r.get("safe", false):
			mood(-6, "defaite")
			thirst += 30
			if ld:
				say(U.pick(["Repli stratégique !", "On remonte, on remonte !", "J'ai gardé mon pantalon, c'est déjà ça."]), 3, "sad")
			decide()
			return
		if race == "nain" and randf() < 0.4:
			mood(-6, "defaite")
			thirst += 40
			say("Même pas mal ! (Enfin… un peu.)", 3)
			decide()
			return
		injured = true
		naked = true
		set_shame()
		Fx.sfx("shame", g.position)
		mood(-12, "defaite")
		thirst += 50
		say(U.pick(["J'ai honte…", "Ils m'ont pris mon pantalon.", "On ne parle pas de ça."]), 4, "sad")
		G.rep = clampf(G.rep - 0.4, 0, 100)
		if G.need_haulers() and randf() < 0.3:
			settle()
			return
	decide()

## Expérience gagnée ; vrai si le héros passe un niveau (ou plusieurs).
func gain_xp(n: int) -> bool:
	xp += n
	var up := false
	while xp >= level * 2:
		xp -= level * 2
		level += 1
		up = true
	if up:
		calc_hp()
		hp = max_hp
		say("NIVEAU %d ! Je suis une légende." % level, 3, "win")
		Fx.puff(g.position, "", 0xfff2a8, 8)
	return up

## Le camp d'entraînement a-t-il encore quelque chose à lui apprendre (et en a-t-il les moyens) ?
func wants_camp(check_purse: bool = true) -> bool:
	if level >= D.CAMP_MAX_LV or trained >= D.CAMP_SESSIONS or injured or naked:
		return false
	return not check_purse or purse >= D.B.camp.price * (2 if renown else 1) + 10

func hit(d: float) -> void:
	if injured or not g.visible:
		return
	if randf() < D.DODGE.get(race, 0.0):
		Lbl.float_text(g.position + Vector3(0, 2, 0), "Esquive !", "w")
		return
	hp -= d * (1 - 0.15 * def())
	anim.flinch()
	if hp <= 0:
		injured = true
		set_shame()
		mood(-5, "blesse")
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
	G.city.left("reconverti")
	G.advs.erase(self)
	var p := g.position
	g.queue_free()
	if G.focus == self:
		G.set_focus(null)
	G.give_post(G.add_villager(name, tunic, p, "J'arrête l'aventure. Je ferai des livraisons !", self))
	Fx.puff(p, "", 0x9fdcff, 8)
	G.message("%s s'est endormi trop près de l'âtre : le voilà feu follet, et transporteur de la ville." % name, 5)

func status_text() -> String:
	if state == "walk" and going_floor() and action != "queue":
		return "Descend au niveau %d" % (floor_i() + 1)
	if state == "walk":
		return {"enter": "Arrive par la route", "exit": "Repart par la route", "cave": "Va à la grotte", "leave": "Quitte la ville", "service": "Va consommer", "queue": "Rejoint la file d'attente", "stroll": "Part flâner au bord du lac" if outing == "lac" else "Part flâner dans les prés"}.get(action, "Se promène")
	if state == "inside":
		if scene != null:
			return "Discute"
		if outing != "":
			return "Flâne au bord du lac" if outing == "lac" else "Se prélasse dans l'herbe"
		return {"taverne": "Attablé en terrasse", "auberge": "Dort à l'auberge", "bains": "Se délasse aux bains", "camp": "S'entraîne au camp", "guilde": "Cherche un groupe à la guilde"}.get(tb.id if tb != null else "", "Consomme") if tb != null else "Patiente devant l'entrée"
	if state == "queue":
		return "Fait la queue : %s" % tb.d.name
	return {"brawl": "Bagarre de rue !", "dazed": "Assommé", "dungeon": "Au combat, niveau %d" % (floor_i() + 1), "dungeonWait": "Au combat en groupe, niveau %d" % (floor_i() + 1), "fight": "Défend la ville !", "cell": "Dégrise au poste de garde"}.get(state, ("Attend sa compagnie" + (" à table" if hold and seat >= 0 else "")) if party != null else "Hésite")
