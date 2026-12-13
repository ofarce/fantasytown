class_name Monster
extends RefCounted
## Monstre de la grotte : réapparaît, défend la ville quand des ennemis approchent.

var f: int
var level: int
var name: String
var home: Vector3
var alive := true
var resp := 0.0
var t := 0.0
var cd := 0.0
var hp := 0.0
var max_hp := 0.0
var g: Node3D
var v: Node3D
var tag: Lbl
var bar: Lbl

func _init(fl: int, lv: int, nm: String, hm: Vector3) -> void:
	f = fl
	level = lv
	name = nm
	home = hm
	t = U.rnd(0, 9)
	g = Node3D.new()
	g.position = hm
	g.rotation.y = atan2(G.cave.fwd.x, G.cave.fwd.z)
	G.world.add_child(g)
	tag = Lbl.tag(g, 2.9, "")
	bar = Lbl.hp_bar(g, 2.9)
	bar.show = false
	rebuild()
	g.visible = false

func rebuild() -> void:
	if v != null:
		v.queue_free()
	v = Node3D.new()
	g.add_child(v)
	if f == 0:
		Gfx.part(v, Gfx.sph(0.6, 20), 0x6fd44a, 0, 0.5, 0).scale = Vector3(1, 0.8, 1)
		Gfx.part(v, Gfx.sph(0.32, 14), 0x9af07a, 0.15, 0.75, 0.2, {"outline": false, "cast": false}).scale = Vector3(1, 0.5, 0.6)
		for x in [-0.2, 0.2]:
			Gfx.part(v, Gfx.sph(0.13, 10), 0xffffff, x, 0.7, 0.45)
			Gfx.part(v, Gfx.sph(0.065, 8), 0x111111, x, 0.7, 0.57, {"outline": false, "cast": false})
	elif f == 1:
		Gfx.part(v, Gfx.cyl(0.5, 0.65, 1.15, 14), 0xe8843a, 0, 0.62, 0)
		Gfx.part(v, Gfx.sph(0.38, 14), 0xf0a060, 0, 1.45, 0)
		for x in [-0.13, 0.13]:
			Gfx.part(v, Gfx.sph(0.07, 8), 0x111111, x, 1.5, 0.33, {"outline": false, "cast": false})
		Gfx.part(v, Gfx.box(0.08, 0.1, 0.08), 0xffffff, -0.1, 1.32, 0.34, {"outline": false})
		Gfx.part(v, Gfx.box(0.08, 0.1, 0.08), 0xffffff, 0.1, 1.32, 0.34, {"outline": false})
		Gfx.part(v, Gfx.cyl(0.1, 0.2, 1.1, 8), 0x7a5030, 0.75, 0.8, 0.2).rotation.z = -0.3
		Gfx.part(v, Gfx.sph(0.16, 10), 0xe8843a, -0.68, 0.7, 0.1)
		Gfx.part(v, Gfx.sph(0.16, 10), 0xe8843a, 0.68, 0.7, 0.1)
	else:
		Gfx.part(v, Gfx.cyl(0.3, 0.42, 0.95, 12), 0x8a4ad0, 0, 0.5, 0)
		Gfx.part(v, Gfx.sph(0.4, 16), 0x9d62e0, 0, 1.28, 0)
		for x in [-0.24, 0.24]:
			Gfx.part(v, Gfx.cone(0.09, 0.42, 8), 0xfff3d6, x, 1.7, 0).rotation.z = -x * 1.3
		for x in [-0.14, 0.14]:
			Gfx.part(v, Gfx.sph(0.07, 8), 0, x, 1.33, 0.34, {"mat": Gfx.glow(Color(3, 2.6, 0.3)), "cast": false})
		Gfx.part(v, Gfx.cyl(0.03, 0.05, 0.8, 6), 0x8a4ad0, 0, 0.5, -0.5).rotation.x = 0.9
		Gfx.part(v, Gfx.cone(0.1, 0.2, 4), 0x8a4ad0, 0, 0.75, -0.82)
		for s in [-1, 1]:
			Gfx.part(v, Gfx.box(0.7, 0.45, 0.04), 0x5a2a90, s * 0.55, 1.0, -0.25).rotation = Vector3(0, s * 0.5, s * 0.3)
	v.scale = Vector3.ONE * (1.1 + 0.1 * level)
	max_hp = 25 + 15 * level
	hp = max_hp
	tag.set_text("niv. %d" % level)

func defeat() -> void:
	if not alive:
		return
	alive = false
	g.visible = false
	resp = 20
	Fx.puff(g.position, "pouf…", 0xcdb8ff)
	G.hud.render_cave()

func hit(d: float) -> void:
	if not alive:
		return
	hp -= d
	bar.show = true
	bar.set_hp(hp / max_hp)
	if hp <= 0:
		defeat()

func update(dt: float) -> void:
	t += dt
	if not alive:
		resp -= dt
		if resp <= 0:
			alive = true
			g.visible = true
			hp = max_hp
			bar.show = false
			g.position = home
			Fx.puff(home, "POUF ! De retour au boulot.", 0xcdb8ff)
			G.hud.render_cave()
		return
	var tg = null
	var bd := 48.0
	for e in G.enemies:
		var dd := U.fdist(home, e.g.position)
		if dd < bd:
			bd = dd
			tg = e
	var dest: Vector3 = tg.g.position if tg != null else home
	var d := U.fdist(dest, g.position)
	if tg != null and d < 1.4:
		U.face(g, tg.g.position)
		cd -= dt
		if cd <= 0:
			cd = 1
			tg.hit(3 + 2.5 * level)
			v.rotation.x = 0.4
			var vv := v
			G.anim(0.25, func(k: float): vv.rotation.x = 0.4 * (1 - k), Callable(), vv)
	elif d > 0.2:
		Nav.move_to(g, dest, 3.3, dt, true)
	else:
		U.face(g, home + G.cave.fwd)
	g.visible = tg != null or U.fdist(g.position, home) > 0.3
	var sp := 9.0 if tg != null else 2.6
	if f == 0:
		var s := sin(t * sp)
		v.scale.y = (1.1 + 0.1 * level) * (1 + s * 0.12)
		v.position.y = maxf(0, s) * 0.15
	else:
		v.position.y = absf(sin(t * sp)) * 0.1
