class_name Guard
extends RefCounted
## Garde : se déplace sur ordre (clic droit), attaque les ennemis proches.

var name: String
var hp := 75.0
var max_hp := 75.0
var dmg := 9.0
var speed := 3.8
var cd := 0.0
var order = null
var tg = null
var ko := 0.0
var t := 0.0
var c: Dictionary
var g: Node3D
var ring: MeshInstance3D
var bar: Lbl

func _init(p: Vector3, nm: String = "Garde") -> void:
	name = nm
	c = Chars.make_char(0x3466b4)
	g = c.g
	g.position = p
	G.world.add_child(g)
	var b: Node3D = c.b
	Gfx.part(b, Gfx.cone(0.38, 0.5, 14), 0xc8ccd6, 0, 1.55, 0)
	Gfx.part(b, Gfx.cyl(0.35, 0.35, 0.08, 14), 0xc8ccd6, 0, 1.33, 0)
	var sp := Node3D.new()
	sp.position = Vector3(0.42, 0, 0.1)
	b.add_child(sp)
	Gfx.part(sp, Gfx.cyl(0.03, 0.03, 2.0, 6), 0x7a5030, 0, 1.0, 0)
	Gfx.part(sp, Gfx.cone(0.08, 0.3, 6), 0xdfe6f0, 0, 2.1, 0, {"em": 0x8aa0ff, "emi": 0.3})
	var sh := Gfx.part(b, Gfx.cyl(0.32, 0.32, 0.08, 16), 0xd4432c, -0.42, 0.6, 0.12)
	sh.rotation = Vector3(0, 0.3, PI / 2)
	Gfx.part(sh, Gfx.sph(0.08, 8), 0xffd447, 0, 0.05, 0, {"outline": false})
	ring = Gfx.ring(0x5aff7a)
	g.add_child(ring)
	bar = Lbl.hp_bar(g, 2.5)
	bar.show = false
	Fx.puff(p, "Garde prêt !", 0xc8e8ff)

func active() -> bool:
	return ko <= 0

func sel(on: bool) -> void:
	ring.visible = on

func move_order(p: Vector3) -> void:
	if active():
		order = p
		tg = null

func update(dt: float) -> void:
	t += dt
	var moving := false
	if ko > 0:
		ko -= dt
		if ko <= 0:
			var po = G.find_b("poste")
			g.position = po.door() if po != null else U.TOWN_C
			hp = max_hp
			bar.show = false
			g.visible = true
			Fx.puff(g.position, "Pansement posé, je reprends !", 0xc8e8ff)
		return
	if order != null:
		if Nav.move_to(g, order, speed, dt):
			order = null
		else:
			moving = true
	else:
		if tg == null or tg.hp <= 0:
			tg = G.nearest_enemy(g.position, 8)
		if tg != null:
			if U.fdist(tg.g.position, g.position) > 1.4:
				moving = true
				Nav.move_to(g, tg.g.position, speed, dt, true)
			else:
				U.face(g, tg.g.position)
				cd -= dt
				if cd <= 0:
					cd = 0.9
					tg.hit(dmg)
					var b: Node3D = c.b
					b.rotation.x = -0.35
					G.anim(0.2, func(k: float): b.rotation.x = -0.35 * (1 - k), Callable(), b)
	Chars.walk_anim(c, t, moving)

func hit(d: float) -> void:
	if not active():
		return
	hp -= d
	bar.show = true
	bar.set_hp(hp / max_hp)
	if hp <= 0:
		Fx.puff(g.position, "Garde K.O. !")
		ko = 15
		g.visible = false
		order = null
		tg = null
		sel(false)
		G.selected.erase(self)
