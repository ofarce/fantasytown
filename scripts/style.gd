class_name Style
## Directions artistiques commutables (prototype) : lancer avec « -- --style=1..5 ».
## 0 = rendu d'origine, 1 = Bulles & Baffes, 2 = Papier découpé, 3 = Coffre à jouets,
## 4 = Le Grand Livre de comptes, 5 = Crépuscule cupide.

static var id := 0

const NAMES := ["Origine", "Bulles & Baffes", "Papier découpé", "Coffre à jouets", "Le Grand Livre de comptes", "Crépuscule cupide"]
const INK_PALETTE := ["#b5321c", "#2f4f8f", "#4f7a4a", "#c99a25", "#f6ecd0", "#2b1a0e", "#7a5530", "#b9ad94"]

static func outline_on() -> bool:
	return id != 3 and id != 5

static func outline_color() -> Color:
	match id:
		1: return Color("#1a0f08")
		2: return Color("#fffaf0")
		4: return Color("#3a2410")
	return U.col(0x1e1220)

static func outline_grow() -> float:
	match id:
		1: return 0.075
		2: return 0.04
		4: return 0.05
	return 0.045

## L'herbe en brins ne colle qu'aux rendus « naturels ».
static func grass() -> bool:
	return id == 0 or id == 1 or id == 5

## Transforme une couleur de pièce selon la palette du style.
static func tint(c: Color) -> Color:
	var a := c.a
	match id:
		1:
			c.s = minf(1.0, c.s * 1.15)
		2:
			c.s *= 0.72
			c = c.lerp(Color("#fbf3e4"), 0.24)
		3:
			c.s = minf(1.0, c.s * 1.3)
			c.v = minf(1.0, c.v * 1.08)
		4:
			var best := c
			var bd := 9.0
			for h in INK_PALETTE:
				var p := Color(h)
				var d := Vector3(p.r - c.r, p.g - c.g, p.b - c.b).length_squared()
				if d < bd:
					bd = d
					best = p
			c = c.lerp(best, 0.6)
	c.a = a
	return c

## Modèle d'éclairage des matériaux standards.
static func apply_mat(m: BaseMaterial3D) -> void:
	match id:
		2, 5:
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		3:
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
			m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			m.roughness = 0.3
			m.metallic_specular = 0.7

## Adapte le code des shaders du monde (terrain, herbe).
static func shader_code(src: String) -> String:
	if id == 2 or id == 3 or id == 5:
		src = src.replace("diffuse_toon", "diffuse_lambert")
	if id == 5:
		src = src.replace("ALBEDO =", "NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));\n\tALBEDO =")
	return src

## Style 5 : normales à plat (facettes).
static func fix_mesh(m: Mesh) -> Mesh:
	if id != 5 or m == null or m.get_surface_count() == 0:
		return m
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn := PackedVector3Array()
	if arr[Mesh.ARRAY_NORMAL] != null:
		nn = arr[Mesh.ARRAY_NORMAL]
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = arr[Mesh.ARRAY_INDEX]
	var n := idx.size() if idx.size() > 0 else v.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, n - 2, 3):
		var i0 := idx[t] if idx.size() > 0 else t
		var i1 := idx[t + 1] if idx.size() > 0 else t + 1
		var i2 := idx[t + 2] if idx.size() > 0 else t + 2
		var fn := (v[i1] - v[i0]).cross(v[i2] - v[i0])
		if fn.length_squared() < 1e-12:
			continue
		fn = fn.normalized()
		if nn.size() == v.size() and fn.dot(nn[i0] + nn[i1] + nn[i2]) < 0:
			fn = -fn
		for i in [i0, i1, i2]:
			st.set_normal(fn)
			st.add_vertex(v[i])
	return st.commit()

