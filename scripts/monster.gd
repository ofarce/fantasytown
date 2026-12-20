class_name Monster
extends RefCounted
## Monstre du donjon : réapparaît, défend la ville quand des ennemis approchent.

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

func _init(fl: int, lv: int, nm: String, hm: Vector3, bare: bool = false) -> void:
	f = fl
	level = lv
	if bare:
		g = Node3D.new()
		rebuild()
		g.remove_child(v)
		g.free()
		return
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

## Modèle seul du monstre d'un niveau, hors du monde (portraits de l'interface).
static func figure(fl: int) -> Node3D:
	return Monster.new(fl, 1, "", Vector3.ZERO, true).v

func rebuild() -> void:
	if v != null:
		v.queue_free()
	v = Node3D.new()
	g.add_child(v)
	var mon: String = D.FLOORS[f].mon
	if mon == "rat":
		_rat()
	elif mon == "chauve":
		_bat()
	elif mon == "squelette":
		_skeleton()
	elif mon == "slime":
		Gfx.part(v, Gfx.sph(0.6, 20), 0x6fd44a, 0, 0.5, 0).scale = Vector3(1, 0.8, 1)
		Gfx.part(v, Gfx.sph(0.32, 14), 0x9af07a, 0.15, 0.75, 0.2, {"outline": false, "cast": false}).scale = Vector3(1, 0.5, 0.6)
		for x in [-0.2, 0.2]:
			Gfx.part(v, Gfx.sph(0.13, 10), 0xffffff, x, 0.7, 0.45)
			Gfx.part(v, Gfx.sph(0.065, 8), 0x111111, x, 0.7, 0.57, {"outline": false, "cast": false})
	elif mon == "ogre":
		Gfx.part(v, Gfx.cyl(0.5, 0.65, 1.15, 14), 0xe8843a, 0, 0.62, 0)
		Gfx.part(v, Gfx.sph(0.38, 14), 0xf0a060, 0, 1.45, 0)
		for x in [-0.13, 0.13]:
			Gfx.part(v, Gfx.sph(0.07, 8), 0x111111, x, 1.5, 0.33, {"outline": false, "cast": false})
		Gfx.part(v, Gfx.box(0.08, 0.1, 0.08), 0xffffff, -0.1, 1.32, 0.34, {"outline": false})
		Gfx.part(v, Gfx.box(0.08, 0.1, 0.08), 0xffffff, 0.1, 1.32, 0.34, {"outline": false})
		Gfx.part(v, Gfx.cyl(0.1, 0.2, 1.1, 8), 0x7a5030, 0.75, 0.8, 0.2).rotation.z = -0.3
		Gfx.part(v, Gfx.sph(0.16, 10), 0xe8843a, -0.68, 0.7, 0.1)
		Gfx.part(v, Gfx.sph(0.16, 10), 0xe8843a, 0.68, 0.7, 0.1)
	elif mon == "poisson":
		_fish()
	elif mon == "golem":
		_golem()
	elif mon == "grimoire":
		_grimoire()
	elif mon == "dragonnet":
		_dragonet()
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
	if Style.painted():
		_rich()
	v.scale = Vector3.ONE * minf(1.9, 1.1 + 0.1 * level)
	max_hp = 25 + 15 * level
	hp = max_hp
	if tag != null:
		tag.set_text("niv. %d" % level)

## Royaume des rats : gros rat dodu, dents en avant.
func _rat() -> void:
	var no := {"outline": false, "cast": false}
	Gfx.part(v, Gfx.sph(0.42, 14), 0x8a7a70, 0, 0.42, -0.1).scale = Vector3(0.95, 0.9, 1.25)
	Gfx.part(v, Gfx.sph(0.28, 12), 0x9a8a80, 0, 0.62, 0.42).scale = Vector3(0.9, 0.9, 1.2)
	Gfx.part(v, Gfx.sph(0.07, 8), 0xff8a9a, 0, 0.6, 0.77, no)
	for x in [-1.0, 1.0]:
		Gfx.part(v, Gfx.sph(0.16, 10), 0xd89a98, x * 0.22, 0.88, 0.32).scale = Vector3(1, 1, 0.4)
		Gfx.part(v, Gfx.sph(0.055, 8), 0x141014, x * 0.13, 0.72, 0.68, no)
		Gfx.part(v, Gfx.box(0.05, 0.12, 0.03), 0xfff8e8, x * 0.03, 0.44, 0.72, no)
		Gfx.part(v, Gfx.sph(0.1, 8), 0xd89a98, x * 0.24, 0.08, 0.28)
		Gfx.part(v, Gfx.sph(0.12, 8), 0xd89a98, x * 0.28, 0.08, -0.35)
	Gfx.part(v, Gfx.cyl(0.02, 0.06, 0.9, 6), 0xd89a98, 0, 0.3, -0.95).rotation.x = -1.3

