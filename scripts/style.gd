class_name Style
## Directions artistiques. Rendu par défaut : 14, Contrée enchantée (peint à la main).
## « -- --style=0 » rend le rendu toon d'origine, 1 à 15 les autres prototypes.
## Toute direction active aussi les bâtiments détaillés (BDetail).
## Série 2 : 1 Carnet aquarellé, 2 Conte de colombages, 3 Gouache, 4 Seize bits, 5 Conte d'automne.
## Série 3 (fusions de 1, 2 et 5) : 6 Carnet d'octobre, 7 Heure dorée à la plume, 8 Veillée,
## 9 Brume du matin, 10 Conte gravé.

static var id := 14

const NAMES := ["Origine", "Carnet aquarellé", "Conte de colombages", "Gouache", "Seize bits", "Conte d'automne", "Carnet d'octobre", "Heure dorée à la plume", "Veillée", "Brume du matin", "Conte gravé", "Royaume de poche", "Bastion", "Vieille école", "Contrée enchantée", "Plateau de jeu"]

## Ingrédients par style. autumn : part de sol sec et d'arbres roux ; roof : pente des toits ;
## lean : guingois (radians) ; lantern : énergie de la lanterne de façade ; sun : position du soleil ;
## wash : couleurs lavées (aquarelle) ; warm : dominante dorée ; dull : désaturation des pièces.
const CFG := {
	1: {"wash": 1.0},
	2: {"warm": 0.6, "sun": Vector3(-56, 34, 30)},
	5: {"autumn": 1.0, "roof": 1.38, "lean": 0.035, "lantern": 2.4, "sun": Vector3(-50, 26, -34), "dull": 0.3},
	6: {"autumn": 1.0, "roof": 1.3, "lean": 0.03, "lantern": 0.8, "sun": Vector3(-56, 34, 30), "wash": 0.8, "warm": 0.3},
	7: {"autumn": 0.6, "roof": 1.2, "lean": 0.02, "lantern": 0.6, "sun": Vector3(-56, 34, 30), "warm": 0.6},
	8: {"autumn": 1.0, "roof": 1.38, "lean": 0.035, "lantern": 2.8, "sun": Vector3(-50, 24, -34), "dull": 0.25},
	9: {"autumn": 0.8, "roof": 1.3, "lean": 0.03, "lantern": 1.6, "sun": Vector3(-56, 30, 30), "wash": 0.7, "dull": 0.15},
	10: {"autumn": 1.0, "roof": 1.45, "lean": 0.045, "lantern": 1.0, "sun": Vector3(-56, 34, 30), "dull": 0.35},
}

## Série 4 (peint à la main, sans trait) : 11 Royaume de poche, 12 Bastion, 13 Vieille école,
## 14 Contrée enchantée, 15 Plateau de jeu.
## sat/val : couleurs des pièces ; tex : contraste des textures ; res : définition ; bump : relief ;
## grass : vert de l'herbe ; dirt : terre ; patch : taches claires et sombres du sol ;
## roofs : "" (couleurs d'origine), "blue" ou "terra" ; stone : murs en pierre ; scale : embonpoint.
const PAINT := {
	11: {"sat": 1.15, "val": 1.06, "tex": 1.0, "res": 128, "bump": 0.0, "grass": "#479a28", "dirt": "#a8743e", "patch": 0.22, "roofs": "", "scale": 1.08, "roof": 1.3, "over": 1.16, "sun": Vector3(-40, 58, 30), "fov": 30.0, "pitch": 0.0},
	12: {"sat": 1.1, "val": 1.05, "tex": 1.25, "res": 256, "bump": 1.0, "grass": "#347a22", "dirt": "#96683c", "patch": 0.2, "roofs": "blue", "stone": true, "scale": 1.04, "roof": 1.35, "over": 1.14, "sun": Vector3(-46, 50, 30), "fov": 34.0, "pitch": 10.0},
	13: {"sat": 1.35, "val": 1.02, "tex": 1.7, "res": 64, "bump": 0.0, "grass": "#2f8420", "dirt": "#8a5c30", "patch": 0.3, "roofs": "blue", "stone": true, "scale": 1.0, "roof": 1.25, "over": 1.1, "sun": Vector3(-50, 46, 20), "fov": 26.0, "pitch": 18.0},
	14: {"sat": 0.95, "val": 1.1, "tex": 1.1, "res": 256, "bump": 1.4, "grass": "#56802e", "dirt": "#a07a4c", "patch": 0.12, "roofs": "terra", "scale": 1.0, "roof": 1.45, "over": 1.12, "sun": Vector3(-58, 30, 34), "fov": 32.0, "pitch": 4.0},
	15: {"sat": 1.22, "val": 1.06, "tex": 1.1, "res": 128, "bump": 0.6, "grass": "#40962a", "dirt": "#aa7844", "patch": 0.18, "roofs": "", "scale": 1.12, "roof": 1.3, "over": 1.2, "sun": Vector3(-40, 54, 34), "fov": 22.0, "pitch": 12.0},
}

## Bâtiment en cours de fabrication (BMesh.make), pour choisir chaume, tuiles ou pierre.
static var bid := ""
const THATCH_IDS := ["ferme", "champ", "ecurie", "bucheron", "scierie", "mandragore", "brasserie", "fripier"]

## Nature dense (buissons, bosquets, rochers, herbes hautes).
static func lush() -> bool:
	return id == 14

## Couleur d'un brin d'herbe.
static func blade(c: Color) -> Color:
	if not painted():
		return c
	var g := Color(pv("grass", "#55b82e"))
	return Color.from_hsv(g.h + U.rnd(-0.03, 0.02), g.s * U.rnd(0.8, 1.0), g.v * U.rnd(0.85, 1.25))

