extends Node
## État global et règles du jeu (autoload « G »).
## Routes, construction, vagues, saynètes, bagarres, héraut, mise à jour de la simulation.

var ui_font: Font
var ui_font_reg: Font
var title_font: Font

var main: Node3D
var world: Node3D
var hud
var camera: Camera3D

var gold := 100
var beer := 1000
var food := 60
var food_t := 0.0
var overview := false
var rep := 20.0
var threat := 0.0
var calm := 0.0
var earned := 0
var wave := 0
var waves_won := 0
var countdown := -1.0
var over := false
var started := false
var speed := 1
var buildings: Array = []
var advs: Array = []
var enemies: Array = []
var guards: Array = []
var vills: Array = []
var parties: Array = []
var unlocked := {}
var selected: Array = []
var focus = null
var build_mode := ""
var spawn_t := 3.0
var force_mount = null
var force_race = null
var force_renown := false
## nombre de bâtiments posés par type depuis le début de la partie
var built := {}
var wood_warned := false
var iron_warned := false
var faction := ""
var scene_t := 3.0
var brawl_t := 25.0
var job_t := 0.0
var muted := false
var cave: Cave
var herald = null
var scenes: Array = []
var brawls: Array = []
var anims: Array = []
var timers: Array = []
var road_warn := 0
var wall_warn := 0

func _init() -> void:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Nunito", "Nunito Sans", "Ubuntu", "DejaVu Sans", "Sans-Serif"])
	f.font_weight = 800
	ui_font = f
	var r := SystemFont.new()
	r.font_names = f.font_names
	r.font_weight = 600
	ui_font_reg = r
	var t := SystemFont.new()
	t.font_names = PackedStringArray(["Grenze Gotisch", "UnifrakturCook", "URW Chancery L", "Z003", "DejaVu Serif", "Serif"])
	t.font_weight = 800
	t.fallbacks = [f]
	title_font = t

## Remet tout l'état à zéro (nouvelle partie).
func reset() -> void:
	built = {}
	beer = D.START_BEER; food = D.START_FOOD; food_t = 0.0; overview = false
	gold = 100; rep = 20.0; threat = 0.0; calm = 0.0; earned = 0; wave = 0; waves_won = 0
	countdown = -1.0; over = false; started = false; speed = 1
	buildings = []; advs = []; enemies = []; guards = []; vills = []; parties = []
	unlocked = {"ranger": false, "guerrier": false, "magicien": false, "clerc": false}
	selected = []; focus = null; build_mode = ""; spawn_t = 3.0
	wood_warned = false; iron_warned = false; faction = ""
	scene_t = 3.0; brawl_t = 25.0; job_t = 0.0
	herald = null; scenes = []; brawls = []; anims = []; timers = []
	ROADS = {}; NET = {}
	Lbl.all = []
	Fx.smokes = []
	Fx.sparks = []
	ghost = null
	painting = false

## ----------------------------------------------------------- animations et minuteries
## node : si ce nœud est libéré, l'animation s'arrête sans rien appeler.
func anim(dur: float, fn: Callable, done: Callable = Callable(), node: Object = null) -> void:
	anims.append({"t": 0.0, "dur": dur, "fn": fn, "done": done, "node": node, "has_node": node != null})

func step_anims(dt: float) -> void:
	var i := anims.size() - 1
	while i >= 0:
		var a: Dictionary = anims[i]
		if a.has_node and not is_instance_valid(a.node):
			anims.remove_at(i)
			i -= 1
			continue
		a.t += dt
		var k := minf(a.t / a.dur, 1.0)
		a.fn.call(k)
		if k >= 1:
			anims.remove_at(i)
			if a.done.is_valid():
				a.done.call()
		i -= 1

## Comme setTimeout : temps réel.
func later(delay: float, fn: Callable) -> void:
	timers.append({"t": delay, "fn": fn})

func step_timers(dt: float) -> void:
	var i := timers.size() - 1
	while i >= 0:
		timers[i].t -= dt
		if timers[i].t <= 0:
			var f: Callable = timers[i].fn
			timers.remove_at(i)
			f.call()
		i -= 1

var _ore: Mesh
func ore_mesh() -> Mesh:
	if _ore == null:
		var m := SphereMesh.new()
		m.radius = 0.16
		m.height = 0.32
		m.radial_segments = 6
		m.rings = 3
		_ore = m
	return _ore

## ----------------------------------------------------------- requêtes
func taverne():
	for b in buildings:
		if b.id == "taverne":
			return b
	return null

func find_b(id: String):
	for b in buildings:
		if b.id == id:
			return b
	return null

func open_b(id: String):
	for b in buildings:
		if b.id == id and b.is_open():
			return b
	return null

## Bâtiment ouvert ayant de la place pour n clients, le plus proche de p.
func room_b(id: String, n: int, p: Vector3):
	var best = null
	var bd := 1e9
	for b in buildings:
		if b.id == id and b.is_open() and b.has_room(n):
			var d := U.fdist(b.pos, p)
			if d < bd:
				bd = d
				best = b
	return best

func count_b(id: String) -> int:
	return buildings.filter(func(b): return b.id == id).size()

func nearest_building(p: Vector3):
	var best = null
	var bd := 1e9
	for x in buildings:
		var d := U.fdist(x.pos, p)
		if d < bd:
			bd = d
			best = x
	return best

func nearest_enemy(p: Vector3, r: float):
	var best = null
	var bd := r
	for e in enemies:
		var d := U.fdist(e.g.position, p)
		if d < bd:
			bd = d
			best = e
	return best

func defenders() -> Array:
	var out := guards.filter(func(g): return g.active())
	for m in cave.all():
		if m.alive:
			out.append(m)
	for a in advs:
		if a.g.visible and not a.injured and a.action != "leave":
			out.append(a)
	return out

func nearest_defender(p: Vector3, r: float):
	var best = null
	var bd := r
	for x in defenders():
		var d := U.fdist(x.g.position, p)
		if d < bd:
			bd = d
			best = x
	return best