## Nécropole : squelette en casque, os à la main.
func _skeleton() -> void:
	var bone := 0xf0e8d4
	var no := {"outline": false, "cast": false}
	for x in [-1.0, 1.0]:
		Gfx.part(v, Gfx.cyl(0.05, 0.06, 0.5, 6), bone, x * 0.15, 0.25, 0)
		Gfx.part(v, Gfx.box(0.14, 0.08, 0.24), bone, x * 0.15, 0.04, 0.05)
		Gfx.part(v, Gfx.cyl(0.045, 0.05, 0.5, 6), bone, x * 0.36, 0.82, 0.08).rotation = Vector3(-0.5, 0, x * 0.35)
		Gfx.part(v, Gfx.sph(0.08, 8), 0, x * 0.12, 1.36, 0.25, {"mat": Gfx.glow(Color(0.5, 2.6, 2.0)), "cast": false})
	Gfx.part(v, Gfx.box(0.36, 0.14, 0.2), bone, 0, 0.54, 0)
	Gfx.part(v, Gfx.cyl(0.05, 0.05, 0.5, 6), bone, 0, 0.8, 0)
	for i in 3:
		Gfx.part(v, Gfx.box(0.5 - i * 0.06, 0.06, 0.26), bone, 0, 1.0 - i * 0.13, 0.02)
	Gfx.part(v, Gfx.sph(0.3, 14), bone, 0, 1.36, 0)
	Gfx.part(v, Gfx.box(0.28, 0.12, 0.2), bone, 0, 1.12, 0.12)
	for x in [-0.08, 0.0, 0.08]:
		Gfx.part(v, Gfx.box(0.02, 0.1, 0.02), 0x3a2a20, x, 1.14, 0.23, no)
	Gfx.part(v, Gfx.hemi(0.33, 14), 0x7a828e, 0, 1.44, -0.02)
	Gfx.part(v, Gfx.cyl(0.05, 0.05, 0.8, 6), bone, 0.5, 0.75, 0.3).rotation.x = 0.7

## Repaire : chauve-souris ventrue, ailes déployées, l'air profondément incompris.
func _bat() -> void:
	var no := {"outline": false, "cast": false}
	Gfx.part(v, Gfx.sph(0.36, 14), 0x5a4468, 0, 1.0, 0).scale = Vector3(1, 1.1, 0.95)
	Gfx.part(v, Gfx.sph(0.24, 12), 0x8a7098, 0, 0.92, 0.2).scale = Vector3(1, 1.1, 0.6)
	for x in [-1.0, 1.0]:
		Gfx.part(v, Gfx.cone(0.13, 0.4, 6), 0x5a4468, x * 0.2, 1.48, 0).rotation.z = -x * 0.25
		Gfx.part(v, Gfx.sph(0.1, 10), 0xffffff, x * 0.13, 1.16, 0.28, no)
		Gfx.part(v, Gfx.sph(0.05, 8), 0x111111, x * 0.12, 1.15, 0.37, no)
		Gfx.part(v, Gfx.cone(0.035, 0.13, 5), 0xffffff, x * 0.07, 0.95, 0.35, no).rotation.x = PI
		Gfx.part(v, Gfx.sph(0.07, 8), 0x3a2a48, x * 0.14, 0.62, 0.05)
		var w := Node3D.new()
		w.position = Vector3(x * 0.28, 1.1, -0.05)
		w.rotation = Vector3(0, x * 0.3, x * 0.2)
		v.add_child(w)
		Gfx.part(w, Gfx.cyl(0.03, 0.045, 1.0, 6), 0x3a2a48, x * 0.48, 0.14, 0).rotation.z = x * -1.35
		for q in 3:
			Gfx.part(w, Gfx.box(0.32, 0.6 - q * 0.13, 0.03), 0x7a3a5a, x * (0.18 + q * 0.3), -0.14 + q * 0.1, 0)

