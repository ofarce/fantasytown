class_name Cave
extends RefCounted
## La grotte : étages, monstres, XP et niveau, résolution des expéditions.

## tries / wins : aventuriers entrés à cet étage et ressortis victorieux
var floors: Array = [{"on": true, "m": [], "tries": 0, "wins": 0}, {"on": false, "m": [], "tries": 0, "wins": 0}, {"on": false, "m": [], "tries": 0, "wins": 0}]
var fwd := Vector3.ZERO
var right := Vector3.ZERO
var spont := 50.0
var eyes: Array = []
var torches: Array = []
var g: Node3D
var sign_label: Label3D
var xp := 0
var lvl := 1
var entrance := Vector3.ZERO

func _init() -> void:
	fwd = U.flat(U.TOWN_C - U.CAVE_POS).normalized()
	right = Vector3(fwd.z, 0, -fwd.x)
	entrance = U.CAVE_POS + fwd * 7.4

func build() -> void:
	g = Node3D.new()
	g.position = U.CAVE_POS
	G.world.add_child(g)
	var yaw := atan2(fwd.x, fwd.z)
	var lump := func(r: float, x: float, y: float, z: float, sx: float, sy: float, sz: float, col: int):
		Gfx.part(g, Gfx.lump_mesh(r, x, z), col, x, y, z).scale = Vector3(sx, sy, sz)
	lump.call(5, 0, -0.6, 0, 1.25, 1.2, 1.1, 0x8b8197)
	lump.call(3.4, 4.6, 0.6, -2.8, 1.1, 1.3, 1, 0x7e7489)
	lump.call(2.6, -4.2, -0.2, -3.6, 1, 0.9, 1, 0x948aa0)
	lump.call(2.4, 1.5, 5.0, -2.0, 1, 0.9, 1, 0x9a90a6)
	# mousse
	for i in 8:
		var a := U.rnd(0, 6.28)
		Gfx.part(g, Gfx.sph(snappedf(U.rnd(0.3, 0.55), 0.05), 8), 0x6f9a3e, cos(a) * U.rnd(3, 4.5), U.rnd(2.6, 3.6), sin(a) * U.rnd(2.5, 4)).scale = Vector3(1.4, 0.5, 1.2)
	# entrée de mine
	var e := Node3D.new()
	e.position = fwd * 5.9
	e.rotation.y = yaw
	g.add_child(e)
	Gfx.part(e, Gfx.sph(1.7, 20), 0x07040a, 0, 1.0, -0.3, {"outline": false}).scale = Vector3(0.95, 1.15, 0.55)
	Gfx.part(e, Gfx.box(0.32, 2.9, 0.32), 0x6b4424, -1.55, 1.45, 0)
	Gfx.part(e, Gfx.box(0.32, 2.9, 0.32), 0x6b4424, 1.55, 1.45, 0)
	Gfx.part(e, Gfx.box(3.8, 0.38, 0.4), 0x6b4424, 0, 2.95, 0).rotation.z = 0.04
	for s in [-1, 1]:
		Gfx.part(e, Gfx.cyl(0.06, 0.08, 1.3, 6), 0x4a2e18, s * 2.3, 0.65, 0.3)
		Gfx.part(e, Gfx.cyl(0.16, 0.12, 0.2, 8), 0x2a2a2a, s * 2.3, 1.35, 0.3)
		var fl := Gfx.part(e, Gfx.cone(0.15, 0.42, 8), 0, s * 2.3, 1.62, 0.3, {"mat": Gfx.glow(Color(2.4, 1.2, 0.2)), "cast": false})
		var L := OmniLight3D.new()
		L.light_color = U.col(0xff9a3a)
		L.light_energy = 1.7
		L.omni_range = 10
		L.position = Vector3(s * 2.3, 1.9, 0.6)
		e.add_child(L)
		torches.append({"fl": fl, "L": L})
	# yeux qui brillent dans le noir
	for i in 3:
		var eg := Node3D.new()
		eg.position = Vector3(U.rnd(-0.8, 0.8), U.rnd(0.6, 1.6), -0.35)
		e.add_child(eg)
		var cc: Array = U.pick([[3, 2.6, 0.3], [2.8, 0.5, 0.3], [0.7, 2.8, 1.2]])
		var em := Gfx.glow(Color(cc[0], cc[1], cc[2]))
		for x in [-0.12, 0.12]:
			Gfx.part(eg, Gfx.sph(0.06, 8), 0, x, 0, 0, {"mat": em, "cast": false})
		eyes.append({"eg": eg, "ph": U.rnd(0, 9)})
	# rails
	for i in 6:
		Gfx.part(e, Gfx.box(1.3, 0.08, 0.18), 0x6b4424, 0, 0.04, 0.6 + i * 0.6, {"outline": false})
	for x in [-0.42, 0.42]:
		Gfx.part(e, Gfx.box(0.07, 0.07, 3.8), 0x8a8a92, x, 0.1, 2.0, {"outline": false})
	# wagonnet
	Gfx.part(e, Gfx.box(0.9, 0.55, 1.1), 0x6e5a48, 1.0, 0.45, 2.8)
	Gfx.part(e, Gfx.box(0.75, 0.2, 0.95), 0xffc531, 1.0, 0.72, 2.8, {"em": 0xffa000, "emi": 0.25})
	# pancarte de note
	var sg := Node3D.new()
	sg.position = Vector3(3.3, 0, 1.3)
	sg.rotation.y = -0.35
	e.add_child(sg)
	Gfx.part(sg, Gfx.box(0.14, 2.4, 0.14), 0x5a3720, -0.9, 1.2, -0.05)
	Gfx.part(sg, Gfx.box(0.14, 2.4, 0.14), 0x5a3720, 0.9, 1.2, -0.05)
	Gfx.part(sg, Gfx.box(2.3, 1.2, 0.08), 0x3a2314, 0, 2.0, -0.03)
	Gfx.part(sg, Gfx.box(2.2, 1.1, 0.02), 0xc99b62, 0, 2.0, 0.02, {"outline": false})
	sign_label = Label3D.new()
	sign_label.font = G.title_font
	sign_label.font_size = 64
	sign_label.pixel_size = 0.0045
	sign_label.modulate = Color("#2a160a")
	sign_label.outline_size = 0
	sign_label.shaded = false
	sign_label.line_spacing = -18
	sign_label.position = Vector3(0, 2.0, 0.04)
	sg.add_child(sign_label)
	# os et crânes
	for i in 6:
		var p := fwd * U.rnd(6.5, 8.5) + right * U.rnd(-3.5, 3.5)
		Gfx.part(g, Gfx.cyl(0.05, 0.05, 0.5, 6), 0xf3ead6, p.x, 0.08, p.z).rotation = Vector3(PI / 2, 0, U.rnd(0, 3))
	var sk := fwd * 7.2 + right * -2.6
	Gfx.part(g, Gfx.sph(0.22, 10), 0xf3ead6, sk.x, 0.2, sk.z)
	add_monster(0, 1)
	add_monster(0, 1)
	draw_sign()

