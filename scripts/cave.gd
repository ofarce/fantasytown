class_name Cave
extends RefCounted
## Le donjon, unique, sous la ville : niveaux, monstres, XP et rang, résolution des expéditions.
## La grotte est son entrée naturelle (niveau 1) ; chaque bâtiment d'accès mène droit à un niveau plus profond.

## niveaux : K (données), on (déjà ouvert une fois), open (accès en service), ent (sortie), tries / wins (passages, victoires)
var floors: Array = []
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
	for i in D.FLOORS.size():
		floors.append({"K": D.FLOORS[i], "on": i == 0, "open": i == 0, "m": [], "tries": 0, "wins": 0, "ent": Vector3.ZERO})
	fwd = U.flat(U.TOWN_C - U.CAVE_POS).normalized()
	right = Vector3(fwd.z, 0, -fwd.x)
	entrance = U.CAVE_POS + fwd * 7.4
	floors[0].ent = entrance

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
	# façade « Guichet » : la grotte en attraction payante (scripts/entrees.gd)
	Entrees.guichet_front(e, 0.0)
	# pancarte de note
	var sg := Node3D.new()
	sg.position = Vector3(4.6, 0, 0.9)
	sg.rotation.y = -0.35
	e.add_child(sg)
	Gfx.part(sg, Gfx.box(0.14, 2.4, 0.14), 0x5a3720, -0.9, 1.2, -0.05)
	Gfx.part(sg, Gfx.box(0.14, 2.4, 0.14), 0x5a3720, 0.9, 1.2, -0.05)
	Gfx.part(sg, Gfx.box(2.3, 1.2, 0.08), 0x3a2314, 0, 2.0, -0.03)
	Gfx.part(sg, Gfx.box(2.2, 1.1, 0.02), 0xc99b62, 0, 2.0, 0.02, {"outline": false})
	sign_label = Label3D.new()
	sign_label.font = Registre.tit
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
	if f > 0:
		return floors[f].ent + Vector3((j % 3 - 1) * 0.6, 0, 0.35 if j > 2 else -0.35)
	var side := -1 if j % 2 == 0 else 1
	return entrance + right * (side * (2.6 + j / 2 * 1.4)) + fwd * 0.6

## Accès en service vers un niveau (vide pour la grotte, toujours ouverte).
func accesses(f: int) -> Array:
	return G.buildings.filter(func(b): return b.floor_i == f and b.is_open())

## Suit les bâtiments d'accès : un premier accès révèle le niveau, sans accès les monstres attendent en bas.
func _step_access() -> void:
	for i in range(1, floors.size()):
		var fl: Dictionary = floors[i]
		var ac := accesses(i)
		var was: bool = fl.open
		fl.open = ac.size() > 0
		if fl.open and fl.ent != ac[0].door():
			fl.ent = ac[0].door()
			for j in fl.m.size():
				fl.m[j].home = home(i, j)
				if not fl.m[j].g.visible:
					fl.m[j].g.position = fl.m[j].home
		if fl.open and not fl.on:
			fl.on = true
			for k in 2:
				add_monster(i, fl.K.base)
			G.hud.sel_floor = i
			G.hud.reward("Accès ouvert : niveau %d" % (i + 1), [[fl.K.n, "ouvert"], ["Monstres", "niveau %d" % fl.K.base], ["Accès", ac[0].name]], 6)
			Fx.sfx("magic")
		if fl.open != was:
			if not fl.open:
				for m in fl.m:
					m.g.visible = false
			draw_sign()
			G.hud.render_cave()

func add_monster(f: int, level: int):
	var L: Array = floors[f].m
	if L.size() >= max_per():
		return null
	var m := Monster.new(f, level, U.pick(floors[f].K.mons), home(f, L.size()))
	L.append(m)
	draw_sign()
	return m

## Monstres des niveaux accessibles.
func all() -> Array:
	var out := []
	for f in floors:
		if f.open:
			out.append_array(f.m)
	return out

func total_level() -> int:
	var s := 0
	for m in all():
		s += m.level
	return s

func rating() -> int:
	# progression amortie : ouvrir un niveau profond compte, sans donner cinq étoiles d'un coup
	return clampi(1 + int(sqrt(total_level() / 5.0)), 1, 5)

func power(f: int) -> int:
	var s := 0
	for m in floors[f].m:
		if m.alive:
			s += m.level
	# monstres en grève : à moitié de leur force (et le butin avec)
	# réveil du donjon (sort du mage fou) : un quart plus forts
	return ceili(s * 0.5) if G.strike else ceili(s * Mage.power_k())

## Puissance d'un héros à ce niveau (une classe peut y être chez elle).
func power_of(a, f: int) -> float:
	var K: Dictionary = floors[f].K
	return a.power() * (K.cls_pow if D.floor_fav(K, a.cls) else 1.0)

func _alive(f: int) -> Array:
	return floors[f].m.filter(func(m): return m.alive)

## bonus : réussite ajoutée par l'entrée empruntée (G.access_bonus).
func resolve(a, f: int, bonus: float = 0.0) -> Dictionary:
	var p := power(f)
	if p == 0:
		return {"win": true, "loot": 2, "empty": true}
	var chance := clampf(solo_chance(power_of(a, f), p) + bonus, 0.05, 0.95)
	var win := randf() < chance
	floors[f].tries += 1
	if win:
		floors[f].wins += 1
	gain_xp(chance, 1, f)
	var loot := 0
	if win:
		loot = roundi((p * floors[f].K.loot + U.rndi(0, 6)) * Meteo.loot_k())
		var al := _alive(f)
		if al.size():
			U.pick(al).defeat()
	return {"win": win, "loot": loot, "empty": false}