## Détails des styles peints : gelée luisante, ogre à massue cloutée, démon ailé.
func _rich() -> void:
	var P := Gfx.part
	var no := {"outline": false, "cast": false}
	var mon: String = D.FLOORS[f].mon
	if mon == "slime":
		P.call(v, Gfx.cyl(0.78, 0.86, 0.06, 18), 0x4fae34, 0, 0.04, 0)
		for i in 5:
			var a := i * 1.26 + 0.3
			P.call(v, Gfx.sph(0.16, 10), 0x6fd44a, cos(a) * 0.66, 0.1, sin(a) * 0.66).scale = Vector3(1, 0.6, 1)
		for q in [[-0.2, 0.5, -0.1, 0.1], [0.22, 0.38, -0.2, 0.07], [-0.05, 0.3, 0.3, 0.06], [0.3, 0.6, 0.05, 0.05]]:
			P.call(v, Gfx.sph(q[3], 8), 0xc8ffa8, q[0], q[1], q[2], no)
		P.call(v, Gfx.sph(0.12, 10), 0x1a3a12, 0, 0.48, 0.55, no).scale = Vector3(1.5, 0.7, 0.5)
		P.call(v, Gfx.box(0.06, 0.07, 0.03), 0xffffff, -0.05, 0.52, 0.6, no)
		for x in [-0.3, 0.3]:
			P.call(v, Gfx.sph(0.07, 6), 0xff8a9a, x, 0.52, 0.5, no).scale = Vector3(1, 0.6, 0.5)
		P.call(v, Gfx.cone(0.14, 0.3, 8), 0x6fd44a, 0.06, 1.0, 0).rotation.z = -0.4
		for x in [-0.2, 0.2]:
			P.call(v, Gfx.box(0.2, 0.04, 0.05), 0x2a6a1a, x, 0.87, 0.47, no).rotation.z = x * 1.6
	elif mon == "ogre":
		P.call(v, Gfx.sph(0.46, 14), 0xf6c08a, 0, 0.62, 0.22).scale = Vector3(1, 1.1, 0.7)
		P.call(v, Gfx.cyl(0.67, 0.7, 0.3, 14), 0x6a4426, 0, 0.2, 0, {"tex": "wood"})
		P.call(v, Gfx.cyl(0.66, 0.66, 0.1, 14), 0x3a2414, 0, 0.36, 0)
		P.call(v, Gfx.sph(0.11, 8), 0xe8e0c8, 0, 0.36, 0.64)
		for sx in [-1.0, 1.0]:
			P.call(v, Gfx.sph(0.26, 10), 0xd87430, sx * 0.56, 1.08, 0.0)
			var arm := P.call(v, Gfx.cyl(0.14, 0.17, 0.5, 8), 0xe8843a, sx * 0.64, 0.86, 0.05)
			arm.rotation.z = sx * 0.2
			P.call(v, Gfx.box(0.3, 0.16, 0.42), 0xc86a2a, sx * 0.28, 0.08, 0.1)
			P.call(v, Gfx.sph(0.1, 8), 0xf0a060, sx * 0.38, 1.46, 0.0).scale = Vector3(0.6, 1.2, 1)
			P.call(v, Gfx.cone(0.05, 0.16, 6), 0xfff3d6, sx * 0.16, 1.3, 0.33, no)
		P.call(v, Gfx.box(0.5, 0.08, 0.1), 0xa85a20, 0, 1.6, 0.3).rotation.x = 0.2
		P.call(v, Gfx.cone(0.1, 0.3, 8), 0xfff3d6, 0, 1.92, 0.05)
		P.call(v, Gfx.sph(0.1, 8), 0xd87430, 0, 1.42, 0.38)
		for i in 6:
			var a := i * 1.05
			P.call(v, Gfx.cone(0.05, 0.16, 5), 0xc8ccd6, 0.9 + cos(a) * 0.17, 1.2, 0.2 + sin(a) * 0.17, {"outline": false}).rotation = Vector3(sin(a) * 1.4, 0, -cos(a) * 1.4 - 0.3)
	elif mon == "demon":
		P.call(v, Gfx.sph(0.3, 12), 0xb890f0, 0, 0.62, 0.2).scale = Vector3(1, 1.2, 0.6)
		for sx in [-1.0, 1.0]:
			P.call(v, Gfx.sph(0.16, 10), 0x7a3ac0, sx * 0.36, 0.92, 0.0)
			var arm := P.call(v, Gfx.cyl(0.07, 0.09, 0.55, 8), 0x8a4ad0, sx * 0.46, 0.66, 0.1)
			arm.rotation = Vector3(-0.4, 0, sx * 0.3)
			for k in 3:
				P.call(v, Gfx.cone(0.03, 0.14, 4), 0xfff3d6, sx * 0.52 + (k - 1) * 0.05, 0.36, 0.24, no).rotation.x = PI
			P.call(v, Gfx.cyl(0.1, 0.13, 0.12, 8), 0x2a1a3a, sx * 0.17, 0.06, 0.02)
			# ailes : doigts et membrane
			var w := Node3D.new()
			w.position = Vector3(sx * 0.3, 1.1, -0.3)
			w.rotation = Vector3(0, sx * 0.6, sx * 0.25)
			v.add_child(w)
			for k in 3:
				var fg := P.call(w, Gfx.cyl(0.025, 0.04, 1.0 - k * 0.15, 5), 0x3a1a6a, sx * (0.45 - k * 0.05), 0.2 - k * 0.3, 0)
				fg.rotation.z = sx * (-1.1 - k * 0.35)
			P.call(w, Gfx.box(0.95, 0.75, 0.03), 0x6a34a8, sx * 0.5, -0.05, -0.01).rotation.z = sx * -0.25
			P.call(v, Gfx.cone(0.03, 0.12, 4), 0xffffff, sx * 0.08, 1.12, 0.36, no).rotation.x = PI
		P.call(v, Gfx.box(0.3, 0.05, 0.06), 0x1a0a2a, 0, 1.17, 0.36, no)
		P.call(v, Gfx.box(0.42, 0.05, 0.08), 0x5a2a90, 0, 1.46, 0.32, no).rotation.x = 0.3
		for k in 3:
			P.call(v, Gfx.cone(0.05, 0.14, 4), 0x5a2a90, 0, 1.6 - k * 0.2, -0.36 - k * 0.03, {"outline": false}).rotation.x = -1.0