func home(f: int, j: int) -> Vector3:
	var side := -1 if j % 2 == 0 else 1
	var col := j / 2
	return entrance + right * (side * (2.6 + col * 1.4)) + fwd * (0.6 + f * 1.5)

func add_monster(f: int, level: int):
	var L: Array = floors[f].m
	if L.size() >= max_per():
		return null
	var m := Monster.new(f, level, U.pick(D.MON_NAMES), home(f, L.size()))
	L.append(m)
	draw_sign()
	return m

func all() -> Array:
	var out := []
	for f in floors:
		out.append_array(f.m)
	return out

func total_level() -> int:
	var s := 0
	for m in all():
		s += m.level
	return s

func rating() -> int:
	return clampi(1 + total_level() / 6, 1, 5)

func power(f: int) -> int:
	var s := 0
	for m in floors[f].m:
		if m.alive:
			s += m.level
	return s

func choose_floor(level: int) -> int:
	var b := 0
	for i in floors.size():
		if floors[i].on and floors[i].m.size() and D.FLOOR_BASE[i] <= level + 1:
			b = i
	return b

func _alive(f: int) -> Array:
	return floors[f].m.filter(func(m): return m.alive)

func resolve(a) -> Dictionary:
	var f := choose_floor(a.level)
	var p := power(f)
	if p == 0:
		return {"win": true, "loot": 2, "empty": true}
	var chance := solo_chance(a.power(), p)
	var win := randf() < chance
	floors[f].tries += 1
	if win:
		floors[f].wins += 1
	gain_xp(chance, 1)
	var loot := 0
	if win:
		loot = p * 6 + U.rndi(0, 6)
		var al := _alive(f)
		if al.size():
			U.pick(al).defeat()
	return {"win": win, "loot": loot, "empty": false}

