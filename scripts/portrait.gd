class_name Portrait
extends Node
## Portraits des bâtiments pour l'interface (barre de construction, arbre de recherche) :
## le vrai modèle 3D (BMesh.make, pièce géante de BLook comprise) photographié hors écran,
## de trois quarts face, sur fond transparent. Chaque id a une ImageTexture partagée :
## l'icône SVG d'abord, remplacée par le portrait dès qu'il est prêt (toutes les cartes suivent).
## Sans rendu (headless), les SVG restent.

const W := 216
const H := 168
## suréchantillonnage : rendu en 2×, réduit ensuite pour des bords lisses
const SS := 2
const YAW := 0.62
const PITCH := 0.5

static var tex := {}

var vp: SubViewport
var cam: Camera3D
var root: Node3D

## Texture du bâtiment (SVG en attendant le portrait).
static func get_tex(id: String) -> Texture2D:
	if not tex.has(id):
		var img := Image.new()
		if id.begins_with("mon_"):
			img = Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
		else:
			img.load_svg_from_string(BMesh.icon_svg(id), float(W) / 54.0)
		tex[id] = ImageTexture.create_from_image(img)
	return tex[id]

static func has_model(id: String) -> bool:
	return D.B.has(id)

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	vp = SubViewport.new()
	vp.size = Vector2i(W * SS, H * SS)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b4b0bc")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	# soleil doré de fin d'après-midi, venu de gauche, et contre-jour froid pour détacher le toit
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffd9a0")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.6
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 60
	sun.rotation = Vector3(-0.85, -0.35, 0)
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#9fc4ff")
	rim.light_energy = 0.45
	rim.rotation = Vector3(-0.4, PI + 0.9, 0)
	vp.add_child(rim)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 200
	vp.add_child(cam)
	root = Node3D.new()
	vp.add_child(root)
	_run()

func _run() -> void:
	# monstres des dix niveaux (« mon_<monstre> ») : colonne du donjon
	for i in D.FLOORS.size():
		if not is_inside_tree():
			return
		await _shoot("mon_" + D.FLOORS[i].mon, Monster.figure(i))
	for id in D.B_ORDER:
		if not is_inside_tree():
			return
		await _shoot(id, BMesh.make(id))
	vp.queue_free()

## Photographie un modèle et met la texture de cet id à jour.
func _shoot(id: String, m: Node3D) -> void:
	root.add_child(m)
	var pts := _points(m)
	if pts.is_empty():
		m.queue_free()
		return
	var fwd := Vector3(sin(YAW) * cos(PITCH), sin(PITCH), cos(YAW) * cos(PITCH))
	cam.look_at_from_position(fwd * 60.0, Vector3.ZERO, Vector3.UP)
	var bx := cam.global_basis.x
	var by := cam.global_basis.y
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		var q := Vector2(p.dot(bx), p.dot(by))
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) * 0.5
	var ext := hi - lo
	cam.size = maxf(ext.y, ext.x * float(H) / float(W)) * 1.08
	cam.global_position = bx * mid.x + by * mid.y + fwd * 60.0
	# deux images : la première charge matériaux et ombres
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	# rendu sur son propre fil : l'image peut arriver une image plus tard
	var img := vp.get_texture().get_image()
	var tries := 0
	while (img == null or img.is_empty()) and tries < 6 and is_inside_tree():
		tries += 1
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		img = vp.get_texture().get_image()
	if img != null and not img.is_empty():
		(get_tex(id) as ImageTexture).set_image(_fit(img))
	m.queue_free()

## Coins des boîtes englobantes des maillages visibles du modèle.
func _points(m: Node3D) -> Array:
	var out := []
	var stack: Array = [m]
	while stack.size():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if (n is MeshInstance3D or n is MultiMeshInstance3D) and (n as Node3D).is_visible_in_tree():
			var gi := n as GeometryInstance3D
			var bb := gi.get_aabb()
			if bb.size.length() > 40.0:
				continue
			for i in 8:
				out.append(gi.global_transform * bb.get_endpoint(i))
	return out

## Recadre l'image sur le bâtiment et la remplit (marge de 3 %).
func _fit(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var r := img.get_used_rect()
	var out := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	if r.size.x < 2 or r.size.y < 2:
		return out
	var sub := img.get_region(r)
	var k := minf(W * 0.97 / r.size.x, H * 0.97 / r.size.y)
	var sz := Vector2i(maxi(1, roundi(r.size.x * k)), maxi(1, roundi(r.size.y * k)))
	sub.resize(sz.x, sz.y, Image.INTERPOLATE_LANCZOS)
	out.blit_rect(sub, Rect2i(Vector2i.ZERO, sz), (Vector2i(W, H) - sz) / 2)
	return out