func defeat() -> void:
	if not alive:
		return
	alive = false
	g.visible = false
	resp = 20
	Fx.puff(g.position, "pouf…", 0xcdb8ff, 8, true)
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
			Fx.puff(home, "POUF ! De retour au boulot.", 0xcdb8ff, 8, true)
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
	if tg != null and d < 1.4 + tg.body:
		U.face(g, tg.g.position)
		cd -= dt
		if cd <= 0:
			cd = 1
			tg.hit(3 + 2.5 * level)
			Fx.sfx("monster", g.position)
			v.rotation.x = 0.4
			var vv := v
			G.anim(0.25, func(k: float): vv.rotation.x = 0.4 * (1 - k), Callable(), vv)
	elif d > 0.2:
		Nav.move_to(g, dest, 3.3, dt, true)
	else:
		U.face(g, home + G.cave.fwd)
	g.visible = tg != null or U.fdist(g.position, home) > 0.3
	var sp := 9.0 if tg != null else 2.6
	if D.FLOORS[f].mon == "slime":
		var s := sin(t * sp)
		v.scale.y = minf(1.9, 1.1 + 0.1 * level) * (1 + s * 0.12)
		v.position.y = maxf(0, s) * 0.15
	else:
		v.position.y = absf(sin(t * sp)) * 0.1

## Lac noir : homme-poisson debout, nageoires et trident.
func _fish() -> void:
	var no := {"outline": false, "cast": false}
	Gfx.part(v, Gfx.sph(0.42, 14), 0x3a8a9a, 0, 0.75, 0).scale = Vector3(0.9, 1.4, 0.8)
	Gfx.part(v, Gfx.sph(0.3, 12), 0xa8d8c8, 0, 0.7, 0.22).scale = Vector3(0.8, 1.2, 0.5)
	Gfx.part(v, Gfx.cone(0.3, 0.5, 4), 0x2a6a8a, 0, 1.45, -0.1).rotation.x = -0.3
	for x in [-1.0, 1.0]:
		Gfx.part(v, Gfx.sph(0.11, 10), 0xfff8e0, x * 0.17, 1.12, 0.3, no)
		Gfx.part(v, Gfx.sph(0.055, 8), 0x101418, x * 0.17, 1.12, 0.4, no)
		Gfx.part(v, Gfx.box(0.04, 0.4, 0.3), 0x2a6a8a, x * 0.42, 0.85, -0.05).rotation.z = x * 0.5
		Gfx.part(v, Gfx.box(0.2, 0.08, 0.34), 0x2a6a8a, x * 0.16, 0.04, 0.08)
	Gfx.part(v, Gfx.box(0.3, 0.05, 0.05), 0x1a3a4a, 0, 0.92, 0.42, no)
	Gfx.part(v, Gfx.cyl(0.03, 0.03, 1.6, 6), 0xb0b0b8, 0.55, 0.85, 0.2)
	for k in [-0.12, 0.0, 0.12]:
		Gfx.part(v, Gfx.cone(0.03, 0.22, 5), 0xd0d0d8, 0.55 + k, 1.72, 0.2)