static func painted() -> bool:
	return id >= 11

static func pv(k: String, def = 0.0):
	return PAINT.get(id, {}).get(k, def)

static func _stone() -> bool:
	return painted() and pv("stone", false) and bid != "" and not THATCH_IDS.has(bid)

## Complément de clé pour le cache des matériaux.
static func mat_key() -> String:
	return "S" if _stone() else ""

## Matières avec relief.
const BUMPY := ["brick", "wood", "thatch", "tile", "rock", "leaf"]

## Matériau peint : texture triplanaire en espace objet, éclairage doux.
static func paint_mat(m: BaseMaterial3D, kind: String) -> void:
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	var res: int = pv("res", 128)
	m.albedo_texture = Tex.get_tex(kind, pv("tex", 1.0), res)
	m.uv1_triplanar = true
	var sc: float = 1.0 / Tex.WORLD.get(kind, 2.0)
	m.uv1_scale = Vector3(sc, sc, sc)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS if res <= 64 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var bump: float = pv("bump", 0.0)
	if bump > 0 and BUMPY.has(kind):
		m.normal_enabled = true
		m.normal_texture = Tex.get_tex(kind, pv("tex", 1.0), res, true)
		m.normal_scale = bump

## Couleur des toits selon le style.
static func roof_color(c: Color) -> Color:
	if not painted():
		return c
	if BLook.ROOF.has(bid):
		return BLook.roof_color(bid, c)
	if THATCH_IDS.has(bid) and pv("roofs", "") != "":
		return Color("#e8a23e").darkened(U.rnd(0.0, 0.08))
	match pv("roofs", ""):
		"blue":
			return Color("#2a4cb0").darkened(U.rnd(0.0, 0.1))
		"terra":
			return Color("#b4532c").lerp(Color("#8a4a34"), U.rnd(0.0, 0.5)) if c.h < 0.2 or c.h > 0.8 or randf() < 0.6 else Color("#5b6470")
	c.v *= 0.86
	c.s = minf(1.0, c.s * 1.05)
	return c

static func cfg(k: String, def: float = 0.0) -> float:
	if painted():
		return pv(k, def) if k == "roof" else def
	return CFG.get(id, {}).get(k, def)

static func detail() -> bool:
	return id > 0

## Contour en coque inversée (les autres styles tracent leurs traits en espace écran, ou n'en ont pas).
static func outline_on() -> bool:
	return id == 0 or id == 4

static func outline_color() -> Color:
	if id == 4:
		return Color("#1a1420")
	return U.col(0x1e1220)

static func outline_grow() -> float:
	return 0.06 if id == 4 else 0.045

static func grass() -> bool:
	return id == 0 or id == 3 or id == 4 or id == 14

## Couleur des pièces (bâtiments, personnages).
static func tint(c: Color) -> Color:
	var a := c.a
	if painted():
		if _stone() and c.s < 0.3 and c.v > 0.78:
			c = Color.from_hsv(0.62, 0.06, 0.66)
		if c.s > 0.12:
			c.s = minf(1.0, c.s * pv("sat", 1.0))
		c.v = minf(1.0, c.v * pv("val", 1.0))
		c.a = a
		return c
	if id == 3:
		c.s = minf(1.0, c.s * 1.12)
	var w := cfg("wash")
	if w > 0:
		c.s *= 1.0 - 0.15 * w
		c = c.lerp(Color("#fff8ea"), 0.1 * w)
	var wm := cfg("warm")
	if wm > 0:
		c = c.lerp(Color(c.r * 1.06, c.g * 0.98, c.b * 0.86), wm)
	var du := cfg("dull")
	if du > 0:
		c.s *= 1.0 - du
		c.v *= 1.0 - du * 0.17
	c.a = a
	return c

## Couleur du sol (sommets du terrain).
static func ground(c: Color) -> Color:
	if painted():
		var g := Color(pv("grass", "#55b82e"))
		var k := clampf((c.g - maxf(c.r, c.b)) * 5.0, 0.0, 1.0)
		var o := Color(c.r, c.g, c.b).lerp(g * (0.72 + 0.38 * c.g), k)
		o.a = 1.0
		return o
	var au := cfg("autumn")
	if au > 0:
		var k := clampf((c.g - maxf(c.r, c.b)) * 4.0, 0.0, 1.0)
		c = c.lerp(Color(c.g * 0.74, c.g * 0.67, c.g * 0.47), k * 0.85 * au)
	if cfg("wash") > 0:
		c = c.lerp(Color("#ddd3b0") if au > 0 else Color("#cfe0a8"), 0.3 * cfg("wash"))
	return c

## Couleur du feuillage (kind : "crown", "pine").
static func flora(c: Color, kind: String) -> Color:
	if painted():
		if kind == "pine":
			return Color.from_hsv(U.rnd(0.36, 0.42), 0.6, U.rnd(0.3, 0.42) * (1.25 if id == 11 or id == 15 else 1.0))
		if id == 11 and randf() < 0.18:
			return Color.from_hsv(U.pick([0.04, 0.92, 0.12]), 0.6, 0.9)
		if id == 14 and randf() < 0.25:
			return Color.from_hsv(U.rnd(0.12, 0.2), 0.65, 0.72)
		return Color.from_hsv(U.rnd(0.27, 0.36), U.rnd(0.6, 0.78), U.rnd(0.5, 0.72) * (1.2 if id == 11 or id == 15 else 0.95))
	var au := cfg("autumn")
	if au <= 0:
		return c
	if kind == "pine":
		return c.lerp(Color.from_hsv(0.28, 0.3, c.v * 0.7), au)
	if randf() < au:
		return Color.from_hsv(U.rnd(0.02, 0.12), U.rnd(0.65, 0.85), U.rnd(0.55, 0.8))
	return c