func adv_cap() -> int:
	return 8 + int(rep / 5)

## ----------------------------------------------------------- or et messages
func add_gold(n: int, p = null, add_threat: bool = true) -> void:
	gold += n
	earned += n
	if add_threat and calm <= 0:
		threat = minf(100, threat + n * 0.12)
	if p != null:
		Lbl.float_text(p, "+%d" % n)
		Fx.coins(p + Vector3(0, -0.4, 0), ceili(n / 3.0))
	Fx.sfx("coin")
	if hud: hud.bump_gold()

func spend(n: int) -> bool:
	if gold < n:
		message("Pas assez d'or. Les aventuriers ne vont pas se plumer tout seuls.")
		return false
	gold -= n
	if hud: hud.bump_gold()
	return true

func message(t: String, dur: float = 4.0) -> void:
	if hud: hud.toast(t, dur)
	else: print(t)

## ----------------------------------------------------------- aventuriers
func pick_race() -> String:
	if force_race != null:
		return force_race
	var tot := 0.0
	for k in D.RACES:
		tot += D.RACES[k].w
	var x := randf() * tot
	for k in D.RACES:
		x -= D.RACES[k].w
		if x <= 0:
			return k
	return "humain"

func unlock_class(c: String) -> void:
	var C: Dictionary = D.CLASSES[c]
	unlocked[c] = true
	hud.reward("Nouvelle classe : %s !" % C.n, [[C.why[0], C.why[1]], ["Des %ss arrivent" % C.n.to_lower(), "niveau 1 et plus"], ["Bonus de classe", C.bonus], ["Affinité", C.aff]], 6.5)
	Fx.sfx("horn")
	message("Le bouche-à-oreille fonctionne : %s prennent la route de votre ville." % C.msg, 5)

func spawn_adventurer(force_n: int = 0, force_cls: String = "") -> void:
	var room := adv_cap() - advs.size()
	if room <= 0 and not force_n:
		return
	var base := cave.rating()
	var lvl0 := clampi(base + U.rndi(-1, 1), 1, 10)
	var n := force_n
	if n == 0:
		n = mini(room, U.rndi(2, 5)) if (room >= 2 and randf() < 0.45) else 1
	var ms := []
	for i in n:
		var opts := ["apprenti", "apprenti"]
		for k in ["ranger", "guerrier", "magicien", "clerc"]:
			if unlocked[k]:
				opts.append_array([k, k])
		var cls: String = force_cls if force_cls != "" else (U.pick(opts) if opts.size() > 2 else "apprenti")
		var lvl: int
		if cls == "apprenti":
			lvl = clampi(lvl0 - 1 - (U.rndi(0, 1) if i else 0), 0, 10)
		else:
			lvl = clampi(lvl0 + (U.rndi(-1, 0) if i else 0), 1, 10)
		var ren := randf() < 0.01 or force_renown
		var pur := 15 + lvl * lvl * 10 + U.rndi(0, 15) + (25 if cls != "apprenti" else 0)
		if ren:
			lvl = mini(lvl0 + 5 + U.rndi(0, 2), 15)
			pur = (15 + lvl * lvl * 10) * 3
		var a := Adventurer.new(lvl, pur, U.SPAWN + Party.OFF[i % 5], cls, ren)
		if ren:
			a.say("Inclinez-vous : %s est en ville !" % a.name, 4, "win")
			message("Un Héros de Renom arrive : %s (niveau %d, bourse bien garnie) !" % [a.name, lvl], 6)
			Fx.sfx("horn")
		advs.append(a)
		ms.append(a)
	if n > 1:
		Party.new(ms)

func remove_adv(a) -> void:
	if a.party != null:
		a.party.remove(a)
	rep = clampf(rep + (a.sat - 50) / 15.0, 0, 100)
	advs.erase(a)
	a.g.queue_free()
	if focus == a:
		set_focus(null)

## ----------------------------------------------------------- habitants
func add_villager(nm: String, tunic: int, p: Vector3, intro: String, from = null) -> Villager:
	var v := Villager.new(nm, tunic, p, intro, from)
	vills.append(v)
	assign_homes()
	return v

func assign_homes() -> void:
	for v in vills:
		if v.home != null:
			continue
		for h in buildings:
			if h.id == "maison" and h.connected and h.res.size() < h.res_cap():
				v.home = h
				h.res.append(v)
				h.draw_stock()
				if v.state != "sleep":
					v.say("Enfin un toit !", 2.5)
				break

func _closest(list: Array, p: Vector3):
	var best = null
	var bd := 1e9
	for v in list:
		var d := U.fdist(v.g.position, p)
		if d < bd:
			bd = d
			best = v
	return best

func assign_jobs() -> void:
	for b in buildings:
		if not b.needs or not b.connected:
			continue
		if b.worker != null and (b.worker.job != b or not vills.has(b.worker)):
			b.worker = null
		if b.worker != null:
			continue
		var free := vills.filter(func(v): return v.job == null and not v.carry and v.state != "pick")
		if free.is_empty():
			continue
		var v = _closest(free, b.pos)
		v.release()
		v.job = b
		b.worker = v
		if v.state != "sleep" and v.state != "toSleep":
			v.state = "toWork"
			v.g.visible = true
		v.say("Je prends le poste à : %s !" % b.d.name, 2.5)
		b.draw_stock()
	for po in buildings.filter(func(b): return b.id == "poste" and b.guard_slots > 0 and b.is_open()):
		var free := vills.filter(func(v): return v.job == null and not v.carry and v.state != "pick" and v.state != "sleep")
		if free.is_empty():
			break
		var v = _closest(free, po.pos)
		v.release()
		vills.erase(v)
		if v.home != null:
			v.home.res.erase(v)
			v.home.draw_stock()
		var p: Vector3 = v.g.position
		v.g.queue_free()
		if focus == v:
			set_focus(null)
		guards.append(Guard.new(p, v.name))
		po.guard_slots -= 1
		po.guards_hired += 1
		po.draw_stock()
		message("%s s'engage dans la garde !" % v.name, 3)