## Forge des golems : bloc de pierre trapu, runes bleues.
func _golem() -> void:
	Gfx.part(v, Gfx.box(0.8, 0.75, 0.55), 0x8a8478, 0, 0.75, 0)
	Gfx.part(v, Gfx.box(0.46, 0.4, 0.42), 0x9a948a, 0, 1.33, 0.02)
	for x in [-1.0, 1.0]:
		Gfx.part(v, Gfx.box(0.26, 0.38, 0.28), 0x7a7468, x * 0.24, 0.19, 0)
		Gfx.part(v, Gfx.box(0.26, 0.7, 0.3), 0x7a7468, x * 0.56, 0.72, 0.05).rotation.z = x * 0.15
		Gfx.part(v, Gfx.box(0.07, 0.07, 0.04), 0, x * 0.1, 1.36, 0.24, {"mat": Gfx.glow(Color(0.4, 2.0, 3.0)), "cast": false})
	Gfx.part(v, Gfx.box(0.3, 0.06, 0.03), 0, 0, 0.85, 0.29, {"mat": Gfx.glow(Color(0.4, 2.0, 3.0)), "cast": false})
	Gfx.part(v, Gfx.box(0.06, 0.3, 0.03), 0, 0, 0.85, 0.29, {"mat": Gfx.glow(Color(0.4, 2.0, 3.0)), "cast": false})

## Bibliothèque interdite : grimoire volant qui claque des pages, dents en marge.
func _grimoire() -> void:
	var no := {"outline": false, "cast": false}
	var y := 0.9
	for x in [-1.0, 1.0]:
		var c := Gfx.part(v, Gfx.box(0.5, 0.06, 0.7), 0x6a2a4a, x * 0.26, y, 0)
		c.rotation.z = x * 0.35
		Gfx.part(v, Gfx.box(0.44, 0.1, 0.64), 0xf6ebcd, x * 0.24, y + 0.06, 0, no).rotation.z = x * 0.35
		for k in 3:
			Gfx.part(v, Gfx.cone(0.04, 0.12, 4), 0xffffff, x * 0.1, y + 0.13, -0.2 + k * 0.2, no).rotation.z = x * -0.5
		Gfx.part(v, Gfx.sph(0.08, 8), 0, x * 0.2, y + 0.18, 0.28, {"mat": Gfx.glow(Color(3.0, 0.6, 2.4)), "cast": false})
	Gfx.part(v, Gfx.cyl(0.05, 0.05, 0.72, 6), 0x4a1a3a, 0, y - 0.02, 0).rotation.x = PI / 2
	Gfx.part(v, Gfx.sph(0.3, 10), 0x6a2a8a, 0, 0.15, 0, {"op": 0.35}).scale = Vector3(1.2, 0.2, 1.2)

## Antre du dragon : dragonnet rouge, ailes et cornes.
func _dragonet() -> void:
	var no := {"outline": false, "cast": false}
	var c := 0xc8442a
	Gfx.part(v, Gfx.sph(0.42, 14), c, 0, 0.6, 0).scale = Vector3(0.9, 0.9, 1.2)
	Gfx.part(v, Gfx.sph(0.3, 12), 0xf0c060, 0, 0.55, 0.22).scale = Vector3(0.8, 0.9, 0.6)
	Gfx.part(v, Gfx.sph(0.28, 12), c, 0, 1.15, 0.3).scale = Vector3(1, 0.9, 1.2)
	Gfx.part(v, Gfx.box(0.3, 0.16, 0.3), c, 0, 1.05, 0.58)
	Gfx.part(v, Gfx.cyl(0.04, 0.16, 0.8, 6), c, 0, 0.45, -0.7).rotation.x = -1.1
	for x in [-1.0, 1.0]:
		Gfx.part(v, Gfx.cone(0.06, 0.3, 6), 0xfff3d6, x * 0.14, 1.42, 0.22).rotation.x = -0.5
		Gfx.part(v, Gfx.sph(0.07, 8), 0, x * 0.13, 1.2, 0.54, {"mat": Gfx.glow(Color(3, 2.4, 0.3)), "cast": false})
		Gfx.part(v, Gfx.box(0.7, 0.04, 0.5), 0xe0603a, x * 0.6, 1.0, -0.15).rotation = Vector3(0, x * 0.3, x * 0.5)
		Gfx.part(v, Gfx.sph(0.12, 8), c, x * 0.22, 0.12, 0.1)
	Gfx.part(v, Gfx.sph(0.05, 6), 0x3a1a10, 0, 1.05, 0.74, no)