func resolve_party(ms: Array) -> Dictionary:
	var n := ms.size()
	var sl := 0.0
	var sp := 0.0
	for m in ms:
		sl += m.level
		sp += m.power()
	var f := choose_floor(roundi(sl / n))
	var p := power(f)
	if p == 0:
		return {"win": true, "loot": 2, "empty": true}
	var chance := party_chance(sp, p)
	var win := randf() < chance
	floors[f].tries += n
	if win:
		floors[f].wins += n
	gain_xp(chance, n)
	var loot := 0
	if win:
		loot = ceili((p * 6 * (1 + 0.3 * (n - 1)) + U.rndi(0, 6)) / float(n))
		var al := _alive(f)
		al.shuffle()
		for i in mini(al.size(), 1 + n / 2):
			al[i].defeat()
	return {"win": win, "loot": loot, "empty": false}

static func solo_chance(pw: float, p: int) -> float:
	return clampf(0.5 + (pw * 1.4 - p) * 0.12, 0.12, 0.88)

static func party_chance(sp: float, p: int) -> float:
	return clampf(0.5 + (sp * 1.1 - p) * 0.1, 0.15, 0.92)

## Chance théorique de victoire d'un héros (ou de son groupe) s'il entrait maintenant.
## Renvoie {f: étage, chance: 0..1, empty: grotte vide}
func chance_for(a) -> Dictionary:
	if a.party != null and a.party.ms.size() > 1:
		var sl := 0.0
		var sp := 0.0
		for m in a.party.ms:
			sl += m.level
			sp += m.power()
		var f := choose_floor(roundi(sl / a.party.ms.size()))
		var p := power(f)
		return {"f": f, "chance": party_chance(sp, p) if p > 0 else 1.0, "empty": p == 0, "group": true}
	var f := choose_floor(a.level)
	var p := power(f)
	return {"f": f, "chance": solo_chance(a.power(), p) if p > 0 else 1.0, "empty": p == 0, "group": false}

func need() -> int:
	return 25 * lvl

func max_per(l: int = -1) -> int:
	if l < 0:
		l = lvl
	return mini(6, 3 + (l - 1) / 2)

func gain_xp(chance: float, n: int) -> void:
	var close := 1 - absf(chance - 0.5) * 2
	var x := roundi((2 + 8 * close) * (1 + 0.2 * (n - 1)))
	var why := "combat serré !" if close > 0.6 else ""
	if chance >= 0.8:
		x = 1
		why = "trop facile"
	elif chance <= 0.2:
		x = 1
		why = "trop dur"
	xp += x
	Lbl.float_text(entrance + Vector3(0, 3.6, 0), "+%d XP grotte%s" % [x, (" (%s)" % why) if why != "" else ""], "lvl")
	while xp >= need():
		xp -= need()
		level_up()
	G.hud.render_cave()