func vacancies() -> int:
	var n := 0
	for b in buildings:
		if not b.connected:
			continue
		if b.needs and b.worker == null:
			n += 1
		if b.id == "poste":
			n += b.guard_slots
	return n - vills.filter(func(v): return v.job == null).size()

## ----------------------------------------------------------- vagues
func announce_wave() -> void:
	wave += 1
	threat = 0
	countdown = 30
	faction = U.pick(D.FACTIONS)
	spawn_herald("Oyez, oyez ! Par décret du parchemin n°4782, alinéa 12, sous-section B… %s attaquent dans 30 secondes !" % faction)
	message("Un héraut arrive avec de mauvaises nouvelles…")

func spawn_wave() -> void:
	var n := mini(1 + wave, 6)
	var a := U.rnd(0, 6.28)
	for i in n:
		var ang := a + U.rnd(-0.35, 0.35)
		var p := Vector3(2 + cos(ang) * 70, 0, sin(ang) * 70)
		if U.fdist(p, U.CAVE_POS) < 12:
			p += Vector3(-8, 0, 8)
		p.y = U.height_at(p.x, p.z)
		enemies.append(Enemy.new(p, wave))
	message("%s attaquent !" % U.cap(faction))

func wave_won() -> void:
	waves_won += 1
	calm = 180
	hud.banner("")
	message("La bière coule à nouveau !", 3)
	var g := 80 + 50 * wave
	var tv = taverne()
	add_gold(g, (tv.pos if tv != null else U.TOWN_C) + Vector3(0, 4.5, 0), false)
	rep = clampf(rep + 5, 0, 100)
	for a in advs:
		if a.g.visible:
			a.sat = clampf(a.sat + 10, 0, 100)
			a.say(U.pick(["On a gagné !", "Tournée générale !", "Quelle ville !"]), 3, "win")
	hud.reward("Vague %d repoussée !" % wave, [["Butin des vaincus", "+%d or" % g], ["Réputation", "+5"], ["Les héros présents", "ravis"], ["Accalmie", "3 min"]], 6)
	Fx.sfx("horn")

func recruit_guard() -> void:
	if find_b("poste") == null:
		message("Il faut un poste de garde.")
		return
	var po = null
	for b in buildings:
		if b.id == "poste" and b.guard_slots + b.guards_hired < 4:
			po = b
			break
	if po == null:
		message("Les postes de garde sont complets (4 gardes chacun).")
		return
	if not spend(D.GUARD_COST):
		return
	po.guard_slots += 1
	po.draw_stock()
	hud.render_build()
	message("Un poste de garde est à pourvoir. Un habitant libre viendra s'engager." if po.is_open() else "Poste de garde ouvert… mais il faut d'abord un employé au poste de garde.", 4)

func game_over() -> void:
	over = true
	var txt := "Les aventuriers iront boire ailleurs. Vous avez encaissé %d or et repoussé %d vague%s." % [earned, waves_won, "s" if waves_won > 1 else ""]
	later(1.2, func(): hud.show_over(txt))

## ----------------------------------------------------------- héraut
func spawn_herald(text: String) -> void:
	var c := Chars.make_char(0xf2c230)
	c.g.position = U.SPAWN
	world.add_child(c.g)
	var b: Node3D = c.b
	Gfx.part(b, Gfx.cyl(0.38, 0.38, 0.1, 14), 0x8a2a8a, 0, 1.4, 0)
	Gfx.part(b, Gfx.cyl(0.22, 0.25, 0.3, 14), 0x8a2a8a, 0, 1.58, 0)
	var plume := Gfx.part(b, Gfx.sph(0.14, 8), 0xffffff, 0.24, 1.78, -0.05)
	plume.scale = Vector3(0.6, 1.8, 0.6)
	plume.rotation.z = -0.5
	var scroll := Gfx.part(b, Gfx.box(0.6, 0.05, 0.03), 0xf6ebcd, 0, 0.62, 0.36)
	var bub := Lbl.bubble(c.g, 3.2)
	herald = {"c": c, "scroll": scroll, "bub": bub, "text": text, "state": "in", "w": 0.0, "t": 0.0}

func update_herald(dt: float) -> void:
	var h = herald
	if h == null:
		return
	h.t += dt
	var moving := false
	var hg: Node3D = h.c.g
	if h.state == "in":
		var tv = taverne()
		var dest: Vector3 = tv.door() + Vector3(2.2, 0, 0.8) if tv != null else U.TOWN_C
		moving = not Nav.move_to(hg, dest, 4.2, dt)
		if not moving:
			h.state = "read"
			h.w = 7.5
			h.bub.say(h.text, "herald")
			Fx.sfx("horn")
			var sc: Node3D = h.scroll
			anim(2.5, func(k: float):
				sc.scale.y = 1 + k * 34
				sc.position.y = 0.62 - k * 0.6)
	elif h.state == "read":
		h.w -= dt
		if h.w <= 0:
			h.state = "out"
			h.bub.say("… et c'est tout. Bonne journée !", "herald")
	else:
		moving = not Nav.move_to(hg, U.SPAWN, 4.2, dt)
		if not moving:
			hg.queue_free()
			herald = null
			return
		if h.t > 3:
			h.bub.show = U.fdist(hg.position, U.TOWN_C) < 14
	Chars.walk_anim(h.c, h.t, moving)