func resolve_party(ms: Array, f: int, bonus: float = 0.0) -> Dictionary:
	var n := ms.size()
	var sp := 0.0
	for m in ms:
		sp += power_of(m, f)
	var p := power(f)
	if p == 0:
		return {"win": true, "loot": 2, "empty": true}
	var chance := clampf(party_chance(sp, p) + bonus + Meteo.chance_bonus(ms), 0.05, 0.95)
	var win := randf() < chance
	floors[f].tries += n
	if win:
		floors[f].wins += n
	gain_xp(chance, n, f)
	var loot := 0
	if win:
		loot = ceili((p * floors[f].K.loot * (1 + 0.3 * (n - 1)) + U.rndi(0, 6)) / float(n) * Meteo.loot_k())
		var al := _alive(f)
		al.shuffle()
		for i in mini(al.size(), 1 + n / 2):
			al[i].defeat()
	return {"win": win, "loot": loot, "empty": false}

static func solo_chance(pw: float, p: int) -> float:
	return clampf(0.5 + (pw * 1.4 - p) * 0.12, 0.12, 0.88)

static func party_chance(sp: float, p: int) -> float:
	return clampf(0.5 + (sp * 1.1 - p) * 0.1, 0.15, 0.92)

## Chance théorique de victoire d'un héros ou d'une compagnie au niveau f.
## Renvoie {f: niveau, chance: 0..1, empty: niveau vide, group: en compagnie}
func chance_at(ms: Array, f: int, bonus: float = 0.0) -> Dictionary:
	var sp := 0.0
	for m in ms:
		sp += power_of(m, f)
	var p := power(f)
	var c := 1.0 if p == 0 else clampf((party_chance(sp, p) if ms.size() > 1 else solo_chance(sp, p)) + bonus + Meteo.chance_bonus(ms), 0.05, 0.95)
	return {"f": f, "chance": c, "empty": p == 0, "group": ms.size() > 1}

## Pronostic pour un héros : au niveau où il va, sinon à celui qui lui convient le mieux.
func chance_for(a) -> Dictionary:
	var ms: Array = a.party.ms if a.party != null else [a]
	if a.going_floor():
		return chance_at(ms, a.floor_i(), G.access_bonus(a.tb, ms) if a.floor_i() > 0 else 0.0)
	var ac: Dictionary = G.pick_access(ms, true, 0.0)
	return chance_at(ms, ac.f, G.access_bonus(ac.b, ms))

func need() -> int:
	return 25 * lvl

func max_per(l: int = -1) -> int:
	if l < 0:
		l = lvl
	return mini(6, 3 + (l - 1) / 2)

func gain_xp(chance: float, n: int, f: int) -> void:
	var close := 1 - absf(chance - 0.5) * 2
	var x := roundi((2 + 8 * close) * (1 + 0.2 * (n - 1)))
	var why := "combat serré !" if close > 0.6 else ""
	if chance >= 0.8:
		x = 1
		why = "trop facile"
	elif chance <= 0.2:
		x = 1
		why = "trop dur"
	x = roundi(x * Meteo.loot_k())
	xp += x
	Lbl.float_text(floors[f].ent + Vector3(0, 3.6, 0), "+%d XP donjon%s" % [x, (" (%s)" % why) if why != "" else ""], "lvl")
	while xp >= need():
		xp -= need()
		level_up()
	G.hud.render_cave()

func level_up() -> void:
	var before := max_per()
	lvl += 1
	var lines := []
	if max_per() > before:
		lines.append(["Places de monstres", "%d par niveau" % max_per()])
	lines.append(["Prochain rang", "%d XP" % need()])
	# plus d'annonce à l'écran (rang et places visibles dans la fiche du donjon) : juste l'éclat sur la grotte
	Fx.puff(entrance, "", 0xcdb8ff, 14, true)
	for i in 30:
		Fx.spark(entrance + Vector3(U.rnd(-2, 2), U.rnd(0.5, 3), U.rnd(-2, 2)), true)

func recruit_cost(f: int) -> int:
	return floors[f].K.cost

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
	if not fl.open:
		return
	if kind == "recruit":
		if fl.m.size() >= max_per():
			G.message("Le niveau %d est plein. Le donjon doit monter en rang pour accueillir plus de monstres." % (f + 1))
			return
		if not G.spend(recruit_cost(f), "monstres"):
			return
		var m = add_monster(f, floors[f].K.base)
		G.message("Nouvelle recrue au niveau %d : %s. Enthousiasme modéré." % [f + 1, m.name])
	else:
		var m = train_target(f)
		if m == null or not G.spend(train_cost(f), "monstres"):
			return
		m.level += 1
		m.rebuild()
		draw_sign()
		Lbl.float_text(fl.ent + Vector3(0, 3.2, 0), "%s : niveau %d !" % [m.name, m.level], "lvl")
		G.message("%s (niveau %d du donjon) est maintenant de niveau %d." % [m.name, f + 1, m.level], 3)
	G.hud.render_cave()

func draw_sign() -> void:
	if sign_label == null:
		return
	var r := rating()
	sign_label.text = "Donjon certifié\ndangereux\n" + "★".repeat(r) + "☆".repeat(5 - r)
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
	_step_access()
	for m in all():
		m.update(dt)
	if not G.started or G.taverne() == null:
		return
	spont -= dt
	if spont <= 0:
		spont = U.rnd(45, 70)
		var opts := []
		for i in floors.size():
			if floors[i].open and floors[i].m.size() < max_per():
				opts.append(i)
		if opts.size():
			var f: int = U.pick(opts)
			var m = add_monster(f, floors[f].K.base)
			if m != null:
				G.message("Un monstre s'est installé tout seul au niveau %d : %s. Gratuit !" % [f + 1, m.name])
			G.hud.render_cave()