static func apply_mat(m: BaseMaterial3D) -> void:
	if id == 3 or painted():
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT

static func shader_code(src: String) -> String:
	if id == 3 or painted():
		src = src.replace("diffuse_toon", "diffuse_lambert")
	return src

static func roof_k() -> float:
	return cfg("roof", 1.0)

## Bâtiments de guingois et lanterne de façade.
static func dress_building(g: Node3D, half: float) -> void:
	if painted():
		var k: float = pv("scale", 1.0)
		g.scale = Vector3(k, k, k)
	var ln := cfg("lean")
	if ln > 0:
		g.rotation.z = U.rnd(-ln, ln)
		g.rotation.x = U.rnd(-ln * 0.7, ln * 0.7)
	var e := cfg("lantern")
	if e > 0:
		var L := OmniLight3D.new()
		L.light_color = Color("#ffa850")
		L.light_energy = e
		L.omni_range = 8.0
		L.omni_attenuation = 1.4
		L.position = Vector3(0, 2.0, half + 1.0)
		g.add_child(L)

static func sun_off(def: Vector3) -> Vector3:
	if painted():
		return pv("sun", def)
	return CFG.get(id, {}).get("sun", def)

## brouillard du style (début, fin), repoussé quand la caméra recule (main._place_cam)
static var fog0 := Vector2.ZERO
## matériau du post-traitement (étalonnage), retouché par la météo
static var post_mat: ShaderMaterial

static func _bg(env: Environment, c: Color, fog_begin: float, fog_end: float) -> void:
	fog0 = Vector2(fog_begin, fog_end)
	env.background_color = c
	env.fog_light_color = c
	env.fog_depth_begin = fog_begin
	env.fog_depth_end = fog_end

static func _ssao(env: Environment, radius: float, intensity: float) -> void:
	env.ssao_enabled = true
	env.ssao_radius = radius
	env.ssao_intensity = intensity

## Environnement, soleil, traits en espace écran et post-traitement.
static func setup(env: Environment, sun: DirectionalLight3D, host: Node) -> void:
	if id == 0:
		return
	if painted():
		_setup_painted(env, sun, host)
		return
	var post := ""
	var u := {}
	match id:
		1:
			_bg(env, Color("#f3ecdc"), 92, 170)
			env.ambient_light_color = Color("#fff6ea")
			env.ambient_light_energy = 0.7
			env.adjustment_saturation = 1.0
			env.tonemap_exposure = 0.9
			env.glow_intensity = 0.2
			sun.light_energy = 0.9
			sun.shadow_opacity = 0.55
			sun.shadow_blur = 2.5
			_lines(host, Color("#2a1c14"), 1.4, 0.0018, 1.0)
			post = POST_AQUA
		2:
			_bg(env, Color("#f6d9a2"), 110, 330)
			env.ambient_light_color = Color("#9fb2ee")
			env.ambient_light_energy = 0.62
			env.adjustment_saturation = 1.12
			_ssao(env, 1.6, 2.6)
			sun.light_color = Color("#ffcf8a")
			sun.light_energy = 1.4
			sun.shadow_blur = 2.0
			_lines(host, Color("#4a2812"), 1.0, 0.0, 0.7)
			post = POST_CONTE
		3:
			_bg(env, Color("#9ecbe2"), 150, 330)
			env.ambient_light_energy = 0.75
			env.adjustment_saturation = 1.06
			_ssao(env, 2.0, 2.0)
			sun.light_energy = 1.2
			post = POST_GOUACHE
		4:
			env.adjustment_saturation = 1.2
			env.glow_intensity = 0.25
			sun.shadow_blur = 0.6
			post = POST_PIXEL
		5:
			_bg(env, Color("#3a3648"), 70, 200)
			env.fog_light_color = Color("#5a546e")
			env.ambient_light_color = Color("#8a88c0")
			env.ambient_light_energy = 0.8
			env.adjustment_saturation = 0.9
			env.glow_intensity = 0.8
			env.glow_bloom = 0.05
			env.glow_hdr_threshold = 0.9
			_ssao(env, 2.0, 3.0)
			sun.light_color = Color("#ffc592")
			sun.light_energy = 1.1
			_lines(host, Color("#120c14"), 1.5, 0.0012, 0.95)
			post = POST_AUTOMNE
		6:
			# Carnet d'octobre : l'aquarelle sur papier, à la saison et aux formes du conte d'automne.
			_bg(env, Color("#f3ecdc"), 92, 170)
			env.ambient_light_color = Color("#fff0e0")
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 0.92
			env.glow_intensity = 0.25
			_ssao(env, 1.4, 1.4)
			sun.light_color = Color("#ffd9a0")
			sun.light_energy = 1.05
			sun.shadow_opacity = 0.65
			sun.shadow_blur = 2.5
			_lines(host, Color("#2a1c14"), 1.4, 0.0018, 1.0)
			post = POST_FUSION
			u = {"paper": Color("#f3ecdc"), "soft": 0.3, "papermix": 0.1, "gran": 0.12, "border": 1.0, "sat": 0.9, "shadow_tint": Color(0.92, 0.94, 1.06), "light_tint": Color(1.04, 1.0, 0.94), "contrast": 1.0, "vig": 0.0, "hatch": 0.0}
		7:
			# Heure dorée à la plume : la lumière du conte de colombages, tracée à l'encre.
			_bg(env, Color("#f6d9a2"), 110, 330)
			env.ambient_light_color = Color("#9fb2ee")
			env.ambient_light_energy = 0.62
			env.adjustment_saturation = 1.1
			_ssao(env, 1.6, 2.6)
			sun.light_color = Color("#ffcf8a")
			sun.light_energy = 1.4
			sun.shadow_blur = 2.0
			_lines(host, Color("#2a160c"), 1.3, 0.0014, 0.92)
			post = POST_FUSION
			u = {"paper": Color("#f6e6c4"), "soft": 0.12, "papermix": 0.03, "gran": 0.07, "border": 0.0, "sat": 1.05, "shadow_tint": Color(0.9, 0.94, 1.1), "light_tint": Color(1.06, 1.0, 0.9), "contrast": 1.06, "vig": 0.45, "hatch": 0.0}
		8:
			# Veillée : le soir du conte d'automne, peint à l'aquarelle sur papier bleu nuit.
			_bg(env, Color("#343a56"), 80, 180)
			env.ambient_light_color = Color("#7a80c4")
			env.ambient_light_energy = 0.75
			env.glow_intensity = 0.9
			env.glow_bloom = 0.05
			env.glow_hdr_threshold = 0.9
			_ssao(env, 2.0, 2.4)
			sun.light_color = Color("#ffb596")
			sun.light_energy = 0.6
			sun.shadow_blur = 2.0
			_lines(host, Color("#0e0a14"), 1.4, 0.0016, 0.95)
			post = POST_FUSION
			u = {"paper": Color("#343a56"), "soft": 0.3, "papermix": 0.05, "gran": 0.12, "border": 1.0, "sat": 0.82, "shadow_tint": Color(0.85, 0.86, 1.12), "light_tint": Color(1.08, 0.98, 0.85), "contrast": 1.08, "vig": 0.4, "hatch": 0.0}
		9:
			# Brume du matin : soleil bas dans le brouillard, lavis pâles, lanternes encore allumées.
			_bg(env, Color("#ebe7dc"), 76, 215)
			env.ambient_light_color = Color("#e8ecff")
			env.ambient_light_energy = 0.8
			env.adjustment_saturation = 0.92
			env.glow_intensity = 0.6
			sun.light_color = Color("#ffe2b0")
			sun.light_energy = 0.95
			sun.shadow_opacity = 0.5
			sun.shadow_blur = 3.0
			_lines(host, Color("#3a3038"), 1.2, 0.0018, 0.85)
			post = POST_FUSION
			u = {"paper": Color("#ebe7dc"), "soft": 0.35, "papermix": 0.07, "gran": 0.1, "border": 0.6, "sat": 0.9, "shadow_tint": Color(0.94, 0.96, 1.05), "light_tint": Color(1.03, 1.0, 0.95), "contrast": 0.97, "vig": 0.0, "hatch": 0.0}
		10:
			# Conte gravé : livre de contes ancien, trait noir épais, hachures, teintes sépia.
			_bg(env, Color("#e6d6b0"), 88, 170)
			env.ambient_light_color = Color("#e0d0b0")
			env.ambient_light_energy = 0.6
			env.glow_intensity = 0.3
			_ssao(env, 2.0, 3.0)
			sun.light_color = Color("#ffe0a8")
			sun.light_energy = 1.15
			sun.shadow_blur = 1.2
			_lines(host, Color("#120c08"), 1.7, 0.0012, 1.0)
			post = POST_FUSION
			u = {"paper": Color("#e6d6b0"), "soft": 0.15, "papermix": 0.08, "gran": 0.1, "border": 1.0, "sat": 0.62, "shadow_tint": Color(0.96, 0.9, 0.84), "light_tint": Color(1.05, 1.0, 0.9), "contrast": 1.1, "vig": 0.3, "hatch": 1.0}
	_post(host, POST_HEAD + post, u)