## ----------------------------------------------------------- saynètes
func step_scenes(dt: float) -> void:
	var i := scenes.size() - 1
	while i >= 0:
		var sc: Dictionary = scenes[i]
		sc.t -= dt
		if sc.t > 0:
			i -= 1
			continue
		var gone := false
		for a in sc.actors:
			if not is_instance_valid(a.g) or not a.g.is_inside_tree() or not a.g.visible or (not vills.has(a) if a.is_v else not advs.has(a)):
				gone = true
		if sc.i >= sc.lines.size() or gone:
			for a in sc.actors:
				a.scene = null
			scenes.remove_at(i)
			i -= 1
			continue
		var ln: Array = sc.lines[sc.i]
		sc.i += 1
		sc.actors[ln[0]].say(ln[1], 2.8)
		sc.t = 3.0
		i -= 1
	scene_t -= dt
	if scene_t > 0 or scenes.size() >= 3:
		return
	scene_t = U.rnd(2, 4)
	var pool := []
	for a in advs:
		if a.g.visible and a.scene == null and a.state == "inside":
			pool.append(a)
	for v in vills:
		if v.g.visible and v.scene == null and v.state == "idle" and v.idle_to == null:
			pool.append(v)
	pool.shuffle()
	for a in pool:
		var b = null
		for x in pool:
			if x != a and U.fdist(x.g.position, a.g.position) < 4.5:
				b = x
				break
		if b == null:
			continue
		var actors := [a, b]
		var set_name := "gen"
		if a.is_v and b.is_v:
			set_name = "vv"
		elif a.is_v or b.is_v:
			set_name = "vill"
			actors = [a, b] if a.is_v else [b, a]
		elif a.injured != b.injured:
			set_name = "shame"
			actors = [b, a] if a.injured else [a, b]
		elif a.party != null and a.party == b.party and randf() < 0.6:
			set_name = "party"
		elif randf() < 0.6:
			var has := func(r: String): return a if a.race == r else (b if b.race == r else null)
			var other := func(x): return b if x == a else a
			var e = has.call("elfe") if has.call("elfe") != null else (has.call("elfe_bois") if has.call("elfe_bois") != null else has.call("elfe_noir"))
			var n = has.call("nain")
			var o = has.call("orc")
			var l = has.call("lezard")
			if e != null and n != null and e != n:
				set_name = "elfnain"
				actors = [e, n]
			elif o != null and other.call(o).race != "orc":
				set_name = "orc"
				actors = [o, other.call(o)]
			elif l != null and other.call(l).race != "lezard":
				set_name = "lezard"
				actors = [other.call(l), l]
		var lines: Array = U.pick(D.SCENES[set_name])
		for x in actors:
			x.scene = true
			x.idle_to = null
		U.face(actors[0].g, actors[1].g.position)
		U.face(actors[1].g, actors[0].g.position)
		scenes.append({"actors": actors, "lines": lines, "i": 0, "t": 0.0})
		return

## ----------------------------------------------------------- bagarres entre groupes
func step_brawls(dt: float) -> void:
	var i := brawls.size() - 1
	while i >= 0:
		var br: Dictionary = brawls[i]
		br.t -= dt
		var alive := func(ms: Array): return ms.filter(func(m): return advs.has(m) and m.bhp > 0)
		var A: Array = alive.call(br.am)
		var Bm: Array = alive.call(br.bm)
		var everyone: Array = br.am + br.bm
		if br.get("gather", false):
			br.gt += dt
			var spots: Array = br.spots
			var ok := true
			for m in everyone:
				if advs.has(m) and m.brawl == br and U.fdist(m.g.position, spots[everyone.find(m)]) > 0.8:
					ok = false
			if ok or br.gt > 25:
				br.gather = false
				br.t = br.dur
				Lbl.float_text(br.arena.pos + Vector3(0, 3, 0), "QUE LA BAGARRE COMMENCE !", "r")
				Fx.sfx("horn")
			i -= 1
			continue
		if br.guard == null and br.arena == null:
			for gd in guards:
				if gd.active() and everyone.any(func(m): return U.fdist(m.g.position, gd.g.position) < 12):
					br.guard = gd
					br.t = minf(br.t, 3)
					gd.move_order(br.am[0].g.position)
					break
		if br.t > 0 and A.size() and Bm.size():
			i -= 1
			continue
		brawls.remove_at(i)
		var win = br.bm if A.is_empty() else (br.am if Bm.is_empty() else null)
		var lose = br.bm if win == br.am else (br.am if win == br.bm else null)
		for m in everyone:
			if not advs.has(m):
				continue
			m.brawl = null
			m.bhp = 0
			m.c.b.rotation.z = 0
			m.c.b.position.y = 0
			m.bub.show = false
			if win != null and win.has(m): m.sat += 5
			elif lose != null and lose.has(m): m.sat -= 8
			else: m.sat -= 2
			m.state = "idle"
			m.decide(false)
		if br.arena != null:
			var wp2 = br.a if win == br.am else (br.b if win == br.bm else null)
			rep = clampf(rep + 1, 0, 100)
			if G.buildings.has(br.arena):
				br.arena.fights += 1
				br.arena.draw_stock()
			if wp2 != null and wp2.ms.size():
				wp2.ms[0].say(U.pick(["Champions de la place !", "Qui veut la revanche ?", "Belle bagarre, sans rancune !"]), 3.5, "win")
			message("Place des Bagarres : %s l'emporte devant la foule !" % wp2.name if wp2 != null else "Place des Bagarres : match nul, la foule en redemande.", 4)
		elif br.guard != null:
			message("La garde sépare les bagarreurs. « Circulez ! »", 3)
			if br.am.size():
				br.am[0].say("C'est eux qui ont commencé !", 3)
		else:
			var wp = br.a if win == br.am else (br.b if win == br.bm else null)
			if wp != null and wp.ms.size():
				wp.ms[0].say(U.pick(["Cette ville est à nous !", "Et que ça vous serve de leçon !", "Qui veut encore une beigne ?"]), 3.5, "win")
			message("%s remporte la bagarre de rue !" % wp.name if wp != null else "Match nul dans la bagarre de rue. Tout le monde a mal.", 4)
		i -= 1
	brawl_t -= dt
	if brawl_t > 0 or brawls.size():
		return
	brawl_t = U.rnd(18, 30)
	var free := func(p): return p.ms.size() and p.ms.all(func(m): return m.g.visible and m.brawl == null and m.scene == null and m.state != "fight" and m.action != "leave" and m.state != "dungeonWait")
	var ps := parties.filter(free)
	var arena = null
	for x in buildings:
		if x.id == "arene" and x.connected:
			arena = x
			break
	for a_i in ps.size():
		for b_i in range(a_i + 1, ps.size()):
			var a = ps[a_i]
			var b = ps[b_i]
			if arena == null and not a.ms.any(func(m): return b.ms.any(func(n): return U.fdist(m.g.position, n.g.position) < 9)):
				continue
			if randf() > (0.7 if arena != null else 0.5):
				continue
			var br := {"a": a, "b": b, "am": a.ms.duplicate(), "bm": b.ms.duplicate(), "dur": 16.0, "t": 16.0, "guard": null, "arena": arena, "gather": arena != null, "gt": 0.0, "spots": []}
			var ev: Array = br.am + br.bm
			for m in ev:
				m.step_out()
				m.brawl = br
				m.bhp = 15 + 5 * m.level + D.RACES[m.race].hp * 0.5
				m.state = "brawl"
				m.cd = U.rnd(0, 0.6)
				if arena != null:
					var side := -1.0 if br.am.has(m) else 1.0
					var k: int = (br.am if side < 0 else br.bm).find(m)
					br.spots.append(arena.pos + Vector3(side * 2.2, 0, (k - 2) * 1.2))
					m.pay(D.B.arene.price)
			if arena != null:
				a.ms[0].say(U.pick(["%s ! Rendez-vous à la Place des Bagarres !" % b.name, "On règle ça sur la place, %s !" % b.name]), 3.5)
				message("%s et %s filent à la Place des Bagarres !" % [a.name, b.name], 4)
				brawls.append(br)
				return
			a.ms[0].say(U.pick(["Hé, %s ! Cette grotte est à nous !" % b.name, "%s ? Bande de minables !" % b.name, "Vous nous piquez nos monstres !"]), 3)
			later(1.2, func():
				if b.ms.size():
					b.ms[0].say(U.pick(["Viens là, si t'es un héros !", "On va voir qui est le minable !", "BAGARRE !"]), 3))
			message("Bagarre de rue : %s contre %s !" % [a.name, b.name], 4)
			brawls.append(br)
			return

