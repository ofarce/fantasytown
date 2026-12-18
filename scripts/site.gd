class_name Site
## Chantier d'un bâtiment : terre battue sous l'emprise, échafaudage, montée pièce par pièce
## (de bas en haut, toit en dernier), et légères variations d'un exemplaire à l'autre.

## Bâtiments qui gardent leur orientation et leur gabarit (alignés sur leurs voisins ou symétriques).
const FIXED := ["muraille", "porte", "arene"]
const BEAM := 0x6b4426
const PLANK := 0xb08850

static var _pad_mats := {}
static var _tints := {}

## ----------------------------------------------------------------- variations
## Hauteur un peu différente et teinte légèrement plus chaude ou plus froide (4 variantes, pour garder peu de matériaux).
static func vary(b) -> void:
	if FIXED.has(b.id):
		return
	var g: Node3D = b.g
	g.scale.y *= U.rnd(0.93, 1.08)
	var v := randi() % 5
	if v == 0:
		return  # l'original
	_tint(g, v)

static func _tint(n: Node, v: int) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			c.material_override = _tinted(c.material_override, v)
		_tint(c, v)

static func _tinted(m: StandardMaterial3D, v: int) -> StandardMaterial3D:
	if m.emission_enabled or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return m
	var k := "%d|%d" % [m.get_instance_id(), v]
	if _tints.has(k):
		return _tints[k]
	var t := m.duplicate() as StandardMaterial3D
	var c := t.albedo_color
	match v:
		1: c = Color(c.r * 1.06, c.g * 1.03, c.b * 0.97)   # plus chaud, plus clair
		2: c = Color(c.r * 0.94, c.g * 0.95, c.b * 0.97)   # patiné
		3: c = Color(c.r * 0.98, c.g * 1.0, c.b * 1.05)    # plus froid
		4: c = Color(c.r * 1.03, c.g * 0.99, c.b * 0.93)   # doré
	t.albedo_color = c
	_tints[k] = t
	return t

