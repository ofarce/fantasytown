class_name Enemy
extends RefCounted
## Ennemi d'une vague : vise les défenseurs proches, sinon la taverne ; casse ce qui le bloque.

var hp: float
var max_hp: float
var dmg: float
var speed: float
var cd := 0.0
## entrave (ronces, pieu) : secondes restantes au ralenti
var snare_t := 0.0
var t := 0.0
var c: Dictionary
var g: Node3D
var bar: Lbl
## rayon du corps (boss : les défenseurs frappent depuis son bord)
var body := 0.0

func _init(p: Vector3, wave: int) -> void:
	max_hp = 35 + wave * 10
	hp = max_hp
	dmg = 3 + wave * 0.8
	speed = U.rnd(1.9, 2.5)
	t = U.rnd(0, 9)
	c = Chars.make_char(0x4a2a35, 0x9ab04a, 1.08)
	g = c.g
	g.position = p
	G.world.add_child(g)
	var b: Node3D = c.b
	for x in [-0.24, 0.24]:
		Gfx.part(b, Gfx.cone(0.08, 0.38, 8), 0xf3ead6, x, 1.5, 0).rotation.z = -x * 1.4
	for x in [-0.12, 0.12]:
		Gfx.part(b, Gfx.sph(0.06, 8), 0, x, 1.16, 0.31, {"mat": Gfx.glow(Color(3, 0.5, 0.2)), "cast": false})
	Gfx.part(b, Gfx.cyl(0.06, 0.15, 1.0, 8), 0x6b4424, 0.46, 0.8, 0.15).rotation.x = 0.3
	Gfx.part(b, Gfx.cone(0.42, 0.3, 4), 0x4a2a35, 0, 0.82, 0).rotation.y = 0.78
	if Style.painted():
		# gobelin : grandes oreilles, crocs, épaulières à pointes, peaux de bête
		for sx in [-1.0, 1.0]:
			Gfx.part(b, Gfx.cone(0.09, 0.42, 6), 0x9ab04a, sx * 0.42, 1.14, -0.02).rotation.z = -sx * 1.35
			Gfx.part(b, Gfx.cone(0.035, 0.12, 5), 0xfff3d6, sx * 0.1, 1.0, 0.31, {"outline": false})
			Gfx.part(b, Gfx.sph(0.17, 10), 0x5a5a62, sx * 0.31, 0.82, 0.0)
			Gfx.part(b, Gfx.cone(0.06, 0.22, 6), 0xc8ccd6, sx * 0.38, 0.98, 0.0).rotation.z = -sx * 0.5
		Gfx.part(b, Gfx.cyl(0.32, 0.38, 0.22, 10), 0x7a5a34, 0, 0.28, 0, {"tex": "wood"})
		Gfx.part(b, Gfx.box(0.3, 0.05, 0.05), 0x3a2a14, 0, 1.3, 0.28, {"outline": false}).rotation.x = 0.3
		for i in 4:
			var a := i * 1.57 + 0.4
			Gfx.part(b, Gfx.cone(0.04, 0.14, 5), 0xc8ccd6, 0.46 + cos(a) * 0.14, 1.2, 0.3 + sin(a) * 0.14, {"outline": false}).rotation = Vector3(sin(a) * 1.4, 0, -cos(a) * 1.4)
	bar = Lbl.hp_bar(g, 2.2)

func update(dt: float) -> void:
	t += dt
	snare_t = maxf(0.0, snare_t - dt)
	var tg = G.nearest_defender(g.position, 5)
	var reach := 1.25
	if tg == null:
		tg = G.taverne()
		if tg == null:
			tg = G.nearest_building(g.position)
		if tg != null:
			reach = tg.half + 1.1
	if tg == null:
		return
	var tp: Vector3 = tg.pos if tg is Building else tg.g.position
	var moving := false
	var hit_t = null
	if U.fdist(tp, g.position) > reach:
		var r = Nav.nav_step(g, tp, speed * (0.3 if snare_t > 0 else 1.0), dt, true)
		if r is Building:
			hit_t = r
		elif r is bool and not r:
			moving = true
		elif tg is Building:
			hit_t = tg
	else:
		hit_t = tg
	if hit_t != null:
		U.face(g, hit_t.pos if hit_t is Building else hit_t.g.position)
		cd -= dt
		if cd <= 0:
			cd = 1.2
			hit_t.hit(dmg)
			Fx.sfx("swing", g.position)
			var b: Node3D = c.b
			b.rotation.x = 0.4
			G.anim(0.25, func(k: float): b.rotation.x = 0.4 * (1 - k), Callable(), b)
	Chars.walk_anim(c, t, moving)

func snare(sec: float) -> void:
	snare_t = maxf(snare_t, sec)

func hit(d: float, _by = null) -> void:
	if hp <= 0:
		return
	hp -= d
	bar.set_hp(hp / max_hp)
	if hp <= 0:
		Fx.puff(g.position, U.pick(["Aïeuh !", "Je reviendrai !", "Pas le visage !"]), 0xd8c8e8)
		G.enemies.erase(self)
		Fx.sfx("enemy_ko", g.position)
		var p := g.position
		g.queue_free()
		G.add_gold(8, p + Vector3(0, 1.5, 0), false, "ennemis")
		if G.enemies.is_empty() and G.countdown < 0:
			G.wave_won()
