class_name Meteo
## Météo (prototype de la planche « rendus-da/meteo/ ») : un temps (`WX`) règle l'étalonnage (Style.post_mat),
## la lumière, le brouillard, une passe écran (`PASS` : neige et cendre sur ce qui regarde le ciel, sol mouillé
## et flaques, brume basse, chaleur, herbe sèche) et des émetteurs de particules qui suivent la caméra.
## Capture : --shot=img.png --nohud --meteo=<id> (`WX` pour la liste).

const WX := {
	"clair": {"n": "Grand beau", "magic": false},
	"pluie": {"n": "Averse", "magic": false},
	"orage": {"n": "Orage", "magic": false},
	"vent": {"n": "Grand vent", "magic": false},
	"neige": {"n": "Neige", "magic": false},
	"brouillard": {"n": "Brouillard", "magic": false},
	"canicule": {"n": "Canicule", "magic": false},
	"or": {"n": "Averse d'écus", "magic": true},
	"aurore": {"n": "Aurore arcanique", "magic": true},
	"etoiles": {"n": "Pluie d'étoiles", "magic": true},
	"fees": {"n": "Pollen des fées", "magic": true},
	"sang": {"n": "Lune de sang", "magic": true},
	"grenouilles": {"n": "Pluie de grenouilles", "magic": true},
	"dragon": {"n": "Passage du dragon", "magic": true},
}

static var id := "clair"
static var root: Node3D
static var screen: MeshInstance3D
static var pm: ShaderMaterial
static var base := {}
static var flash := 0.0
static var bolt_t := 0.0
static var bolts: Node3D
static var lights: Array = []
## énergie d'ambiance du temps en cours (l'éclair la fait monter un instant)
static var amb_e := 0.6
## cibles du temps en cours (mêmes clés que base, plus fx : effets de la passe écran, wind : vent de l'herbe)
static var tgt := {}
## intensité affichée du temps en cours (0..1), fondus compris
static var wk := 0.0
## capture : l'éclair reste figé à l'image
static var hold := false
## ombre du dragon (Decal), qui traverse la ville
static var shade_p := Vector2.ZERO
static var shade_a := 0.0

## Passe écran : lit l'image opaque, la profondeur et les normales (Forward+).
const PASS := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
uniform float snow = 0.0;
uniform vec3 snow_col = vec3(1.0, 0.99, 0.97);
uniform vec3 snow_shade = vec3(0.55, 0.64, 0.86);
uniform float wet = 0.0;
uniform vec3 sky_col = vec3(0.5, 0.55, 0.62);
uniform float mist = 0.0;
uniform vec3 mist_col = vec3(0.8, 0.82, 0.86);
uniform float mist_h = 3.0;
uniform float heat = 0.0;
uniform float dry = 0.0;
// ombre portée vue du dessus (dragon) : texture, centre et axes dans le plan xz, opacité
uniform sampler2D shade_tex : filter_linear, repeat_disable;
uniform vec2 shade_at = vec2(0.0);
uniform vec2 shade_ax = vec2(1.0, 0.0);
uniform float shade_size = 48.0;
uniform float shade_k = 0.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.03 + 3.1) * 0.3 + vn(p * 4.1 + 7.7) * 0.15; }
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float d = texture(depth_tex, uv).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d, 1.0);
	vp.xyz /= vp.w;
	float dist = -vp.z;
	vec3 wp = (INV_VIEW_MATRIX * vec4(vp.xyz, 1.0)).xyz;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(texture(nr_tex, uv).xyz * 2.0 - 1.0, 0.0)).xyz);
	if (heat > 0.0) {
		float k = heat * smoothstep(30.0, 130.0, dist);
		uv += vec2(sin(uv.y * 140.0 + TIME * 5.0) + sin(uv.y * 63.0 - TIME * 3.1), cos(uv.x * 90.0 + TIME * 4.0)) * 0.0011 * k;
	}
	vec3 c = textureLod(scr, uv, 0.0).rgb;
	bool sky = d <= 0.0;
	if (!sky) {
		float up = smoothstep(0.35, 0.8, wn.y);
		float n = fbm(wp.xz * 0.35);
		if (dry > 0.0) {
			float gr = clamp((c.g - max(c.r, c.b)) / (c.g + 0.002) * 2.5, 0.0, 1.0);
			vec3 straw = vec3(luma(c)) * vec3(1.45, 1.18, 0.55);
			c = mix(c, straw, gr * dry * (0.65 + 0.35 * n));
		}
		if (wet > 0.0) {
			c *= mix(1.0, 0.66, wet * up);
			float earth = smoothstep(0.0, 0.25, (c.r - c.g) / (c.r + 0.002));
			float pud = smoothstep(0.64, 0.68, fbm(wp.xz * 0.3 + 4.0)) * smoothstep(0.9, 0.97, wn.y) * step(wp.y, 0.35) * earth * wet;
			vec2 cell = fract(wp.xz * 0.9) - 0.5;
			float rip = smoothstep(0.06, 0.0, abs(length(cell) - fract(TIME * 0.9 + h21(floor(wp.xz * 0.9))) * 0.5)) * 0.35;
			c = mix(c, sky_col * (0.35 + rip) + c * 0.4, pud * 0.85);
		}
		if (snow > 0.0) {
			float cov = snow * smoothstep(0.4, 0.75, wn.y + (n - 0.5) * 0.45);
			float lit = clamp(luma(c) * 2.6, 0.0, 1.0);
			vec3 sc = mix(snow_shade, snow_col, smoothstep(0.08, 0.6, lit)) * mix(0.5, 1.0, lit);
			sc *= 0.92 + 0.12 * vn(wp.xz * 3.0);
			c = mix(c, sc, cov);
		}
		if (shade_k > 0.0) {
			vec2 q = wp.xz - shade_at;
			vec2 su = vec2(dot(q, shade_ax), dot(q, vec2(-shade_ax.y, shade_ax.x))) / shade_size + 0.5;
			if (all(greaterThan(su, vec2(0.0))) && all(lessThan(su, vec2(1.0)))) {
				c *= 1.0 - texture(shade_tex, su).a * shade_k;
			}
		}
		if (mist > 0.0) {
			float hh = wp.y + (fbm(wp.xz * 0.04 + vec2(TIME * 0.03, TIME * 0.012)) - 0.5) * mist_h * 1.4;
			float m = mist * (1.0 - smoothstep(-0.2, mist_h, hh)) * smoothstep(0.0, 40.0, dist);
			c = mix(c, mist_col, clamp(m, 0.0, 0.92));
		}
	}
	ALBEDO = c;
}
"""

## Lueur douce face caméra (particules), additive.
const GLOW := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0);
uniform float e = 2.0;
uniform float core = 0.35;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = pow(max(1.0 - r, 0.0), 2.0) + smoothstep(core, 0.0, r);
	ALBEDO = col * COLOR.rgb * e * a * COLOR.a;
}
"""