## ----------------------------------------------------------- routes
var ROADS := {}
var NET := {}
var road_mm: MultiMesh
const MAIN_COL := Color(0.85, 0.77, 0.61)

func cell_of(p: Vector3) -> Vector3:
	return Vector3(floorf(p.x / 2) * 2 + 1, 0, floorf(p.z / 2) * 2 + 1)

func rkey(c: Vector3) -> String:
	return "%d,%d" % [roundi(c.x), roundi(c.z)]

func on_road(p: Vector3) -> bool:
	return ROADS.has(rkey(cell_of(p)))

func build_roads() -> void:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	img.fill(Color("#a8916a"))
	for n in 30:
		var cx := U.rnd(0, 128)
		var cy := U.rnd(0, 128)
		var r := U.rnd(8, 15)
		var a := U.rnd(0, 3)
		var col := Color.from_hsv(36.0 / 360, U.rnd(0.12, 0.26), U.rnd(0.75, 0.88))
		for y in range(int(cy - r - 2), int(cy + r + 3)):
			for x in range(int(cx - r - 2), int(cx + r + 3)):
				var dx := x - cx
				var dy := y - cy
				var u := (dx * cos(a) + dy * sin(a)) / r
				var v := (-dx * sin(a) + dy * cos(a)) / (r * 0.8)
				var d := u * u + v * v
				if d <= 1.15:
					img.set_pixel(posmod(x, 128), posmod(y, 128), col if d < 0.85 else Color(0.27, 0.18, 0.08).lerp(col, 0.4))
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if Style.id != 3:
		Style.apply_mat(mat)
	var box := BoxMesh.new()
	box.size = Vector3(2, 0.08, 2)
	road_mm = MultiMesh.new()
	road_mm.transform_format = MultiMesh.TRANSFORM_3D
	road_mm.use_colors = true
	road_mm.mesh = box
	road_mm.instance_count = 1600
	road_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = road_mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -1, -200), Vector3(400, 2, 400))
	world.add_child(mi)

func can_road(c: Vector3) -> bool:
	if absf(c.x) > U.TOWN_R - 1 or absf(c.z) > U.TOWN_R - 1 or ROADS.has(rkey(c)):
		return false
	if U.fdist(c, U.CAVE_POS) < 9 or U.fdist(c, U.POND) < 6.5:
		return false
	for b in buildings:
		if absf(b.pos.x - c.x) < b.half and absf(b.pos.z - c.z) < b.half:
			return false
	return true

func add_road(c: Vector3) -> void:
	var cs := road_block(c).filter(func(q): return can_road(q))
	if cs.is_empty():
		return
	var cost: int = D.ROAD_COST * cs.size()
	if gold < cost:
		if Time.get_ticks_msec() - road_warn > 2000:
			road_warn = Time.get_ticks_msec()
			message("Pas assez d'or pour paver.")
		return
	gold -= cost
	for q in cs:
		place_road(q, false)
	compute_net()
	Lbl.float_text(block_center(c) + Vector3(0, 0.8, 0), "-%d" % cost, "r")
	Fx.sfx("build")

## Les routes se posent par tronçons de 2×2 cases (4 unités), alignés sur une grille.
func road_block(c: Vector3) -> Array:
	var ox := floorf(c.x / 4) * 4
	var oz := floorf(c.z / 4) * 4
	return [Vector3(ox + 1, 0, oz + 1), Vector3(ox + 3, 0, oz + 1), Vector3(ox + 1, 0, oz + 3), Vector3(ox + 3, 0, oz + 3)]

func block_center(c: Vector3) -> Vector3:
	return Vector3(floorf(c.x / 4) * 4 + 2, 0, floorf(c.z / 4) * 4 + 2)

