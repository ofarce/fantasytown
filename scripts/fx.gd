class_name Fx
## Petits effets : bouffées, pièces, fumée, étincelles, tirs, sons (banques CC0 de sounds/).

static var smokes: Array = []
static var sparks: Array = []
static var sounds := {}
static var players: Array = []

static func puff_mesh() -> Mesh:
	return Gfx.gk("puff", func():
		var m := SphereMesh.new()
		m.radius = 0.32
		m.height = 0.64
		m.radial_segments = 8
		m.rings = 4
		return m)

static func fade_mat(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, a)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

## quiet : sans le son (réapparition des monstres)
static func puff(pos: Vector3, text: String = "POUF !", color: int = 0xf6f2ee, n: int = 8, quiet := false) -> void:
	var root: Node3D = G.world
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = puff_mesh()
		var mt := fade_mat(U.col(color), 1.0)
		m.material_override = mt
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / n
		var p0 := pos + Vector3(0, 0.5, 0)
		m.position = p0
		root.add_child(m)
		var d := Vector3(cos(a) * U.rnd(0.7, 1.2), U.rnd(0.2, 0.9), sin(a) * U.rnd(0.7, 1.2))
		var step := func(k: float):
			m.position = p0 + d * (1 - (1 - k) * (1 - k))
			m.scale = Vector3.ONE * (0.6 + k * 1.8)
			mt.albedo_color.a = 1 - k
		G.anim(U.rnd(0.55, 0.8), step, m.queue_free)
	if text != "":
		Lbl.float_text(pos + Vector3(0, 1.6, 0), text, "w")
	if not quiet:
		sfx("puff", pos)

static func coins(pos: Vector3, n: int) -> void:
	var root: Node3D = G.world
	var mesh := Gfx.cyl(0.22, 0.22, 0.06, 14)
	var mt := Gfx.mat(0xffc531, {"em": 0xffa800, "emi": 0.6, "outline": false})
	for i in mini(n, 5):
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mt
		m.rotation.x = PI / 2
		m.position = pos
		root.add_child(m)
		var v := Vector3(U.rnd(-1.2, 1.2), U.rnd(4, 6), U.rnd(-1.2, 1.2))
		var step := func(k: float):
			var t := k * 0.75
			m.position = Vector3(pos.x + v.x * t, pos.y + v.y * t - 9 * t * t, pos.z + v.z * t)
			m.rotation.z += 0.35
			m.scale = Vector3.ONE * (1 - k * 0.5)
		G.anim(0.75, step, m.queue_free)