static func _tri(st: SurfaceTool, inn: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Godot : face avant = sens horaire (produit vectoriel vers l'intérieur)
	if (b - a).cross(c - a).dot(a + b + c) > 0:
		var x := b
		b = c
		c = x
	for p in [a, b, c]:
		var nrm: Vector3 = p - p.clamp(-inn, inn)
		st.set_normal(nrm.normalized())
		st.add_vertex(p)

## Style 3 : boîte aux arêtes arrondies (chanfrein + normales lissées).
static func bevel_box(w: float, h: float, d: float) -> Mesh:
	var hs := Vector3(w, h, d) * 0.5
	var b := minf(0.14, minf(hs.x, minf(hs.y, hs.z)) * 0.45)
	var inn := hs - Vector3(b, b, b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in 3:
		var u := (a + 1) % 3
		var w2 := (a + 2) % 3
		for s in [-1.0, 1.0]:
			var q: Array[Vector3] = []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[a] = s * hs[a]
				p[u] = k[0] * inn[u]
				p[w2] = k[1] * inn[w2]
				q.append(p)
			_tri(st, inn, q[0], q[1], q[2])
			_tri(st, inn, q[0], q[2], q[3])
			for s2 in [-1.0, 1.0]:
				var e: Array[Vector3] = []
				for k in [[0, -1], [0, 1], [1, 1], [1, -1]]:
					var p := Vector3.ZERO
					if k[0] == 0:
						p[a] = s * hs[a]
						p[u] = s2 * inn[u]
					else:
						p[a] = s * inn[a]
						p[u] = s2 * hs[u]
					p[w2] = k[1] * inn[w2]
					e.append(p)
				_tri(st, inn, e[0], e[1], e[2])
				_tri(st, inn, e[0], e[2], e[3])
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var sg := Vector3(sx, sy, sz)
				_tri(st, inn, sg * Vector3(hs.x, inn.y, inn.z), sg * Vector3(inn.x, hs.y, inn.z), sg * Vector3(inn.x, inn.y, hs.z))
	return st.commit()

## Style 5 : lanterne devant chaque bâtiment.
static func light_building(g: Node3D, half: float) -> void:
	if id != 5:
		return
	var L := OmniLight3D.new()
	L.light_color = Color("#ffb85a")
	L.light_energy = 2.6
	L.omni_range = 9.0
	L.omni_attenuation = 1.4
	L.position = Vector3(0, 2.0, half + 1.2)
	g.add_child(L)

## Environnement, soleil et post-traitement.
static func setup(env: Environment, sun: DirectionalLight3D, host: Node) -> void:
	if id == 0:
		return
	var post := ""
	match id:
		1:
			env.background_color = Color("#8fd0f0")
			env.fog_light_color = Color("#8fd0f0")
			env.adjustment_saturation = 1.3
			post = POST_BD
		2:
			env.background_color = Color("#dfe9ee")
			env.fog_light_color = Color("#dfe9ee")
			env.fog_depth_begin = 110
			env.ambient_light_color = Color("#f4f0ff")
			env.ambient_light_energy = 0.95
			env.adjustment_saturation = 0.9
			env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			env.tonemap_exposure = 0.95
			sun.light_color = Color("#fff6e6")
			sun.light_energy = 0.85
			sun.shadow_blur = 3.5
			sun.shadow_opacity = 0.6
			post = POST_PAPER
		3:
			env.background_color = Color("#e2c69a")
			env.fog_light_color = Color("#e2c69a")
			env.fog_depth_begin = 120
			env.adjustment_saturation = 1.3
			env.ambient_light_color = Color("#fff1dc")
			env.ambient_light_energy = 0.75
			sun.light_color = Color("#fff3dc")
			sun.light_energy = 1.25
			post = POST_TOY
		4:
			env.background_color = Color("#ead9b0")
			env.fog_light_color = Color("#ead9b0")
			env.fog_depth_begin = 95
			env.fog_depth_end = 240
			env.glow_enabled = false
			env.adjustment_saturation = 0.95
			env.ambient_light_color = Color("#fff2d6")
			env.ambient_light_energy = 0.85
			sun.light_color = Color("#fff0d0")
			post = POST_INK
		5:
			env.background_color = Color("#1c1830")
			env.fog_light_color = Color("#2a2248")
			env.fog_depth_begin = 100
			env.ambient_light_color = Color("#5a4fb0")
			env.ambient_light_energy = 0.5
			env.glow_intensity = 0.9
			env.glow_bloom = 0.06
			env.glow_hdr_threshold = 0.85
			env.adjustment_saturation = 1.08
			env.tonemap_exposure = 1.0
			sun.light_color = Color("#8f9cff")
			sun.light_energy = 0.42
			post = POST_DUSK
	var cl := CanvasLayer.new()
	cl.layer = -5
	host.add_child(cl)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = POST_HEAD + post
	var sm := ShaderMaterial.new()
	sm.shader = sh
	r.material = sm
	cl.add_child(r)

const POST_HEAD := """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
"""

## Trame de points dans les ombres.
const POST_BD := """
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	float l = luma(c);
	vec2 px = FRAGCOORD.xy;
	vec2 g = fract(vec2(px.x + px.y, px.x - px.y) * 0.707 / 6.5) - 0.5;
	float rad = clamp((0.46 - l) * 1.5, 0.0, 0.46);
	float dots = 1.0 - smoothstep(rad - 0.07, rad + 0.07, length(g));
	dots *= step(0.001, rad);
	c = mix(c, c * vec3(0.42, 0.36, 0.62), dots * 0.7);
	COLOR = vec4(c, 1.0);
}
"""

## Pastel mat et grain de papier.
const POST_PAPER := """
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	float l = luma(c);
	c = mix(vec3(l), c, 0.82);
	c = mix(c, vec3(0.985, 0.955, 0.9), 0.2);
	float gr = hash(floor(FRAGCOORD.xy)) - 0.5;
	float fib = vnoise(FRAGCOORD.xy * vec2(0.05, 0.6)) - 0.5;
	c += gr * 0.035 + fib * 0.03;
	COLOR = vec4(c, 1.0);
}
"""

## Flou de maquette (haut et bas de l'image) et léger vignettage.
const POST_TOY := """
void fragment() {
	float k = smoothstep(0.16, 0.5, abs(SCREEN_UV.y - 0.52));
	vec3 c = textureLod(scr, SCREEN_UV, k * 3.2).rgb;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.35;
	COLOR = vec4(c, 1.0);
}
"""

## Parchemin, encre brune et hachures dans les ombres.
const POST_INK := """
void fragment() {
	vec3 parch = vec3(0.918, 0.851, 0.69);
	vec3 ink = vec3(0.2, 0.12, 0.06);
	vec3 c = texture(scr, SCREEN_UV).rgb;
	float l = luma(c);
	c = mix(vec3(l), c, 0.78);
	c *= mix(vec3(1.0), parch, 0.75);
	c = mix(c, parch, 0.16);
	vec2 px = FRAGCOORD.xy;
	float h1 = smoothstep(0.28, 0.42, abs(fract((px.x + px.y) / 5.5) - 0.5));
	float h2 = smoothstep(0.28, 0.42, abs(fract((px.x - px.y) / 5.5) - 0.5));
	float k1 = smoothstep(0.36, 0.26, l);
	float k2 = smoothstep(0.2, 0.12, l);
	c = mix(c, mix(c, ink, 0.55), k1 * h1);
	c = mix(c, mix(c, ink, 0.55), k2 * h2);
	float blot = vnoise(px * 0.012) * 0.6 + vnoise(px * 0.05) * 0.4;
	c *= 0.93 + blot * 0.1;
	c += (hash(floor(px)) - 0.5) * 0.03;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.4;
	COLOR = vec4(c, 1.0);
}
"""

## Vignettage nocturne.
const POST_DUSK := """
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.7;
	c = mix(c, c * vec3(0.92, 0.9, 1.12), 0.5);
	COLOR = vec4(c, 1.0);
}
"""