func place_road(c: Vector3, is_main: bool) -> void:
	var i := road_mm.visible_instance_count
	road_mm.set_instance_transform(i, Transform3D(Basis(), Vector3(c.x, 0.035, c.z)))
	road_mm.set_instance_color(i, MAIN_COL)
	ROADS[rkey(c)] = {"i": i, "main": is_main}
	Nav.set_road(Nav.idx_of(c), true)
	road_mm.visible_instance_count = i + 1

func pave_main() -> void:
	var add := func(q: Vector3):
		if absf(q.x) <= U.TOWN_R - 1 and absf(q.z) <= U.TOWN_R - 1 and U.fdist(q, U.CAVE_POS) >= 9 and not ROADS.has(rkey(q)):
			place_road(q, true)
	var x := -53
	while x <= 35:
		add.call(Vector3(x, 0, 1))
		add.call(Vector3(x, 0, 3))
		x += 2
	var z := -1
	while z >= -35:
		add.call(Vector3(33, 0, z))
		add.call(Vector3(35, 0, z))
		z -= 2
	compute_net()

## cases bordant un bâtiment (côté sud d'abord, puis est, ouest, nord)
func _edge(p: Vector3, h: int) -> Array:
	var out := []
	var px := roundi(p.x)
	var pz := roundi(p.z)
	for side in [[0, 1], [1, 0], [-1, 0], [0, -1]]:
		for o in range(-h + 1, h, 2):
			if side[0] == 0:
				out.append(Vector2i(px + o, pz + side[1] * (h + 1)))
			else:
				out.append(Vector2i(px + side[0] * (h + 1), pz + o))
	return out

func linked(p: Vector3, h: int) -> bool:
	for c in _edge(p, h):
		if NET.has("%d,%d" % [c.x, c.y]):
			return true
	return false

## Case de route reliée qui sert de porte (null si aucune).
func road_door(p: Vector3, h: int):
	var fallback = null
	for c in _edge(p, h):
		var k := "%d,%d" % [c.x, c.y]
		if NET.has(k):
			return Vector3(c.x, 0, c.y)
		if fallback == null and ROADS.has(k):
			fallback = Vector3(c.x, 0, c.y)
	return fallback

func compute_net() -> void:
	NET.clear()
	var q := []
	for k in ROADS:
		if ROADS[k].main:
			NET[k] = true
			q.append(k)
	while q.size():
		var parts: PackedStringArray = q.pop_back().split(",")
		var x := int(parts[0])
		var z := int(parts[1])
		for dd in [[2, 0], [-2, 0], [0, 2], [0, -2]]:
			var k := "%d,%d" % [x + dd[0], z + dd[1]]
			if ROADS.has(k) and not NET.has(k):
				NET[k] = true
				q.append(k)
	for b in buildings:
		var was: bool = b.connected
		b.connected = linked(b.pos, b.half)
		b.door_pos = road_door(b.pos, b.half)
		if not was and b.connected:
			Lbl.float_text(b.pos + Vector3(0, 4, 0), "Relié à la route !", "g")
		b.draw_stock()
	assign_homes()

func remove_road(c: Vector3) -> void:
	var k := rkey(c)
	if not ROADS.has(k):
		return
	var r: Dictionary = ROADS[k]
	var last := road_mm.visible_instance_count - 1
	if r.i != last:
		road_mm.set_instance_transform(r.i, road_mm.get_instance_transform(last))
		road_mm.set_instance_color(r.i, road_mm.get_instance_color(last))
		for kk in ROADS:
			if ROADS[kk].i == last:
				ROADS[kk].i = r.i
				break
	ROADS.erase(k)
	Nav.set_road(Nav.idx_of(c), false)
	road_mm.visible_instance_count = last
	gold += D.ROAD_COST
	compute_net()

## ----------------------------------------------------------- construction & sélection
var ghost: Node3D = null
var ghost_ok := false
var ghost_pos := Vector3.ZERO
var grid: MeshInstance3D
var foot: MeshInstance3D
var ghost_ok_m: StandardMaterial3D
var ghost_warn_m: StandardMaterial3D
var ghost_bad_m: StandardMaterial3D
var painting := false

func build_tools() -> void:
	ghost_ok_m = Gfx.flat_mat(U.col(0x6dff7a), 0.45)
	ghost_warn_m = Gfx.flat_mat(U.col(0xffb03a), 0.45)
	ghost_bad_m = Gfx.flat_mat(U.col(0xff5a4a), 0.45)
	for m in [ghost_ok_m, ghost_warn_m, ghost_bad_m]:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	foot = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	foot.mesh = pm
	foot.material_override = ghost_ok_m
	foot.position.y = 0.06
	foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foot.visible = false
	world.add_child(foot)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var n := 56
	var s := 112.0
	for i in n + 1:
		var v := -s / 2 + s * i / n
		im.surface_add_vertex(Vector3(v, 0, -s / 2))
		im.surface_add_vertex(Vector3(v, 0, s / 2))
		im.surface_add_vertex(Vector3(-s / 2, 0, v))
		im.surface_add_vertex(Vector3(s / 2, 0, v))
	im.surface_end()
	grid = MeshInstance3D.new()
	grid.mesh = im
	grid.material_override = Gfx.flat_mat(Color.WHITE, 0.22)
	grid.position.y = 0.05
	grid.visible = false
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(grid)