static func _post(host: Node, code: String, u: Dictionary) -> void:
	var cl := CanvasLayer.new()
	cl.layer = -5
	host.add_child(cl)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = code
	var sm := ShaderMaterial.new()
	sm.shader = sh
	for k in u:
		var v = u[k]
		sm.set_shader_parameter(k, Vector3(v.r, v.g, v.b) if v is Color else v)
	r.material = sm
	post_mat = sm
	cl.add_child(r)

## Quad plein écran qui trace les arêtes (profondeur + normales) à l'encre.
static func _lines(host: Node, ink: Color, px: float, wobble: float, strength: float) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	q.extra_cull_margin = 16384.0
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = LINES
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.render_priority = 100
	sm.set_shader_parameter("ink", Vector3(ink.r, ink.g, ink.b))
	sm.set_shader_parameter("px", px)
	sm.set_shader_parameter("wobble", wobble)
	sm.set_shader_parameter("strength", strength)
	q.material_override = sm
	host.add_child(q)

const LINES := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec3 ink = vec3(0.2, 0.15, 0.1);
uniform float px = 1.0;
uniform float wobble = 0.0;
uniform float strength = 1.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	vec2 ts = px / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV + (vec2(vn(SCREEN_UV * 90.0), vn(SCREEN_UV * 90.0 + 7.3)) - 0.5) * wobble;
	float d0 = texture(depth_tex, uv).r;
	float dl = texture(depth_tex, uv - vec2(ts.x, 0.0)).r;
	float dr = texture(depth_tex, uv + vec2(ts.x, 0.0)).r;
	float du = texture(depth_tex, uv - vec2(0.0, ts.y)).r;
	float dd = texture(depth_tex, uv + vec2(0.0, ts.y)).r;
	float lap = abs(dl + dr - 2.0 * d0) + abs(du + dd - 2.0 * d0);
	float de = smoothstep(0.00025, 0.0007, lap);
	vec3 n0 = texture(nr_tex, uv).xyz * 2.0 - 1.0;
	vec3 n1 = texture(nr_tex, uv + vec2(ts.x, 0.0)).xyz * 2.0 - 1.0;
	vec3 n2 = texture(nr_tex, uv + vec2(0.0, ts.y)).xyz * 2.0 - 1.0;
	float ne = smoothstep(0.25, 0.6, max(1.0 - dot(n0, n1), 1.0 - dot(n0, n2)));
	ne *= step(0.000001, d0);
	float e = clamp(max(de, ne), 0.0, 1.0);
	e *= 0.75 + 0.25 * vn(SCREEN_UV * 400.0);
	ALBEDO = ink;
	ALPHA = e * strength;
}
"""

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

## Lavis d'aquarelle : couleurs fondues, pigment granuleux, réserves de papier sur les bords.
const POST_AQUA := """
void fragment() {
	vec3 paper = vec3(0.953, 0.925, 0.863);
	vec2 px = FRAGCOORD.xy;
	vec3 sharp = texture(scr, SCREEN_UV).rgb;
	vec3 soft = textureLod(scr, SCREEN_UV, 2.5).rgb;
	vec3 c = mix(sharp, soft, 0.3);
	c = min(c, sharp + 0.03);
	float l = luma(c);
	c = mix(vec3(l), c, 1.1);
	c = mix(c, paper, 0.04 + 0.08 * l);
	float g = vnoise(px * 0.45) * 0.55 + vnoise(px * 0.06) * 0.45;
	c *= 0.93 + g * 0.12;
	c += (hash(floor(px)) - 0.5) * 0.025;
	vec2 q = abs(SCREEN_UV - 0.5);
	float edge = max(q.x, q.y * 0.94) + (vnoise(px * 0.012) - 0.5) * 0.09 + (vnoise(px * 0.05) - 0.5) * 0.03;
	c = mix(c, paper * (0.97 + g * 0.04), smoothstep(0.4, 0.49, edge));
	COLOR = vec4(c, 1.0);
}
"""

## Livre d'images : lumière dorée, ombres bleutées, léger vignettage.
const POST_CONTE := """
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	float l = luma(c);
	c = mix(c * vec3(0.9, 0.94, 1.1), c * vec3(1.06, 1.0, 0.9), smoothstep(0.2, 0.7, l));
	c = (c - 0.5) * 1.06 + 0.5;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.45;
	c += (hash(floor(FRAGCOORD.xy)) - 0.5) * 0.012;
	COLOR = vec4(c, 1.0);
}
"""

## Peinture : filtre de Kuwahara (aplats à la brosse) et toile.
const POST_GOUACHE := """
void fragment() {
	vec2 ts = SCREEN_PIXEL_SIZE;
	vec3 m0 = vec3(0.0); vec3 m1 = vec3(0.0); vec3 m2 = vec3(0.0); vec3 m3 = vec3(0.0);
	vec3 s0 = vec3(0.0); vec3 s1 = vec3(0.0); vec3 s2 = vec3(0.0); vec3 s3 = vec3(0.0);
	for (int j = 0; j <= 4; j++) {
		for (int i = 0; i <= 4; i++) {
			vec2 o = vec2(float(i), float(j)) * ts * 1.25;
			vec3 c = texture(scr, SCREEN_UV + vec2(-o.x, -o.y)).rgb; m0 += c; s0 += c * c;
			c = texture(scr, SCREEN_UV + vec2(o.x, -o.y)).rgb; m1 += c; s1 += c * c;
			c = texture(scr, SCREEN_UV + vec2(-o.x, o.y)).rgb; m2 += c; s2 += c * c;
			c = texture(scr, SCREEN_UV + vec2(o.x, o.y)).rgb; m3 += c; s3 += c * c;
		}
	}
	float n = 25.0;
	m0 /= n; m1 /= n; m2 /= n; m3 /= n;
	vec3 v0 = abs(s0 / n - m0 * m0); vec3 v1 = abs(s1 / n - m1 * m1); vec3 v2 = abs(s2 / n - m2 * m2); vec3 v3 = abs(s3 / n - m3 * m3);
	float e0 = v0.r + v0.g + v0.b; float e1 = v1.r + v1.g + v1.b; float e2 = v2.r + v2.g + v2.b; float e3 = v3.r + v3.g + v3.b;
	vec3 c = m0; float e = e0;
	if (e1 < e) { c = m1; e = e1; }
	if (e2 < e) { c = m2; e = e2; }
	if (e3 < e) { c = m3; e = e3; }
	vec2 px = FRAGCOORD.xy;
	float brush = vnoise(px * vec2(0.25, 0.04)) * 0.6 + vnoise(px * 0.9) * 0.4;
	c *= 0.95 + brush * 0.1;
	c = (c - 0.5) * 1.05 + 0.5;
	COLOR = vec4(c, 1.0);
}
"""

## Pixels de console 16 bits : grille de 4 px, couleurs quantifiées et tramage ordonné.
const POST_PIXEL := """
void fragment() {
	float S = 4.0;
	vec2 cell = floor(FRAGCOORD.xy / S);
	vec2 uv = (cell + 0.5) * S * SCREEN_PIXEL_SIZE;
	vec3 c = textureLod(scr, uv, 0.0).rgb;
	int bx = int(mod(cell.x, 4.0));
	int by = int(mod(cell.y, 4.0));
	float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float b = (bayer[by * 4 + bx] + 0.5) / 16.0 - 0.5;
	float L = 7.0;
	c = floor(c * L + 0.5 + b * 0.45) / L;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
"""

## Conte d'automne : ombres prune, lumières braise, grain et fort vignettage.
const POST_AUTOMNE := """
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	float l = luma(c);
	c = mix(vec3(l), c, 0.9);
	c = mix(c * vec3(0.86, 0.84, 1.08), c * vec3(1.04, 0.99, 0.9), smoothstep(0.15, 0.65, l));
	c = (c - 0.5) * 1.08 + 0.52;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.8;
	c += (hash(floor(FRAGCOORD.xy)) - 0.5) * 0.03;
	COLOR = vec4(c, 1.0);
}
"""

## Fusion paramétrable : lavis, papier, dominante chaude/froide, hachures, réserves, vignettage.
const POST_FUSION := """
uniform vec3 paper = vec3(0.95, 0.92, 0.86);
uniform float soft = 0.3;
uniform float papermix = 0.1;
uniform float gran = 0.1;
uniform float border = 1.0;
uniform float sat = 1.0;
uniform vec3 shadow_tint = vec3(1.0);
uniform vec3 light_tint = vec3(1.0);
uniform float contrast = 1.0;
uniform float vig = 0.0;
uniform float hatch = 0.0;
void fragment() {
	vec2 px = FRAGCOORD.xy;
	vec3 sharp = texture(scr, SCREEN_UV).rgb;
	vec3 blur = textureLod(scr, SCREEN_UV, 2.5).rgb;
	vec3 c = mix(sharp, blur, soft);
	c = min(c, sharp + 0.03);
	float l = luma(c);
	c = mix(vec3(l), c, sat);
	c = mix(c * shadow_tint, c * light_tint, smoothstep(0.2, 0.7, l));
	c = (c - 0.5) * contrast + 0.5;
	float h1 = 1.0 - smoothstep(0.1, 0.24, abs(fract((px.x + px.y) / 5.0) - 0.5));
	float h2 = 1.0 - smoothstep(0.1, 0.24, abs(fract((px.x - px.y) / 5.0) - 0.5));
	float k1 = smoothstep(0.5, 0.36, l) * hatch;
	float k2 = smoothstep(0.28, 0.16, l) * hatch;
	c = mix(c, c * 0.4, max(k1 * h1, k2 * h2) * 0.8);
	c = mix(c, paper, papermix * (0.4 + 0.6 * l));
	float g = vnoise(px * 0.45) * 0.55 + vnoise(px * 0.06) * 0.45;
	c *= 1.0 - gran * 0.55 + g * gran;
	c += (hash(floor(px)) - 0.5) * 0.025;
	vec2 q = abs(SCREEN_UV - 0.5);
	float edge = max(q.x, q.y * 0.94) + (vnoise(px * 0.012) - 0.5) * 0.09 + (vnoise(px * 0.05) - 0.5) * 0.03;
	c = mix(c, paper * (0.97 + g * 0.04), smoothstep(0.4, 0.49, edge) * border);
	vec2 q2 = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q2, q2) * vig;
	COLOR = vec4(c, 1.0);
}
"""


## ------------------------------------------------------------------ série 4 : peint à la main
static func _setup_painted(env: Environment, sun: DirectionalLight3D, host: Node) -> void:
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_normal_bias = 1.4
	env.adjustment_saturation = 1.0
	var u := {"sat": 1.0, "contrast": 1.0, "vig": 0.0, "tilt": 0.0, "lift": Color(0, 0, 0), "gain": Color(1, 1, 1), "poster": 0.0}
	match id:
		11:
			# Royaume de poche : livre-jouet ensoleillé, couleurs bonbon, ombres douces et bleutées.
			_bg(env, Color("#9fdcf2"), 190, 420)
			env.ambient_light_color = Color("#bfe6ff")
			env.ambient_light_energy = 0.58
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 0.95
			env.glow_intensity = 0.3
			sun.light_color = Color("#fff2d0")
			sun.light_energy = 1.15
			sun.shadow_opacity = 0.7
			sun.shadow_blur = 1.2
			u.merge({"sat": 1.12, "contrast": 1.04, "vig": 0.12}, true)
		12:
			# Bastion : pierre taillée, tuiles bleues, chaume ; soleil franc, ombres profondes.
			_bg(env, Color("#7fa8c4"), 180, 420)
			env.ambient_light_color = Color("#8fb0d8")
			env.ambient_light_energy = 0.55
			env.tonemap_exposure = 1.0
			env.glow_intensity = 0.35
			_ssao(env, 1.6, 2.4)
			sun.light_color = Color("#ffe9c4")
			sun.light_energy = 1.4
			sun.shadow_opacity = 0.86
			sun.shadow_blur = 0.7
			u.merge({"sat": 1.1, "contrast": 1.08, "vig": 0.2}, true)
		13:
			# Vieille école : stratégie des années 2000, textures grossières, verts émeraude, noirs denses.
			_bg(env, Color("#4f7a48"), 170, 380)
			env.ambient_light_color = Color("#6f8fb0")
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 1.0
			env.glow_enabled = false
			sun.light_color = Color("#fff0d8")
			sun.light_energy = 1.25
			sun.shadow_opacity = 0.82
			sun.shadow_blur = 0.3
			u.merge({"sat": 1.2, "contrast": 1.08, "vig": 0.22, "poster": 1.0}, true)
		14:
			# Contrée enchantée : fin d'après-midi dorée, longues ombres, nature dense et brume chaude.
			_bg(env, Color("#d9c69a"), 150, 360)
			env.ambient_light_color = Color("#a6a6b4")
			env.ambient_light_energy = 0.62
			env.tonemap_exposure = 1.0
			env.glow_intensity = 0.6
			env.glow_bloom = 0.08
			_ssao(env, 2.2, 3.2)
			sun.light_color = Color("#ffcf8c")
			sun.light_energy = 1.6
			sun.shadow_opacity = 0.82
			sun.shadow_blur = 1.0
			u.merge({"sat": 1.02, "contrast": 1.1, "vig": 0.35, "lift": Color(0.012, 0.016, 0.035), "gain": Color(1.04, 1.0, 0.93)}, true)
		15:
			# Plateau de jeu : figurines peintes sur un plateau, vue plongeante, flou de maquette.
			_bg(env, Color("#8fd0ea"), 260, 560)
			env.ambient_light_color = Color("#c4def5")
			env.ambient_light_energy = 0.6
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 1.0
			env.glow_intensity = 0.35
			_ssao(env, 1.2, 1.8)
			sun.light_color = Color("#fff0cc")
			sun.light_energy = 1.25
			sun.shadow_opacity = 0.75
			sun.shadow_blur = 0.9
			u.merge({"sat": 1.14, "contrast": 1.06, "vig": 0.28, "tilt": 1.0}, true)
	# les mipmaps de l'écran ne servent qu'au flou de maquette : sans elles, une copie de moins par image
	var head := POST_HEAD if u.tilt > 0.0 else POST_HEAD.replace("filter_linear_mipmap", "filter_linear")
	_post(host, head + POST_PAINT, u)
	Tex.warm(pv("tex", 1.0), pv("res", 128), BUMPY if pv("bump", 0.0) > 0 else [])

## Matériau du terrain peint : herbe texturée à taches franches, terre à bords découpés.
static func ground_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = GROUND_PAINT
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var res: int = pv("res", 128)
	sm.set_shader_parameter("grass_t", Tex.get_tex("grass", pv("tex", 1.0), res))
	sm.set_shader_parameter("dirt_t", Tex.get_tex("dirt", pv("tex", 1.0), res))
	sm.set_shader_parameter("noise_t", Tex.get_tex("noise", 1.0, 128))
	var d := Color(pv("dirt", "#aa7844"))
	sm.set_shader_parameter("dirt_col", d)
	sm.set_shader_parameter("patch_k", pv("patch", 0.15))
	return sm

const GROUND_PAINT := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grass_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 dirt_col : source_color;
uniform float patch_k = 0.15;
// terres fertiles (Fertile) : distance au bord codée (0,5 au bord), apparence, mise en valeur pendant la pose
uniform sampler2D fert : filter_linear, repeat_disable;
uniform int fert_style = 0;
uniform float fert_hi = 0.0;
// masque des routes (G.update_road_mask) : alpha 0 sous un canal, où le sol est percé (Canal)
uniform sampler2D rmask : filter_linear, repeat_disable;
uniform bool has_rmask = false;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz;
	if (has_rmask && texture(rmask, (p + 176.0) / 352.0).a < 0.3) {
		discard;
	}
	float n = texture(noise_t, p * 0.021).r;
	float n2 = texture(noise_t, p * 0.083 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_t, p * 0.19 + vec2(0.7, 0.2)).r;
	vec3 g = pow(COLOR.rgb, vec3(2.2));
	g *= texture(grass_t, p * 0.11).r * 1.12 * mix(0.9, 1.1, texture(grass_t, p.yx * 0.057).r);
	g *= mix(1.0, 1.0 - patch_k, smoothstep(0.5, 0.515, n * 0.6 + n2 * 0.4));
	g *= mix(1.0, 1.0 + patch_k * 0.9, smoothstep(0.585, 0.6, n2 * 0.5 + n3 * 0.5));
	g.rg *= mix(vec2(1.0), vec2(1.1, 1.04), smoothstep(0.55, 0.7, n));
	float fi = (texture(fert, (p + 176.0) / 352.0).r - 0.5) * 16.0;
	if (fert_style > 0 && fi > -2.0) {
		float f = smoothstep(-0.1, 0.12, fi + (n3 - 0.5) * 1.3);
		float gt = texture(grass_t, p * 0.11).r * 1.12;
		vec3 soil = vec3(0.062, 0.034, 0.018) * texture(dirt_t, p * 0.2).r * 1.15 * mix(0.8, 1.25, n2);
		vec3 k = g;
		if (fert_style == 1) {
			k = vec3(0.030, 0.165, 0.020) * gt * mix(0.8, 1.2, n2);
		} else if (fert_style == 2) {
			k = mix(soil, g * vec3(0.6, 0.95, 0.6), smoothstep(0.62, 0.66, n3));
		} else if (fert_style == 3) {
			float s = sin((p.y + (n2 - 0.5) * 0.5) * 6.28318 / 1.5);
			k = mix(soil * 0.75, mix(soil * 2.4, g * vec3(0.8, 1.15, 0.7), 0.35), smoothstep(-0.25, 0.15, s));
		} else if (fert_style == 4) {
			k = vec3(0.42, 0.245, 0.05) * gt * mix(0.75, 1.2, n2);
		} else if (fert_style == 5) {
			k = vec3(0.020, 0.170, 0.125) * gt * mix(0.75, 1.3, n2);
		} else {
			k = vec3(0.085, 0.235, 0.030) * gt * mix(0.9, 1.1, step(0.0, sin(p.x * 6.28318 / 3.0)));
		}
		g = mix(g * (1.0 - 0.3 * smoothstep(-0.9, 0.0, fi)), k, f);
	}
	float a = COLOR.a + (n3 - 0.5) * 0.7 + (n2 - 0.5) * 0.3;
	float m = smoothstep(0.47, 0.5, a);
	vec3 d = dirt_col * texture(dirt_t, p * 0.16).r * 1.12 * mix(0.86, 1.08, n2);
	g *= 1.0 - (smoothstep(0.36, 0.47, a) - m) * 0.3;
	ALBEDO = mix(g, d, m);
	if (fert_hi > 0.0) {
		// exactement la limite de la règle : liseré net et lueur à l'intérieur
		float pu = 0.6 + 0.4 * sin(TIME * 3.0);
		EMISSION = vec3(0.16, 0.9, 0.22) * fert_hi * (smoothstep(0.28, 0.16, abs(fi)) * 0.9 + step(0.0, fi) * 0.10 * pu);
	}
}
"""

