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
## ivrogne à ramasser (délation d'un habitant, ou ronde du couvre-feu)
var catch = null
var patrol_t := 0.0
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
	Chars.outfit(b, "guerrier", 0x3466b4)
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
		if tg == null:
			moving = _chase(dt)
		elif tg != null:
			if U.fdist(tg.g.position, g.position) > 1.4:
				moving = true
				Nav.move_to(g, tg.g.position, speed, dt, true)
			else:
				U.face(g, tg.g.position)
				cd -= dt
				if cd <= 0:
					cd = 0.9
					tg.hit(dmg)
					Fx.sfx("swing", g.position)
					var b: Node3D = c.b
					b.rotation.x = -0.35
					G.anim(0.2, func(k: float): b.rotation.x = -0.35 * (1 - k), Callable(), b)
	Chars.walk_anim(c, t, moving)

## Libre (ni ordre ni ennemi) : poursuit l'ivrogne signalé ; au couvre-feu, fait aussi sa ronde.
func _chase(dt: float) -> bool:
	if catch != null and not (G.advs.has(catch) and catch.arrestable()):
		catch = null
	if catch == null and G.has_research("couvre"):
		patrol_t -= dt
		if patrol_t <= 0:
			patrol_t = 1.0
			var bd := D.PATROL_R
			for a in G.advs:
				var l := U.fdist(a.g.position, g.position)
				if l < bd and a.arrestable() and not G.guards.any(func(o): return o.catch == a):
					bd = l
					catch = a
	if catch == null:
		return false
	if U.fdist(catch.g.position, g.position) > 1.3:
		Nav.move_to(g, catch.g.position, speed, dt)
		return true
	say_puff(U.pick(["Allez, au poste !", "Couvre-feu, mon gaillard.", "On va dégriser au frais."]))
	catch.arrest()
	catch = null
	return false

func say_puff(text: String) -> void:
	Lbl.float_text(g.position + Vector3(0, 2.6, 0), text, "w")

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