func start_build(id: String) -> void:
	if over:
		return
	if id != "taverne" and id != "demolir" and id != "route" and taverne() == null:
		message("D'abord la taverne ! On ne bâtit pas une ville sans bière.")
		return
	cancel_build()
	build_mode = id
	if D.PAINT.has(id):
		foot.scale = Vector3(2, 1, 2)
		foot.visible = true
		grid.visible = true
		hud.render_build()
		message({"route": "Cliquez ou glissez pour paver par tronçons de 2×2 cases (8 or le tronçon). Personne ne marche dans l'herbe : tout doit être relié par la route. Un bâtiment ne fonctionne que s'il touche une route reliée à la route principale. Échap pour finir.",
			"muraille": "Cliquez ou glissez pour bâtir la muraille (4 or + 1 pierre par bloc). Pensez aux portes ! Échap pour finir.",
			"demolir": "Cliquez sur un bâtiment ou une route pour le démolir : remboursé à 100 %. Glissez pour démolir plusieurs routes. Échap pour finir."}[id], 6)
		return
	ghost = BMesh.make(id)
	_ghostify(ghost)
	world.add_child(ghost)
	var h := D.half_of(id) * 2
	foot.scale = Vector3(h + 0.3, 1, h + 0.3)
	foot.visible = true
	grid.visible = true
	hud.render_build()