static func smoke(pos: Vector3, color: int = 0xd9d4cf, size: float = 1.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = puff_mesh()
	var mt := fade_mat(U.col(color), 0.85)
	m.material_override = mt
	m.position = pos
	m.scale = Vector3.ONE * 0.4 * size
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.world.add_child(m)
	smokes.append({"m": m, "mt": mt, "t": 0.0, "life": U.rnd(2.5, 3.5), "v": Vector3(U.rnd(-0.15, 0.15) + 0.25, U.rnd(0.9, 1.3), U.rnd(-0.15, 0.15) - 0.1), "s": size})

static func step_smoke(dt: float) -> void:
	var i := smokes.size() - 1
	while i >= 0:
		var s: Dictionary = smokes[i]
		s.t += dt
		var k: float = s.t / s.life
		var m: MeshInstance3D = s.m
		m.position += s.v * dt
		m.scale = Vector3.ONE * (0.4 + k * 1.3) * s.s
		s.mt.albedo_color.a = 0.85 * (1 - k)
		if k >= 1:
			m.queue_free()
			smokes.remove_at(i)
		i -= 1

## Éclats d'un outil (pierre, bois, terre, paille) : petits fragments projetés qui retombent.
static func chips(pos: Vector3, color: int, n: int = 5) -> void:
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = Gfx.box(0.07, 0.07, 0.07)
		m.material_override = Gfx.mat(color)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		G.world.add_child(m)
		m.position = pos
		var vel := Vector3(U.rnd(-1.3, 1.3), U.rnd(1.6, 2.8), U.rnd(-1.3, 1.3))
		var spin := Vector3(U.rnd(-12, 12), U.rnd(-12, 12), 0)
		G.anim(0.45, func(k: float):
			var tt := k * 0.45
			m.position = pos + vel * tt + Vector3(0, -6.0 * tt * tt, 0)
			m.rotation = spin * tt
			m.scale = Vector3.ONE * (1.0 - k * k), m.queue_free, m)

static func spark(pos: Vector3, purple: bool = false) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Gfx.sph(0.05, 6)
	m.material_override = Gfx.glow(Color(1.8, 0.7, 3) if purple else Color(3, 1.6, 0.4))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	G.world.add_child(m)
	sparks.append({"m": m, "t": 0.0, "life": U.rnd(0.6, 1.6), "v": Vector3(U.rnd(-0.6, 0.6), U.rnd(0.8, 2.2), U.rnd(-0.6, 0.6))})

static func step_sparks(dt: float) -> void:
	var i := sparks.size() - 1
	while i >= 0:
		var s: Dictionary = sparks[i]
		s.t += dt
		var m: MeshInstance3D = s.m
		m.position += s.v * dt
		s.v.y -= dt * 0.6
		m.scale = Vector3.ONE * maxf(0.01, 1 - s.t / s.life)
		if s.t >= s.life:
			m.queue_free()
			sparks.remove_at(i)
		i -= 1

static func shot(from: Vector3, to: Vector3, color: int = 0xffe9a8) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Gfx.box(0.06, 0.06, 0.7)
	var c := U.col(color)
	m.material_override = Gfx.glow(Color(c.r * 2.2, c.g * 2.2, c.b * 2.2))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.world.add_child(m)
	m.position = from
	if from.distance_to(to) > 0.01:
		m.look_at_from_position(from, to, Vector3.UP)
	G.anim(0.22, func(k: float): m.position = from.lerp(to, k), m.queue_free)

## ----------------------------------------------------------- coups des héros
## Effet d'un coup selon la classe : guerrier = estafilade et étincelles, ranger = flèche,
## magicien = trait violet et éclat, prêtre = cercle doré et lumière sacrée, apprenti = poussière.
## classes de niveau 2 : l'effet de coup d'une classe parente
const HIT_OF := {"arbaletrier": "ranger", "paladin": "clerc", "lamesort": "magicien", "druide": "magicien", "traqueur": "ranger", "necro": "magicien"}

static func class_hit(cls: String, from: Vector3, to: Vector3) -> void:
	match HIT_OF.get(cls, cls):
		"guerrier":
			slash(to)
			for i in 4:
				spark(to + Vector3(U.rnd(-0.15, 0.15), U.rnd(-0.1, 0.2), U.rnd(-0.15, 0.15)))
			sfx("swing", to)
			sfx("hit", to)
		"ranger":
			arrow(from, to)
			sfx("arrow", from)
			G.later(0.25, func(): smoke(to, 0xcbb89a, 0.4))
		"magicien":
			shot(from, to, 0xb070ff)
			sfx("zap", from)
			G.later(0.2, func():
				burst(to, 0xb070ff)
				for i in 4:
					spark(to + Vector3(U.rnd(-0.2, 0.2), U.rnd(-0.1, 0.2), U.rnd(-0.2, 0.2)), true))
		"clerc":
			ring(Vector3(from.x, 0.08, from.z), 0xffd860)
			burst(to, 0xfff0a0, 0.6)
			for i in 3:
				spark(to + Vector3(U.rnd(-0.2, 0.2), U.rnd(0.2, 0.6), U.rnd(-0.2, 0.2)))
			sfx("holy", to)
		_:
			smoke(to - Vector3(0, 0.6, 0), 0xd9cdb8, 0.3)
			sfx("swing", to)

## Estafilade lumineuse en travers du point d'impact (s'efface en 0,3 s).
static func slash(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Gfx.box(1.2, 0.08, 0.08)
	m.material_override = Gfx.glow(Color(3, 2.6, 2))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.world.add_child(m)
	m.position = pos
	m.rotation = Vector3(U.rnd(-0.4, 0.4), U.rnd(0, TAU), U.pick([-0.7, 0.7]))
	G.anim(0.3, func(k: float): m.scale = Vector3(0.5 + minf(1.0, k * 3) * 0.6, 1 - k * 0.8, 1 - k * 0.8), m.queue_free)

## Flèche (fût, pointe, empennage) qui file en cloche vers la cible.
static func arrow(from: Vector3, to: Vector3) -> void:
	var m := Node3D.new()
	var shaft := MeshInstance3D.new()
	shaft.mesh = Gfx.box(0.05, 0.05, 0.7)
	shaft.material_override = Gfx.mat(0x8a5a2a, {"outline": false})
	m.add_child(shaft)
	var tip := MeshInstance3D.new()
	tip.mesh = Gfx.box(0.07, 0.07, 0.1)
	tip.material_override = Gfx.mat(0xc8c8d0, {"outline": false})
	tip.position.z = -0.32
	m.add_child(tip)
	var fl := MeshInstance3D.new()
	fl.mesh = Gfx.box(0.12, 0.02, 0.12)
	fl.material_override = Gfx.mat(0xe8e0d0, {"outline": false})
	fl.position.z = 0.26
	m.add_child(fl)
	for n in [shaft, tip, fl]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.world.add_child(m)
	var arc := func(k: float) -> Vector3: return from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.25, 0)
	m.position = from
	G.anim(0.25, func(k: float):
		var p: Vector3 = arc.call(k)
		var q: Vector3 = arc.call(minf(1.0, k + 0.05))
		m.position = p
		if p.distance_to(q) > 0.001:
			m.look_at(q, Vector3.UP), m.queue_free)

## Boule de lumière qui gonfle et s'efface.
static func burst(pos: Vector3, color: int, size: float = 1.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Gfx.sph(0.3, 10)
	var c := U.col(color)
	var mt := Gfx.flat_mat(Color(c.r * 1.6, c.g * 1.6, c.b * 1.6), 0.8)
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	G.world.add_child(m)
	G.anim(0.45, func(k: float):
		m.scale = Vector3.ONE * size * (0.5 + k * 1.6)
		mt.albedo_color.a = 0.8 * (1 - k), m.queue_free)

## Cercle au sol qui s'élargit (aura du prêtre).
static func ring(pos: Vector3, color: int) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Gfx.gk("fxring", func():
		var t := TorusMesh.new()
		t.inner_radius = 0.4
		t.outer_radius = 0.5
		t.rings = 24
		t.ring_segments = 4
		return t)
	var c := U.col(color)
	var mt := Gfx.flat_mat(Color(c.r * 1.5, c.g * 1.5, c.b * 1.5), 0.9)
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	G.world.add_child(m)
	G.anim(0.7, func(k: float):
		m.scale = Vector3(0.8 + k * 2.0, 1, 0.8 + k * 2.0)
		mt.albedo_color.a = 0.9 * (1 - k), m.queue_free)

## ----------------------------------------------------------- sons
## Banques CC0 du dossier sounds/ (crédits : sounds/CREDITS.md).
## Nom du son -> fichiers (variantes tirées au hasard), volume en dB,
## écart minimal entre deux lectures (s), variation de hauteur (±).
const SFX := {
	"coin": {"f": ["coin_1.wav", "coin_2.ogg"], "db": -10, "gap": 0.12, "pv": 0.1},
	"sell": {"f": ["sell_1.ogg"], "db": -4, "gap": 0.2, "pv": 0.05},
	"build": {"f": ["build_1.ogg", "build_2.ogg", "build_3.ogg", "build_4.ogg"], "db": -6, "gap": 0.08, "pv": 0.12},
	"road": {"f": ["road_1.ogg", "road_2.ogg", "road_3.ogg"], "db": -4, "gap": 0.05, "pv": 0.15},
	"research": {"f": ["research_1.ogg", "research_2.ogg"], "db": -2, "gap": 0.3, "pv": 0.05},
	"fanfare": {"f": ["fanfare_1.ogg", "fanfare_2.ogg"], "db": -6, "gap": 1.0, "pv": 0.0},
	"gong": {"f": ["gong_1.ogg", "gong_2.ogg"], "db": -6, "gap": 1.0, "pv": 0.05},
	"swing": {"f": ["swing_1.wav", "swing_2.wav", "swing_3.wav"], "db": -12, "gap": 0.07, "pv": 0.15},
	"arrow": {"f": ["swing_3.wav"], "db": -14, "gap": 0.1, "pv": 0.1, "p": 1.5},
	"tap": {"f": ["build_1.ogg", "build_2.ogg", "build_3.ogg", "build_4.ogg"], "db": -17, "gap": 0.18, "pv": 0.2, "p": 1.15},
	"hit": {"f": ["hit_1.ogg", "hit_2.ogg"], "db": -10, "gap": 0.15, "pv": 0.1},
	"crash": {"f": ["crash_1.ogg"], "db": -2, "gap": 0.3, "pv": 0.08},
	"monster": {"f": ["monster_1.wav", "monster_2.wav", "monster_3.wav", "monster_12.wav", "monster_15.wav"], "db": -12, "gap": 0.6, "pv": 0.12},
	"enemy_ko": {"f": ["enemy_ko_1.wav", "enemy_ko_2.wav", "enemy_ko_3.wav"], "db": -8, "gap": 0.3, "pv": 0.12},
	"drink": {"f": ["drink_1.ogg", "drink_2.ogg", "drink_3.ogg"], "db": -14, "gap": 0.25, "pv": 0.1},
	"burp": {"f": ["burp_1.wav"], "db": -10, "gap": 4.0, "pv": 0.15},
	"shame": {"f": ["shame_1.wav", "shame_2.wav"], "db": -6, "gap": 0.4, "pv": 0.1},
	"click": {"f": ["click_1.wav"], "db": -10, "gap": 0.05, "pv": 0.05},
	"magic": {"f": ["magic_1.wav"], "db": -4, "gap": 0.5, "pv": 0.0},
	"zap": {"f": ["magic_1.wav"], "db": -17, "gap": 0.25, "pv": 0.2, "p": 1.8},
	"holy": {"f": ["magic_1.wav"], "db": -17, "gap": 0.3, "pv": 0.1, "p": 1.3},
}
const MUSIC := "res://sounds/music_taverne.wav"
const MUSIC_DB := -16.0
const RATE := 22050

static var last := {}
static var music: AudioStreamPlayer

static func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(data.size() * 2)
	for i in data.size():
		b.encode_s16(i * 2, int(clampf(data[i], -1, 1) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	return w

static func init_sounds(owner: Node) -> void:
	for k in SFX:
		var v: Array = []
		for f in SFX[k].f:
			var s = load("res://sounds/" + f)
			if s != null:
				v.append(s)
		sounds[k] = v
	# bouffée : bruit filtré (synthétique, aucune banque ne fait mieux)
	var n := int(RATE * 0.2)
	var d := PackedFloat32Array()
	d.resize(n)
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1, 1) - lp) * 0.22
		d[i] = lp * 2.2 * (1.0 - float(i) / n)
	sounds["puff"] = [_wav(d)]
	for i in 12:
		var p := AudioStreamPlayer.new()
		owner.add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.stream = load(MUSIC)
	music.volume_db = MUSIC_DB
	music.finished.connect(func(): if not G.muted: music.play())
	owner.add_child(music)

## Musique de taverne en boucle, coupée avec le son (touche M).
static func set_music(on: bool) -> void:
	if music == null or music.stream == null:
		return
	if on and not music.playing:
		music.play()
	elif not on:
		music.stop()

## Atténuation (dB) d'un son placé en `pos` : plus il est loin de l'écran ou plus
## la caméra est éloignée, plus il est faible.
static func _space(pos: Vector3) -> float:
	var cam: Camera3D = G.camera
	if cam == null or not is_instance_valid(cam):
		return 0.0
	if cam.is_position_behind(pos):
		return -60.0
	var vs := cam.get_viewport().get_visible_rect().size
	var sp := cam.unproject_position(pos)
	var ox := maxf(0.0, absf(sp.x - vs.x * 0.5) - vs.x * 0.5) / vs.x
	var oy := maxf(0.0, absf(sp.y - vs.y * 0.5) - vs.y * 0.5) / vs.y
	var span := cam.size
	if cam.projection == Camera3D.PROJECTION_PERSPECTIVE:
		span = 2.0 * tan(deg_to_rad(cam.fov) * 0.5) * cam.global_position.distance_to(pos)
	return -Vector2(ox, oy).length() * 36.0 - maxf(0.0, span - 30.0) * 0.18

## Joue un son. `pos` (facultatif) le place dans le monde : il s'atténue hors écran.
static func sfx(kind: String, pos = null) -> void:
	if G.muted or not sounds.has(kind) or (sounds[kind] as Array).is_empty():
		return
	var conf: Dictionary = SFX.get(kind, {})
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last.get(kind, -10.0)) < float(conf.get("gap", 0.05)):
		return
	var vol: float = conf.get("db", -6.0)
	if pos is Vector3:
		vol += _space(pos)
		if vol < -36.0:
			return
	for p: AudioStreamPlayer in players:
		if not p.playing:
			last[kind] = now
			p.stream = U.pick(sounds[kind])
			var pv: float = conf.get("pv", 0.0)
			p.pitch_scale = float(conf.get("p", 1.0)) * (1.0 + randf_range(-pv, pv))
			p.volume_db = vol
			p.play()
			return