## Route peinte : `main` = pavés de la pierre des soubassements, joints en terre ; sinon terre battue.
## `mask` (une case = un texel, voir G.update_road_mask) sert à rendre les bords irréguliers.
static func road_material(main: bool, mask: Texture2D) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = ROAD_PAINT
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("paved", main)
	sm.set_shader_parameter("mask", mask)
	sm.set_shader_parameter("dirt_t", Tex.get_tex("dirt", pv("tex", 1.0), pv("res", 128)))
	sm.set_shader_parameter("noise_t", Tex.get_tex("noise", 1.0, 128))
	sm.set_shader_parameter("dirt_col", Color(pv("dirt", "#aa7844")))
	return sm

const ROAD_PAINT := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform bool paved = false;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D dirt_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 dirt_col : source_color;
uniform vec3 stone_a : source_color = vec3(0.60, 0.55, 0.47);
uniform vec3 stone_b : source_color = vec3(0.47, 0.44, 0.40);
uniform vec3 stone_c : source_color = vec3(0.68, 0.58, 0.44);
const float K = 1.45; // pavés par unité
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec3 h3(vec2 c) {
	vec3 q = fract(vec3(c.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}
float road(vec2 p) {
	vec4 m = texture(mask, (p + 176.0) / 352.0);
	return paved ? m.g : m.r;
}
// terre battue : toute route, pavée ou non (r), plus le pavage seul (g, bordure des cours de service) ;
// la même pour les deux matériaux, sans quoi une bande d'herbe sépare une route de terre d'une route pavée
float earth(vec2 p) {
	vec4 m = texture(mask, (p + 176.0) / 352.0);
	return max(m.r, m.g);
}
void fragment() {
	vec2 p = wp.xz;
	float n2 = texture(noise_t, p * 0.083 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_t, p * 0.19 + vec2(0.7, 0.2)).r;
	vec3 d = dirt_col * texture(dirt_t, p * 0.16).r * 1.12 * mix(0.86, 1.08, n2);
	bool ground = earth(p) > 0.58 + (n3 - 0.4) * 0.5;
	if (paved) {
		// pavé le plus proche, puis distance à son joint
		vec2 q = p * K;
		vec2 gi = floor(q);
		vec2 best = vec2(0.0);
		vec2 bid = vec2(0.0);
		float bd = 9.0;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
			vec2 c = gi + vec2(float(i), float(j));
			vec2 o = c + 0.5 + (h3(c).xy - 0.5) * 0.62 - q;
			float l = dot(o, o);
			if (l < bd) { bd = l; best = o; bid = c; }
		}
		float e = 9.0;
		vec2 en = vec2(0.0);
		for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
			vec2 c = bid + vec2(float(i), float(j));
			vec2 o = c + 0.5 + (h3(c).xy - 0.5) * 0.62 - q;
			vec2 dif = o - best;
			if (dot(dif, dif) > 0.0001) {
				vec2 nd = normalize(dif);
				float l = dot(0.5 * (best + o), nd);
				if (l < e) { e = l; en = nd; }
			}
		}
		vec3 r = h3(bid + 17.0);
		// au bord, les pavés manquent un par un
		bool stone = road((q + best) / K) > 0.66 + 0.2 * r.z;
		if (!stone && !ground) discard;
		float aa = fwidth(q.x) + fwidth(q.y);
		float s = stone ? smoothstep(0.055 - aa * 0.5, 0.085 + aa * 0.5, e + (n3 - 0.5) * 0.05) : 0.0;
		vec3 st = r.x < 0.6 ? mix(stone_a, stone_b, r.y) : mix(stone_a, stone_c, r.y);
		st *= mix(0.88, 1.1, r.z) * mix(0.9, 1.08, texture(dirt_t, p * 0.45).r);
		float rim = 1.0 - smoothstep(0.06, 0.2, e);
		st *= 1.0 + rim * 0.16 * dot(en, normalize(vec2(-0.7, -0.7)));
		ALBEDO = mix(d * mix(1.0, 0.62, smoothstep(0.62, 0.82, road(p))), st, s);
		vec3 wn = normalize(vec3(en.x * rim * s * 0.45, 1.0, en.y * rim * s * 0.45));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	} else {
		if (!ground) discard;
		ALBEDO = d;
	}
}
"""

## Étalonnage final : saturation, contraste, vignette, flou de maquette, bandes de couleur.
const POST_PAINT := """
uniform float sat = 1.0;
uniform float contrast = 1.0;
uniform float vig = 0.0;
uniform float tilt = 0.0;
uniform float poster = 0.0;
uniform vec3 lift = vec3(0.0);
uniform vec3 gain = vec3(1.0);
void fragment() {
	float b = tilt * smoothstep(0.24, 0.5, abs(SCREEN_UV.y - 0.52)) * 1.7;
	vec3 c = textureLod(scr, SCREEN_UV, b).rgb;
	if (b > 0.01) {
		vec2 px = SCREEN_PIXEL_SIZE * b * 1.5;
		c = (c + textureLod(scr, SCREEN_UV + vec2(px.x, 0.0), b).rgb + textureLod(scr, SCREEN_UV - vec2(px.x, 0.0), b).rgb
			+ textureLod(scr, SCREEN_UV + vec2(0.0, px.y), b).rgb + textureLod(scr, SCREEN_UV - vec2(0.0, px.y), b).rgb) / 5.0;
	}
	c = c * gain + lift;
	c = mix(vec3(luma(c)), c, sat);
	c = (c - 0.5) * contrast + 0.5;
	if (poster > 0.5) {
		c = floor(c * 40.0 + hash(FRAGCOORD.xy) * 0.8) / 40.0;
	}
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - vig * smoothstep(0.25, 0.9, dot(q, q) * 2.2);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
"""
