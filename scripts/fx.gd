class_name Fx
## Petits effets : bouffées, pièces, fumée, étincelles, tirs, sons synthétiques.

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

static func puff(pos: Vector3, text: String = "POUF !", color: int = 0xf6f2ee, n: int = 8) -> void:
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
	sfx("puff")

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

## ----------------------------------------------------------- sons
const RATE := 22050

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
	var d := PackedFloat32Array()
	# pièce : carré 988 Hz puis 1319 Hz, décroissance exponentielle
	var n := int(RATE * 0.23)
	d.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := 988.0 if t < 0.06 else 1319.0
		d[i] = (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.35 * exp(-t * 30)
	sounds["coin"] = _wav(d)
	# bouffée : bruit filtré
	n = int(RATE * 0.2)
	d = PackedFloat32Array()
	d.resize(n)
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1, 1) - lp) * 0.22
		d[i] = lp * 2.2 * (1.0 - float(i) / n)
	sounds["puff"] = _wav(d)
	# construction : triangle 220 -> 110 Hz
	n = int(RATE * 0.3)
	d = PackedFloat32Array()
	d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += 220.0 * pow(0.5, t / 0.25) / RATE
		var tri := 4.0 * absf(fmod(ph, 1.0) - 0.5) - 1.0
		d[i] = tri * 0.6 * exp(-t * 15)
	sounds["build"] = _wav(d)
	# cor : deux notes en dents de scie
	n = int(RATE * 0.9)
	d = PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for nt in [[0.0, 262.0], [0.32, 330.0]]:
			var tt: float = t - nt[0]
			if tt >= 0 and tt < 0.55:
				var env := minf(tt / 0.05, 1.0) * exp(-maxf(0, tt - 0.05) * 9)
				v += (2.0 * fmod(tt * nt[1], 1.0) - 1.0) * 0.3 * env
		d[i] = v
	sounds["horn"] = _wav(d)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6
		owner.add_child(p)
		players.append(p)

static func sfx(kind: String) -> void:
	if not sounds.has(kind) or G.muted:
		return
	for p in players:
		if not p.playing:
			p.stream = sounds[kind]
			p.play()
			return