func level_up() -> void:
	var before := max_per()
	lvl += 1
	var lines := []
	if max_per() > before:
		lines.append(["Places de monstres", "%d par étage" % max_per()])
	var fi: int = D.FLOOR_LVL.find(lvl)
	if fi > 0:
		lines.append(["Étage %d" % (fi + 1), "peut être ouvert"])
	for l in D.FLOOR_LVL:
		if l > lvl:
			lines.append(["Prochain étage", "au niveau %d" % l])
			break
	lines.append(["Prochain niveau", "%d XP" % need()])
	G.hud.reward("La grotte passe au niveau %d !" % lvl, lines, 6)
	Fx.sfx("horn")
	Fx.puff(entrance, "", 0xcdb8ff, 14)
	for i in 30:
		Fx.spark(entrance + Vector3(U.rnd(-2, 2), U.rnd(0.5, 3), U.rnd(-2, 2)), true)

func recruit_cost(f: int) -> int:
	return 40 * (f * 2 + 1)

func train_target(f: int):
	var b = null
	for m in floors[f].m:
		if b == null or m.level < b.level:
			b = m
	return b

func train_cost(f: int) -> int:
	var m = train_target(f)
	return 25 * m.level if m != null else 9999

func action(kind: String, f: int) -> void:
	var fl: Dictionary = floors[f]
	if not fl.on:
		if lvl < D.FLOOR_LVL[f]:
			G.message("L'étage %d se débloque au niveau %d de la grotte." % [f + 1, D.FLOOR_LVL[f]])
			return
		if G.spend(D.FLOOR_UNLOCK[f]):
			fl.on = true
			add_monster(f, D.FLOOR_BASE[f])
			G.message("Étage %d ouvert ! Des monstres plus costauds, des héros plus riches." % (f + 1))
		G.hud.render_cave()
		return
	if kind == "recruit":
		if fl.m.size() >= max_per():
			G.message("L'étage %d est plein. La grotte doit monter de niveau pour accueillir plus de monstres." % (f + 1))
			return
		if not G.spend(recruit_cost(f)):
			return
		var m = add_monster(f, D.FLOOR_BASE[f])
		G.message("%s rejoint l'étage %d. Il a l'air ravi (non)." % [m.name, f + 1])
	else:
		var m = train_target(f)
		if m == null or not G.spend(train_cost(f)):
			return
		m.level += 1
		m.rebuild()
		draw_sign()
		Lbl.float_text(entrance + Vector3(0, 3.2, 0), "%s : niveau %d !" % [m.name, m.level], "lvl")
		G.message("%s (étage %d) passe au niveau %d." % [m.name, f + 1, m.level], 3)
	G.hud.render_cave()

func draw_sign() -> void:
	if sign_label == null:
		return
	var r := rating()
	sign_label.text = "Grotte certifiée\ndangereuse\n" + "★".repeat(r) + "☆".repeat(5 - r)
	if G.hud != null:
		G.hud.set_stars(r)

func update(dt: float, t: float) -> void:
	for tc in torches:
		var f := 0.8 + sin(t * 13 + tc.L.position.x) * 0.12 + randf() * 0.12
		tc.fl.scale = Vector3(1, f, 1)
		tc.L.light_energy = 1.7 * f
	for e in eyes:
		e.eg.scale.y = 0.1 if sin(t * 0.7 + e.ph) > 0.92 else 1.0
		e.eg.position.x += sin(t * 0.3 + e.ph) * 0.002
	if randf() < dt * 3:
		Fx.spark(entrance + Vector3(U.rnd(-1.5, 1.5), U.rnd(0.2, 1.8), U.rnd(-0.5, 0.5)), true)
	for m in all():
		m.update(dt)
	if not G.started or G.taverne() == null:
		return
	spont -= dt
	if spont <= 0:
		spont = U.rnd(45, 70)
		var opts := []
		for i in floors.size():
			if floors[i].on and floors[i].m.size() < max_per():
				opts.append(i)
		if opts.size():
			var f: int = U.pick(opts)
			var m = add_monster(f, D.FLOOR_BASE[f])
			if m != null:
				G.message("Un %s s'est installé tout seul à l'étage %d. Gratuit !" % [m.name, f + 1])
			G.hud.render_cave()