func _ghostify(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.material_override = ghost_ok_m
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif c is Light3D or c is Label3D:
			c.visible = false
		_ghostify(c)

func _ghost_mat(n: Node, m: Material) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.material_override = m
		_ghost_mat(c, m)

func cancel_build() -> void:
	if ghost != null:
		ghost.queue_free()
	ghost = null
	foot.visible = false
	build_mode = ""
	grid.visible = false
	painting = false
	if hud: hud.render_build()

func snap(p: Vector3, id: String) -> Vector3:
	if D.half_of(id) % 2 == 0:
		return Vector3(roundf(p.x / 2) * 2, 0, roundf(p.z / 2) * 2)
	return Vector3(floorf(p.x / 2) * 2 + 1, 0, floorf(p.z / 2) * 2 + 1)

func can_place(p: Vector3, id: String) -> bool:
	var h := D.half_of(id)
	var wl := D.WALLISH.has(id)
	if absf(p.x) > U.TOWN_R - h or absf(p.z) > U.TOWN_R - h:
		return false
	if U.fdist(p, U.CAVE_POS) < 9.5 + h:
		return false
	if U.fdist(p, U.POND) < 6 + h:
		return false
	for b in buildings:
		var m := -0.01 if (wl or D.WALLISH.has(b.id) or (id == "tour" and b.id == "tour")) else 0.2
		if absf(b.pos.x - p.x) < b.half + h + m and absf(b.pos.z - p.z) < b.half + h + m:
			return false
	for m in cave.all():
		if U.fdist(m.home, p) < h + 1:
			return false
	if id != "porte":
		for k in ROADS:
			var xz: PackedStringArray = k.split(",")
			if absf(float(xz[0]) - p.x) < h and absf(float(xz[1]) - p.z) < h:
				return false
	if U.fdist(p, cave.entrance) < 2.5:
		return false
	return true

func quarries() -> Array:
	return buildings.filter(func(b): return b.id == "carriere")

func stone_total() -> int:
	var t := 0
	for q in quarries():
		t += q.out
	return t

func use_stone(n: int) -> void:
	for q in quarries():
		var t := mini(n, q.out)
		q.out -= t
		n -= t
		q.draw_stock()
		if n == 0:
			break

func add_stone(n: int) -> bool:
	var qs := quarries()
	if qs.is_empty():
		return false
	qs[0].out += n
	qs[0].draw_stock()
	return true

## Prix en or : le premier exemplaire de certains bâtiments est gratuit.
func cost_of(id: String) -> int:
	if D.FIRST_FREE.has(id) and built.get(id, 0) == 0:
		return 0
	return D.B[id].cost

func can_afford(id: String) -> bool:
	return gold >= cost_of(id) and stone_total() >= D.B[id].get("stone", 0)

func paint_hover(c: Vector3) -> void:
	var m := build_mode
	foot.visible = true
	foot.scale = Vector3(2, 1, 2)
	foot.position = Vector3(c.x, 0.1, c.z)
	if m == "route":
		foot.scale = Vector3(4, 1, 4)
		foot.position = block_center(c) + Vector3(0, 0.1, 0)
		foot.material_override = ghost_ok_m if road_block(c).any(func(q): return can_road(q)) else ghost_bad_m
	elif m == "muraille":
		foot.material_override = ghost_ok_m if (can_place(c, "muraille") and can_afford("muraille")) else ghost_bad_m
	else:
		var b = Nav.OCC.get(Nav.idx_of(c))
		var r = ROADS.get(rkey(c))
		if b != null:
			var h: float = b.half * 2 + 0.3
			foot.scale = Vector3(h, 1, h)
			foot.position = Vector3(b.pos.x, 0.12, b.pos.z)
			foot.material_override = ghost_warn_m if (b.id == "taverne" and count_b("taverne") <= 1) else ghost_bad_m
		elif r != null and not r.main:
			foot.material_override = ghost_bad_m
		else:
			foot.visible = false

func paint_at(c: Vector3, dragging: bool) -> void:
	var m := build_mode
	if m == "route":
		add_road(c)
		return
	if m == "muraille":
		if not can_place(c, "muraille"):
			return
		if not can_afford("muraille"):
			if Time.get_ticks_msec() - wall_warn > 2000:
				wall_warn = Time.get_ticks_msec()
				message("Plus de pierre ! Construisez ou faites tourner une carrière." if stone_total() < 1 else "Pas assez d'or.")
			return
		gold -= D.B.muraille.cost
		use_stone(1)
		var wb := Building.new("muraille", c.x, c.z)
		wb.paid = D.B.muraille.cost
		buildings.append(wb)
		Fx.sfx("build")
		compute_net()
		return
	var b = Nav.OCC.get(Nav.idx_of(c))
	if b != null and not dragging:
		demolish(b)
		return
	var r = ROADS.get(rkey(c))
	if r != null and b == null:
		if r.main:
			if not dragging:
				message("La route principale ne se démolit pas.")
			return
		var n := 0
		for q in road_block(c):
			var rq = ROADS.get(rkey(q))
			if rq != null and not rq.main and Nav.OCC.get(Nav.idx_of(q)) == null:
				remove_road(q)
				n += 1
		Lbl.float_text(block_center(c) + Vector3(0, 0.8, 0), "+%d" % (n * D.ROAD_COST), "g")

func demolish(b) -> void:
	if b.id == "taverne" and count_b("taverne") <= 1:
		message("On ne démolit pas la dernière taverne. C'est le cœur de la ville (et de la caisse).")
		return
	var st: int = b.d.get("stone", 0)
	b.remove()
	gold += b.paid
	if st:
		add_stone(st)
	Fx.puff(b.pos, "Démoli !", 0xb8a890, 10)
	Lbl.float_text(b.pos + Vector3(0, 2.5, 0), "+%d or%s" % [b.paid, (" +%d pierre%s" % [st, "s" if st > 1 else ""]) if st else ""], "g")
	hud.render_build()

func ghost_move(p: Vector3) -> void:
	if ghost == null:
		return
	ghost_pos = snap(p, build_mode)
	ghost_ok = can_place(ghost_pos, build_mode)
	var gm: Material = ghost_bad_m
	if ghost_ok:
		gm = ghost_ok_m if (D.WALLISH.has(build_mode) or linked(ghost_pos, D.half_of(build_mode))) else ghost_warn_m
	ghost.position = ghost_pos
	foot.position = Vector3(ghost_pos.x, 0.06, ghost_pos.z)
	foot.material_override = gm
	_ghost_mat(ghost, gm)

func try_place() -> void:
	if not ghost_ok:
		message("Impossible de construire ici.")
		return
	var id := build_mode
	if D.B[id].get("stone", 0) > stone_total():
		message("Il faut %d pierres. Construisez une carrière !" % D.B[id].stone)
		return
	var price := cost_of(id)
	if not spend(price):
		return
	built[id] = built.get(id, 0) + 1
	if D.B[id].has("stone"):
		use_stone(D.B[id].stone)
	var nb := Building.new(id, ghost_pos.x, ghost_pos.z)
	nb.paid = price
	if price == 0 and D.B[id].cost > 0:
		Lbl.float_text(nb.pos + Vector3(0, 4, 0), "Offerte !", "g")
	buildings.append(nb)
	Fx.sfx("build")
	compute_net()
	if not nb.connected and not D.WALLISH.has(id):
		message("Ce bâtiment (%s) n'est relié à aucune route : il ne fonctionnera pas. Pavez un chemin jusqu'à la route principale." % D.B[id].name, 5)
	if id == "taverne" and count_b("taverne") == 1:
		message("La taverne est ouverte ! Les premiers aventuriers arrivent… avec deux cousins du tavernier.")
		spawn_t = 2
		add_villager("Gaston le Cousin", 0x8a6a3a, U.SPAWN, "Salut cousin !")
		add_villager("Mireille la Cousine", 0x7a5a8a, U.SPAWN + Vector3(1, 0, 1), "On vient aider !")
	if id == "maison":
		assign_homes()
	if id == "temple" and not unlocked.clerc:
		unlock_class("clerc")
	if id == "echoppe" and not unlocked.magicien:
		unlock_class("magicien")
	if (id != "taverne" or count_b("taverne") > 1) and can_afford(id):
		hud.render_build()
	else:
		cancel_build()

func set_focus(a) -> void:
	if focus != null:
		focus.focus(false)
	focus = a
	if a != null:
		a.focus(true)
	if hud: hud.show_info(a != null)

func clear_sel() -> void:
	for g in selected:
		g.sel(false)
	selected = []

## ----------------------------------------------------------- nourriture
func step_food(dt: float) -> void:
	food_t += dt
	if food_t < D.FOOD_CYCLE:
		return
	food_t = 0
	var eaters := advs.filter(func(a): return a.entered and a.action != "leave")
	eaters.shuffle()
	var hungry := 0
	for a in eaters:
		if food > 0:
			food -= 1
			a.hungry = false
		else:
			a.hungry = true
			a.sat -= 8
			hungry += 1
			if randf() < 0.5:
				a.say(U.pick(["J'ai faim !", "Y'a rien à manger dans cette ville ?", "Mon ventre gargouille plus fort que les monstres."]), 3, "sad")
	if hungry and Time.get_ticks_msec() - food_warn > 20000:
		food_warn = Time.get_ticks_msec()
		message("Plus de nourriture : %d aventurier%s affamé%s ! Construisez des fermes." % [hungry, "s" if hungry > 1 else "", "s" if hungry > 1 else ""], 5)

var food_warn := -100000

## ----------------------------------------------------------- boucle
func update(dt: float, t: float) -> void:
	world.step(dt, t)
	Fx.step_smoke(dt)
	Fx.step_sparks(dt)
	cave.update(dt, t)
	for b in buildings.duplicate():
		b.update(dt)
	if not started or over:
		return
	if taverne() != null:
		spawn_t -= dt
		if spawn_t <= 0 and open_b("taverne") != null:
			spawn_t = maxf(3, 12 - rep / 10) * U.rnd(0.7, 1.3)
			spawn_adventurer()
		if calm > 0:
			calm -= dt
		else:
			threat = minf(100, threat + gold * 0.0001 * dt)
		if threat >= 100 and countdown < 0 and enemies.is_empty():
			announce_wave()
	if countdown >= 0:
		countdown -= dt
		hud.banner("%s attaquent dans %d s" % [U.cap(faction), ceili(countdown)])
		if countdown <= 0:
			countdown = -1
			hud.banner("À L'ATTAQUE !")
			later(2.5, func():
				if countdown < 0 and enemies.size():
					hud.banner(""))
			spawn_wave()
	for a in advs.duplicate():
		a.update(dt)
	for e in enemies.duplicate():
		e.update(dt)
	for gd in guards:
		gd.update(dt)
	for v in vills.duplicate():
		v.update(dt)
	for p in parties.duplicate():
		p.update(dt)
	step_food(dt)
	step_scenes(dt)
	step_brawls(dt)
	job_t -= dt
	if job_t <= 0:
		job_t = 1
		assign_jobs()
		assign_homes()
	update_herald(dt)