## ----------------------------------------------------------------- terre battue
## Plaque de terre aux bords irréguliers sous l'emprise ; `grow` (0 → 1) la fait s'étendre.
static func pad(p: Vector3, half: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var s := half * 2 + 3.0
	pm.size = Vector2(s, s)
	m.mesh = pm
	m.material_override = _pad_mat()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(p.x, 0.05, p.z)
	m.set_instance_shader_parameter("half_w", float(half))
	m.set_instance_shader_parameter("grow", 0.0)
	G.world.add_child(m)
	return m

static func _pad_mat() -> ShaderMaterial:
	if _pad_mats.has("m"):
		return _pad_mats.m
	var sh := Shader.new()
	sh.code = PAD_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("dirt_t", Tex.get_tex("dirt", Style.pv("tex", 1.0) if Style.painted() else 1.0, 128))
	sm.set_shader_parameter("noise_t", Tex.get_tex("noise", 1.0, 128))
	sm.set_shader_parameter("dirt_col", Color(Style.pv("dirt", "#a07a4c")) if Style.painted() else Color("#a8834f"))
	_pad_mats.m = sm
	return sm

const PAD_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D dirt_t : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 dirt_col : source_color;
instance uniform float half_w = 2.0;
instance uniform float grow = 1.0;
varying vec3 wp;
varying vec2 lp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX.xz;
}
void fragment() {
	vec2 p = wp.xz;
	float n = texture(noise_t, p * 0.23 + vec2(0.31, 0.77)).r;
	float n2 = texture(noise_t, p * 0.083 + vec2(0.37, 0.11)).r;
	vec2 q = abs(lp) - vec2(half_w - 0.4);
	float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.4;
	// bord grignoté par l'herbe : déborde de 0 à 1,3 unité selon le bruit
	float edge = mix(-half_w, 0.15 + n * 1.15, grow);
	if (sd > edge) discard;
	vec3 d = dirt_col * texture(dirt_t, p * 0.16).r * 1.12 * mix(0.86, 1.08, n2);
	// terre plus sombre et tassée près des murs, plus claire et poussiéreuse au bord
	d *= mix(0.86, 1.06, smoothstep(-0.6, edge, sd));
	ALBEDO = d;
}
"""

## ----------------------------------------------------------------- chantier
## Démarre la construction : les pièces du modèle apparaissent de bas en haut, dans un échafaudage.
## Chargement d'une sauvegarde : les bâtiments sortent achevés, sans chantier.
static var instant := false

static func build(b) -> void:
	var g: Node3D = b.g
	if instant:
		b.build_k = 1.0
		if is_instance_valid(b.pad):
			b.pad.set_instance_shader_parameter("grow", 1.0)
		Bake.bake(b)
		return
	var quick: bool = D.WALLISH.has(b.id) or D.DECOR.has(b.id)
	var dur: float = 0.9 if quick else 2.2 + b.half * 1.1
	var inv := g.global_transform.affine_inverse()
	var parts := []
	var lights := []
	var lo := 99.0
	var hi := 0.0
	for c in g.get_children():
		if c == b.sel_ring:
			continue
		if c is Light3D:
			if c.visible:
				lights.append(c)
				c.visible = false
			continue
		if not (c is Node3D):
			continue
		var r := Vector2(99, -99)
		r = _span(c, inv, r)
		if r.x > r.y:
			continue  # rien de visible (ancres d'étiquettes…)
		parts.append({"n": c, "lo": r.x, "hi": r.y, "s": c.scale, "p": c.position})
		lo = minf(lo, r.x)
		hi = maxf(hi, r.y)
	if parts.is_empty():
		b.build_k = 1.0
		return
	parts.sort_custom(func(a, bb): return a.lo + a.hi * 0.15 < bb.lo + bb.hi * 0.15)
	var span := maxf(hi - lo, 0.01)
	var n := parts.size()
	for i in n:
		var e: Dictionary = parts[i]
		# moitié hauteur, moitié rang : les grosses pièces basses ne s'agglutinent pas
		var rank := float(i) / maxf(n - 1, 1)
		e.t = 0.08 + 0.78 * (0.55 * (e.lo - lo) / span + 0.45 * rank)
		# les grandes pièces (murs) montent depuis le sol au lieu d'apparaître d'un coup
		e.tall = e.hi - e.lo > 1.0
		e.len = maxf(0.24 / dur, 0.6 * 0.78 * (e.hi - e.lo) / span) if e.tall else 0.24 / dur
		e.n.visible = false
	var scaf: Node3D = null if quick else _scaffold(g, b.half, hi)
	var st := {"k": 0.0, "tap": 0}
	var pd: MeshInstance3D = b.pad
	b.build_k = 0.0
	var step := func(k: float):
		var dk: float = k - st.k
		st.k = k
		b.build_k = maxf(b.build_k, k)
		if is_instance_valid(pd):
			pd.set_instance_shader_parameter("grow", U.ease_back(clampf(k / 0.14, 0, 1)))
		var level := lo
		for e in parts:
			var nd: Node3D = e.n
			if not is_instance_valid(nd):
				continue
			var q := clampf((k - e.t) / e.len, 0, 1)
			nd.visible = q > 0
			if q <= 0:
				continue
			if e.tall:
				var sy := maxf(0.02, 1.0 - pow(1.0 - q, 2.0))
				nd.scale = Vector3(e.s.x, e.s.y * sy, e.s.z)
				nd.position = Vector3(e.p.x, e.lo + (e.p.y - e.lo) * sy, e.p.z)
				level = maxf(level, e.lo + (e.hi - e.lo) * sy)
				continue
			nd.scale = e.s * maxf(0.02, U.ease_back(q))
			nd.position = e.p + Vector3(0, (1 - q) * 0.45, 0)
			if q >= 1:
				level = maxf(level, e.hi)
		if scaf != null:
			_scaffold_step(scaf, k, level)
		if quick:
			return
		# coups de marteau, copeaux et poussière
		if k > 0.08 and k < 0.9 and randf() < dk * dur * 5.0:
			var a := U.rnd(0, TAU)
			var r: float = b.half * 0.8
			Fx.spark(g.to_global(Vector3(cos(a) * r, clampf(level, 0.3, hi), sin(a) * r)))
		if st.tap < 3 and k > 0.25 + st.tap * 0.25:
			st.tap += 1
			Fx.sfx("build", g.position)
	var done := func():
		b.build_k = 1.0
		for e in parts:
			if is_instance_valid(e.n):
				e.n.visible = true
				e.n.scale = e.s
				e.n.position = e.p
		for l in lights:
			if is_instance_valid(l):
				l.visible = true
		if is_instance_valid(pd):
			pd.set_instance_shader_parameter("grow", 1.0)
		if scaf != null and is_instance_valid(scaf):
			scaf.queue_free()
		if not quick and is_instance_valid(g):
			Fx.puff(g.position, "", 0xe8d8b8, 10)
			Fx.sfx("puff")
		Bake.bake(b)
	G.anim(dur, step, done, g)

## Hauteur (bas, haut) des éléments visibles d'un nœud, dans le repère du bâtiment.
static func _span(n: Node, inv: Transform3D, r: Vector2) -> Vector2:
	if n is VisualInstance3D and not (n is Light3D) and n.visible:
		var bb: AABB = (inv * (n as Node3D).global_transform) * (n as VisualInstance3D).get_aabb()
		r.x = minf(r.x, bb.position.y)
		r.y = maxf(r.y, bb.end.y)
	for c in n.get_children():
		r = _span(c, inv, r)
	return r

## Quatre perches aux coins et des planches tous les 1,1 de haut.
static func _scaffold(g: Node3D, half: int, top: float) -> Node3D:
	var s := Node3D.new()
	g.add_child(s)
	var e := half - 0.15
	var h := top * 1.04 + 0.3
	var poles := Node3D.new()
	s.add_child(poles)
	for x in [-e, e]:
		for z in [-e, e]:
			Gfx.part(poles, Gfx.box(0.12, h, 0.12), BEAM, x, h / 2, z, {"cast": false})
	var levels := []
	var y := 1.1
	while y < h - 0.2:
		var lv := Node3D.new()
		lv.position.y = y
		s.add_child(lv)
		for side in [-1, 1]:
			Gfx.part(lv, Gfx.box(e * 2 + 0.3, 0.07, 0.32), PLANK, 0, 0, side * (e + 0.12), {"cast": false})
			Gfx.part(lv, Gfx.box(0.32, 0.07, e * 2 + 0.3), PLANK, side * (e + 0.12), 0, 0, {"cast": false})
		lv.visible = false
		levels.append(lv)
		y += 1.1
	poles.scale.y = 0.02
	s.set_meta("poles", poles)
	s.set_meta("levels", levels)
	return s

static func _scaffold_step(s: Node3D, k: float, level: float) -> void:
	var poles: Node3D = s.get_meta("poles")
	poles.scale.y = maxf(0.02, U.ease_back(clampf(k / 0.1, 0, 1)))
	for lv in s.get_meta("levels"):
		# une planche par étage, posée un peu avant que les murs ne l'atteignent
		lv.visible = level + 0.6 > lv.position.y or k > 0.8
	# démontage à la fin : l'échafaudage s'affaisse
	if k > 0.88:
		var q := clampf((k - 0.88) / 0.12, 0, 1)
		s.scale = Vector3(1, maxf(0.02, 1 - q * q), 1)

## ----------------------------------------------------------------- planches
## Planche des portes de service (« --portes ») : les bâtiments qui ont une entrée des employés, vus de dos,
## porte en face de la case d'entrée (centrée pour un 3×3, décalée d'une case pour un 2×2).
static func portes() -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	Gfx.part(G.world, Gfx.box(160, 0.1, 160), Color("#56802e"), 0, -0.05, 0, {"tex": "grass"})
	var ids: Array = D.STAFF_IN
	for i in ids.size():
		var g := BMesh.make(ids[i])
		Style.dress_building(g, float(D.HALF.get(ids[i], 2)))
		g.position = Vector3((i % 5 - 2) * 7.5, 0, (i / 5) * 8.0 - 4.0)
		g.rotation.y = PI
		G.world.add_child(g)
		var h: int = D.half_of(ids[i])
		BMesh.place_service_door(BMesh.service_door(g), 1.0 if h % 2 == 0 else 0.0)
	print("[portes] ", ids)

## Planche de contrôle des niveaux (« --etages=auberge,taverne » ou « --etages=tous ») :
## chaque bâtiment aux niveaux 1, 3 et 5 (parure de `Parure`), côte à côte.
static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	Gfx.part(G.world, Gfx.box(160, 0.1, 160), Color("#56802e"), 0, -0.05, 0, {"tex": "grass"})
	var ids: Array = D.PUBLIC.duplicate() + ["ferme", "balayeur"] if spec == "tous" else Array(spec.split(","))
	var right := Vector3(1, 0, -1).normalized()
	var back := Vector3(-1, 0, -1).normalized()
	for i in ids.size():
		for j in 3:
			var g := BMesh.make(ids[i])
			g.position = right * (j - 1) * 6.5 + back * (i - (ids.size() - 1) / 2.0) * 7.5
			G.world.add_child(g)
			Parure.apply({"g": g, "lv": 1 + j * 2, "id": ids[i]}, false)
	print("[etages] ", ids)