## Voile d'aurore : bandes qui ondulent, vert en bas, violet en haut.
const AURORA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 c1 : source_color = vec3(0.25, 1.0, 0.65);
uniform vec3 c2 : source_color = vec3(0.65, 0.3, 1.0);
uniform float e = 0.55;
uniform float ph = 0.0;
varying float vx;
void vertex() {
	vx = VERTEX.x;
	VERTEX.z += sin(VERTEX.x * 0.09 + TIME * 0.35 + ph) * 5.0 + sin(VERTEX.x * 0.27 - TIME * 0.6 + ph) * 1.6;
}
void fragment() {
	float v = UV.y;
	float bands = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(vx * 1.1 + sin(vx * 0.17 + TIME * 0.5 + ph) * 3.0 + TIME * 1.2), 2.0);
	float fade = smoothstep(0.0, 0.75, v) * smoothstep(1.0, 0.9, v);
	float ends = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	vec3 c = mix(c2, c1, smoothstep(0.35, 0.92, v));
	ALBEDO = c * e * bands * fade * ends;
}
"""

# ---------------------------------------------------------------- mise en place

static func init(host: Node) -> void:
	# une nouvelle partie recharge la scène : les variables statiques survivent
	id = "clair"
	wk = 0.0
	flash = 0.0
	played = 0.0
	wait = 6.0 if quick else FIRST
	next = ""
	fade_dir = 0
	zapped.clear()
	loot.clear()
	lights.clear()
	spooked.clear()
	chip = []
	chip_id = ""
	root = Node3D.new()
	root.name = "Meteo"
	host.add_child(root)
	screen = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	screen.mesh = q
	screen.extra_cull_margin = 16384.0
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = PASS
	pm = ShaderMaterial.new()
	pm.shader = sh
	pm.render_priority = -100
	screen.material_override = pm
	screen.visible = false
	host.add_child(screen)
	var env: Environment = G.main.env_ref
	var sun: DirectionalLight3D = G.main.sun
	base = {"bg": env.background_color, "fogc": env.fog_light_color, "amb": env.ambient_light_color, "ambe": env.ambient_light_energy,
		"sunc": sun.light_color, "sune": sun.light_energy, "glow": env.glow_intensity, "fog0": Style.fog0, "exp": env.tonemap_exposure, "post": {}}
	if Style.post_mat != null:
		for k in ["sat", "contrast", "vig", "gain", "lift"]:
			base.post[k] = Style.post_mat.get_shader_parameter(k)

static func _post(k: String, v) -> void:
	if Style.post_mat != null:
		Style.post_mat.set_shader_parameter(k, Vector3(v.r, v.g, v.b) if v is Color else v)

## Prépare le temps `w` (effets, cibles) et l'affiche avec l'intensité `k` (0 : temps clair, 1 : plein effet).
static func set_weather(w: String, k: float = 1.0) -> void:
	if root == null:
		return
	id = w
	for c in root.get_children():
		c.queue_free()
	for l in lights:
		if is_instance_valid(l):
			l.queue_free()
	lights.clear()
	_clear_loot()
	bolts = null
	flash = 0.0
	zapped.clear()
	root.position = _center()
	tgt = base.duplicate(true)
	tgt.fx = {}
	tgt.wind = 0.0
	pm.set_shader_parameter("snow_col", Vector3(1.0, 0.99, 0.97))
	pm.set_shader_parameter("snow_shade", Vector3(0.55, 0.64, 0.86))
	match w:
		"pluie": _rain(false)
		"orage": _rain(true)
		"vent": _wind()
		"neige": _snow()
		"brouillard": _fog()
		"canicule": _heat()
		"or": _gold()
		"aurore": _aurora()
		"etoiles": _stars()
		"fees": _fairies()
		"sang": _blood()
		"grenouilles": _frogs()
		"dragon": _dragon()
	_apply(k)
	if G.main.shot_path != "":
		print("[meteo] ", w)

## Intensité `k` : mélange du temps clair (`base`) et du temps en cours (`tgt`).
static func _apply(k: float) -> void:
	wk = k
	var env: Environment = G.main.env_ref
	var sun: DirectionalLight3D = G.main.sun
	env.background_color = base.bg.lerp(tgt.bg, k)
	env.fog_light_color = base.fogc.lerp(tgt.fogc, k)
	env.ambient_light_color = base.amb.lerp(tgt.amb, k)
	amb_e = lerpf(base.ambe, tgt.ambe, k)
	env.ambient_light_energy = amb_e + flash * 2.5
	env.glow_intensity = lerpf(base.glow, tgt.glow, k)
	sun.light_color = base.sunc.lerp(tgt.sunc, k)
	sun.light_energy = lerpf(base.sune, tgt.sune, k)
	Style.fog0 = base.fog0.lerp(tgt.fog0, k)
	for p in base.post:
		var a = base.post[p]
		var b = tgt.post[p]
		_post(p, _mix(a, b, k))
	for f in ["snow", "wet", "mist", "heat", "dry", "shade_k"]:
		pm.set_shader_parameter(f, tgt.fx.get(f, 0.0) * k)
	RenderingServer.global_shader_parameter_set("meteo_wind", tgt.wind * k)
	screen.visible = id != "clair" and k > 0.001
	for c in root.get_children():
		if c is GPUParticles3D:
			c.amount_ratio = k
			c.emitting = k > 0.001
		elif c is MeshInstance3D and c.has_meta("e0"):
			c.material_override.set_shader_parameter("e", c.get_meta("e0") * k)
	for l in _lamps():
		if not l.has_meta("e0"):
			l.set_meta("e0", l.light_energy)
		l.light_energy = l.get_meta("e0") * k
	if G.main.has_method("_place_cam"):
		G.main._place_cam()

static func _mix(a, b, k: float):
	if a is Color:
		a = Vector3(a.r, a.g, a.b)
	if b is Color:
		b = Vector3(b.r, b.g, b.b)
	if a is Vector3:
		return a.lerp(b, k)
	return lerpf(a, b, k)

static func _lamps() -> Array:
	var out := []
	for n in lights + root.get_children():
		if not is_instance_valid(n):
			continue
		if n is OmniLight3D:
			out.append(n)
		elif n is Node:
			out.append_array(n.find_children("*", "OmniLight3D", true, false))
	return out

static func step(dt: float) -> void:
	if root == null:
		return
	root.position = _center()
	_step_cycle(dt)
	if wk > 0.001 and id == "orage" and not hold:
		bolt_t -= dt
		if bolt_t <= 0.0:
			bolt_t = U.rnd(8, 15)
			if not _zap():
				strike(_center() + Vector3(U.rnd(-30, 30), 0, U.rnd(-30, 30)))
	if id == "dragon":
		if not hold:
			shade_p -= Vector2(sin(shade_a), cos(shade_a)) * dt * 14.0
			if shade_p.length() > 90.0:
				shade_p = -shade_p.normalized() * 80.0
		_place_shade()
	if flash > 0.0:
		if not hold:
			flash = maxf(0.0, flash - dt * 3.0)
		G.main.env_ref.ambient_light_energy = amb_e + flash * 2.5
		if bolts != null and is_instance_valid(bolts) and not hold:
			bolts.visible = flash > 0.25
	for b in zapped.keys():
		zapped[b] -= dt
		if zapped[b] <= 0.0 or not G.buildings.has(b):
			zapped.erase(b)
		elif randf() < dt * 2.0:
			Fx.smoke(b.pos + Vector3(U.rnd(-1, 1), 2.4, U.rnd(-1, 1)), 0x3a3a40, 1.2)
	if on() and G.started and not G.over:
		_play(dt)
	_step_loot(dt)
	_render_chip()
	# capture : quelques ramassables posés un peu avant la photo
	if hold and not demo_done and G.main.shot_path != "" and G.main.test_t > 10.0:
		demo_done = true
		demo()

# ---------------------------------------------------------------- outils

## Centre de la vue (celui de la capture si elle n'est pas encore cadrée).
static func _center() -> Vector3:
	if G.main.shot_path != "":
		return Vector3(G.main.shot_cam.x, 0, G.main.shot_cam.y)
	return Vector3(G.main.cam_target.x, 0, G.main.cam_target.z)

## Matériau lumineux additif sans face caméra (traînées orientées).
static func _add_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.no_depth_test = false
	m.disable_fog = true
	return m

static func _grade(sat: float, contrast: float, gain: Color, lift: Color = Color(0, 0, 0), vig: float = -1.0) -> void:
	tgt.post.sat = sat
	tgt.post.contrast = contrast
	tgt.post.gain = gain
	tgt.post.lift = lift
	if vig >= 0.0:
		tgt.post.vig = vig

static func _light(sky: Color, amb: Color, ambe: float, sunc: Color, sune: float) -> void:
	tgt.bg = sky
	tgt.fogc = sky
	tgt.amb = amb
	tgt.ambe = ambe
	tgt.sunc = sunc
	tgt.sune = sune
	pm.set_shader_parameter("sky_col", Vector3(sky.r, sky.g, sky.b) * 0.5)

## Nuit : soleil lunaire, fenêtres allumées.
static func _night(sky: Color, amb: Color, ambe: float, moon: Color, moone: float) -> void:
	_light(sky, amb, ambe, moon, moone)
	var n := 0
	for b in G.buildings:
		if n > 40 or b.id in ["muraille", "porte"] or D.DECOR.has(b.id):
			continue
		var l := OmniLight3D.new()
		l.light_color = Color("#ffb45a")
		l.light_energy = 1.6
		l.omni_range = 7.0
		l.position = b.pos + Vector3(0, 1.6, 0)
		G.world.add_child(l)
		lights.append(l)
		n += 1

static func _glow_mat(c: Color, e: float, core: float = 0.35) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = GLOW
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("e", e)
	m.set_shader_parameter("core", core)
	return m

static func _flat(c: Color, shaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if shaded else BaseMaterial3D.SHADING_MODE_UNSHADED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func _quad(s: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	return q

static func _box(w: float, h: float, d: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, d)
	return b

static func _ramp(cols: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(range(cols.size()).map(func(i): return float(i) / maxf(1.0, cols.size() - 1)))
	g.colors = PackedColorArray(cols)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

## Émetteur : n, life, mesh, mat, box (demi-étendue), at (centre relatif à la caméra), dir, spread, v (min, max),
## grav, s (échelle min, max), align (axe y sur la vitesse), spin, turb (force), ramp (couleur au fil de la vie),
## pick (couleur tirée au hasard), shadow.
static func _emit(o: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = Quality.particles(o.n)
	p.lifetime = o.life
	p.preprocess = o.get("pre", o.life)
	p.local_coords = false
	p.fixed_fps = 0
	p.visibility_aabb = AABB(Vector3(-120, -40, -120), Vector3(240, 120, 240))
	p.draw_pass_1 = o.mesh
	p.material_override = o.mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if o.get("shadow", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = o.box
	m.direction = o.get("dir", Vector3.DOWN)
	m.spread = o.get("spread", 0.0)
	var v: Vector2 = o.get("v", Vector2.ZERO)
	m.initial_velocity_min = v.x
	m.initial_velocity_max = v.y
	m.gravity = o.get("grav", Vector3.ZERO)
	var s: Vector2 = o.get("s", Vector2.ONE)
	m.scale_min = s.x
	m.scale_max = s.y
	if o.get("align", false):
		m.particle_flag_align_y = true
	if o.get("spin", false):
		m.particle_flag_rotate_y = true
		m.angle_min = -180
		m.angle_max = 180
		m.angular_velocity_min = -400
		m.angular_velocity_max = 400
	if o.has("turb"):
		m.turbulence_enabled = true
		m.turbulence_noise_strength = 1.0
		m.turbulence_noise_scale = o.get("turb_scale", 6.0)
		m.turbulence_noise_speed_random = 0.6
		m.turbulence_influence_min = o.turb * 0.5
		m.turbulence_influence_max = o.turb
	if o.has("ramp"):
		m.color_ramp = _ramp(o.ramp)
	if o.has("pick"):
		m.color_initial_ramp = _ramp(o.pick)
	if o.has("curve"):
		var cv := Curve.new()
		for pt in o.curve:
			cv.add_point(pt)
		var ct := CurveTexture.new()
		ct.curve = cv
		m.scale_curve = ct
	p.process_material = m
	p.position = o.get("at", Vector3(0, 0, 0))
	root.add_child(p)
	return p

## Maillage fait de boules colorées (couleur par sommet).
static func _blobs(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pt in parts:
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 10
		sm.rings = 6
		var a := sm.get_mesh_arrays()
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var sc: Vector3 = pt[0]
		var at: Vector3 = pt[1]
		for i in ii:
			st.set_color(pt[2])
			st.set_normal((nn[i] / sc).normalized())
			st.add_vertex(vv[i] * sc + at)
	return st.commit()

# ---------------------------------------------------------------- temps classiques

static func _rain(storm: bool) -> void:
	if storm:
		_light(Color("#4a5160"), Color("#7884a0"), 0.8, Color("#aab8d0"), 0.5)
		_grade(0.72, 1.12, Color(0.86, 0.92, 1.04), Color(0.0, 0.006, 0.02), 0.5)
		tgt.fog0 = Vector2(60, 220)
	else:
		_light(Color("#8a95a3"), Color("#a6b2c4"), 0.85, Color("#d6dfeb"), 0.75)
		_grade(0.82, 1.04, Color(0.93, 0.97, 1.03), Color(0.0, 0.004, 0.012), 0.38)
		tgt.fog0 = Vector2(90, 300)
	tgt.fx["wet"] = 1.0
	var slant := Vector3(0.45, -1, 0.15).normalized() if storm else Vector3(0.12, -1, 0.04).normalized()
	_emit({"n": 11000 if storm else 9000, "life": 1.1, "mesh": _box(0.035, 1.3 if storm else 0.9, 0.035),
		"mat": _flat(Color(0.78, 0.84, 0.95, 0.26)), "box": Vector3(60, 14, 60), "at": Vector3(-8 if storm else -2, 30, 0),
		"dir": slant, "v": Vector2(38, 46), "s": Vector2(0.7, 1.3), "align": true})
	# éclaboussures au sol
	_emit({"n": 2500 if storm else 1400, "life": 0.3, "pre": 0.3, "mesh": _blobs([[Vector3(0.14, 0.03, 0.14), Vector3.ZERO, Color.WHITE]]),
		"mat": _flat(Color(0.85, 0.9, 1.0, 0.55)), "box": Vector3(55, 0.05, 55), "at": Vector3(0, 0.1, 0), "dir": Vector3.UP,
		"v": Vector2(0.0, 0.3), "curve": [Vector2(0, 0.3), Vector2(1, 1.6)], "ramp": [Color(1, 1, 1, 1), Color(1, 1, 1, 0)]})
	if storm:
		bolt_t = 99.0
		strike(_center() + Vector3(-6, 0, -4))
		flash = 0.35

## Éclair : zigzag lumineux du ciel au point `p`, éclair d'ambiance.
static func strike(p: Vector3) -> void:
	if bolts != null and is_instance_valid(bolts):
		bolts.queue_free()
	bolts = Node3D.new()
	root.get_parent().add_child(bolts)
	var m := Gfx.glow(Color(3.2, 3.4, 4.5))
	var halo := _add_mat(Color(0.25, 0.35, 0.9))
	var a := p + Vector3(U.rnd(-6, 6), 70, U.rnd(-6, 6))
	var pts := [a]
	for i in 14:
		var k := float(i + 1) / 14.0
		pts.append(a.lerp(p, k) + Vector3(U.rnd(-2.2, 2.2), 0, U.rnd(-2.2, 2.2)) * (1.0 - k * 0.8))
	pts[-1] = p
	for i in pts.size() - 1:
		_seg(bolts, pts[i], pts[i + 1], 0.3, m)
		_seg(bolts, pts[i], pts[i + 1], 0.9, halo)
		if i in [4, 8]:
			_seg(bolts, pts[i], pts[i] + Vector3(U.rnd(-5, 5), -U.rnd(5, 9), U.rnd(-5, 5)), 0.14, m)
	var l := OmniLight3D.new()
	l.light_color = Color("#cfdcff")
	l.light_energy = 6.0
	l.omni_range = 30.0
	l.position = p + Vector3(0, 6, 0)
	bolts.add_child(l)
	flash = 1.0
	if not hold:
		G.later(0.4, func(): if is_instance_valid(bolts): bolts.queue_free())
	else:
		G.main.env_ref.ambient_light_energy = amb_e + flash * 2.5

## Ombre du dragon : position relative au centre de la vue, cap `shade_a` (tête vers +z du dessin).
static func _place_shade() -> void:
	var c := root.position
	pm.set_shader_parameter("shade_at", Vector2(c.x, c.z) + shade_p)
	# axe u de la texture = x du dessin tourné de shade_a autour de y
	pm.set_shader_parameter("shade_ax", Vector2(cos(shade_a), -sin(shade_a)))

static func _seg(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 5
	cm.rings = 0
	mi.mesh = cm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	parent.add_child(mi)

static func _wind() -> void:
	_light(Color("#b9c9cf"), Color("#a9b4c2"), 0.66, Color("#ffe2b0"), 1.35)
	_grade(0.98, 1.08, Color(1.0, 0.99, 0.97), Color(0, 0, 0), 0.32)
	tgt.wind = 1.0
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.6, 0.42)
	_emit({"n": 1800, "life": 6.0, "mesh": leaf, "mat": _flat(Color(1, 1, 1), true), "box": Vector3(60, 5, 60), "at": Vector3(-20, 4, 0),
		"dir": Vector3(1, 0.1, 0.25), "spread": 15, "v": Vector2(9, 15), "grav": Vector3(0, -0.6, 0), "spin": true, "turb": 0.25, "turb_scale": 4.0,
		"pick": [Color("#d9862b"), Color("#c3462a"), Color("#e8c13a"), Color("#7aa23a"), Color("#a8562a")], "shadow": true})
	# traînées de vent
	var streak := _box(6.0, 0.06, 0.06)
	_emit({"n": 320, "life": 1.6, "mesh": streak, "mat": _flat(Color(1, 1, 1, 0.45)), "box": Vector3(50, 3, 50), "at": Vector3(-10, 3, 0),
		"dir": Vector3(1, 0, 0.25), "v": Vector2(22, 30), "s": Vector2(0.6, 1.4), "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]})
	# poussière soulevée
	_emit({"n": 600, "life": 3.0, "mesh": _quad(0.5), "mat": _glow_mat(Color("#d8b98a"), 0.18, 0.0), "box": Vector3(55, 0.6, 55), "at": Vector3(-10, 0.8, 0),
		"dir": Vector3(1, 0.2, 0.25), "v": Vector2(8, 13), "turb": 0.3, "s": Vector2(1.0, 3.0), "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]})

static func _snow() -> void:
	_light(Color("#cdd6e2"), Color("#b8c6dc"), 0.82, Color("#fff1de"), 1.05)
	_grade(0.88, 1.02, Color(0.97, 1.0, 1.05), Color(0.01, 0.015, 0.03), 0.3)
	tgt.fog0 = Vector2(80, 280)
	tgt.fx["snow"] = 1.0
	_emit({"n": 7000, "life": 9.0, "mesh": _quad(0.16), "mat": _glow_mat(Color(1, 1, 1), 1.0, 0.6), "box": Vector3(60, 14, 60), "at": Vector3(0, 16, 0),
		"dir": Vector3(0.15, -1, 0.05), "spread": 12, "v": Vector2(2.2, 3.4), "turb": 0.18, "turb_scale": 3.0, "s": Vector2(0.6, 1.4)})

static func _fog() -> void:
	_light(Color("#c3c9cc"), Color("#b4bcc4"), 0.85, Color("#f0ece0"), 0.55)
	_grade(0.72, 0.94, Color(0.98, 1.0, 1.02), Color(0.03, 0.035, 0.04), 0.25)
	tgt.fog0 = Vector2(55, 220)
	tgt.fx["mist"] = 0.6
	pm.set_shader_parameter("mist_h", 2.6)
	pm.set_shader_parameter("mist_col", Vector3(0.62, 0.66, 0.7))

static func _heat() -> void:
	_light(Color("#f3dfae"), Color("#c9b9a0"), 0.6, Color("#fff4dc"), 2.1)
	_grade(0.9, 1.14, Color(1.08, 1.0, 0.86), Color(0.02, 0.012, 0.0), 0.42)
	tgt.fog0 = Vector2(80, 300)
	tgt.fx["heat"] = 1.0
	tgt.fx["dry"] = 0.85
	_emit({"n": 400, "life": 6.0, "mesh": _quad(0.12), "mat": _glow_mat(Color("#fff0c0"), 0.7, 0.4), "box": Vector3(50, 3, 50), "at": Vector3(0, 2, 0),
		"dir": Vector3.UP, "v": Vector2(0.1, 0.4), "turb": 0.15})

# ---------------------------------------------------------------- temps magiques

static func _gold() -> void:
	_light(Color("#f2d38a"), Color("#d8b57a"), 0.75, Color("#ffd27a"), 1.7)
	_grade(1.1, 1.08, Color(1.08, 1.0, 0.8), Color(0.02, 0.012, 0.0), 0.35)
	tgt.glow = 1.0
	var coin := _coin()
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#ffc531")
	gm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	gm.emission_enabled = true
	gm.emission = Color("#ffb020")
	gm.emission_energy_multiplier = 0.5
	gm.metallic = 0.6
	gm.roughness = 0.3
	_emit({"n": 1600, "life": 2.4, "mesh": coin, "mat": gm, "box": Vector3(45, 10, 45), "at": Vector3(0, 22, 0),
		"dir": Vector3.DOWN, "spread": 6, "v": Vector2(9, 12), "spin": true, "s": Vector2(0.9, 1.2), "shadow": true})
	# pièces tombées qui scintillent
	var lying := _blobs([[Vector3(0.22, 0.04, 0.22), Vector3.ZERO, Color.WHITE]])
	var lm := gm.duplicate()
	lm.vertex_color_use_as_albedo = false
	_emit({"n": 900, "life": 30.0, "pre": 30.0, "mesh": lying, "mat": lm, "box": Vector3(40, 0.01, 40), "at": Vector3(0, 0.06, 0), "v": Vector2.ZERO})
	_emit({"n": 500, "life": 0.8, "mesh": _quad(0.5), "mat": _glow_mat(Color("#fff2b0"), 3.0, 0.15), "box": Vector3(40, 3, 40), "at": Vector3(0, 1.5, 0),
		"v": Vector2.ZERO, "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]})

## Pièce debout (axe horizontal) pour qu'elle tournoie en tombant.
static func _coin() -> ArrayMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.2
	cm.height = 0.05
	cm.radial_segments = 14
	cm.rings = 0
	var a := cm.get_mesh_arrays()
	var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in vv.size():
		vv[i] = Vector3(vv[i].x, -vv[i].z, vv[i].y)
		nn[i] = Vector3(nn[i].x, -nn[i].z, nn[i].y)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func _aurora() -> void:
	_night(Color("#1a1838"), Color("#4a4f9a"), 0.55, Color("#9fb4ff"), 0.35)
	_grade(1.12, 1.08, Color(0.92, 1.0, 1.08), Color(0.01, 0.02, 0.05), 0.45)
	tgt.glow = 1.1
	var sh := Shader.new()
	sh.code = AURORA
	var specs := [[Vector3(2, 17, 0), 0.65, Color("#3cff9e"), Color("#a046ff"), 0.0], [Vector3(-6, 20, -12), 0.95, Color("#4affd8"), Color("#ff4ad2"), 2.0],
		[Vector3(12, 19, -6), 0.8, Color("#7dff6a"), Color("#5a6bff"), 4.0]]
	for s in specs:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(80, 12)
		q.subdivide_width = 90
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("c1", s[2])
		m.set_shader_parameter("c2", s[3])
		m.set_shader_parameter("ph", s[4])
		mi.set_meta("e0", 0.55)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = s[0]
		mi.rotation.y = s[1]
		root.add_child(mi)
	# reflets colorés au sol
	for c in [[Vector3(-8, 10, -18), Color("#3cff9e")], [Vector3(8, 12, 0), Color("#a050ff")], [Vector3(-14, 10, 14), Color("#4affd8")]]:
		var l := OmniLight3D.new()
		l.light_color = c[1]
		l.light_energy = 1.3
		l.omni_range = 38.0
		l.omni_attenuation = 0.6
		l.position = c[0]
		root.add_child(l)
	# runes qui montent
	_emit({"n": 500, "life": 8.0, "mesh": _quad(0.45), "mat": _glow_mat(Color("#9effe0"), 2.6, 0.2), "box": Vector3(45, 1, 45), "at": Vector3(0, 0.5, 0),
		"dir": Vector3.UP, "v": Vector2(0.6, 1.4), "turb": 0.1, "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]})

static func _stars() -> void:
	_night(Color("#141a33"), Color("#4a5a9a"), 0.7, Color("#b4c4ff"), 0.55)
	_grade(1.05, 1.1, Color(0.9, 0.98, 1.1), Color(0.0, 0.01, 0.04), 0.45)
	tgt.glow = 1.2
	var sd := Vector3(1, -0.55, -1).normalized()
	var streak := _box(0.1, 11.0, 0.1)
	_emit({"n": 16, "life": 2.2, "mesh": streak, "mat": _add_mat(Color(0.75, 0.88, 1.0)), "box": Vector3(40, 4, 40), "at": Vector3(-30, 24, 30),
		"dir": sd, "v": Vector2(40, 52), "align": true, "ramp": [Color(1, 1, 1, 1), Color(0.8, 0.9, 1, 0.6), Color(0.6, 0.7, 1, 0)]})
	_emit({"n": 16, "life": 2.2, "mesh": _quad(0.9), "mat": _glow_mat(Color("#fff1c0"), 3.0, 0.25), "box": Vector3(40, 4, 40), "at": Vector3(-30, 24, 30),
		"dir": sd, "v": Vector2(40, 52), "ramp": [Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)]})
	# poussière d'étoile qui retombe lentement
	_emit({"n": 900, "life": 6.0, "mesh": _quad(0.2), "mat": _glow_mat(Color("#ffe9a0"), 2.0, 0.3), "box": Vector3(45, 8, 45), "at": Vector3(0, 12, 0),
		"dir": Vector3.DOWN, "spread": 20, "v": Vector2(1.0, 2.0), "turb": 0.15, "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]})
	# éclats d'étoile tombés : cristaux lumineux à ramasser
	var c0 := _center()
	for off in [Vector3(-9, 0, 2), Vector3(6, 0, -9), Vector3(-4, 0, 12), Vector3(12, 0, 6)]:
		var p: Vector3 = c0 + off
		var g := Node3D.new()
		g.position = Vector3(p.x, U.height_at(p.x, p.z), p.z)
		root.get_parent().add_child(g)
		lights.append(g)
		var cm := Gfx.glow(Color(1.4, 2.4, 3.6))
		for i in 7:
			var mi := MeshInstance3D.new()
			mi.mesh = Gfx.cone(0.35, U.rnd(1.2, 2.4), 5)
			mi.material_override = cm
			mi.position = Vector3(U.rnd(-0.3, 0.3), 0.3, U.rnd(-0.3, 0.3))
			mi.rotation = Vector3(U.rnd(-0.5, 0.5), U.rnd(0, 6), U.rnd(-0.5, 0.5))
			g.add_child(mi)
		Gfx.part(g, Gfx.sph(1.0, 10), 0x2a2a34, 0, -0.75, 0)
		var l := OmniLight3D.new()
		l.light_color = Color("#8fd0ff")
		l.light_energy = 4.0
		l.omni_range = 10.0
		l.position = Vector3(0, 1.2, 0)
		g.add_child(l)

static func _fairies() -> void:
	_light(Color("#6a4c7e"), Color("#9a7ab8"), 0.6, Color("#ff9ac0"), 0.75)
	_grade(1.15, 1.06, Color(1.04, 0.94, 1.06), Color(0.02, 0.0, 0.035), 0.45)
	tgt.glow = 1.2
	tgt.fx["mist"] = 0.3
	pm.set_shader_parameter("mist_h", 1.2)
	pm.set_shader_parameter("mist_col", Vector3(0.42, 0.26, 0.5))
	_emit({"n": 3200, "life": 7.0, "mesh": _quad(0.34), "mat": _glow_mat(Color(1, 1, 1), 1.3, 0.3), "box": Vector3(45, 3, 45), "at": Vector3(0, 2.5, 0),
		"dir": Vector3.UP, "spread": 180, "v": Vector2(0.2, 0.8), "turb": 0.35, "turb_scale": 2.5,
		"pick": [Color("#ff4ad0"), Color("#ffc23a"), Color("#3ae0ff"), Color("#9a5aff")], "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]})
	# fées : grosses lueurs qui virevoltent
	_emit({"n": 90, "life": 9.0, "mesh": _quad(1.0), "mat": _glow_mat(Color(1, 1, 1), 2.4, 0.12), "box": Vector3(40, 2, 40), "at": Vector3(0, 2.0, 0),
		"dir": Vector3.UP, "spread": 180, "v": Vector2(1.0, 2.5), "turb": 0.8, "turb_scale": 2.0, "pick": [Color("#ff8ad8"), Color("#a0ffe0"), Color("#ffe880")]})

static func _blood() -> void:
	_night(Color("#1a0810"), Color("#4a3060"), 0.55, Color("#ff3a2a"), 1.0)
	_grade(1.08, 1.14, Color(1.06, 0.9, 0.92), Color(0.015, 0.0, 0.01), 0.55)
	tgt.glow = 1.0
	tgt.fog0 = Vector2(60, 220)
	tgt.fx["mist"] = 0.45
	pm.set_shader_parameter("mist_h", 1.4)
	pm.set_shader_parameter("mist_col", Vector3(0.16, 0.015, 0.03))
	var cave: Vector3 = U.CAVE_POS
	_emit({"n": 900, "life": 6.0, "mesh": _quad(0.25), "mat": _glow_mat(Color("#ff4a20"), 2.2, 0.3), "box": Vector3(50, 1, 50), "at": Vector3(0, 0.5, 0),
		"dir": Vector3.UP, "spread": 20, "v": Vector2(1.0, 2.5), "turb": 0.25, "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 0.4, 0.2, 0)]})
	var l := OmniLight3D.new()
	l.light_color = Color("#ff2a1a")
	l.light_energy = 4.0
	l.omni_range = 26.0
	l.position = cave + Vector3(0, 4, 0)
	G.world.add_child(l)
	lights.append(l)

static func _frogs() -> void:
	_light(Color("#9aa890"), Color("#a0b0a0"), 0.75, Color("#e8f0d0"), 0.75)
	_grade(0.95, 1.05, Color(0.96, 1.03, 0.94), Color(0, 0.006, 0), 0.38)
	tgt.fx["wet"] = 0.7
	var frog := _blobs([
		[Vector3(0.32, 0.22, 0.4), Vector3(0, 0.2, 0), Color("#5fae3a")],
		[Vector3(0.24, 0.16, 0.2), Vector3(0, 0.28, 0.28), Color("#6cc444")],
		[Vector3(0.09, 0.09, 0.09), Vector3(0.12, 0.42, 0.3), Color("#ffffff")],
		[Vector3(0.09, 0.09, 0.09), Vector3(-0.12, 0.42, 0.3), Color("#ffffff")],
		[Vector3(0.045, 0.05, 0.04), Vector3(0.12, 0.43, 0.38), Color("#111111")],
		[Vector3(0.045, 0.05, 0.04), Vector3(-0.12, 0.43, 0.38), Color("#111111")],
		[Vector3(0.12, 0.06, 0.22), Vector3(0.28, 0.08, -0.12), Color("#4f9a30")],
		[Vector3(0.12, 0.06, 0.22), Vector3(-0.28, 0.08, -0.12), Color("#4f9a30")],
		[Vector3(0.2, 0.08, 0.2), Vector3(0, 0.1, 0.05), Color("#f2e6a0")]])
	var fm := _flat(Color(1, 1, 1), true)
	_emit({"n": 500, "life": 2.6, "mesh": frog, "mat": fm, "box": Vector3(45, 10, 45), "at": Vector3(0, 22, 0), "dir": Vector3.DOWN, "spread": 8,
		"v": Vector2(8, 11), "spin": true, "s": Vector2(0.9, 1.4), "shadow": true})
	_emit({"n": 320, "life": 30.0, "pre": 30.0, "mesh": frog, "mat": fm, "box": Vector3(38, 0.01, 38), "at": Vector3(0, 0.02, 0), "v": Vector2.ZERO,
		"spin": true, "s": Vector2(0.9, 1.4), "shadow": true})
	_emit({"n": 3000, "life": 1.1, "mesh": _box(0.03, 0.8, 0.03), "mat": _flat(Color(0.8, 0.88, 0.85, 0.3)), "box": Vector3(60, 14, 60),
		"at": Vector3(0, 30, 0), "dir": Vector3.DOWN, "v": Vector2(36, 42), "align": true})

static func _dragon() -> void:
	_light(Color("#c9905a"), Color("#a07a6a"), 0.5, Color("#ffb070"), 1.7)
	_grade(0.95, 1.12, Color(1.1, 0.92, 0.8), Color(0.02, 0.005, 0.0), 0.5)
	tgt.fog0 = Vector2(70, 260)
	tgt.fx["snow"] = 0.4
	pm.set_shader_parameter("snow_col", Vector3(0.62, 0.6, 0.58))
	pm.set_shader_parameter("snow_shade", Vector3(0.32, 0.3, 0.32))
	# l'ombre du dragon balaie la rue
	var half := [Vector2(0, 9), Vector2(0.7, 7.6), Vector2(0.9, 6), Vector2(1.2, 4), Vector2(1.5, 2.5), Vector2(5, 4.2), Vector2(9, 4.8),
		Vector2(12.5, 4.2), Vector2(10.4, 1.8), Vector2(8.2, 1.2), Vector2(7.6, -0.6), Vector2(5.8, 0.1), Vector2(4.9, -1.5), Vector2(3.0, -0.8),
		Vector2(1.4, -2.0), Vector2(0.9, -5), Vector2(0.55, -8), Vector2(0.3, -11), Vector2(0, -13.5)]
	var out := half.duplicate()
	for i in range(half.size() - 2, 0, -1):
		out.append(Vector2(-half[i].x, half[i].y))
	# silhouette peinte dans une texture, projetée d'en haut par la passe écran (sol et toits)
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var poly := PackedVector2Array()
	for v in out:
		poly.append(Vector2(v.x + 14.0, 11.5 - v.y) * (n / 28.0))
	for y in n:
		for x in n:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
				img.set_pixel(x, y, Color(0, 0, 0, 1))
	img.resize(n / 2, n / 2, Image.INTERPOLATE_BILINEAR)
	img.resize(n, n, Image.INTERPOLATE_CUBIC)
	pm.set_shader_parameter("shade_tex", ImageTexture.create_from_image(img))
	tgt.fx["shade_k"] = 0.72
	shade_p = Vector2(5, -9)
	shade_a = 2.3
	_place_shade()
	# cendres et braises
	_emit({"n": 2500, "life": 8.0, "mesh": _quad(0.14), "mat": _flat(Color(0.35, 0.33, 0.32, 0.8)), "box": Vector3(55, 12, 55), "at": Vector3(0, 14, 0),
		"dir": Vector3(0.2, -1, 0.1), "spread": 15, "v": Vector2(1.5, 3.0), "turb": 0.2, "spin": true})
	_emit({"n": 500, "life": 5.0, "mesh": _quad(0.2), "mat": _glow_mat(Color("#ff8a30"), 2.4, 0.3), "box": Vector3(50, 10, 50), "at": Vector3(0, 10, 0),
		"dir": Vector3(0.2, -1, 0.1), "spread": 25, "v": Vector2(1.0, 3.0), "turb": 0.3, "ramp": [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 0.3, 0.1, 0)]})

# ================================================================ en jeu
## Rotation : temps clair les 10 premières minutes, puis un temps tiré (`ODDS`) tous les 2 à 4 min,
## qui dure 54 à 90 s (DUR_K) ; annonce une minute avant, fondu de 15 s. Magiques dès le niveau 3 du donjon,
## lune de sang et dragon dès le niveau 5. Règles : fonctions de requête (`prod_k`, `chance_bonus`…)
## appelées par les bâtiments, la grotte et les héros ; effets propres dans `_play` (vent, fées, ramassables).

## rotation des temps en jeu (false : toujours « Grand beau » ; F6, --meteo et --meteocycle marchent encore)
const ENABLED := false
const FADE := 15.0
const FIRST := 600.0
## poids du tirage (planche : beau temps 30, soit l'intervalle entre deux temps)
const ODDS := {"pluie": 16, "vent": 12, "brouillard": 9, "orage": 7, "neige": 7, "canicule": 7,
	"fees": 3, "or": 2, "aurore": 2, "etoiles": 2, "grenouilles": 2, "sang": 1, "dragon": 1}
## niveau du donjon à ouvrir avant de tirer ce temps
const GATE := {"fees": 3, "or": 3, "aurore": 3, "etoiles": 3, "grenouilles": 3, "sang": 5, "dragon": 5}
## annonce, puis effets (fiche du jeton et bannière des temps magiques)
const INFO := {
	"clair": ["", []],
	"pluie": ["Le ciel se couvre : une averse arrive.", ["Champs, ferme et mandragores +30 %", "Chope en terrasse mouillée : moins de plaisir"]],
	"orage": ["Gros nuages noirs à l'horizon : un orage approche !", ["Champs, ferme et mandragores +30 %", "La foudre ferme un bâtiment 15 s", "Chope en terrasse mouillée : moins de plaisir"]],
	"vent": ["Les girouettes s'affolent : grand vent en approche.", ["Le vent emporte les saletés des rues", "Rangers : −10 % de réussite (flèches déviées)"]],
	"neige": ["Il fait un froid de gobelin : la neige arrive.", ["Chope réchauffante : +1 or par chope", "Les héros mangent deux fois plus", "Champs d'orge à l'arrêt"]],
	"brouillard": ["Une brume monte du lac…", ["Les monstres n'y voient rien : +5 % de réussite au donjon"]],
	"canicule": ["Le soleil tape de plus en plus fort : canicule en vue.", ["Deux chopes par passage en terrasse", "Files d'attente deux fois plus agaçantes", "Fontaines deux fois plus appréciées"]],
	"or": ["Le ciel tinte bizarrement…", ["Des tas d'écus tombent dans les rues", "Cliquez-les (+10 or) avant que les héros ne se servent"]],
	"aurore": ["Les mages sentent un picotement dans l'air.", ["Recherches de la ville et du donjon ×1,5", "Alambic ×2", "Deux fois plus de magiciens"]],
	"etoiles": ["Les astrologues sortent leurs longues-vues…", ["Des cristaux d'étoile tombent : clic +50 or", "Un héros qui en trouve un fait un vœu (+10)"]],
	"fees": ["Ça sent la rose et la poudre de perlimpinpin.", ["Files d'attente sans agacement", "Rucher et mandragores ×2", "Les fées boivent la bière : −1 % toutes les 12 s"]],
	"sang": ["La lune rougit. Les monstres hurlent.", ["Monstres enragés : −15 % de réussite", "XP et butin ×2", "Héros de Renom ×3"]],
	"grenouilles": ["Ça coasse dans les nuages…", ["Grenouilles dans les rues : les héros râlent", "Un baiser, parfois, et pouf : un Héros de Renom"]],
	"dragon": ["Une ombre immense passe au loin…", ["Panique sous l'ombre du dragon", "Il perd une écaille : clic +80 or"]],
}

static var played := 0.0
static var wait := FIRST
static var next := ""
static var fade_dir := 0
## tests : délais courts
static var quick := false
static var last := "clair"
## tests : effets constatés pendant le temps en cours
static var seen := {}
static var demo_done := false
## bâtiments frappés par la foudre -> secondes de fermeture
static var zapped := {}
## ramassables : {n, p, kind, t}
static var loot: Array = []
static var loot_t := 0.0
static var play_t := 0.0
static var kissed := false
static var scale_done := false
static var spooked := {}
static var chip: Array = []
static var chip_id := ""
static var _icons := {}

## Le temps `w` est-il en cours (au moins à moitié installé) ?
static func is_wx(w: String) -> bool:
	return id == w and wk >= 0.5

static func on() -> bool:
	return id != "clair" and wk >= 0.5

static func _floor_open(n: int) -> bool:
	return G.cave != null and G.cave.floors.size() >= n and G.cave.floors[n - 1].open

static func _draw() -> String:
	if quick:
		var ks: Array = ODDS.keys()
		return ks[(ks.find(id) + 1) % ks.size()] if id != "clair" else ks[(ks.find(last) + 1) % ks.size()]
	var tot := 0
	var opts := []
	for w in ODDS:
		if w == id or (GATE.has(w) and not quick and not _floor_open(GATE[w])):
			continue
		opts.append(w)
		tot += ODDS[w]
	var r := randf() * tot
	for w in opts:
		r -= ODDS[w]
		if r <= 0:
			return w
	return "pluie"

## durée des intempéries : 30 % des 3 à 5 min d'origine (54 à 90 s)
const DUR_K := 0.3

## Commande du mage : le temps `w` arrive dans ORDER_WAIT s s'il fait beau (vrai), sinon juste après le temps en cours.
const ORDER_WAIT := 12.0
static var queued := ""
static var told := false
static func order(w: String) -> bool:
	if id == "clair" and fade_dir == 0:
		next = w
		told = true
		wait = minf(wait, ORDER_WAIT)
		G.message("Météo : " + INFO[w][0], 5)
		return true
	queued = w
	return false

## La rotation ne tourne que si la Tour du mage fou est en service (ou ENABLED).
static var woke := false
static func cycle_on() -> bool:
	return ENABLED or G.mage() != null

static func _step_cycle(dt: float) -> void:
	if hold or not G.started or G.over or G.main.shot_path != "":
		return
	if not cycle_on() and not quick and id == "clair":
		woke = false
		return
	# le mage vient de prendre son poste : le premier temps détraqué ne tarde pas
	if not woke:
		woke = true
		if not ENABLED and not quick and id == "clair" and next == "":
			wait = minf(wait, D.MAGE_FIRST + 60.0)
	played += dt
	if fade_dir != 0:
		var k := clampf(wk + fade_dir * dt / (3.0 if quick else FADE), 0.0, 1.0)
		_apply(k)
		if fade_dir > 0 and k >= 1.0:
			fade_dir = 0
		elif fade_dir < 0 and k <= 0.0:
			fade_dir = 0
			_begin(next)
		return
	wait -= dt
	# lunette du mage : le temps suivant est tiré dès le début (Mage.forecast), annoncé à tous une minute avant
	var soon: bool = wait < (6.0 if quick else 60.0)
	if next == "" and (soon or (not quick and G.mage() != null)):
		next = "clair" if id != "clair" else (queued if queued != "" else _draw())
		if id == "clair":
			queued = ""
		told = false
	if not told and next != "" and soon:
		told = true
		if id != "clair":
			last = id
		if next != "clair":
			G.message("Météo : " + INFO[next][0], 5)
	if wait <= 0.0 and next != "":
		if id == "clair":
			_begin(next)
		else:
			G.message("Le %s se dissipe." % WX[id].n.to_lower() if id in ["vent", "brouillard"] else "Fin : %s." % WX[id].n.to_lower(), 4)
			fade_dir = -1

static func _begin(w: String) -> void:
	if quick and id != "clair":
		print("[meteo]   %s : %s" % [id, seen])
	seen.clear()
	set_weather(w, 0.0)
	next = ""
	kissed = false
	scale_done = false
	spooked.clear()
	if w == "clair":
		wait = (8.0 if quick else (ORDER_WAIT if queued != "" else U.rnd(120, 240)))
		return
	wait = (14.0 if quick else U.rnd(180, 300) * DUR_K)
	if quick:
		print("[meteo] t=%d %s" % [played, w])
	fade_dir = 1
	var lines := []
	for l in INFO[w][1]:
		lines.append([l, ""])
	if WX[w].magic:
		Fx.sfx("magic", null)
		G.hud.reward("✦ " + WX[w].n + " ✦", lines, 7.0)
	else:
		G.message("%s : %s." % [WX[w].n, ", ".join(INFO[w][1]).to_lower()], 7)

## Test : passe tout de suite au temps `w` (F6 en jeu, sans fondu).
static func force(w: String) -> void:
	_begin(w)
	if w != "clair":
		fade_dir = 0
		_apply(1.0)

# ---------------------------------------------------------------- règles (requêtes)

## Cadence d'un bâtiment de production.
static func prod_k(b) -> float:
	if zapped.has(b):
		return 0.0
	if not on():
		return 1.0
	match id:
		"pluie", "orage":
			if b.id in ["champ", "ferme", "mandragore"]:
				return 1.3
		"neige":
			if b.id == "champ":
				return 0.0
		"aurore":
			if b.id == "alambic":
				return 2.0
		"fees":
			if b.id in ["rucher", "mandragore"]:
				return 2.0
	return 1.0

## Un bâtiment frappé par la foudre reste fermé un moment.
static func shut(b) -> bool:
	return zapped.has(b)

## Réussite au donjon.
static func chance_bonus(ms: Array) -> float:
	if not on():
		return 0.0
	match id:
		"brouillard":
			return 0.05
		"vent":
			return -0.10 * ms.filter(func(m): return m.cls == "ranger").size() / maxf(1.0, ms.size())
		"sang":
			return -0.15
	return 0.0

## XP et butin (lune de sang).
static func loot_k() -> float:
	return (2.0 if is_wx("sang") else 1.0) * Mage.loot_k()

static func renown_k() -> float:
	return 3.0 if is_wx("sang") else 1.0

## Faim des héros (neige).
static func eat_k() -> int:
	return 2 if is_wx("neige") else 1

## Agacement dans les files (canicule ×2, fées : aucun).
static func line_k() -> float:
	if is_wx("canicule"):
		return 2.0
	return 1.0

static func calm() -> bool:
	return is_wx("fees") or Mage.on("torpeur")

## Recherches payées en or (aurore).
static func study_k(slot: String) -> float:
	return 1.5 if slot != "heros" and is_wx("aurore") else 1.0

## Poids d'une classe à l'arrivée (aurore : magiciens ×2).
static func cls_extra(k: String) -> int:
	return 2 if k == "magicien" and is_wx("aurore") else 0

## Décor : la fontaine rafraîchit pendant la canicule.
static func decor_k(bid: String) -> float:
	return 2.0 if bid == "fontaine" and is_wx("canicule") else 1.0

## Chope servie en terrasse.
static func on_chope(a, b) -> void:
	if not on():
		return
	seen.chope = seen.get("chope", 0) + 1
	match id:
		"pluie", "orage":
			a.mood(-2, "meteo")
			if a.bt <= 0 and randf() < 0.2:
				a.say(U.pick(["Elle est coupée à l'eau de pluie, ta bière.", "Plus il pleut, plus elle déborde.", "Une terrasse… sous l'averse. Génial."]), 2.5, "sad")
		"neige":
			if a.purse >= 1:
				a.purse -= 1
				G.add_gold(1, null, true, "meteo")
				if a.bt <= 0 and randf() < 0.2:
					a.say(U.pick(["Ah, ça réchauffe !", "Une chope chaude, une !", "Avec la cannelle, je paie le double."]), 2.5, "win")
		"canicule":
			if G.beer > 0 and a.pay(D.B.taverne.price):
				G.take_beer(1, a.tb)
				a.tipsy += 1.0
				if a.bt <= 0 and randf() < 0.25:
					a.say(U.pick(["Une autre ! Vite, je fonds !", "Il fait soif !", "Deux d'un coup, c'est médical."]), 2.5, "win")

# ---------------------------------------------------------------- effets en jeu

static func _play(dt: float) -> void:
	play_t += dt
	if play_t < 1.0:
		return
	play_t = 0.0
	match id:
		"vent":
			if G.city.dirt.size() and randf() < 0.3:
				var d: Dictionary = U.pick(G.city.dirt)
				if d.by == null:
					Fx.smoke(d.p + Vector3(0, 0.3, 0), 0xc9b48b, 0.6)
					G.city.remove_dirt(d)
					seen.vent = seen.get("vent", 0) + 1
		"fees":
			if randf() < 1.0 / 12.0 and G.beer > 0:
				var n := maxi(1, G.beer / 100)
				G.take_beer(n)
				var tv = G.taverne()
				if tv != null:
					Lbl.float_text(tv.pos + Vector3(0, 3.6, 0), "Les fées boivent : −%d bière" % n)
		"or":
			if loot.filter(func(l): return l.kind == "or").size() < 8 and randf() < 0.25:
				_drop("or")
		"etoiles":
			if loot.filter(func(l): return l.kind == "etoile").size() < 3 and randf() < 0.05:
				_drop("etoile")
		"grenouilles":
			if loot.filter(func(l): return l.kind == "grenouille").size() < 14 and randf() < 0.5:
				_drop("grenouille")
		"dragon":
			if not scale_done and wk >= 1.0 and randf() < 0.05:
				scale_done = true
				_drop("ecaille")
				G.message("Une écaille de dragon tombe dans la rue ! Cliquez-la avant qu'un héros ne la ramasse.", 5)
			var c := _center()
			var sp := Vector3(c.x + shade_p.x, 0, c.z + shade_p.y)
			for a in G.advs:
				if a.g.visible and not spooked.has(a) and U.fdist(a.g.position, sp) < 14.0:
					spooked[a] = true
					seen.panique = seen.get("panique", 0) + 1
					a.mood(-3, "meteo")
					if randf() < 0.4:
						a.say(U.pick(["UN DRAGON !", "Pas moi ! Pas moi !", "Il a l'air… affamé.", "Je me suis jamais senti si croustillant."]), 2.5, "sad")

## Foudre : frappe un bâtiment au hasard (fermé 15 s). Faux s'il n'y a rien à frapper.
static func _zap() -> bool:
	if not on():
		return false
	var bs := G.buildings.filter(func(b): return b.build_k >= 1.0 and not D.DECOR.has(b.id) and not D.WALLISH.has(b.id) and b.id != "taverne" and not zapped.has(b))
	if bs.is_empty() or randf() < 0.4:
		return false
	var b = U.pick(bs)
	seen.zap = seen.get("zap", 0) + 1
	strike(b.pos)
	zapped[b] = 15.0
	Fx.sfx("crash", b.pos)
	Lbl.float_text(b.pos + Vector3(0, 3.6, 0), "Foudroyé !")
	G.message("La foudre frappe : %s fermé 15 s le temps d'éteindre le toit." % D.B[b.id].name, 4)
	return true

# ---------------------------------------------------------------- ramassables

static func _road_spot() -> Variant:
	var vis := G.advs.filter(func(a): return a.g.visible and a.entered)
	for i in 16:
		var p: Vector3
		var roll := randf()
		if roll < 0.45 or (hold and i < 14):
			p = _center() + Vector3(U.rnd(-14, 14), 0, U.rnd(-14, 14))
		elif vis.size() and roll < 0.85:
			p = U.pick(vis).g.position + Vector3(U.rnd(-6, 6), 0, U.rnd(-6, 6))
		elif G.ROADS.size():
			var xz: PackedStringArray = (U.pick(G.ROADS.keys()) as String).split(",")
			p = Vector3(float(xz[0]), 0, float(xz[1]))
		else:
			return null
		var k := Nav.idx_of(p)
		if Nav.RG[k]:
			var c := Nav.cell_pos(k)
			return Vector3(c.x + U.rnd(-0.5, 0.5), U.height_at(c.x, c.z), c.z + U.rnd(-0.5, 0.5))
	return null

static func _drop(kind: String) -> void:
	var p = _road_spot()
	if p == null:
		return
	var n := Node3D.new()
	n.position = p
	n.rotation.y = U.rnd(0, TAU)
	var o := {"cast": false}
	match kind:
		"or":
			for q in [[0, 0.06, 0, 0.32], [0.05, 0.18, -0.03, 0.26], [-0.02, 0.3, 0.02, 0.2]]:
				Gfx.part(n, Gfx.cyl(q[3], q[3], 0.12, 12), 0xf5b82e, q[0], q[1], q[2], o)
			Gfx.part(n, Gfx.cyl(0.14, 0.14, 0.05, 10), 0xffd447, 0.32, 0.03, 0.2, o).rotation.z = 0.3
			n.scale = Vector3.ONE * 1.7
			var gc := MeshInstance3D.new()
			gc.mesh = _quad(2.0)
			gc.material_override = _glow_mat(Color("#ffc94a"), 1.3)
			gc.position.y = 0.35
			n.add_child(gc)
		"etoile":
			var m := Gfx.part(n, Gfx.cone(0.32, 0.9, 6), 0xbfe8ff, 0, 0.75, 0, o)
			m.rotation.z = 0.25
			Gfx.part(n, Gfx.cone(0.22, 0.6, 6), 0xe9f7ff, 0.3, 0.3, 0.1, o).rotation.z = -0.5
			var gl := MeshInstance3D.new()
			gl.mesh = _quad(2.6)
			gl.material_override = _glow_mat(Color("#9fd8ff"), 1.6)
			gl.position.y = 0.6
			n.add_child(gl)
		"grenouille":
			var body := Gfx.part(n, Gfx.sph(0.2, 10), 0x5aa83a, 0, 0.16, 0, o)
			body.scale = Vector3(1.2, 0.8, 1.0)
			for x in [-0.09, 0.09]:
				Gfx.part(n, Gfx.sph(0.07, 8), 0xf3ead6, x, 0.3, 0.1, o)
				Gfx.part(n, Gfx.sph(0.035, 6), 0x1a1a1a, x, 0.31, 0.15, o)
		"ecaille":
			var s := Gfx.part(n, Gfx.sph(0.55, 12), 0xb03a2a, 0, 0.12, 0, o)
			s.scale = Vector3(1.0, 0.25, 1.3)
			Gfx.part(n, Gfx.sph(0.3, 10), 0xe06a3a, 0, 0.2, 0.15, o).scale = Vector3(1.0, 0.3, 1.2)
	G.world.add_child(n)
	var y0 := n.position.y
	if kind != "grenouille":
		n.position.y += 14.0
		G.anim(0.6 + randf() * 0.3, func(k): n.position.y = y0 + 14.0 * (1.0 - k * k), func(): Fx.smoke(n.position, 0xffe9a8 if kind == "or" else 0xcfefff, 0.5), n)
	loot.append({"n": n, "p": p, "kind": kind, "t": 0.0, "hop": U.rnd(0, 3)})

## Capture : quelques ramassables du temps en cours posés dans les rues.
static func demo() -> void:
	var k: String = {"or": "or", "etoiles": "etoile", "grenouilles": "grenouille", "dragon": "ecaille"}.get(id, "")
	if k != "":
		for i in (1 if k == "ecaille" else 8):
			_drop(k)

static func _take(l: Dictionary) -> void:
	loot.erase(l)
	if is_instance_valid(l.n):
		l.n.queue_free()

static func _clear_loot() -> void:
	for l in loot.duplicate():
		_take(l)

static func _step_loot(dt: float) -> void:
	if loot.is_empty():
		return
	loot_t += dt
	var check := loot_t > 0.25
	if check:
		loot_t = 0.0
	for l in loot.duplicate():
		l.t += dt
		if l.t > (60.0 if l.kind == "ecaille" else 40.0):
			Fx.smoke(l.p, 0xd9d4cf, 0.5)
			_take(l)
			continue
		if l.kind == "grenouille" and is_instance_valid(l.n):
			l.hop -= dt
			if l.hop <= 0.0:
				l.hop = U.rnd(1.5, 4)
				var to: Vector3 = l.p + Vector3(U.rnd(-0.8, 0.8), 0, U.rnd(-0.8, 0.8))
				if Nav.RG[Nav.idx_of(to)]:
					var from: Vector3 = l.p
					l.p = to
					var n: Node3D = l.n
					n.look_at(Vector3(to.x, n.position.y, to.z) + (to - from), Vector3.UP, true)
					G.anim(0.35, func(k): n.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.5, 0), Callable(), n)
		if not check:
			continue
		for a in G.advs:
			if not a.g.visible or U.fdist(a.g.position, l.p) > 0.9:
				continue
			_hero_finds(a, l)
			break

static func _hero_finds(a, l: Dictionary) -> void:
	seen[l.kind] = seen.get(l.kind, 0) + 1
	match l.kind:
		"or":
			_take(l)
			a.purse += 5
			a.mood(3, "meteo")
			Lbl.float_text(l.p + Vector3(0, 2.2, 0), "+5 bourse")
			Fx.sfx("coin", l.p)
			if a.bt <= 0 and randf() < 0.4:
				a.say(U.pick(["De l'or par terre ! Quelle ville !", "C'est mon jour de chance.", "Personne n'a rien vu."]), 2.5, "win")
		"etoile":
			_take(l)
			a.mood(10, "meteo")
			Fx.sfx("magic", l.p)
			Fx.burst(l.p + Vector3(0, 1, 0), 0xbfe8ff, 1.2)
			a.say(U.pick(["Je fais un vœu !", "Un éclat d'étoile ! Je souhaite… une épée en or.", "Que ma mère soit fière de moi !"]), 3, "win")
		"ecaille":
			_take(l)
			a.purse += 40
			a.mood(8, "meteo")
			a.say("Une écaille de dragon ! Je vais la revendre une fortune.", 3, "win")
			G.message("Un héros a ramassé l'écaille de dragon. Trop tard !", 4)
		"grenouille":
			if l.get("met", {}).has(a):
				return
			if not l.has("met"):
				l.met = {}
			l.met[a] = true
			if not kissed and randf() < 0.05 and not a.naked:
				kissed = true
				_take(l)
				a.say("Bon… pour la science.", 2.5)
				var p: Vector3 = l.p
				G.later(1.2, func():
					Fx.puff(p + Vector3(0, 0.6, 0), "POUF !", 0xbfeeb0, 12)
					Fx.sfx("magic", p)
					G.force_renown = true
					G.spawn_adventurer(1)
					G.force_renown = false
					G.message("Un baiser à une grenouille… et POUF ! Un Héros de Renom arrive en ville !", 6))
				return
			a.mood(-1, "meteo")
			if a.bt <= 0 and randf() < 0.3:
				a.say(U.pick(["Une grenouille dans ma botte !", "Croâ toi-même.", "Elle me regarde bizarrement.", "Il pleut des grenouilles et c'est MOI qu'on regarde de travers ?"]), 2.5, "sad")

## Clic du joueur sur un ramassable (écus, cristal, écaille, grenouille).
static func click(sp: Vector2) -> bool:
	if loot.is_empty() or G.main == null:
		return false
	var best = null
	var bd := 36.0
	for l in loot:
		var d: float = G.main.screen_of(l.p + Vector3(0, 0.4, 0)).distance_to(sp)
		if d < bd:
			bd = d
			best = l
	if best == null:
		return false
	var p: Vector3 = best.p + Vector3(0, 1.2, 0)
	match best.kind:
		"or":
			G.add_gold(10, p, false, "meteo")
		"etoile":
			G.add_gold(50, p, false, "meteo")
			Fx.burst(p, 0xbfe8ff, 1.4)
			Fx.sfx("magic", p)
		"ecaille":
			G.add_gold(80, p, false, "meteo")
			G.message("Écaille de dragon vendue 80 or à un collectionneur peu regardant.", 4)
		"grenouille":
			Fx.puff(p, "Croâ !", 0xbfeeb0, 6)
	_take(best)
	return true

# ---------------------------------------------------------------- jeton du HUD

const ICON_SVG := {
	"sun": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g stroke="#3a2314" stroke-width="2" stroke-linecap="round"><path d="M12 1v3M12 20v3M1 12h3M20 12h3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1"/></g><circle cx="12" cy="12" r="5.5" fill="#ffd447" stroke="#3a2314" stroke-width="2"/></svg>',
	"rain": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M6 15a4 4 0 010-8 6 6 0 0111.3 1.5A3.3 3.3 0 0118 15z" fill="#c8d4e2" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M8 18l-1 3M12 18l-1 3M16 18l-1 3" stroke="#3b7fd1" stroke-width="2" stroke-linecap="round"/></svg>',
	"storm": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M6 14a4 4 0 010-8 6 6 0 0111.3 1.5A3.3 3.3 0 0118 14z" fill="#8a93a6" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M13 13l-3 5h3l-2 5 5-7h-3l2-3z" fill="#ffd447" stroke="#3a2314" stroke-width="1.5" stroke-linejoin="round"/></svg>',
	"wind": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M2 9h13a3 3 0 10-3-3M2 14h18a3 3 0 11-3 3M2 19h8" fill="none" stroke="#3a2314" stroke-width="2.2" stroke-linecap="round"/></svg>',
	"snow": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g stroke="#3a2314" stroke-width="2" stroke-linecap="round"><path d="M12 2v20M3.3 7l17.4 10M3.3 17l17.4-10"/></g><g stroke="#9fd0ff" stroke-width="1.2" stroke-linecap="round"><path d="M12 2v20M3.3 7l17.4 10M3.3 17l17.4-10"/></g></svg>',
	"fog": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 8h15M6 12h15M3 16h13M7 20h10" fill="none" stroke="#3a2314" stroke-width="2.2" stroke-linecap="round"/></svg>',
	"magic": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 1l2.4 7.6L22 11l-7.6 2.4L12 21l-2.4-7.6L2 11l7.6-2.4z" fill="#c9a2ff" stroke="#3a2314" stroke-width="1.8" stroke-linejoin="round"/><circle cx="19" cy="4" r="1.6" fill="#ffd447" stroke="#3a2314"/></svg>',
}
const ICON_OF := {"clair": "sun", "canicule": "sun", "pluie": "rain", "orage": "storm", "vent": "wind", "neige": "snow", "brouillard": "fog"}

## Jeton du temps, en tête du bandeau central.
static func _make_chip() -> void:
	var hud = G.hud
	if hud == null or hud.sky_box == null:
		return
	chip = hud._chip(ICON_SVG.sun, "météo", "Météo", 30)
	hud.sky_box.add_child(chip[0])
	hud.sky_box.move_child(chip[0], 0)
	chip[0].custom_minimum_size.x = 150
	# deux lignes : le temps, puis sa durée ou le suivant
	chip[3].vertical = true
	chip[3].add_theme_constant_override("separation", -2)
	chip[1].add_theme_font_override("font", Registre.txt)
	chip[1].add_theme_font_size_override("font_size", 18)
	chip[2].add_theme_font_size_override("font_size", 14)
	chip[2].add_theme_color_override("font_color", Color(Registre.ENCRE, 0.65))

static func _render_chip() -> void:
	if chip.is_empty():
		_make_chip()
		if chip.is_empty():
			return
	var shown := id if wk >= 0.5 or fade_dir > 0 else "clair"
	var p: Control = chip[0]
	p.visible = G.started
	var l: Label = chip[1]
	var c: Label = chip[2]
	l.text = WX[shown].n
	if next != "" and next != "clair":
		c.text = "→ %s dans %d s" % [WX[next].n.to_lower(), maxi(0, ceili(wait))]
	elif shown != "clair":
		c.text = "encore %d min" % maxi(1, ceili(wait / 60.0)) if fade_dir == 0 else "s'installe…"
	else:
		c.text = "météo"
	if chip_id != shown:
		chip_id = shown
		var ic: String = ICON_OF.get(shown, "magic")
		if not _icons.has(ic):
			_icons[ic] = G.hud.icon(ICON_SVG[ic], 1.5)
		var tr: TextureRect = p.get_child(0).get_child(0)
		tr.texture = _icons[ic]
		var tip := "Météo : %s" % WX[shown].n
		for t in INFO[shown][1]:
			tip += "\n• " + t
		if shown == "clair":
			tip += "\nRien à signaler. Les temps magiques arrivent avec le niveau 3 du donjon."
		p.tooltip_text = tip
