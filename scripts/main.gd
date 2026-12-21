extends Node3D
## Scène principale : rendu (caméra iso, lumières, environnement), entrées, boucle de jeu.
## Lancer avec « -- --autotest » pour une partie simulée en accéléré qui affiche un bilan puis quitte.

const SKY := Color("#a9d3ee")
const CAM_OFF := Vector3(52, 56, 52)
const SUN_OFF := Vector3(-34, 60, 26)

var cam: Camera3D
var sun: DirectionalLight3D
var env_ref: Environment
var zoom := 60.0
## à partir de ce recul, la pastille de classe apparaît au-dessus des héros
const BADGE_ZOOM := 40.0
## au-delà : les héros qui marchent sont des figurines d'un seul bloc (G.statues)
const STATUE_ZOOM := 85.0
var cam_target := Vector3(20, 0, -18)
var sim_t := 0.0
var hud_t := 0.0
var drag = null
var pan := false
## rotation de la caméra autour de sa cible (clic droit maintenu)
var yaw := 0.0
var rot := false
var rot_dist := 0.0  # distance glissée : en dessous de CLICK_PX, c'est un simple clic droit
const CLICK_PX := 8.0
const ROT_SPEED := 0.006
var autotest := false
var test_t := 0.0
var test_step := 0
var shot_path := ""
var shot_cam := Vector3(0, 4, 42)
var uitest := false
var progtest := false
var perf := false
var prog_t := 0.0
var prog_seen := {}
## --progmin=N : le joueur automatique continue jusqu'à N minutes (fin de partie) et relève l'or minute par minute
var prog_min := 0
var prog_min_t := 60.0
var prog_last := {}
var prog_rows := []
var ui_step := 0

func _ready() -> void:
	perf = OS.get_cmdline_user_args().has("--perf")
	if perf:
		seed(12345)
	else:
		randomize()
	G.reset()
	G.main = self
	autotest = OS.get_cmdline_user_args().has("--autotest")
	# --meteocycle[=id] : tous les temps à la suite, en accéléré (à partir de id)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--meteocycle"):
			Meteo.quick = true
			Meteo.wait = 6.0
			var ks: Array = Meteo.ODDS.keys()
			if arg.contains("=") and ks.has(arg.get_slice("=", 1)):
				Meteo.last = ks[(ks.find(arg.get_slice("=", 1)) - 1 + ks.size()) % ks.size()]
	uitest = OS.get_cmdline_user_args().has("--uitest")
	progtest = OS.get_cmdline_user_args().has("--progtest")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--progmin="):
			progtest = true
			prog_min = int(a.substr(10))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
			autotest = true
		if a.begins_with("--style="):
			Style.id = clampi(int(a.substr(8)), 0, 15)
		if a.begins_with("--fertile="):
			Fertile.style = clampi(int(a.substr(10)), 1, Fertile.STYLES.size() - 1)
		if a.begins_with("--yaw="):
			yaw = deg_to_rad(float(a.substr(6)))
		if a.begins_with("--cam="):
			var v := a.substr(6).split(",")
			shot_cam = Vector3(float(v[0]), float(v[1]), float(v[2]))
	MapGen.gen(_map_seed())
	cam_target = U.TOWN_C.lerp(U.CAVE_POS, 0.5)
	# modes de test et captures : rendu complet, quel que soit le réglage du joueur
	var shot := false
	for a in OS.get_cmdline_user_args():
		shot = shot or a.begins_with("--shot")
	Quality.load_saved(autotest or uitest or progtest or perf or shot)
	_setup_render()
	Registre.init_fonts()
	var world := World.new()
	add_child(world)
	G.world = world
	U.PATHS = [[U.SPAWN, U.ROAD_W], [U.ROAD_W, U.ROAD_E]]
	G.cave = Cave.new()
	U.PATHS.append([U.ROAD_E, G.cave.entrance])
	world.build()
	var hud = load("res://scripts/hud.gd").new()
	add_child(hud)
	G.hud = hud
	add_child(Portrait.new())
	Fx.init_sounds(self)
	G.build_tools()
	G.build_roads()
	G.cave.build()
	Nav.init_nav()
	G.pave_main()
	Meteo.init(self)
	hud.render_build()
	hud.render_cave()
	hud.render_hud()
	# modes de test : les routes des employés se tracent toutes seules jusqu'aux entrées
	G.auto_entry = autotest or progtest or perf or uitest
	if not Save.pending.is_empty():
		# chargement d'une sauvegarde : la ville est rebâtie à la place de la taverne en main
		G.muted = autotest
		Save.apply()
	elif (autotest or progtest or perf) and not uitest:
		hud.start_screen.visible = false
		G.started = true
		G.muted = true
	elif not uitest and not Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--shot")):
		# pas d'écran d'accueil : la partie commence aussitôt, taverne en main
		hud.call_deferred("_on_go")

## Graine de la carte : --seed=N, sinon celle demandée par « Autre carte », sinon au hasard.
## Les modes de test gardent la carte classique (graine 0) pour que leurs emplacements restent valables.
func _map_seed() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			return int(a.substr(7))
	if U.NEXT_SEED >= 0:
		var s := U.NEXT_SEED
		U.NEXT_SEED = -1
		return s
	if autotest or uitest or progtest or perf:
		return 0
	return randi_range(1, 99999)

func _setup_render() -> void:
	var env := Environment.new()
	env_ref = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfe8ff").lerp(Color("#5d7d3a"), 0.35)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = SKY
	env.fog_depth_begin = 150
	env.fog_depth_end = 330
	env.fog_density = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("#ffe6c2")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 160
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.5
	add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1
	cam.far = 700
	cam.size = zoom
	add_child(cam)
	cam.make_current()
	G.camera = cam
	_place_cam()
	Style.setup(env, sun, self)
	Quality.capture(self, env, sun)

func _place_cam() -> void:
	cam.size = zoom
	cam.position = cam_target + CAM_OFF.rotated(Vector3.UP, yaw)
	if Style.painted():
		# perspective : même cadrage que la vue orthographique à hauteur de la cible
		var fov: float = Style.pv("fov", 30.0)
		var dist := zoom / (2.0 * tan(deg_to_rad(fov) * 0.5))
		var pitch := deg_to_rad(36.7 + Style.pv("pitch", 0.0))
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = fov
		cam.far = 1200
		cam.position = cam_target + Vector3(cos(pitch) * 0.7071, sin(pitch), cos(pitch) * 0.7071).rotated(Vector3.UP, yaw) * dist
		sun.directional_shadow_max_distance = dist * 1.7
		# vue large de la grande ville : le brouillard recule avec la caméra
		if env_ref != null and Style.fog0 != Vector2.ZERO:
			var back := maxf(0.0, dist - 105.0)
			env_ref.fog_depth_begin = Style.fog0.x + back
			env_ref.fog_depth_end = Style.fog0.y + back * 1.3
	cam.look_at(cam_target, Vector3.UP)
	sun.position = cam_target + Style.sun_off(SUN_OFF)
	sun.look_at(cam_target, Vector3.UP)

func _clamp_cam() -> void:
	cam_target.x = clampf(cam_target.x, -U.TOWN_R - 12, U.TOWN_R + 12)
	cam_target.z = clampf(cam_target.z, -U.TOWN_R - 12, U.TOWN_R + 12)

## Centre la caméra sur un lieu et le signale au sol.
func show_place(p: Vector3) -> void:
	cam_target = Vector3(p.x, 0, p.z)
	_clamp_cam()
	_order_marker(U.flat(p))

## Zoom sur un héros (premier d'une classe) : la caméra glisse vers lui, le suit, puis reprend son recul.
## Molette, clic du milieu ou déplacement au clavier rendent aussitôt la main au joueur.
const HERO_ZOOM := 24.0
const HERO_IN := 0.9
const HERO_STAY := 5.0
var zoom_who = null
var zoom_t := 0.0
var zoom_from := 0.0
var zoom_cam := Vector3.ZERO
func zoom_on(who) -> void:
	# un zoom chasse l'autre : le recul à retrouver reste celui du joueur
	if zoom_who == null:
		zoom_from = zoom
	zoom_who = who
	zoom_t = 0.0
	zoom_cam = cam_target

func _step_zoom(dt: float) -> void:
	if zoom_who == null:
		return
	if not is_instance_valid(zoom_who.g):
		zoom = zoom_from
		zoom_who = null
		return
	zoom_t += dt
	var near := minf(zoom_from, HERO_ZOOM)
	var p: Vector3 = zoom_who.g.position
	if zoom_t < HERO_STAY:
		var k := smoothstep(0.0, HERO_IN, zoom_t)
		cam_target = zoom_cam.lerp(Vector3(p.x, 0, p.z), k)
		_clamp_cam()
		zoom = lerpf(zoom_from, near, k)
	else:
		var k := smoothstep(HERO_STAY, HERO_STAY + HERO_IN, zoom_t)
		zoom = lerpf(near, zoom_from, k)
		if k >= 1.0:
			zoom_who = null

## ----------------------------------------------------------- souris -> monde
func ground_at(sp: Vector2):
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	if absf(d.y) < 1e-5:
		return null
	var t := -o.y / d.y
	if t < 0:
		return null
	return o + d * t

func screen_of(v: Vector3) -> Vector2:
	return cam.unproject_position(v + Vector3(0, 0.8, 0))

func pick_at(sp: Vector2, list: Array, r: float = 34):
	var best = null
	var bd := r
	for u in list:
		if not u.g.visible:
			continue
		var d := screen_of(u.g.position).distance_to(sp)
		if d < bd:
			bd = d
			best = u
	return best

## ----------------------------------------------------------- entrées
func _input(e: InputEvent) -> void:
	# TAB sert aussi à naviguer entre boutons : on l'intercepte avant l'interface.
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_TAB:
		if not G.hud.pause_open():
			G.hud.toggle_overview()
		get_viewport().set_input_as_handled()
	# F11 : plein écran, partout (écran d'accueil compris)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
	# caméra en cours de déplacement ou de rotation : l'interface survolée ne doit pas l'interrompre
	if e is InputEventMouseMotion and (pan or rot):
		_on_motion(e)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and not e.pressed:
		if e.button_index == MOUSE_BUTTON_MIDDLE:
			pan = false
		elif e.button_index == MOUSE_BUTTON_RIGHT and rot:
			rot = false
			if rot_dist < CLICK_PX:
				_right_click(e.position)

func _unhandled_input(e: InputEvent) -> void:
	# menu d'Échap ouvert : seul Échap compte
	if G.hud.pause_open() and not (e is InputEventKey and e.physical_keycode == KEY_ESCAPE):
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				if G.hud.pause_open():
					G.hud.pause_back()
					return
				if G.hud.reward_open():
					G.hud.close_reward()
					return
				if G.hud.tree.visible:
					G.hud.toggle_tree()
					return
				if G.hud.rank_panel.visible:
					G.hud.rank_panel.visible = false
					return
				# d'abord annuler ce qui est en cours (pose, sélection, héros suivi), sinon pause
				if G.build_mode != "" or G.selected.size() or G.focus != null:
					G.cancel_build()
					G.clear_sel()
					G.set_focus(null)
					return
				if G.started:
					G.hud.open_pause()
			KEY_G:
				Quality.cycle()
				G.hud.render_quality()
				G.message("Qualité graphique : %s." % Quality.NAMES[Quality.level], 2)
			KEY_M:
				G.muted = not G.muted
				Fx.set_music(not G.muted and G.started)
				G.message("Son coupé." if G.muted else "Son rétabli.", 2)
			KEY_P:
				_toggle_pause()
			KEY_F7:
				G.hud._on_save()
			KEY_F8:
				Save.load_game()
			KEY_F1:
				G.spawn_adventurer(1)
			KEY_F2:
				if G.taverne() != null: G.announce_wave()
			KEY_F3:
				G.gold += 500
			KEY_F5:
				G.tales += 50
			KEY_F6:
				var ks: Array = Meteo.WX.keys()
				Meteo.force(ks[(ks.find(Meteo.id) + 1) % ks.size()])
			KEY_F4:
				G.force_renown = true
				G.spawn_adventurer(1)
				G.force_renown = false
	if e is InputEventMouseMotion:
		_on_motion(e)
	elif e is InputEventMouseButton:
		_on_button(e)

## Pause (Échap, P) : la vitesse d'avant revient à la reprise.
var _speed_before := 1
func _toggle_pause() -> void:
	if G.speed:
		_speed_before = G.speed
		G.hud.set_speed(0)
		G.message("Pause. P pour reprendre.", 2)
	else:
		G.hud.set_speed(_speed_before if _speed_before > 0 else 1)
		G.message("Reprise.", 1.5)

func _on_motion(e: InputEventMouseMotion) -> void:
	var sp := e.position
	if pan:
		var k := zoom / get_viewport().get_visible_rect().size.y
		cam_target -= Vector3(e.relative.x * 0.7 + e.relative.y * 1.2, 0, -e.relative.x * 0.7 + e.relative.y * 1.2).rotated(Vector3.UP, yaw) * k
		_clamp_cam()
	if rot:
		var before := rot_dist
		rot_dist += e.relative.length()
		if rot_dist >= CLICK_PX:
			# la scène suit la main dès le seuil franchi, sans à-coup
			yaw = wrapf(yaw - e.relative.x * ROT_SPEED * (1.0 if before >= CLICK_PX else 0.0), -PI, PI)
	if D.PAINT.has(G.build_mode):
		var p = ground_at(sp)
		if p != null:
			var c := G.cell_of(p)
			G.paint_hover(c)
			if G.painting:
				G.paint_at(c, true)
	if G.ghost != null:
		var p = ground_at(sp)
		if p != null:
			G.ghost_move(p)

func _on_button(e: InputEventMouseButton) -> void:
	var sp := e.position
	if e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			# bâtiment en main : la molette le fait tourner
			if G.ghost != null and not Site.FIXED.has(G.build_mode):
				G.rotate_ghost(1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
				return
			zoom_who = null
			zoom = clampf(zoom + (3 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -3), 12, 140)
			return
		if G.over:
			return
		if e.button_index == MOUSE_BUTTON_MIDDLE:
			zoom_who = null
			pan = true
			return
		if e.button_index == MOUSE_BUTTON_RIGHT:
			rot = true
			rot_dist = 0.0
			return
		if D.PAINT.has(G.build_mode):
			if e.button_index == MOUSE_BUTTON_LEFT:
				G.painting = true
				var p = ground_at(sp)
				if p != null:
					G.paint_at(G.cell_of(p), false)
			return
		if G.build_mode != "":
			if e.button_index == MOUSE_BUTTON_LEFT:
				G.try_place()
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			# clic maintenu sur un gisement de fer ou un bosquet : récolte à la main
			var hp = ground_at(sp)
			if hp != null and G.start_harvest(hp):
				return
			drag = sp
	else:
		if e.button_index == MOUSE_BUTTON_LEFT:
			G.painting = false
			G.stop_harvest()
		if e.button_index != MOUSE_BUTTON_LEFT or drag == null:
			return
		# un glisser n'est pas un clic (les gardes ne se commandent plus : ils font leur ronde seuls)
		if absf(sp.x - drag.x) + absf(sp.y - drag.y) > 8:
			pass
		elif Meteo.click(sp):
			pass
		else:
			G.hud.rank_panel.visible = false
			var who = pick_at(sp, G.advs + G.vills)
			if who == null:
				var p = ground_at(sp)
				if p != null:
					who = Nav.OCC.get(Nav.idx_of(p))
					if who != null and D.WALLISH.has(who.id):
						who = null
					# la grotte : rang du donjon
					if who == null and (U.fdist(p, U.CAVE_POS) < 9 or U.fdist(p, G.cave.entrance) < 4):
						G.hud.show_rank(sp)
			G.set_focus(who)
		drag = null

## Clic droit bref (sans glisser) : annule la construction.
func _right_click(_sp: Vector2) -> void:
	if G.over:
		return
	if G.build_mode != "":
		G.cancel_build()

func _order_marker(p: Vector3) -> void:
	var mk := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.2
	t.outer_radius = 0.45
	mk.mesh = t
	var m := Gfx.flat_mat(Color(0.5, 1.6, 0.7), 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mk.material_override = m
	mk.position = p + Vector3(0, 0.07, 0)
	G.world.add_child(mk)
	G.anim(0.5, func(k: float):
		mk.scale = Vector3(1 + k * 2, 0.2, 1 + k * 2)
		m.albedo_color.a = 1 - k, mk.queue_free)

func _pan_cam(dt: float) -> void:
	if G.hud.tree.visible:
		return
	var mx := 0.0
	var my := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): my -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): my += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): mx -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): mx += 1
	var vp := get_viewport()
	var m := vp.get_mouse_position()
	var sz := vp.get_visible_rect().size
	if drag == null and not pan and not rot and DisplayServer.window_is_focused() and Rect2(Vector2.ZERO, sz).has_point(m):
		var E := 6.0
		if m.x < E: mx -= 1
		elif m.x > sz.x - E: mx += 1
		if m.y < E: my -= 1
		elif m.y > sz.y - E: my += 1
	if mx == 0 and my == 0:
		return
	zoom_who = null
	var s := 22 * dt * zoom / 30
	var r := Vector3(1, 0, -1).normalized().rotated(Vector3.UP, yaw)
	var f := Vector3(-1, 0, -1).normalized().rotated(Vector3.UP, yaw)
	cam_target += r * mx * s - f * my * s
	_clamp_cam()

## ----------------------------------------------------------- boucle
func _process(delta: float) -> void:
	var real := minf(delta, 0.05)
	if perf:
		_perf_frame(real)
		return
	if autotest and not Save.reloaded:
		_autotest(real)
		_boss_fight()
		if test_step > 0 and test_t > 50 and G.advs.size() >= 4 and OS.get_cmdline_user_args().has("--savetest"):
			# un pont et un tunnel de ru qui se croisent, à retrouver après le chargement
			var sp = _ru_spot()
			if sp != null:
				G.gold += 200
				G.research["canaux"] = true
				G.research["ru_liens"] = true
				Canal.add_link("ru_tunnel", Vector3(sp.x + 3, 0, sp.y + 1), Vector3(sp.x + 11, 0, sp.y + 1))
				Canal.add_link("ru_pont", Vector3(sp.x + 7, 0, sp.y - 3), Vector3(sp.x + 7, 0, sp.y + 5))
			Save.expect = _save_expect()
			print("[savetest] sauvegarde à t=%d s : %s" % [test_t, Save.expect])
			Save.reloaded = true
			Save.save()
			Save.load_game()
	elif autotest:
		_save_check(real)
	if not is_processing():
		return  # chargement d'une sauvegarde en cours : la scène va être remplacée
	if uitest:
		_uitest(real)
	if progtest:
		_progtest()
	var dt := real * G.speed
	sim_t += dt
	_pan_cam(real)
	var n: int = G.speed if G.speed > 1 else 1
	for s in n:
		G.update(real if G.speed > 1 else dt, sim_t)
	G.step_anims(real * maxf(1, G.speed))
	G.step_timers(real)
	G.hud.step(real)
	hud_t -= real
	if hud_t <= 0:
		hud_t = 0.2
		G.hud.render_hud()
	_step_zoom(real)
	_place_cam()
	Lbl.far = zoom >= BADGE_ZOOM
	G.far_view = zoom >= STATUE_ZOOM
	Lbl.update_all(cam)

## ----------------------------------------------------------- partie automatique (tests)
var staff_hits := 0
var grass_hits := 0

## Joueur automatique partant de zéro (sans triche) : affiche l'heure de jeu de chaque étape pour régler le rythme.
## La recherche d'une classe débloque toute sa chaîne : le bot pose d'abord les ateliers (récolte à la main),
## puis la mine et le bûcheron.
const PROG_BUILD := [["taverne", -21, 7], ["ferme", -26, -2], ["champ", -32, -2], ["brasserie", -38, -2], ["boutique", 5, 7],
	["fonderie", 22, 6], ["forgeron", 10, 6], ["scierie", -14, -2], ["archerie", -8, -2], ["mine", 16, 6], ["bucheron", -20, -2], 
	["auberge", -2, 6], ["poste", 10, -2], ["mandragore", 38, -4], ["alambic", 38, -10], ["echoppe", 26, -2], ["rucher", 38, -16], ["ciergerie", 30, -10], ["temple", 28, 6]]
const PROG_RESEARCH := ["boutique", "guerrier", "ranger", "magicien", "clerc", "auberge", "poste", "etages"]
## fin de partie (--progmin) : le reste de la ville, une fois la première étape bâtie
const PROG_LATE := [["comptoir", -34, 6], ["rats", 30, -16], ["fripier", 16, -2], ["guilde", -28, 6], ["ecurie", 4, -2],
	["puits", -50, -2], ["balayeur", 20, -2], ["arene", -43, 9], ["crypte", 29, -23], ["fontaine", -8, 6], ["camp", -55, 9],
	["ogres", -50, 6], ["kiosque", -14, 6], ["faille", 39, -23], ["statue", 1, 5]]
const PROG_LATE_RESEARCH := ["comptoir", "rats", "fripier", "guilde", "ecurie", "clocher", "puits", "proprete", "arene", "crypte",
	"fleurs", "lampion", "fontaine", "kiosque", "statue", "camp", "arsenal", "ogres", "faille", "agrandir"]

func _progtest() -> void:
	G.speed = 12
	if sim_t < prog_t:
		return
	prog_t = sim_t + 1.0
	var mark := func(k: String):
		if not prog_seen.has(k):
			prog_seen[k] = true
			print("[progtest] %5.1f min  %s  (or %d, récits %d/%d, peu communs %d/%d, habitants %d, aventuriers %d, vagues %d)" % [sim_t / 60, k, G.gold, G.tales, G.tales_total, G.rare, G.rare_total, G.vills.size(), G.advs.size(), G.waves_won])
	if prog_min > 0 and sim_t >= prog_min_t:
		_prog_minute()
	var late := prog_min > 0 and prog_seen.has("bâti %d %s" % [PROG_BUILD.size() - 1, PROG_BUILD[-1][0]])
	for r in (PROG_RESEARCH + PROG_LATE_RESEARCH) if late else PROG_RESEARCH:
		# la ville attend que la première chaîne de héros soit bâtie
		if ["auberge", "poste"].has(r) and G.count_b("forgeron") == 0:
			continue
		if G.can_research(r) and G.do_research(r):
			mark.call("recherche " + r)
	var order: Array = (PROG_BUILD + PROG_LATE) if late else PROG_BUILD
	for i in order.size():
		var b: Array = order[i]
		if prog_seen.has("bâti %d %s" % [i, b[0]]) or not G.bld_known(b[0]):
			continue
		# garde de quoi payer deux paies (sinon grève, brasserie fermée, plus de bière : la ville se bloque)
		if G.can_afford(b[0]) and (G.first_hero == false or G.gold - G.cost_of(b[0]) >= 2 * _prog_wages() + 20):
			G.start_build(b[0])
			_ghost_at(b[1], b[2])
			if G.ghost_ok:
				G.try_place()
			else:
				print("[progtest] ERREUR : emplacement refusé ", b)
			G.cancel_build()
			mark.call("bâti %d %s" % [i, b[0]])
		break
	_prog_harvest()
	_prog_spend(order)
	if G.rare_total > 0:
		mark.call("premier récit peu commun")
	if G.first_hero:
		mark.call("premier héros")
	for c in G.unlocked:
		if G.unlocked[c]:
			mark.call("classe attirée : " + c)
	var done: bool = sim_t > prog_min * 60 if prog_min > 0 else (sim_t > 3600 or G.unlocked.values().all(func(x): return x))
	if G.over or done:
		mark.call("fin (%s)" % ("défaite" if G.over else "ok"))
		if prog_min > 0:
			_prog_summary()
		get_tree().quit()

## Montant d'une paie, plus l'employé que le prochain bâtiment amènera.
func _prog_wages() -> int:
	var p: Dictionary = G.payroll()
	return int(p.get("total", p.get("salaire", 0))) + 4

## Dépenses d'un joueur au-delà de la liste de construction : agrandir ce qui déborde, peupler et entraîner
## le donjon. Une dépense par seconde de jeu au plus, et toujours une réserve pour le prochain bâtiment de la liste.
func _prog_spend(order: Array) -> void:
	var reserve := 150
	for i in order.size():
		var b: Array = order[i]
		if not prog_seen.has("bâti %d %s" % [i, b[0]]) and G.bld_known(b[0]):
			reserve += int(D.B[b[0]].cost)
			break
	var spare := G.gold - reserve
	if spare <= 0:
		return
	# 1. bâtiment qui a une file d'attente (ou ferme quand les vivres baissent) : le moins cher d'abord
	var best = null
	for b in G.buildings:
		var c: int = b.up_cost()
		if c <= 0 or c > spare or b.build_k < 1.0 or b.lv >= G.lv_cap(b):
			continue
		var need: bool = b.line_count() > 0 if b.id != "ferme" else G.food < G.advs.size() * 3
		if b.id == "balayeur":
			need = G.city.dirt.size() > 30
		if need and (best == null or c < best.up_cost()):
			best = b
	if best != null and G.upgrade(best):
		prog_spent["agrandir " + best.id] = prog_spent.get("agrandir " + best.id, 0) + 1
		return
	# 2. donjon : des monstres sur chaque niveau ouvert et fréquenté, puis entraîner ceux qu'on bat trop souvent
	for f in G.cave.floors.size():
		var fl: Dictionary = G.cave.floors[f]
		if not fl.open or fl.tries < 3:
			continue
		if fl.m.size() < G.cave.max_per() and G.cave.recruit_cost(f) <= spare:
			G.cave.action("recruit", f)
			prog_spent["monstre"] = prog_spent.get("monstre", 0) + 1
			return
		# entraîner seulement si les héros gagnent presque toujours, et pas plus d'une fois par minute de jeu
		if fl.tries >= 10 and float(fl.wins) / fl.tries > 0.85 and sim_t - prog_train_t > 60 and G.cave.train_cost(f) <= spare:
			prog_train_t = sim_t
			G.cave.action("train", f)
			prog_spent["entraînement"] = prog_spent.get("entraînement", 0) + 1
			return

## Récolte à la main tant que la mine ou le bûcheron manquent : le bot « tient le clic » sur le gisement qui en a besoin.
var prog_hk := 0
## achats du bot hors liste de construction (bilan)
var prog_spent := {}
var prog_train_t := -999.0
func _prog_harvest() -> void:
	var need: Array = []
	for k in ["fer", "bois"]:
		var r := G.harvest_research(k)
		var auto: String = {"fer": "mine", "bois": "bucheron"}[k]
		if G.research.has(r) and G.count_b(auto) == 0 and G.harvest_target(k, U.TOWN_C) != null:
			need.append(k)
	if need.is_empty():
		G.stop_harvest()
		return
	prog_hk += 1
	var k: String = need[(prog_hk / 8) % need.size()]
	if not G.harvest.is_empty() and G.harvest.k == k:
		return
	G.stop_harvest()
	for g in U.DEPOSITS:
		if g.k == k:
			G.start_harvest(g.c)
			if not prog_seen.has("récolte " + k):
				prog_seen["récolte " + k] = true
				print("[progtest] %5.1f min  récolte à la main : %s" % [sim_t / 60, k])
			return

## Relevé d'une minute : or en caisse, recettes et dépenses de la minute, par source.
func _prog_minute() -> void:
	prog_min_t += 60.0
	var inc := {}
	var out := {}
	for k in G.income:
		var d: int = G.income[k] - prog_last.get("+" + k, 0)
		if d:
			inc[k] = d
		prog_last["+" + k] = G.income[k]
	for k in G.outgo:
		var d: int = G.outgo[k] - prog_last.get("-" + k, 0)
		if d:
			out[k] = d
		prog_last["-" + k] = G.outgo[k]
	var lv := 0.0
	var hi := 0
	for a in G.advs:
		lv += a.level
		if a.level >= 5:
			hi += 1
	var n := G.advs.size()
	var tin: int = inc.values().reduce(func(a, b): return a + b, 0)
	var tout: int = out.values().reduce(func(a, b): return a + b, 0)
	var row := {"min": roundi(sim_t / 60), "gold": G.gold, "in": tin, "out": tout, "advs": n, "lv": lv / maxi(n, 1), "hi": hi, "inc": inc}
	prog_rows.append(row)
	var top := inc.keys()
	top.sort_custom(func(a, b): return inc[a] > inc[b])
	var parts := []
	for k in top.slice(0, 5):
		parts.append("%s %d" % [k, inc[k]])
	print("[or] min %3d  caisse %6d  +%5d  -%5d  héros %3d (niv. moy. %.1f, %d niv.5+)  | %s%s" % [row.min, G.gold, tin, tout, n, row.lv, hi, ", ".join(parts), ("  || dépenses : %s" % out) if tout else ""])

## Bilan : recettes totales par source et moment où le revenu décolle.
func _prog_summary() -> void:
	var tot: int = G.income.values().reduce(func(a, b): return a + b, 0)
	var ks := G.income.keys()
	ks.sort_custom(func(a, b): return G.income[a] > G.income[b])
	print("[or] BILAN recettes %d, dépenses %d" % [tot, G.outgo.values().reduce(func(a, b): return a + b, 0)])
	print("[or] achats du joueur automatique : %s ; dépenses par poste : %s" % [prog_spent, G.outgo])
	for k in ks:
		print("[or]   %-14s %7d  %4.1f %%" % [k, G.income[k], 100.0 * G.income[k] / maxi(tot, 1)])
	for k in G.outgo:
		print("[or]   dépense %-12s %6d" % [k, G.outgo[k]])
	# premières minutes où le revenu dépasse 2×, 4×, 8× le revenu de la minute 5
	if prog_rows.size() > 5:
		var base: int = maxi(prog_rows[4].in, 1)
		for m in [2, 4, 8, 16]:
			for r in prog_rows:
				if r.in >= base * m:
					print("[or]   revenu ×%d (vs min 5, %d/min) atteint à la minute %d" % [m, base, r.min])
					break

## Vérifie l'arbre de recherche : verrous, prix croissants, déblocages.
func _test_research() -> void:
	var ck := func(n: String, ok: bool): print("[autotest] recherche, %s : %s" % [n, "ok" if ok else "ERREUR"])
	ck.call("au départ : première tournée, ses bâtiments et la ferme, 3 récits", G.has_research("base") and G.tales == D.START_TALES and ["taverne", "champ", "brasserie", "maison", "ferme"].all(G.bld_known) and not G.bld_known("comptoir"))
	ck.call("guerrier verrouillé", not G.can_research("guerrier"))
	G.tales = 999
	ck.call("guerrier attend un héros", not G.do_research("guerrier", true))
	G.first_hero = true
	ck.call("guerrier attend un village", not G.can_research("guerrier") and G.research_lock("guerrier").contains("Village"))
	G.town_lv = D.TOWN_CLASS
	ck.call("guerrier attend la boutique", not G.can_research("guerrier") and G.research_lock("guerrier").contains("Boutique"))
	ck.call("boutique", G.do_research("boutique", true) and G.bld_known("boutique") and G.can_research("guerrier"))
	ck.call("magicien après guerrier et ranger", not G.can_research("magicien"))
	ck.call("guerrier : débloque mine, fonderie et forge d'un coup", G.do_research("guerrier", true) and ["mine", "fonderie", "forgeron"].all(G.bld_known) and not G.bld_known("scierie"))
	ck.call("ranger : débloque bûcheron, scierie et archerie", G.do_research("ranger", true) and ["bucheron", "scierie", "archerie"].all(G.bld_known))
	ck.call("plus de recherche par bâtiment de chaîne", not D.RESEARCH.has("mine") and not D.RESEARCH.has("forgeron") and D.research_of("temple") == "clerc" and D.research_of("funebre") == "necro")
	G.rare = 0
	ck.call("donjon : 10 peu communs", G.research_rare("rats") == 10 and not G.do_research("rats", true))
	G.tales = 0
	ck.call("ferme acquise d'office", G.has_research("ferme") and G.bld_known("ferme"))
	ck.call("ville refusée sans récits", not G.do_research("pause", true))
	G.tales = 9999
	G.rare = 9999
	G.epic = 9999
	G.gold = 0
	ck.call("ville sans or", G.do_research("pause", true) and G.gold == 0)
	ck.call("préalable exigé", not G.do_research("arene", true))
	for r in D.RESEARCH:
		G.do_research(r, true)
	ck.call("tout est accessible", D.B_ORDER.all(G.bld_known) and G.research.size() == D.RESEARCH.size())
	ck.call("aucune classe avant le premier objet", not G.unlocked.values().has(true))
	var c1 := G.research_cost("agrandir")
	ck.call("agrandir répétable (prix %d puis %d)" % [c1, G.research_cost("agrandir") * 2], G.research_rank("agrandir") == 1 and G.can_research("agrandir") and G.do_research("agrandir", true) and G.research_rank("agrandir") == 2 and G.research_cost("agrandir") == c1 * 2)
	G.research["agrandir"] = 1
	# étages : rang N, niveau N + 1 au plus
	G.research["etages"] = 1
	var fe = Building.new("boutique", 0, -60)
	fe.build_k = 1.0
	G.gold = 99999
	var cap_ok: bool = G.lv_cap(fe) == 2 and G.upgrade(fe) and not G.upgrade(fe) and fe.lv == 2
	fe.remove()
	G.gold = 0
	ck.call("étages : rang 1, niveau 2 au plus", cap_ok)
	G.research["etages"] = 4
	G.research.erase("ranger")
	G.tales = G.research_cost("ranger")
	G.rare = 0
	var dur := G.tales * D.RESEARCH_SEC
	G.do_research("ranger")
	ck.call("durée %d s, une à la fois" % dur, G.studying("heros") == "ranger" and G.tales == 0 and not G.has_research("ranger") and not G.can_research("ranger"))
	G.step_study(dur - 1)
	var mid := not G.has_research("ranger") and G.study_k("heros") > 0.9
	G.step_study(1.5)
	ck.call("recherche terminée après le délai", mid and G.has_research("ranger") and G.studying("heros") == "")
	G.research.erase("proprete")
	G.tales = 100
	G.rare = 100
	G.do_research("proprete")
	var gdur: float = G.studies.ville.len
	ck.call("recherche de ville : %d s" % gdur, gdur == maxf(G.research_cost("proprete") * D.RESEARCH_SEC, D.RESEARCH_MIN) and not G.has_research("proprete"))
	# pause : une autre recherche prend la file, la première garde son avancement et reprend sans repayer
	G.step_study(gdur / 2)
	var half := G.study_k("ville")
	var other: String = D.RESEARCH.keys().filter(func(r): return r != "proprete" and G.study_slot(r) == "ville" and G.can_research(r))[0]
	G.do_research(other)
	var t_after := G.tales
	ck.call("pause pour en lancer une autre", G.studying("ville") == other and G.is_paused("proprete") and G.can_research("proprete"))
	G.do_research("proprete")
	ck.call("reprise à %d %%, sans repayer" % roundi(half * 100), G.studying("ville") == "proprete" and absf(G.study_k("ville") - half) < 0.01 and G.tales == t_after and G.is_paused(other))
	G.paused.erase(other)
	G.step_study(gdur + 0.1)
	ck.call("recherche de ville terminée", G.has_research("proprete") and G.studies.is_empty())
	# une recherche par branche en même temps
	for r in ["ranger", "proprete", "agrandir"]:
		G.research.erase(r)
	G.tales = 1000
	G.rare = 1000
	for r in ["ranger", "proprete", "agrandir"]:
		G.do_research(r)
	var three: bool = G.studies.size() == 3 and G.paused.is_empty()
	G.step_study(1000)
	ck.call("héros, ville et donjon en parallèle", three and G.studies.is_empty() and ["ranger", "proprete", "agrandir"].all(func(r): return G.has_research(r)))
	G.rare = 0
	G.tales = 0

## Place le fantôme d'un test à un emplacement de la carte classique, transposé sur la carte tirée
## (rangée de route, colonne et côté de la grotte), puis cherche autour si le terrain le refuse.
## Entrepôt : relais pour la pose (fonderie hors de portée de la mine, mais toutes deux dans sa zone),
## surplus déposé quand aucune fonderie n'a de place, retrait par l'atelier.
## Pont : le tablier fait route. Pont posé sur la route principale, une route mène à une rampe, un comptoir
## borde l'autre rampe (sans route dessus) : il est relié, sa porte est la rampe ; pont retiré : il ne l'est plus.
## Prison : posée dans le secteur du poste de garde, reliée par une route des employés seulement ;
## refusée hors secteur. Les héros éméchés de la ligne « personnel » doivent y finir (ligne « prison » plus tard).
func _test_prison() -> void:
	G.research["prison"] = true
	var po = G.find_b("poste")
	if po == null:
		print("[autotest] prison : ERREUR, pas de poste de garde")
		return
	var far_ok := not Chaland.covered(po.pos + Vector3(D.PATROL_R + 12, 0, 0), "prison")
	var spot = null
	for r in [8, 10, 12, 14, 16]:
		for i in 16:
			var a := i * TAU / 16
			var p := G.snap(po.pos + Vector3(cos(a), 0, sin(a)) * r, "prison")
			if spot == null and G.can_place(p, "prison"):
				spot = p
	if spot == null:
		print("[autotest] prison : ERREUR, aucun emplacement près du poste")
		return
	var b := Building.new("prison", spot.x, spot.z)
	G.buildings.append(b)
	b.build_k = 1.0
	G.compute_net()
	var staff_only: bool = b.connected and G.SROADS.has(G.rkey(b.door()))
	print("[autotest] prison : posée près du poste %s, reliée par une route des employés %s, refusée hors secteur %s, geôlier %s" % ["ok", "ok" if staff_only else "ERREUR (relié %s)" % b.connected, "ok" if far_ok else "ERREUR", "ok" if b.worker != null else "ERREUR"])

## Tour du mage fou : unique, réveille météo et vagues dès que son mage est en poste, grande attaque sur ordre.
## --autotest --bossfight=N : le boss N entre en ville vers la fin et le combat se joue pour de bon ; relevé toutes les 15 s.
var _bf := 0
var _bf_t := 0.0
var _bf_next := 0.0
var _bf_k := 0
func _boss_fight() -> void:
	if _bf == 2:
		return
	if _bf == 0:
		var k := -1
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--bossfight="):
				k = int(arg.substr(12)) - 1
		if k < 0:
			_bf = 2
		elif test_t > 42 and G.boss == null and G.enemies.is_empty() and G.countdown < 0:
			G.boss_lv = k
			_bf_k = k
			Boss.spawn(k)
			_bf = 1
			_bf_t = G.city.clock
			_bf_next = G.city.clock
			print("[boss] %s entre en ville à t=%d s : %d PV, %d héros, %d gardes, or %d" % [Boss.LIST[k].n, test_t, G.boss.max_hp, G.advs.size(), G.guard_list().size(), G.gold])
		return
	var hurt: int = G.advs.filter(func(a): return a.injured).size()
	var fighting: int = G.advs.filter(func(a): return a.state == "fight").size()
	if G.boss == null:
		_bf = 2
		print("[boss] fin après %d s : %s ; %d héros blessés, %d bâtiments abîmés, %d ruines, offre de réparation %s (réparer %d or, rebâtir %d or), or %d" % [G.city.clock - _bf_t, "VICTOIRE des héros" if G.boss_lv > _bf_k else "défaite : le boss repart", hurt, Ruine.damaged().size(), G.ruins.size(), "oui" if G.repair_ask else "non", Ruine.repair_all_cost(), Ruine.rebuild_all_cost(), G.gold])
		G.hud.close_reward()
	elif G.city.clock >= _bf_next:
		_bf_next = G.city.clock + 15.0
		var b: Boss = G.boss
		print("[boss]   t+%d s : %d %% de PV, à %d de la taverne, %d héros au combat, %d blessés, %d sbires, %d ruines" % [G.city.clock - _bf_t, ceili(100.0 * b.hp / b.max_hp), U.fdist(b.g.position, G.taverne().pos) if G.taverne() != null else -1, fighting, hurt, b.minions.size(), G.ruins.size()])

func _test_mage() -> void:
	var before: bool = G.mage() == null and not G.waves_on() and not Meteo.cycle_on()
	G.do_research("magetour", true)
	var spot = null
	for dz in [4, -4]:
		for x in range(-100, 100, 2):
			var p := G.snap(Vector3(x, 0, U.RZ + dz), "magetour")
			if spot == null and G.can_place(p, "magetour"):
				spot = p
	if spot == null or not G.bld_known("magetour"):
		print("[autotest] tour du mage : ERREUR, %s" % ("aucun emplacement le long de la route" if spot == null else "recherche sans effet"))
		return
	var b := Building.new("magetour", spot.x, spot.z)
	G.buildings.append(b)
	b.build_k = 1.0
	G.compute_net()
	var on: bool = G.mage() == b and G.waves_on() and Meteo.cycle_on()
	var unique: bool = not G.can_place(spot + Vector3(40, 0, 0), "magetour") and not G.can_place(spot - Vector3(40, 0, 0), "magetour")
	# la vague du test, si elle est en cours, est mise de côté le temps de la vérification
	var kept: Array = G.enemies
	var kept_cd: float = G.countdown
	G.enemies = []
	G.countdown = -1
	var w0: int = G.wave
	var why0: String = G.siege_why()
	var go: bool = G.start_siege() and G.siege and G.countdown > 0 and G.wave == w0 + 1 and G.siege_size() == D.SIEGE_N and not G.start_siege()
	# l'attaque n'est pas menée au bout (elle raserait la ville du test) : on vérifie seulement la victoire
	G.countdown = -1
	var t0: int = G.tales
	G.wave_won()
	var won: bool = not G.siege and G.sieges == 1 and G.tales == t0 + D.SIEGE_TALES and G.siege_why() != "" and G.siege_size() == D.SIEGE_N + D.SIEGE_STEP
	# pouvoirs : commande de météo, sorts ouverts par les étages, folie et expérience ratée
	var gold0: int = G.gold
	G.gold += 5000
	var mt := [Meteo.next, Meteo.wait, Meteo.queued, Meteo.told]
	var c0: int = Mage.weather_cost()
	var wx_ok: bool = Mage.order_weather("pluie") and (Meteo.next == "pluie" or Meteo.queued == "pluie") and Mage.weather_cost() > c0 and G.folie > 0
	var locked: bool = not Mage.cast("hate") and Mage.spell_why("hate").contains("niveau") and b.max_lv() == 5 and b.up_cost() > 0
	b.lv = 5
	var p0: float = b.pace()
	var hate: bool = Mage.cast("hate") and (p0 <= 0.0 or absf(b.pace() / p0 - 2.0) < 0.01) and not Mage.cast("hate")
	var others: bool = Mage.cast("reveil") and Meteo.loot_k() >= 2.0 and Mage.power_k() > 1.0 and Mage.cast("torpeur") and Meteo.calm() and Mage.cast("fete")
	var g1: int = G.gold
	var fol: bool = Mage.misfire("caisse") == "caisse" and G.gold < g1 and G.folie == Mage.FOLIE_AFTER and Mage.calm_gold() and G.folie < Mage.FOLIE_AFTER
	var scope: bool = Mage.forecast() != "" and Mage.wave_eta() != ""
	print("[autotest] tour du mage, pouvoirs : météo commandée %s, sort fermé au niveau 1 %s, hâte ×2 %s, réveil, torpeur et fête %s, expérience ratée et calmant %s, lunette %s (« %s », « %s »)" % ["ok" if wx_ok else "ERREUR", "ok" if locked else "ERREUR", "ok" if hate else "ERREUR", "ok" if others else "ERREUR", "ok" if fol else "ERREUR", "ok" if scope else "ERREUR", Mage.forecast(), Mage.wave_eta()])
	Meteo.next = mt[0]
	Meteo.wait = mt[1]
	Meteo.queued = mt[2]
	Meteo.told = mt[3]
	G.spell_t.clear()
	G.spell_cd.clear()
	G.folie = 0.0
	G.wx_orders = 0.0
	G.gold = gold0
	# dégâts et réparations : un bâtiment abîmé se répare, un bâtiment détruit laisse une ruine qu'on rebâtit avec son niveau
	G.gold += 50000
	var tv = G.taverne()
	tv.hit(tv.max_hp * 0.5)
	var fix: bool = Ruine.repair_cost(tv) > 0 and Ruine.damaged().has(tv) and Ruine.repair(tv) and tv.hp == tv.max_hp
	var hspot = null
	for hx in range(-100, 100, 2):
		var hp2 := G.snap(Vector3(hx, 0, U.RZ - 12), "fleurs")
		if hspot == null and G.can_place(hp2, "fleurs"):
			hspot = hp2
	var ruin := false
	if hspot != null:
		var fl := Building.new("fleurs", hspot.x, hspot.z)
		G.buildings.append(fl)
		fl.build_k = 1.0
		fl.lv = 2
		fl.hit(1e6)
		var noted: bool = G.ruins.size() == 1 and not G.buildings.has(fl) and Ruine.rebuild_all_cost() > 0
		Ruine.ask()
		var asked: bool = G.repair_ask
		ruin = noted and asked and Ruine.rebuild_all() == 1 and G.ruins.is_empty() and G.buildings[-1].id == "fleurs" and G.buildings[-1].lv == 2
		if G.buildings[-1].id == "fleurs":
			G.buildings[-1].remove()
	G.ruins.clear()
	G.repair_ask = false
	# boss : invocation, mécanique du premier (rats), victoire et récompenses, défaite
	var keep := [G.tales, G.rare, G.epic, G.tales_total, G.rare_total, G.epic_total, G.mats.duplicate(), G.food]
	var models := true
	for k in Boss.LIST.size():
		var fg := Boss.figure(k)
		models = models and fg.get_child_count() > 0
		fg.free()
	var bwhy: String = Boss.why()
	var called: bool = bwhy == "" and Boss.summon() and G.boss_warn > 0 and Boss.why() != ""
	G.boss_warn = -1.0
	var bo := Boss.spawn(0)
	bo.hit(bo.max_hp * 0.2)
	var rats: bool = bo.minions.size() == 3 and G.enemies.size() == 4
	bo.hit(1e9)
	var bwon: bool = G.boss == null and G.boss_lv == 1 and G.enemies.is_empty() and G.epic > keep[2] and Boss.next_i() == 1 and G.boss_cd > 0
	G.hud.close_reward()
	var g2: int = G.gold
	var bo2 := Boss.spawn(1)
	bo2._lose("lassitude")
	var lost: bool = G.boss == null and G.gold < g2 and G.boss_lv == 1 and G.enemies.is_empty()
	# bouton du 2e boss (vrai clic de souris : voir --uitest)
	G.boss_cd = 0.0
	var fl2: bool = G.cave.floors[1].open
	G.cave.floors[1].open = true
	var why2: String = Boss.why()
	G.set_focus(b)
	G.hud.render_hud()
	var bbtn = null
	for o in G.hud.info_opts.get_children():
		if o.visible and o.get_meta("opt", "") == "boss":
			bbtn = o
	var second := false
	if bbtn != null:
		bbtn.pressed.emit()
		second = G.boss_warn > 0 and G.boss_i == 1
	print("[autotest] bouton du 2e boss : %s%s" % ["ok" if second else "ERREUR", "" if why2 == "" else " (" + why2 + ")"])
	G.set_focus(null)
	G.boss_warn = -1.0
	G.boss_i = -1
	G.cave.floors[1].open = fl2
	# un boss entouré de défenseurs continue vers la taverne
	var bo3 := Boss.spawn(1)
	var d3: float = U.fdist(bo3.g.position, bo3._goal().pos)
	var near: Array = G.advs.filter(func(a): return a.g.visible and not a.injured).slice(0, 1)
	var p3 = near[0].g.position if near.size() else null
	if p3 != null:
		near[0].g.position = bo3.g.position - (bo3._goal().pos - bo3.g.position).normalized() * 3.0
	for n in 60:
		bo3.update(0.05)
	print("[autotest] le boss marche vers la taverne : %s (de %.1f à %.1f, défenseur dans son dos : %s)" % ["ok" if bo3._goal().id == "taverne" and U.fdist(bo3.g.position, bo3._goal().pos) < d3 - 3.0 else "ERREUR", d3, U.fdist(bo3.g.position, bo3._goal().pos), "oui" if p3 != null else "non"])
	if p3 != null:
		near[0].g.position = p3
	bo3._clear()
	# premier héros d'une classe : la caméra zoome sur lui à son entrée en ville, puis reprend son recul
	var zh: Array = G.advs.filter(func(a): return a.g.visible and D.CLASSES.has(a.cls) and a.cls != "apprenti")
	if zh.size():
		var zk := [cam_target, zoom, zoom_who]
		zoom_who = null
		zoom = 60.0
		G.herald_due[zh[0].cls] = true
		G.hero_entered(zh[0])
		_step_zoom(1.0)
		var zp: Vector3 = zh[0].g.position
		var close: bool = zoom_who == zh[0] and zoom <= HERO_ZOOM and U.fdist(cam_target, zp) < 14.0
		_step_zoom(20.0)
		print("[autotest] zoom sur le premier %s, puis retour : %s" % [zh[0].cls, "ok" if close and zoom == 60.0 and zoom_who == null and G.herald_due.is_empty() else "ERREUR"])
		G.set_focus(null)
		cam_target = zk[0]
		zoom = zk[1]
	print("[autotest] tour du mage, boss et réparations : réparation %s, ruine rebâtie avec son niveau %s, dix modèles %s, invocation %s%s, rats du roi des rats %s, victoire %s, défaite %s" % ["ok" if fix else "ERREUR", "ok" if ruin else "ERREUR", "ok" if models else "ERREUR", "ok" if called else "ERREUR", "" if bwhy == "" else " (" + bwhy + ")", "ok" if rats else "ERREUR", "ok" if bwon else "ERREUR", "ok" if lost else "ERREUR"])
	G.tales = keep[0]; G.rare = keep[1]; G.epic = keep[2]; G.tales_total = keep[3]; G.rare_total = keep[4]; G.epic_total = keep[5]; G.mats = keep[6]; G.food = keep[7]
	G.boss_lv = 0
	G.boss_cd = 0.0
	G.dragon_wins = 0
	G.repair_ask = false
	G.folie = 0.0
	G.gold = gold0
	G.calm = 0
	G.hud.banner("")
	G.enemies = kept
	G.countdown = kept_cd
	G.wave = w0
	b.remove()
	G.siege_cd = 0
	var after: bool = G.mage() == null and not G.waves_on()
	print("[autotest] tour du mage : éteinte avant %s, mage en poste = météo et vagues %s, une seule tour %s, grande attaque annoncée %s, repoussée %s, tour rasée = tout s'arrête %s" % ["ok" if before else "ERREUR", "ok" if on else "ERREUR (mage %s, relié %s)" % [b.worker != null, b.connected], "ok" if unique else "ERREUR", "ok" if go else "ERREUR (%s ; décompte %.0f, ennemis %d)" % [why0, G.countdown, G.enemies.size()], "ok" if won else "ERREUR", "ok" if after else "ERREUR"])

## Un bâtiment posé loin de tout, tourné à la main, pivote quand une route vient le border ; zoom sur un héros remarqué.
func _test_pivot() -> void:
	var spot = null
	for x in range(-90, 90, 4):
		for z in [-30, -40, 30, 40]:
			var p := G.snap(Vector3(x, 0, z), "comptoir")
			if spot == null and G.can_place(p, "comptoir") and G.can_road(G.cell_of(p + Vector3(D.half_of("comptoir") + 1, 0, 0))) and G.face_angle(p, D.half_of("comptoir"), "comptoir") == null:
				spot = p
	if spot == null:
		print("[autotest] pivot vers la route : ERREUR, aucun emplacement d'essai")
		return
	var b := Building.new("comptoir", spot.x, spot.z)
	G.buildings.append(b)
	b.build_k = 1.0
	b.set_facing(PI)
	G.compute_net()
	var kept: bool = absf(wrapf(b.face_a - PI, -PI, PI)) < 0.01
	var c := G.cell_of(spot + Vector3(b.half + 1, 0, 0))
	G.add_road(c)
	G.compute_net()
	print("[autotest] pivot vers la route : %s" % ["ok" if kept and absf(b.face_a - PI / 2) < 0.01 else "ERREUR (%.2f)" % b.face_a])
	b.remove()
	G.remove_road(c)
	G.compute_net()

func _test_bridge() -> void:
	G.gold += 500
	var spot = null
	var x := -U.TOWN_R + 9
	while x < U.RX - 6 and spot == null:
		var c := Vector3(x, 0, U.RZ)
		var side := Vector3(x - 2, 0, U.RZ - 2)
		var bp := Vector3(x + 1, 0, U.RZ + 5)
		if G.can_bridge(c) and G.can_road(side) and G.can_place(bp, "comptoir") and not G.ROADS.has(G.rkey(Vector3(x - 2, 0, U.RZ - 4))):
			spot = [c, side, bp]
		x += 2
	if spot == null:
		print("[autotest] pont : ERREUR, aucun emplacement d'essai")
		return
	G.add_bridge(spot[0])
	G.add_road(spot[1])
	var b := Building.new("comptoir", spot[2].x, spot[2].z)
	G.buildings.append(b)
	b.build_k = 1.0
	G.compute_net()
	var ramp: Vector3 = spot[0] + Vector3(0, 0, 2)
	var on: bool = b.connected and b.door_pos != null and G.rkey(b.door_pos) == G.rkey(ramp)
	var no_place: bool = not G.can_place(ramp, "fleurs")
	G.remove_bridge(spot[0])
	var off: bool = not b.connected
	b.remove()
	G.remove_road(spot[1])
	print("[autotest] pont : le tablier relie un bâtiment par sa rampe %s, rampe inconstructible %s, pont retiré : délié %s" % ["ok" if on else "ERREUR (relié %s, porte %s)" % [b.connected, b.door_pos], "ok" if no_place else "ERREUR", "ok" if off else "ERREUR"])

## Barrières « défense aux héros » : une route des employés qui arrive de front sur la route principale en reçoit une,
## une case qui la longe non ; elle se lève au passage d'un follet ; route retirée : barrière retirée.
func _test_barrier() -> void:
	var s := 1.0 if U.CAVE_POS.z < U.RZ else -1.0
	var spot = null
	var x := -U.TOWN_R + 9
	while x < U.TOWN_R - 9 and spot == null:
		var cells := [Vector3(x, 0, U.RZ + s * 2), Vector3(x, 0, U.RZ + s * 4), Vector3(x + 2, 0, U.RZ + s * 2)]
		var free := G.ROADS.has(G.rkey(Vector3(x, 0, U.RZ))) and G.ROADS.has(G.rkey(Vector3(x + 2, 0, U.RZ)))
		for c in cells:
			for e in [Vector3.ZERO, Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, s * 2)]:
				var k := G.rkey(c + e)
				if G.SROADS.has(k) or (G.ROADS.has(k) and not G.ROADS[k].main) or G.BRIDGES.has(k):
					free = false
			if not G.can_road(c):
				free = false
		if free:
			spot = cells
		x += 2
	if spot == null:
		print("[autotest] barrière : ERREUR, aucun emplacement d'essai")
		return
	var at := func(c: Vector3) -> bool: return Interdit.bars.has(G.rkey(c))
	G.add_staff_road(spot[0])
	var one: bool = at.call(spot[0])
	G.add_staff_road(spot[1])
	G.add_staff_road(spot[2])
	var side_ok: bool = at.call(spot[0]) and not at.call(spot[1]) and not at.call(spot[2])
	var lift := "pas de follet"
	if not G.vills.is_empty():
		var v = G.vills[0]
		var keep: Vector3 = v.g.global_position
		var vis: bool = v.g.visible
		v.g.visible = true
		v.g.global_position = Interdit.bars[G.rkey(spot[0])].p
		Interdit.tick = 0.0
		Interdit.update(0.05)
		lift = "ok" if Interdit.bars[G.rkey(spot[0])].up else "ERREUR"
		v.g.global_position = keep
		v.g.visible = vis
		Interdit.tick = 0.0
		Interdit.update(0.05)
	for c in spot:
		G.remove_staff_road(c)
	var gone: bool = not at.call(spot[0])
	print("[autotest] barrière : posée de front %s, pas le long d'une route %s, levée au passage d'un follet %s, retirée avec la route %s" % ["ok" if one else "ERREUR", "ok" if side_ok else "ERREUR", lift, "ok" if gone else "ERREUR"])

## Ru enchanté : une brasserie verse ses tonneaux dans un canal qui mène, loin, à une taverne ;
## un tourniquet partage le courant ; une route tracée par-dessus couvre le canal sans le couper.
## Atelier à deux entrées (arbalèterie) : pose à portée des deux fournisseurs, stock par matière, livraison
## d'un lingot quand la forge est pleine, fabrication, puis promotion d'un guerrier de niveau 5 à la Boutique.
var order_ok := false

## Lot 2 : récits épiques (prix des classes avancées), entrepôt spécialisé.
func _test_lot2() -> void:
	var keep := {"tales": G.tales, "rare": G.rare, "epic": G.epic}
	var added: Array = []
	for r in ["guerrier", "magicien"]:
		if not G.research.has(r):
			G.research[r] = true
			added.append(r)
	var had_ls: bool = G.research.has("lamesort")
	G.research.erase("lamesort")
	G.tales = 100
	G.rare = 100
	G.epic = 0
	var refused: bool = not G.do_research("lamesort", true)
	G.add_epic(U.TOWN_C, "un testeur")
	G.add_epic(U.TOWN_C, "un testeur")
	var bought: bool = G.do_research("lamesort", true) and G.epic == 0 and G.research.has("lamesort")
	if not had_ls:
		G.research.erase("lamesort")
	for r in added:
		G.research.erase(r)
	G.tales = keep.tales
	G.rare = keep.rare
	G.epic = keep.epic
	# entrepôt spécialisé : une seule matière cochée, les autres refusées, place doublée
	var dp = G.find_b("entrepot")
	var made := false
	if dp == null:
		for z in range(-60, 60, 6):
			if dp != null:
				break
			for x in range(-60, 60, 6):
				var q: Vector3 = G.snap(Vector3(x, 0, z), "entrepot")
				if G.can_place(q, "entrepot"):
					dp = Building.new("entrepot", q.x, q.z)
					G.buildings.append(dp)
					dp.build_k = 1.0
					made = true
					break
	var spe := "non vérifié"
	if dp != null:
		var acc: Dictionary = dp.accept.duplicate()
		var free0: int = dp.depot_room()
		dp.accept = {}
		dp.toggle_accept("ing")
		var ok: bool = dp.depot_room("plank") == 0 and dp.depot_room("ing") == free0 + D.DEPOT_CAP and dp.depot_cap() == 2 * D.DEPOT_CAP
		dp.toggle_accept("plank")
		ok = ok and dp.depot_room("plank") == free0 and dp.depot_room("wax") == 0
		dp.accept = acc
		spe = "ok" if ok else "ERREUR"
		if made:
			G.demolish(dp)
	print("[autotest] lot 2 : classe avancée refusée sans récit épique %s, achetée avec %s, entrepôt spécialisé %s" % ["ok" if refused else "ERREUR", "ok" if bought else "ERREUR", spe])

## Lot 3 : matériaux du donjon, atelier de légende, achat par un héros de niveau 8.
func _test_lot3() -> void:
	var keep: Dictionary = G.mats.duplicate()
	G.mats = {}
	G.add_mat("mithril")
	var drop_ok: bool = G.mats.get("mithril", 0) == 1
	G.mats = {}
	var lg = null
	for z in range(-60, 60, 6):
		if lg != null:
			break
		for x in range(-60, 60, 6):
			var q: Vector3 = G.snap(Vector3(x, 0, z), "lg_lame")
			# (même emprise qu'un fourbisseur, sans exiger de fournisseur à portée : on teste la fabrication seule)
			if G.can_place(q, "maison") and D.half_of("maison") == D.half_of("lg_lame"):
				lg = Building.new("lg_lame", q.x, q.z)
				G.buildings.append(lg)
				lg.build_k = 1.0
				break
	var make_ok := false
	if lg != null:
		lg.needs = false
		lg.connected = true
		lg.inp = 2
		for i in 30:
			lg.update(1.0)
		var wait_ok: bool = lg.out == 0
		G.mats["mithril"] = 1
		for i in 30:
			lg.update(1.0)
		make_ok = wait_ok and lg.out == 1 and lg.inp == 1 and G.mats.mithril == 0
		if not make_ok:
			print("[autotest] lot 3, détail fabrication : attend %s, sortie %d, entrée %d, mithril %d, ouvert %s" % [wait_ok, lg.out, lg.inp, G.mats.mithril, lg.is_open()])
		G.demolish(lg)
	# achat : une lame-sort de niveau 8 prend la lame de mithril, une de niveau 7 et un paladin non
	var bq = G.find_b("boutique")
	var buy_ok := false
	if bq != null:
		var et: Array = bq.etals.duplicate(true)
		for e in bq.etals:
			e.w = ""
			e.n = 0
			e.lock = ""
		bq.shelve("l_rune", 2)
		var hs := [Adventurer.new(8, 800, U.TOWN_C, "guerrier"), Adventurer.new(7, 800, U.TOWN_C, "guerrier"), Adventurer.new(9, 800, U.TOWN_C, "guerrier")]
		for i in 3:
			hs[i].cls = "lamesort" if i < 2 else "paladin"
			hs[i].aff = "runique" if i < 2 else "benie"
			hs[i].wep = {"id": hs[i].aff, "tier": 0}
		var p0: float = hs[0].power()
		var w0: Array = hs[0].wants_at(bq)
		buy_ok = w0.size() == 1 and w0[0].k == "l" and hs[1].wants_at(bq).all(func(it): return it.k != "l") and hs[2].wants_at(bq).all(func(it): return it.k != "l")
		var nd: bool = bq.needs
		bq.needs = false
		hs[0].tb = bq
		hs[0].finish_service()
		bq.needs = nd
		buy_ok = buy_ok and hs[0].wep.id == "w_mithril" and is_equal_approx(hs[0].power(), p0 + 3) and bq.units("w_mithril") == 1
		if not buy_ok:
			print("[autotest] lot 3, détail achat : offres %s, arme %s, puissance %.1f → %.1f" % [w0, hs[0].wep, p0, hs[0].power()])
		for a in hs:
			a.g.queue_free()
			G.advs.erase(a)
		bq.etals = et
		bq.draw_stock()
	G.mats = keep
	print("[autotest] lot 3 : matériau rapporté %s, objet de légende fabriqué avec le matériau %s, acheté au niveau 8 %s" % ["ok" if drop_ok else "ERREUR", "ok" if make_ok else ("non vérifié" if lg == null else "ERREUR"), "ok" if buy_ok else "ERREUR"])

func _test_hybrid() -> void:
	var fos: Array = G.buildings.filter(func(b): return b.id == "fonderie")
	var scs: Array = G.buildings.filter(func(b): return b.id == "scierie")
	if fos.is_empty() or scs.is_empty():
		print("[autotest] atelier hybride : ERREUR, ni fonderie ni scierie")
		return
	var spot = null
	var half_ok := false
	for r in range(4, 24, 2):
		for i in 24:
			var q: Vector3 = G.snap(fos[0].pos + Vector3(cos(TAU * i / 24), 0, sin(TAU * i / 24)) * r, "arbaleterie")
			if not G.can_place(q, "arbaleterie") or not G.linked(q, D.half_of("arbaleterie")):
				continue
			if Chaland.covered(q, "arbaleterie") and spot == null:
				spot = q
	# loin de toute fonderie et de toute scierie : l'arbalèterie s'y pose quand même (porteurs de toute la ville, rus)
	var srcs: Array = fos + scs
	for r in range(30, 70, 4):
		for i in 32:
			var q: Vector3 = G.snap(fos[0].pos + Vector3(cos(TAU * i / 32), 0, sin(TAU * i / 32)) * r, "arbaleterie")
			if not half_ok and srcs.all(func(b): return U.fdist(b.pos, q) > D.REACH) and G.can_place(q, "arbaleterie") and Chaland.covered(q, "arbaleterie"):
				half_ok = true
	if spot == null:
		print("[autotest] atelier hybride : ERREUR, aucun emplacement à portée d'une fonderie et d'une scierie")
		return
	var ab := Building.new("arbaleterie", spot.x, spot.z)
	G.buildings.append(ab)
	ab.build_k = 1.0
	G.compute_net()
	var room_ok: bool = ab.room_in("ing") == D.RECIPE_CAP and ab.room_in("plank") == 2 * D.RECIPE_CAP and ab.room_in("ore") == 0
	# livraison : forges pleines, la fonderie envoie ses lingots à l'arbalèterie (si une entrée des employés la relie)
	var v = G.vills.filter(func(x): return not x.magic)[0] if G.vills.size() else null
	var fg: Array = G.buildings.filter(func(b): return b.id == "forgeron" or b.id == "forge_benie")
	var saved := fg.map(func(b): return [b.inp, b.mix.duplicate()])
	for b in fg:
		b.inp = b.cap("inp")
		for k in D.RECIPE.get(b.id, {}):
			b.mix[k] = b.cap_of(k)
	var link_ok := true
	order_ok = false
	if v != null:
		G.link_entry(ab)
		var o0: int = fos[0].out
		fos[0].out = fos[0].cap("out")
		var j = v.find_job(fos[0])
		link_ok = ab.can_receive() and j != null and j.to == ab and j.kind == "ing"
		if not link_ok:
			print("[autotest] atelier hybride, détail livraison : reçoit %s, job %s" % [ab.can_receive(), [j.from.id, j.to.id, j.kind, j.n] if j != null else null])
		if j != null:
			j.from.res_out -= j.n
			j.to.res_in -= j.n
		# consigne « jamais » pour l'arbalèterie : la fonderie ne la livre plus
		var had: bool = G.research.has("consignes")
		G.research["consignes"] = true
		fos[0].orders = {"arbaleterie": 0}
		var j2 = v.find_job(fos[0])
		order_ok = j2 == null or j2.to != ab
		if j2 != null:
			j2.from.res_out -= j2.n
			j2.to.res_in -= j2.n
		fos[0].orders = {}
		fos[0].sent = {}
		if not had:
			G.research.erase("consignes")
		fos[0].out = o0
	for i in fg.size():
		fg[i].inp = saved[i][0]
		fg[i].mix = saved[i][1]
	# fabrication : il faut les deux matières
	ab.needs = false
	ab.receive("ing", 3)
	ab.update(30.0)
	var wait_ok: bool = ab.out == 0
	ab.receive("plank", 2)
	ab.prod = 0.0
	for i in 20:
		ab.update(1.0)
	var make_ok: bool = ab.out == 1 and ab.mix.ing == 2 and ab.mix.plank == 0 and ab.inp == 2
	G.demolish(ab)
	# promotion : un guerrier de niveau 5 achète l'arbalète, un de niveau 4 et un magicien non
	var bq = G.find_b("boutique")
	var promo_ok := false
	if bq != null:
		var et: Array = bq.etals.duplicate(true)
		for e in bq.etals:
			e.w = ""
			e.n = 0
			e.lock = ""
		bq.shelve("arba", 2)
		var hs := [Adventurer.new(5, 500, U.TOWN_C, "guerrier"), Adventurer.new(4, 500, U.TOWN_C, "guerrier"), Adventurer.new(6, 500, U.TOWN_C, "magicien")]
		var w0: Array = hs[0].wants_at(bq)
		promo_ok = w0.size() == 1 and w0[0].k == "p" and hs[1].wants_at(bq).all(func(it): return it.k != "p") and hs[2].wants_at(bq).all(func(it): return it.k != "p")
		if not promo_ok:
			print("[autotest] atelier hybride, détail promotion : rayon %d, offres %s / %s / %s" % [bq.units("arbalete"), w0, hs[1].wants_at(bq), hs[2].wants_at(bq)])
		# la Boutique peut être sans vendeur à cet instant : on la tient ouverte le temps de l'achat
		var nd: bool = bq.needs
		bq.needs = false
		hs[0].tb = bq
		hs[0].finish_service()
		bq.needs = nd
		if hs[0].cls != "arbaletrier":
			print("[autotest] atelier hybride, détail promotion : boutique ouverte %s, classe %s, bourse %d" % [bq.is_open(), hs[0].cls, hs[0].purse])
		promo_ok = promo_ok and hs[0].cls == "arbaletrier" and hs[0].wep != null and hs[0].wep.id == "arbalete" and bq.units("arbalete") == 1 and G.promos.get("arbaletrier", 0) == 1
		for a in hs:
			a.g.queue_free()
			G.advs.erase(a)
		bq.etals = et
		bq.draw_stock()
	print("[autotest] atelier hybride : posé loin de tout fournisseur %s, place par matière %s, lingots livrés %s, consigne « jamais » %s, attend les deux matières %s, fabrique %s, promotion %s" % [
		"ok" if half_ok else "non vérifié", "ok" if room_ok else "ERREUR", "ok" if link_ok else "ERREUR", "ok" if order_ok else "ERREUR", "ok" if wait_ok else "ERREUR", "ok" if make_ok else "ERREUR %s" % [ab.mix], "ok" if promo_ok else "ERREUR"])

## Recherche « Rendement » : +10 % de production par rang, 10 rangs, prix croissant.
func _test_rendement() -> void:
	var tv = G.buildings.filter(func(b): return b.id == "taverne")
	var p0: float = tv[0].pace() if tv.size() else 1.0
	var c1: int = G.research_cost("rendement")
	var had = G.research.get("rendement")
	G.research["rendement"] = 3
	var p3: float = tv[0].pace() if tv.size() else 1.3
	var c4: int = G.research_cost("rendement")
	if had == null:
		G.research.erase("rendement")
	else:
		G.research["rendement"] = had
	var ok: bool = absf(p3 / p0 - 1.3) < 0.001 and c4 > c1 and D.RESEARCH.rendement.max == 10
	print("[autotest] rendement : rang 3 ×%.2f, prix %d → %d %s" % [p3 / p0, c1, c4, "ok" if ok else "ERREUR"])

func _test_canal() -> void:
	G.gold += 500
	G.research["canaux"] = true
	var free := func(p: Vector3) -> bool: return Canal.can_place(p) and not G.ROADS.has(G.rkey(p)) and not G.SROADS.has(G.rkey(p))
	var spot = null
	for z in range(-90, 90, 6):
		for x in range(-90, 70, 6):
			var ok := true
			for dx in range(-4, 22, 2):
				for dz in range(-4, 8, 2):
					if ok and not free.call(Vector3(x + dx + 1, 0, z + dz + 1)):
						ok = false
			if ok:
				spot = Vector2i(x, z)
				break
		if spot != null:
			break
	if spot == null:
		print("[autotest] canal : ERREUR, aucun emplacement d'essai")
		return
	var x0: int = spot.x
	var z0: int = spot.y
	var br := Building.new("brasserie", x0, z0)
	G.buildings.append(br)
	br.build_k = 1.0
	br.out = 6
	var tv := Building.new("taverne", x0 + 15, z0 + 1)
	G.buildings.append(tv)
	tv.build_k = 1.0
	var inp0: int = tv.inp
	var cells := []
	for i in 5:
		cells.append(Vector3(x0 + 3 + i * 2, 0, z0 + 1))
	for c in cells:
		Canal.put(c, Vector2i(1, 0))
	# une route des héros par-dessus la troisième case : le canal passe dessous
	G.add_road(cells[2])
	var covered: bool = G.CANALS.has(G.rkey(cells[2])) and G.ROADS.has(G.rkey(cells[2]))
	# un pont enjambe la quatrième case, en travers du courant ; le ru coule dessous
	G.gold += D.BRIDGE_COST
	G.add_bridge(cells[3])
	var bridged: bool = G.BRIDGES.has(G.rkey(cells[3])) and G.BRIDGES[G.rkey(cells[3])].axis == 1 and G.CANALS.has(G.rkey(cells[3])) and G.RAMPS.has(G.rkey(cells[3] + Vector3(0, 0, 2)))
	Canal.put(cells[3], Vector2i(0, 1))
	bridged = bridged and G.CANALS[G.rkey(cells[3])].flow == Vector2i(1, 0)
	for i in 300:
		Canal.update(0.1)
	var got: int = tv.inp - inp0
	# tourniquet : branche vers le sud depuis la deuxième case, close par un mur ; le partage y envoie des chargements
	Canal.toggle_turn(cells[1])
	var side: Vector3 = cells[1] + Vector3(0, 0, 2)
	Canal.put(side, Vector2i(0, 1))
	br.out = 6
	for i in 200:
		Canal.update(0.1)
	var split: bool = G.CANALS[G.rkey(side)].items.size() > 0 and tv.inp - inp0 > got
	print("[autotest] canal : %d tonneaux livrés à la taverne à 12 unités (attendu 6) %s, couvert par une route %s, tourniquet qui partage %s, pont par-dessus %s" % [got, "ok" if got == 6 else "ERREUR", "ok" if covered else "ERREUR", "ok" if split else "ERREUR", "ok" if bridged else "ERREUR"])
	G.remove_bridge(cells[3])
	G.remove_road(cells[2])
	for c in cells + [side]:
		Canal.remove(c)
	br.remove()
	tv.remove()
	# entrepôt : il verse dans un ru ce que l'atelier hybride au bout accepte (lingots, planches, pas l'orge),
	# et l'atelier se pose hors de toute zone de chalandise
	var dp := Building.new("entrepot", x0 - 1, z0 + 1)
	G.buildings.append(dp)
	dp.build_k = 1.0
	dp.store = {"ing": 3, "plank": 4, "orge": 5}
	var ab := Building.new("arbaleterie", x0 + 14, z0)
	G.buildings.append(ab)
	ab.build_k = 1.0
	var anywhere: bool = Chaland.covered(Vector3(x0 + 14, 0, z0), "arbaleterie")
	for c in cells:
		Canal.put(c, Vector2i(1, 0))
	for i in 400:
		Canal.update(0.1)
	var ing: int = ab.mix.get("ing", 0)
	var plank: int = ab.mix.get("plank", 0)
	var depot_ok: bool = ing > 0 and plank > 0 and dp.store.get("orge", 0) == 5
	print("[autotest] canal depuis l'entrepôt : %d lingots et %d planches livrés à l'arbalèterie, orge gardée %s ; atelier hybride posable partout %s ; entrée des employés de l'entrepôt %s" % [ing, plank, "ok" if depot_ok else "ERREUR", "ok" if anywhere else "ERREUR", "ok" if dp.entry_k >= 0 else "ERREUR"])
	for c in cells:
		Canal.remove(c)
	dp.remove()
	ab.remove()

## Terrain libre pour les essais de ponts et tunnels de ru (coin x, z ; null : aucun).
func _ru_spot():
	var free := func(p: Vector3) -> bool: return Canal.can_place(p) and not G.ROADS.has(G.rkey(p)) and not G.SROADS.has(G.rkey(p))
	for z in range(-90, 90, 6):
		for x in range(-90, 60, 6):
			var ok := true
			for dx in range(-4, 26, 2):
				for dz in range(-6, 10, 2):
					if ok and not free.call(Vector3(x + dx + 1, 0, z + dz + 1)):
						ok = false
			if ok:
				return Vector2i(x, z)
	return null

## Ponts et tunnels de ru : une brasserie livre une taverne par un tunnel de ru ; sur une case du tunnel
## passent aussi un ru normal (en travers) et un pont de ru (au-dessus), et une route couvre le tunnel plus loin.
func _test_ru_links() -> void:
	G.gold += 800
	G.research["canaux"] = true
	G.research["ru_liens"] = true
	var spot = _ru_spot()
	if spot == null:
		print("[autotest] ponts et tunnels de ru : ERREUR, aucun emplacement d'essai")
		return
	var x0: int = spot.x
	var z0: int = spot.y
	var z := z0 + 1
	var br := Building.new("brasserie", x0, z0)
	G.buildings.append(br)
	br.build_k = 1.0
	br.out = 6
	var tv := Building.new("taverne", x0 + 21, z0 + 1)
	G.buildings.append(tv)
	tv.build_k = 1.0
	var inp0: int = tv.inp
	var E := Vector2i(1, 0)
	var S := Vector2i(0, 1)
	# tunnel de x0+3 à x0+11 (trois cases enjambées), puis ru jusqu'à la taverne
	var tun := Canal.add_link("ru_tunnel", Vector3(x0 + 3, 0, z), Vector3(x0 + 11, 0, z))
	for x in [x0 + 13, x0 + 15, x0 + 17]:
		Canal.put(Vector3(x, 0, z), E)
	# sur la case x0+7 du tunnel : un ru normal en travers et un pont de ru au-dessus
	var X := x0 + 7
	for zz in [z - 2, z, z + 2]:
		Canal.put(Vector3(X, 0, zz), S)
	var pont := Canal.add_link("ru_pont", Vector3(X, 0, z - 4), Vector3(X, 0, z + 4))
	# une route couvre le tunnel plus loin
	G.add_road(Vector3(x0 + 9, 0, z))
	var k7 := G.rkey(Vector3(X, 0, z))
	var stack: bool = tun and pont and G.CANALS.has(k7) and G.RU_SPAN.get(k7, {}).has("ru_tunnel") and G.RU_SPAN.get(k7, {}).has("ru_pont") and G.ROADS.has(G.rkey(Vector3(x0 + 9, 0, z)))
	# un chargement posé à l'entrée du pont de ru doit en ressortir
	var pin = G.CANALS[G.rkey(Vector3(X, 0, z - 4))]
	pin.items.append({"k": "beer", "t": 0.0, "inn": -S, "out": S, "n": Canal._pad("beer")})
	for i in 400:
		Canal.update(0.1)
	var got: int = tv.inp - inp0
	var pex = G.CANALS[G.rkey(Vector3(X, 0, z + 4))]
	var crossed: bool = pex.items.size() == 1
	# ni bâtiment sur le trajet, ni sortie dans le désordre
	var blocked: bool = Canal.spans(Vector3(X, 0, z), 1.0) and Canal.link_why("ru_tunnel", Vector3(x0 + 3, 0, z - 2), Vector3(x0 + 5, 0, z)) != ""
	print("[autotest] ponts et tunnels de ru : %d tonneaux livrés par le tunnel (attendu 6) %s, ru + pont + tunnel sur une case %s, chargement passé par le pont %s, règles de pose %s" % [got, "ok" if got == 6 else "ERREUR", "ok" if stack else "ERREUR", "ok" if crossed else "ERREUR", "ok" if blocked else "ERREUR"])
	G.remove_road(Vector3(x0 + 9, 0, z))
	for lk in G.RU_LINKS.keys():
		Canal.remove_link(lk)
	for c in [Vector3(x0 + 3, 0, z), Vector3(x0 + 11, 0, z), Vector3(x0 + 13, 0, z), Vector3(x0 + 15, 0, z), Vector3(x0 + 17, 0, z),
			Vector3(X, 0, z - 4), Vector3(X, 0, z - 2), Vector3(X, 0, z), Vector3(X, 0, z + 2), Vector3(X, 0, z + 4)]:
		Canal.remove(c)
	br.remove()
	tv.remove()

## Champ d'orge sur une terre fertile, relié seulement par une route des employés tracée jusqu'à lui.
func _test_field() -> void:
	G.gold += 500
	var spot = null
	for l in U.FERTILE:
		for i in 80:
			var p := G.snap(l.c + Vector3(U.rnd(-l.r, l.r), 0, U.rnd(-l.r, l.r)), "champ")
			if G.can_place(p, "champ") and not G.link_of("champ", p, D.half_of("champ")):
				spot = p
				break
		if spot != null:
			break
	if spot == null:
		print("[autotest] champ : ERREUR, aucune terre fertile libre")
		return
	var h := D.half_of("champ")
	var b := Building.new("champ", spot.x, spot.z)
	G.buildings.append(b)
	b.build_k = 1.0
	G.compute_net()
	var before: bool = b.connected
	var laid := false
	for c in G._edge(spot, h):
		if G._lay_staff_path(Vector3(c.x, 0, c.y), true):
			laid = true
			break
	G.compute_net()
	var cells: Array = G._edge(spot, h).filter(func(c): return G.SROADS.has("%d,%d" % [c.x, c.y]))
	print("[autotest] champ : relié par une route des employés %s (avant %s, tracée %s, cases de bord pavées %s, porte %s)" % ["ok" if b.connected and not before else "ERREUR", before, laid, cells, b.door_pos])
	b.remove()
	G.compute_net()
	# une entrée des employés reliée fait partie du réseau des follets (on la traverse pour aller plus loin)
	var ent_ok := true
	var n_ent := 0
	for e in G.buildings:
		if e.entry_k >= 0 and e.entry_free():
			n_ent += 1
			if G.SNET.has(G.rkey(Nav.cell_pos(e.entry_k))) != e.entry_linked() or G.NET.has(G.rkey(Nav.cell_pos(e.entry_k))):
				ent_ok = false
	print("[autotest] entrées traversables par les follets (%d) : %s" % [n_ent, "ok" if ent_ok else "ERREUR"])

func _test_depot() -> void:
	var mine = G.find_b("mine")
	var v = G.vills.filter(func(x): return not x.magic)[0] if G.vills.size() else null
	if mine == null or v == null:
		print("[autotest] entrepôt : ERREUR, ni mine ni habitant")
		return
	var spot = null
	for i in 64:
		var dir := Vector3(cos(TAU * i / 32), 0, sin(TAU * i / 32))
		var m: Vector3 = G.snap(mine.pos + dir * (16 if i < 32 else 12), "entrepot")
		var q: Vector3 = G.snap(mine.pos + dir * 32, "fonderie")
		if G.can_place(m, "entrepot") and not Chaland.covered(q, "fonderie") and U.fdist(m, q) <= D.DEPOT_R and U.fdist(m, mine.pos) <= D.DEPOT_R:
			# de préférence un emplacement dont la zone couvre aussi une fonderie reliée (pour le retrait)
			var fo_in: bool = G.buildings.any(func(b): return b.id == "fonderie" and b.can_receive() and U.fdist(m, b.pos) <= D.DEPOT_R)
			if spot == null or fo_in:
				spot = [m, q]
			if fo_in:
				break
	if spot == null:
		print("[autotest] entrepôt : ERREUR, aucun emplacement d'essai")
		return
	var dp := Building.new("entrepot", spot[0].x, spot[0].z)
	G.buildings.append(dp)
	dp.build_k = 1.0
	dp.connected = true
	var relay_ok: bool = Chaland.covered(spot[1], "fonderie") and Chaland.zones("fonderie").any(func(z): return z[0] == dp.pos)
	# surplus : fonderies pleines, la mine dépose à l'entrepôt
	var fos: Array = G.buildings.filter(func(b): return b.id == "fonderie")
	var saved := fos.map(func(b): return b.inp)
	for b in fos:
		b.inp = b.cap("inp")
	var o0: int = mine.out
	mine.out = mine.cap("out")
	var j = v.find_job(mine)
	var drop_ok: bool = j != null and j.to == dp and j.kind == "ore"
	if j != null:
		j.from.res_out -= j.n
		j.to.res_in -= j.n
	mine.out = o0
	# retrait : une fonderie à sec dans la zone vient chercher le minerai en dépôt
	dp.store = {"ore": 6}
	var near: Array = fos.filter(func(b): return Chaland.in_depot(dp, b.pos) and b.can_receive())
	var fetch_ok := true
	if near.size():
		near[0].inp = 0
		var jf = v.find_job(null, false, near[0])
		fetch_ok = jf != null and jf.from == dp and jf.to == near[0] and dp.res_store.get("ore", 0) == jf.n
		if jf != null:
			dp.res_store["ore"] = 0
			near[0].res_in -= jf.n
	for i in fos.size():
		fos[i].inp = saved[i]
	G.demolish(dp)
	print("[autotest] entrepôt : relais à la pose %s, surplus déposé %s, retrait par l'atelier %s%s" % ["ok" if relay_ok else "ERREUR", "ok" if drop_ok else "ERREUR", "ok" if fetch_ok else "ERREUR", "" if near.size() else " (aucune fonderie dans la zone)"])

func _ghost_at(x: float, z: float) -> void:
	var p := Vector3(x, 0, z + U.RZ - 3)
	# côté nord : la route principale n'a plus qu'une rangée (RZ), on rapproche d'une case
	if z < 0 and x < 28:
		p.z += 2
	if x >= 28 and z <= -1:
		p.x += U.RX - 33
		if U.CAVE_POS.z > U.RZ:
			p.z = U.RZ - 1 - (z - 2)
	# bâtiment d'extraction : on part du gisement de sa sorte le plus proche de la route principale, côté route
	var off_road := func(c: Vector3) -> float:
		return absf(c.z - U.RZ) + maxf(0.0, c.x - U.RX) + 0.05 * absf(c.x - p.x)
	var k: String = D.DEPOSIT.get(G.build_mode, "")
	if k != "" and not U.near_deposit(p, D.half_of(G.build_mode), k):
		var best = null
		for d in U.DEPOSITS:
			if d.k == k and (best == null or off_road.call(d.c) < off_road.call(best.c)):
				best = d
		if best != null:
			p = best.c + Vector3(0, 0, signf(U.RZ - best.c.z) * (best.r + D.half_of(G.build_mode) + 1))
	# ferme ou champ : au besoin, la terre fertile la plus proche, côté route principale ; ailleurs : près du fournisseur
	if D.FERTILE.has(G.build_mode) and not U.fertile_ok(p, D.half_of(G.build_mode)) and U.FERTILE.size():
		var fl: Array = U.FERTILE.duplicate()
		fl.sort_custom(func(a, b): return absf(a.c.z - U.RZ) - a.r < absf(b.c.z - U.RZ) - b.r)
		p = Vector3(fl[0].c.x, 0, fl[0].c.z + signf(U.RZ - fl[0].c.z) * 4.0)
	elif not Chaland.covered(p, G.build_mode):
		var zs: Array = Chaland.zones(G.build_mode)
		zs.sort_custom(func(a, b): return off_road.call(a[0]) < off_road.call(b[0]))
		if zs.size():
			p = Vector3(zs[0][0].x, 0, U.RZ + (3 if zs[0][0].z > U.RZ else -3))
	var good := func() -> bool:
		return G.ghost_ok and (D.WALLISH.has(G.build_mode) or D.DECOR.has(G.build_mode) or G.linked(G.ghost_pos, D.half_of(G.build_mode)))
	G.ghost_move(p)
	if good.call():
		return
	var fallback = p if G.ghost_ok else null
	for r in range(2, 26, 2):
		for dz in range(-r, r + 1, 2):
			for dx in range(-r, r + 1, 2):
				if maxi(absi(dx), absi(dz)) == r:
					G.ghost_move(p + Vector3(dx, 0, dz))
					if good.call():
						return
					if G.ghost_ok and fallback == null:
						fallback = p + Vector3(dx, 0, dz)
	G.ghost_move(fallback if fallback != null else p)

func expected_spent() -> int:
	var t := 0
	for b in G.buildings:
		t += b.d.cost
	return t - D.B.taverne.cost - D.B.ferme.cost
var grass_max_tav := 0
var acc_line := {}
## longueur maximale de file observée par type de bâtiment
var line_seen := {}

## récolte au gisement (Work.FIELD) : métier → [vu à l'ouvrage au bord du gisement, charge rapportée au tas]
var field_seen := {}

func _watch_lines() -> void:
	for v in G.vills:
		if v.w == null or not v.w.field or v.job == null:
			continue
		var fs: Array = field_seen.get(v.job.id, [false, false])
		if v.w.mode == "post" and v.w._busy():
			for d in U.DEPOSITS:
				if d.k == D.DEPOSIT[v.job.id] and U.fdist(v.g.position, d.c) < d.r + 1.2:
					fs[0] = true
		if v.w.mode == "drop":
			fs[1] = true
		field_seen[v.job.id] = fs
	for b in G.buildings:
		if b.line.size():
			line_seen[b.id] = maxi(line_seen.get(b.id, 0), b.line_count())

## Compte les personnages qui marchent hors des routes (devrait rester à 0).
func _check_grass() -> void:
	for t in G.buildings.filter(func(b): return b.id == "taverne"):
		grass_max_tav = maxi(grass_max_tav, t.guests.size())
		if t.guests.size() > t.room():
			print("[autotest] ERREUR : taverne à %d clients" % t.guests.size())
	for a in G.advs + G.vills:
		if not a.g.visible:
			continue
		if not a.is_v and (a.state == "inside" or a.hold or a.state == "brawl" or a.state == "dazed" or a.state == "fight" or a.action == "enter" or a.action == "exit"):
			continue
		if not a.is_v and a.off_ok:
			continue
		# les gardes de ronde sont contrôlés (routes et routes des employés), pas pendant une vague
		if a.is_v and (a.state == "work" or a.state == "exit") and not (a.guard() and G.enemies.is_empty() and not a.off_road):
			continue
		# héros mené en prison ou qui en sort : il suit les routes des employés, comme un follet
		var staffy: bool = a.is_v or a.state == "escort" or a.state == "released"
		var near := false
		for o in [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5)]:
			var k := Nav.idx_of(a.g.position + o)
			if Nav.staff_walkable(k) if staffy else Nav.walkable(k):
				near = true
		# un héros ne met jamais le pied sur une route ou une entrée des employés
		var hk := Nav.idx_of(a.g.position)
		if not staffy and not Nav.walkable(hk) and (Nav.SG[hk] == 1 or Nav.ENT.has(hk)):
			if staff_hits < 3:
				print("[autotest] ERREUR : héros %s sur une route des employés en %s" % [a.name, a.g.position])
			staff_hits += 1
		if not near:
			if grass_hits < 5:
				print("[autotest] hors route : %s (%s/%s) en %s%s" % [a.name, a.state, a.get("action") if not a.is_v else "", a.g.position, " job=%s post=%s role=%s home=%s idle_to=%s scene=%s wait=%.1f vis=%s nav=%s près=%s" % [a.job.id if a.job != null else "-", a.post.id if a.post != null else "-", a.role(), a.home.pos if a.home != null else "-", a.idle_to, a.scene != null, a.wait, a.g.visible, [Nav.find_path(a.g.position, U.TOWN_C, Nav.STAFF), Nav.cell_pos(Nav.nearest_free(Nav.idx_of(a.g.position), Nav.STAFF)), a.home.door() if a.home != null else null], G.buildings.filter(func(b): return U.fdist(b.pos, a.g.position) < 6).map(func(b): return "%s%s" % [b.id, b.pos])] if a.is_v else ""])
				if a.g.has_meta("nav"):
					var nv: Dictionary = a.g.get_meta("nav")
					print("   nav : ", nv.get("pts"), " i=", nv.get("i"), " but=", nv.get("goal"), " cible=", a.get("target"))
			grass_hits += 1
## --autotest --savetest : sauvegarde la ville de l'autotest, la recharge, puis compare.
func _save_expect() -> Dictionary:
	return {"bâtiments": G.buildings.size(), "niveaux": G.buildings.map(func(b): return b.lv).reduce(func(a, b): return a + b, 0),
		"routes": G.ROADS.size(), "routes employés": G.SROADS.size(), "rus": G.CANALS.size(), "ponts": G.BRIDGES.size(), "ponts et tunnels de ru": G.RU_LINKS.size(), "cases enjambées": G.RU_SPAN.size(),
		"recherches": G.research.size(), "récits": G.tales, "monstres (niveau 1)": G.cave.floors[0].m.size(), "rang": G.cave.lvl,
		"héros": G.advs.size(), "niveaux héros": G.advs.map(func(a): return a.level).reduce(func(x, y): return x + y, 0),
		"bourses": G.advs.map(func(a): return a.purse).reduce(func(x, y): return x + y, 0), "compagnies": G.parties.size(),
		"habitants": G.vills.size(), "à un poste": G.vills.filter(func(v): return v.job != null or v.post != null).size(),
		"logés": G.vills.filter(func(v): return v.home != null).size(), "or": G.gold, "jour": G.day}

var _save_t := 0.0
func _save_check(real: float) -> void:
	_save_t += real
	if _save_t < 0.3:
		return
	var now := _save_expect()
	# l'or, la bourse des héros et le jour bougent dès les premières images (paie, repas, achats) : hors comparaison
	var ok := true
	for k in now:
		if not ["or", "jour", "bourses"].has(k) and now[k] != Save.expect[k]:
			ok = false
	print("[savetest] avant : ", Save.expect)
	print("[savetest] après : ", now)
	print("[savetest] sauvegarde puis chargement : %s ; employés %d, or %d" % ["ok" if ok else "ERREUR", G.vills.size(), G.gold])
	get_tree().quit()

func _autotest(real: float) -> void:
	test_t += real
	G.speed = 3
	if test_step == 0:
		test_step = 1
		if OS.get_cmdline_user_args().has("--canaltest"):
			_test_canal()
			_test_ru_links()
			get_tree().quit()
			return
		print("[autotest] prix : taverne %d, ferme %d" % [G.cost_of("taverne"), G.cost_of("ferme")])
		_test_rendement()
		_test_research()
		G.gold = 6000
		G.start_build("taverne")
		_ghost_at(-21, 7)
		G.try_place()
		for spot in [["boutique", 35, 7], ["auberge", -2, 6], ["mine", 16, 6], ["fonderie", 4, 6], ["forgeron", 10, 6], ["bucheron", -20, -2], ["scierie", -2, -2], ["fripier", -44, -2], ["archerie", -14, -2], ["carriere", -8, -2], ["comptoir", -34, 6], ["ecurie", 4, -2], ["poste", 10, -2], ["tour", 15, -1], ["taverne", 29, 7], ["ferme", -26, -2], ["champ", -32, -2], ["brasserie", -38, -2], ["guilde", -28, 6], ["arene", -43, 9], ["camp", -55, 9], ["mandragore", 38, -4], ["alambic", 38, -10], ["echoppe", 26, -2], ["rucher", 38, -16], ["ciergerie", 30, -10], ["temple", 22, 6], ["rats", 30, -16], ["crypte", 29, -23], ["clocher", -50, -2], ["ogres", -50, 6], ["faille", 39, -23], ["balayeur", 20, -2], ["kiosque", -14, 6], ["fontaine", -8, 6], ["statue", 1, 5], ["fleurs", 7, 5], ["lampion", 13, 5]]:
			G.start_build(spot[0])
			_ghost_at(spot[1], spot[2])
			# orientation à la main (R ou molette) : l'auberge est posée d'un quart de tour, et le garde
			var turn: bool = spot[0] == "auberge"
			var a0: float = G.ghost.rotation.y if G.ghost != null else 0.0
			if turn:
				G.rotate_ghost(1)
			G.try_place()
			if turn:
				var ab = G.find_b("auberge")
				var want := wrapf(roundf(a0 / (PI / 2)) * (PI / 2) + PI / 2, -PI, PI)
				print("[autotest] orientation à la pose : auberge tournée d'un quart de tour : %s" % ["ok" if ab != null and absf(wrapf(ab.g.rotation.y - want, -PI, PI)) < 0.01 and ab.faced else "ERREUR"])
		G.cancel_build()
		print("[autotest] or après pose : %d (attendu %d) ; prix suivants : taverne %d, ferme %d" % [G.gold, 6000 - expected_spent(), G.cost_of("taverne"), G.cost_of("ferme")])
		# niveaux 7 à 10 : une entrée prudente chacun, payée à part
		for spot in [["embarcadere", -67, -2], ["galerie", -74, -2], ["bibliotheque", -68, 7], ["escalier", -75, 7]]:
			G.gold += G.cost_of(spot[0])
			G.start_build(spot[0])
			_ghost_at(spot[1], spot[2])
			G.try_place()
		G.cancel_build()
		print("[autotest] employés : %d bâtiments à pourvoir, %s" % [G.buildings.filter(func(b): return b.needs).size(), "tous pourvus" if G.buildings.all(func(b): return not b.needs or b.worker != null) else "ERREUR"])
		print("[autotest] bâtiments posés : ", G.buildings.size(), " ; reliés : ", G.buildings.filter(func(b): return b.connected).size(), " ; isolés : ", G.buildings.filter(func(b): return not b.connected).map(func(b): return "%s %s" % [b.id, b.pos]))
		var ents := G.buildings.filter(func(b): return D.STAFF_IN.has(b.id))
		var hs := G.buildings.filter(func(b): return b.id == "maison")
		var fol := G.vills.filter(func(v): return not v.magic and not v.gone)
		var off := fol.filter(func(v): return v.job != null and v.home != null and U.fdist(v.home.pos, v.job.pos) > D.HOUSE_R)
		var full := hs.filter(func(h): return G.residents(h).size() > h.house_cap())
		print("[autotest] maisons : %d, follets logés %d / %d, postes hors de portée %d, maisons surpeuplées %d : %s" % [hs.size(), fol.filter(func(v): return v.home != null).size(), fol.size(), off.size(), full.size(), "ok" if off.is_empty() and full.is_empty() and fol.all(func(v): return v.home != null) else "ERREUR"])
		if hs.size():
			var h0 = hs[0]
			var rs: Array = G.residents(h0)
			G.demolish(h0)
			print("[autotest] maison démolie en %s : %d habitants, relogés %d, partis %d, encore rattachés %d : %s" % [h0.pos, rs.size(), rs.filter(func(v): return v.home != null and not v.gone).size(), rs.filter(func(v): return v.gone).size(), G.vills.filter(func(v): return v.home == h0).size(), "ok" if G.vills.all(func(v): return v.home != h0) else "ERREUR"])
		print("[autotest] entrées des employés : %d, reliées %d ; en défaut : %s" % [ents.size(), ents.filter(func(b): return b.entry_linked()).size(), ents.filter(func(b): return not b.entry_linked()).map(func(b): return "%s %s %s" % [b.id, b.pos, "bouchée" if not b.entry_free() else "non reliée"])])
		var acc: Array = G.buildings.filter(func(x): return x.floor_i > 0)
		var _near_tv: Vector3 = G.buildings.filter(func(x): return x.id == "taverne")[0].pos + Vector3(-6, 0, -11)
		for b in G.buildings:
			b.build_k = 1.0  # chantiers achevés d'office : on vérifie les règles, pas l'animation
		G.cave._step_access()
		# cabane du balayeur : un balai de plus par niveau, tous partent avec la cabane
		var bal = G.buildings.filter(func(x): return x.id == "balayeur")
		if bal.size():
			var cb = bal[0]
			G.assign_jobs()
			var g0: int = G.gold
			while G.upgrade(cb):
				pass
			G.assign_jobs()
			var nb: int = G.vills.filter(func(v): return v.magic and v.job == cb).size()
			var paid: int = g0 - G.gold
			G.gold = g0
			# un feu follet de plus par niveau : boutique niveau 3 = employé + 2 d'appoint, fermée sans eux
			var fo = G.find_b("boutique")
			if fo != null:
				var gf: int = G.gold
				G.gold = 99999
				G.upgrade(fo)
				G.upgrade(fo)
				G.gold = gf
				var hn: int = fo.helpers.filter(func(v): return G.vills.has(v)).size()
				var shut: bool = not fo.staff_ok() and not fo.is_open()
				print("[autotest] boutique niveau %d : %d employés d'appoint (attendu 2), fermée tant qu'ils n'y sont pas : %s ; absence : « %s »" % [fo.lv, hn, "ok" if hn == 2 and shut else "ERREUR", fo.absence()])
			print("[autotest] balayeur : niveau %d, %d balais, %d or (attendu %d) : %s" % [cb.lv, nb, paid, D.B.balayeur.cost * 10, "ok" if cb.lv == 5 and nb == 5 and paid == D.B.balayeur.cost * 10 else "ERREUR"])
			# zone de 20 cases : une saleté juste au-delà est ignorée, une autre juste en deçà est prise
			var old_dirt: Array = G.city.dirt
			var far := {"p": cb.pos + Vector3(D.BROOM_R + 1, 0, 0), "by": null, "skip": 0.0}
			var near := {"p": cb.pos - Vector3(D.BROOM_R - 1, 0, 0), "by": null, "skip": 0.0}
			G.city.dirt = [far]
			var none = G.city.claim_dirt(cb.worker)
			G.city.dirt = [far, near]
			var got = G.city.claim_dirt(cb.worker)
			G.city.dirt = old_dirt
			print("[autotest] zone du balai : %s" % ("ok" if none == null and got != null and got.p == near.p else "ERREUR"))
		print("[autotest] accès au donjon : %d posés, reliés %s, niveaux ouverts %s, trop près d'une taverne refusé : %s" % [acc.size(), "ok" if acc.all(func(x): return x.connected) else "ERREUR", "ok" if G.cave.floors.all(func(f): return f.open and f.m.size() == 2) or G.cave.floors[0].m.size() > 2 else "ERREUR", "ok" if not G.can_place(_near_tv, "rats") and G.near_tavern(_near_tv, "rats") else "ERREUR"])
		# gisements : chaque bâtiment d'extraction touche le sien, refusé loin de tout gisement et dessus
		var dep_ok := true
		for id in D.DEPOSIT:
			var k: String = D.DEPOSIT[id]
			var dep: Array = U.DEPOSITS.filter(func(x): return x.k == k)
			var bs: Array = G.buildings.filter(func(x): return x.id == id)
			if dep.is_empty() or bs.is_empty() or not bs.all(func(x): return U.near_deposit(x.pos, x.half, k)):
				dep_ok = false
			if G.can_place(Vector3(-60, 0, -30), id) or (dep.size() and G.can_place(G.snap(dep[0].c, id), id)):
				dep_ok = false
		print("[autotest] gisements : %d (%s), extraction à côté, refusée ailleurs : %s" % [U.DEPOSITS.size(), ", ".join(U.DEPOSITS.map(func(x): return x.k)), "ok" if dep_ok else "ERREUR"])
		# terres fertiles : fermes et champs dessus, refusés ailleurs ; chaque bâtiment de chaîne a un fournisseur à portée
		var fer_ok: bool = G.buildings.any(func(x): return x.id == "champ") and G.buildings.all(func(x): return not D.FERTILE.has(x.id) or U.fertile_ok(x.pos, x.half)) and D.FERTILE.all(func(x): return not G.can_place(Vector3(-60, 0, -30), x))
		print("[autotest] terres fertiles : %d, fermes et champs dessus, refusés ailleurs : %s" % [U.FERTILE.size(), "ok" if fer_ok else "ERREUR"])
		var lone := []
		for ch in D.CHAINS:
			var rs: Array = G.buildings.filter(func(x): return x.id == ch[1])
			# ateliers à deux entrées : vérifiés à part (_test_hybrid)
			if D.RECIPE.has(ch[1]) or D.LEGEND.has(ch[1]):
				continue
			if rs.is_empty() or rs.any(func(x): return Chaland.suppliers_of(x).is_empty()):
				lone.append(ch[1])
		var far_ok := true
		for ch in D.CHAINS:
			if Chaland.FREE.has(ch[1]):
				continue
			for sx in range(-100, 101, 20):
				var q := Vector3(sx, 0, 100)
				# près d'un gisement récolté à la main, le gisement tient lieu de fournisseur
				var hk: String = Chaland.hand_kind(ch[0])
				if hk != "" and U.DEPOSITS.any(func(d): return d.k == hk and U.fdist(d.c, q) < d.r + D.REACH_HAND + 6.0):
					continue
				if not G.buildings.any(func(b): return b.id == ch[0] and Chaland.in_reach(b.pos, q)) and G.can_place(q, ch[1]):
					far_ok = false
		print("[autotest] zones de chalandise : fournisseurs à portée %s, pose refusée hors zone : %s" % ["ok" if lone.is_empty() else "ERREUR %s" % [lone], "ok" if far_ok else "ERREUR"])
		_test_depot()
		_test_bridge()
		_test_pivot()
		_test_barrier()
		_test_field()
		_test_canal()
		_test_ru_links()
		_test_hybrid()
		_test_lot2()
		_test_lot3()
		var g0: int = G.gold
		var b0: int = G.beer
		var ok: bool = G.sell(G.find_b("comptoir"), "beer", 10, 3)
		print("[autotest] comptoir : vente %s, or %+d, bière %+d" % [ok, G.gold - g0, G.beer - b0])
		var dist := {}
		for i in 20000:
			var r := G.pick_race()
			dist[r] = dist.get(r, 0) + 1
		print("[autotest] races sur 20000 tirages : ", dist)
		G.force_renown = true
		G.spawn_adventurer(1)
		G.force_renown = false
		var rn = G.advs[G.advs.size() - 1]
		print("[autotest] héros de renom : %s niv.%d bourse %d puissance %.1f" % [rn.name, rn.level, rn.purse, rn.power()])
		G.force_mount = true
		G.spawn_adventurer(3)
		G.force_mount = null
	if shot_path != "" and test_t > 13.5 and test_t - real <= 13.5:
		for arg in OS.get_cmdline_user_args():
			if arg == "--nohud":
				G.hud.visible = false
			if arg == "--tab":
				G.hud.toggle_overview()
			if arg.begins_with("--tree="):
				if OS.get_cmdline_user_args().has("--treestart"):
					G.research = D.START_RESEARCH.duplicate()
					for r in ["boutique", "guerrier", "ferme", "comptoir", "poste"]:
						G.research[r] = true
					G.unlocked = {"ranger": false, "guerrier": true, "magicien": false, "clerc": false}
					G.tales = 43
					G.rare = 3
					G.gold = 130
					G.first_hero = true
					G.do_research("ranger")
					G.do_research("fripier")
					G.studies.heros.t = G.studies.heros.len * 0.35
					G.studies.ville.t = G.studies.ville.len * 0.6
					G.hud.render_build()
				# --treetout : tout est acquis ; --treebas : page défilée jusqu'en bas (classes de niveau 2)
				if OS.get_cmdline_user_args().has("--treetout"):
					for r in D.RESEARCH:
						G.research[r] = true
					G.first_hero = true
				G.hud.toggle_tree()
				G.hud.set_branch(arg.substr(7))
				if OS.get_cmdline_user_args().has("--treebas"):
					G.hud.render_tree()
					G.later(0.3, func(): G.hud.tree_boxes[arg.substr(7)].scroll_vertical = 100000)
			if arg.begins_with("--volet="):
				# --volet=<bâtiment> : tout est débloqué, le volet de sa catégorie est épinglé et sa fiche affichée
				var vid := arg.substr(8)
				for r in D.RESEARCH:
					G.research[r] = true
				G.gold = 5000
				G.hud.render_build()
				G.hud._on_tab(G.hud.cat_of(vid))
				G.later(0.3, func(): G.hud._hover_show(vid, G.hud.cards[vid].b))
			if arg.begins_with("--finrecherche"):
				# --finrecherche[=id] : bannière de fin d'une recherche (fripier par défaut)
				var rid: String = arg.substr(15) if arg.length() > 15 else "fripier"
				G.tales += 200
				G.rare += 50
				G.first_hero = true
				G.research.erase(rid)
				for q in D.RESEARCH[rid].req:
					G.research[q] = true
				G.studies.erase(G.study_slot(rid))
				G.do_research(rid)
				G.studies[G.study_slot(rid)].t = G.studies[G.study_slot(rid)].len - 0.3
			if arg.begins_with("--classe="):
				# entrée remarquée du premier héros d'une classe
				G.unlocked[arg.substr(9)] = false
				G.item_crafted(arg.substr(9))
			if arg.begins_with("--magetour"):
				# Tour du mage fou posée le long de la route, niveau 3, sélectionnée : --magetour[=menu] (meteo, sorts)
				G.research["magetour"] = true
				var mspot = null
				for mdz in [4, -4]:
					for mx in range(-100, 100, 2):
						var mp := G.snap(Vector3(mx, 0, U.RZ + mdz), "magetour")
						if mspot == null and G.can_place(mp, "magetour") and G.ROADS.has(G.rkey(Vector3(mp.x, 0, U.RZ))):
							mspot = mp
				if mspot != null:
					var mb := Building.new("magetour", mspot.x, mspot.z)
					G.buildings.append(mb)
					mb.build_k = 1.0
					mb.lv = 3
					G.compute_net()
					G.folie = 62.0
					G.set_focus(mb)
					G.hud.mage_menu = arg.substr(11) if arg.length() > 11 else ""
					print("[magetour] posée en %d,%d" % [mspot.x, mspot.z])
			if arg.begins_with("--focus="):
				G.set_focus(G.find_b(arg.substr(8)))
			if arg == "--catalogue":
				BLook.catalogue(Vector3.ZERO)
			if arg.begins_with("--distinct="):
				DistLook.planche(arg.substr(11))
			if arg == "--portes":
				Site.portes()
			if arg.begins_with("--etages="):
				Site.planche(arg.substr(9))
			if arg.begins_with("--planche="):
				Entrees.planche(arg.substr(10))
			if arg.begins_with("--villageois="):
				VLook.planche(arg.substr(13))
			if arg.begins_with("--ru="):
				RuLook.planche(arg.substr(5))
			if arg.begins_with("--boutique="):
				BoutLook.planche(arg.substr(11))
			if arg.begins_with("--boss="):
				Boss.planche(arg.substr(7))
			if arg.begins_with("--mage="):
				MageLook.planche(arg.substr(7))
			if arg.begins_with("--activite="):
				ActLook.planche(arg.substr(11))
			# portraits des bâtiments et des monstres enregistrés en PNG (planches hors jeu)
			if arg.begins_with("--portraits="):
				var pdir: String = arg.substr(12)
				G.later(25.0, func():
					for id in Portrait.tex:
						Portrait.tex[id].get_image().save_png(pdir + "/" + id + ".png")
					get_tree().quit())
			if arg.begins_with("--meteo="):
				Meteo.hold = true
				Meteo.set_weather(arg.substr(8))
			# --menu=pause|charger : menu d'Échap ouvert (charger : deux sauvegardes faites avant, dossier de test)
			if arg.begins_with("--menu="):
				var which: String = arg.substr(7)
				if which == "charger":
					G.hud._on_save()
					G.later(1.0, G.hud._on_save)
				G.later(1.4, func():
					G.hud.open_pause()
					if which == "charger":
						G.hud.open_load())
			if arg == "--alt":
				var ek := InputEventKey.new()
				ek.keycode = KEY_ALT
				ek.physical_keycode = KEY_ALT
				ek.pressed = true
				Input.parse_input_event(ek)
			if arg == "--file":
				_stage_line()
			if arg == "--ecurie":
				_stage_stable()
			if arg.begins_with("--niveau="):
				_stage_levels(int(arg.get_slice("=", 1)))
			if arg == "--camp":
				_stage_camp()
			if arg == "--raccords":
				_stage_raccords()
			if arg.begins_with("--interdit="):
				# planche « défense aux héros » : routes des héros et des employés, un objet à chaque jonction (Interdit)
				Interdit.stage(arg.substr(11))
			if arg == "--rus":
				_stage_rus()
			if arg == "--rusliens":
				_stage_rus(true)
			if arg.begins_with("--flane"):
				_stage_stroll(arg.get_slice("=", 1) if arg.contains("=") else "lac")
			if arg == "--balai":
				_stage_broom()
			if arg.begins_with("--vignettes"):
				# --vignettes[=id] : vignettes d'arrêt visibles malgré --nohud, caméra sur le premier bâtiment id
				var vl := CanvasLayer.new()
				get_tree().root.add_child(vl)
				Lbl.layer.reparent(vl)
				var vb = G.find_b(arg.get_slice("=", 1)) if arg.contains("=") else null
				if vb != null:
					shot_cam = Vector3(vb.pos.x, vb.pos.z, shot_cam.z)
					cam_target = Vector3(shot_cam.x, 0, shot_cam.y)
			if arg == "--focusadv" and G.advs.size():
				G.set_focus(G.advs[0])
			if arg == "--focusvil" and G.vills.size():
				G.set_focus(G.vills[0])
			if arg == "--races":
				var i := 0
				for r in D.RACES:
					G.force_race = r
					G.spawn_adventurer(1)
					var a = G.advs[G.advs.size() - 1]
					a.g.position = Vector3(-8 + i * 1.6, 0, -30)
					a.state = "inside"
					a.wait = 99
					a.tb = null
					a.g.rotation.y = 0
					a.say(D.RACES[r].n, 9)
					i += 1
				G.force_race = null
				G.force_renown = true
				G.spawn_adventurer(1)
				G.force_renown = false
				var rn = G.advs[G.advs.size() - 1]
				rn.g.position = Vector3(-8 + i * 1.6, 0, -30)
				rn.state = "inside"
				rn.wait = 99
				rn.tb = null
				rn.g.rotation.y = 0
	if shot_path != "" and test_t > 14:
		cam_target = Vector3(shot_cam.x, 0, shot_cam.y)
		zoom = shot_cam.z
		if has_meta("broom"):
			var bv = get_meta("broom")
			shot_cam = Vector3(bv.g.position.x, bv.g.position.z + 1.5, shot_cam.z)
			cam_target = Vector3(shot_cam.x, 0, shot_cam.y)
		if OS.get_cmdline_user_args().has("--bestiaire") and not has_meta("bestiaire"):
			set_meta("bestiaire", true)
			_bestiaire(cam_target)
		if OS.get_cmdline_user_args().has("--foule"):
			if not has_meta("foule"):
				set_meta("foule", _foule(cam_target))
			for h in get_meta("foule"):
				Chars.walk_anim(h.c, test_t, false)
				h.anim.step(real, test_t, false)
		if Array(OS.get_cmdline_user_args()).any(func(x): return x.begins_with("--gestes")):
			if not has_meta("gestes"):
				var pg := Array(OS.get_cmdline_user_args()).filter(func(x): return x.begins_with("--gestes="))
				set_meta("gestes", _gestes(cam_target, int(pg[0].substr(9)) if pg.size() else -1))
			for h in get_meta("gestes"):
				var mv: bool = ["marche", "ivre", "blesse"].has(h.anim.force)
				Chars.walk_anim(h.c, test_t, mv)
				h.anim.step(real, test_t, mv)
		if not has_meta("attaques"):
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--attaques"):
					# planche animée des schémas d'attaque : --attaques ou --attaques=<classe>
					set_meta("attaques", Attaque.planche(cam_target, arg.substr(11)))
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--chantier=") and test_t > 14.5 and not has_meta("chantier"):
				# chantier en cours au moment de la capture : --chantier=id,x,z
				set_meta("chantier", true)
				var cv: PackedStringArray = arg.substr(11).split(",")
				G.gold += 2000
				G.start_build(cv[0])
				_ghost_at(float(cv[1]), float(cv[2]))
				G.try_place()
				G.cancel_build()
				var cb = G.buildings[G.buildings.size() - 1]
				shot_cam = Vector3(cb.pos.x, cb.pos.z + 2, shot_cam.z)
				print("[autotest] chantier : %s en %s" % [cb.id, cb.pos])
			if arg == "--etals" and test_t > 14.5 and not has_meta("etals"):
				# Boutique garnie : --etals (caméra centrée dessus ; --niveau ne s'applique pas)
				set_meta("etals", true)
				for r in ["boutique", "guerrier", "ranger", "arsenal", "magicien", "clerc"]:
					G.do_research(r, true)
				var bq := Building.new("boutique", 5, 9)
				G.buildings.append(bq)
				bq.lv = 2
				bq.shelve("arme", 5)
				bq.shelve("arcs", 4)
				bq.shelve("bagu", 3)
				bq.shelve("arme", 4)
				bq.shelve("noue", 2)
				print("[autotest] étals : ", bq.etals, " ; enseigne : ", bq.enseigne_name())
				shot_cam = Vector3(bq.pos.x, bq.pos.z + 2, shot_cam.z)
			if arg.begins_with("--pose=") and test_t > 14.5 and not has_meta("pose"):
				# fantôme de pose tel que le joueur le voit (terres fertiles, zones de chalandise) : --pose=id,x,z
				set_meta("pose", true)
				var pv: PackedStringArray = arg.substr(7).split(",")
				G.start_build(pv[0])
				G.ghost_move(Vector3(float(pv[1]), 0, float(pv[2])))
				print("[autotest] pose de %s : %s" % [pv[0], "permise" if G.ghost_ok else "refusée"])
			if arg.begins_with("--poste="):
				# employé à son poste : --poste=id cadre la façade du bâtiment, de trois quarts
				var pb = G.find_b(arg.substr(8))
				if pb != null:
					shot_cam = Vector3(pb.pos.x, pb.pos.z + 0.5, shot_cam.z)
					cam_target = Vector3(shot_cam.x, 0, shot_cam.y)
					yaw = pb.g.rotation.y - PI / 4 + 0.35
					var pw = pb.worker.w if pb.worker != null else null
					if pw != null and pw.mode == "walk" and pw.after == "post" and pw.path.size():
						pb.worker.g.position = pw.path[-1]
						pw.path = [pw.path[-1]]
					if test_t > 14.9 and not has_meta("poste"):
						set_meta("poste", true)
						var wv = pb.worker
						print("[autotest] poste : %s, employé %s (%s)" % [pb.id, wv.first if wv != null else "aucun", wv.status_text() if wv != null else ""])
						if wv != null and wv.w != null:
							print("[autotest]   mode %s, après %s, chemin %s, position %s" % [wv.w.mode, wv.w.after, wv.w.path, wv.g.position])
		if has_meta("broom") and test_t > 14.2 and int(test_t * 10) % 2 == 0 and int(test_t * 10) != int((test_t - real) * 10):
			# --balai : quelques images intermédiaires pour juger du mouvement
			get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "_%d.png" % int(test_t * 10)))
		if has_meta("attaques") and test_t > 18.0 and int(test_t / 0.12) != int((test_t - real) / 0.12):
			# --attaques : une image tous les 0,12 s pour juger des gestes et des projectiles
			get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "_%03d.png" % int((test_t - 18.0) / 0.12)))
		# --shotat=secondes : capture plus tardive (bannières, cartes qui volent, arrivées)
		var at := 15.0
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--shotat="):
				at = float(arg.substr(9))
			if arg == "--suivre" and G.focus != null and G.focus is Adventurer:
				shot_cam = Vector3(G.focus.g.position.x, G.focus.g.position.z, shot_cam.z)
		if test_t > at:
			get_viewport().get_texture().get_image().save_png(shot_path)
			print("[autotest] capture : ", shot_path, " (dernier bâtiment : %s, chantier %d %%)" % [G.buildings[-1].id, G.buildings[-1].build_k * 100] if G.buildings.size() else "")
			get_tree().quit()
		return
	if test_step >= 1 and test_step < 3:
		_check_grass()
		_watch_lines()
	if test_step == 1 and test_t > 10 and test_t < 10.2:
		G.set_focus(G.find_b("forgeron"))
		for i in 2:
			G.spawn_adventurer(3)
		for i in 6:
			G.spawn_adventurer(1)
	if test_step == 1 and test_t > 20:
		test_step = 2
		var nv: int = G.vills.size()
		var po = G.find_b("poste")
		var ng: int = po.guards().size() if po != null else 0
		G.demolish(G.find_b("fripier"))
		print("[autotest] démolition : l'employé part avec le bâtiment : %s ; gardes du poste : %d / %d, follets en tenue %s" % ["ok" if G.vills.size() == nv - 1 else "ERREUR", ng, D.GUARD_PER_LV, "ok" if ng == D.GUARD_PER_LV and po.guards().all(func(v): return v.guard() and v.look == "poste") else "ERREUR"])
		G.announce_wave()
	if test_step == 2 and test_t > 20 and not line_seen.has("personnel"):
		# personnel à bout et héros ivres : bousculades, ardoises, pauses à la buvette, démission
		line_seen["personnel"] = 1
		G.research["pause"] = true
		G.research["couvre"] = true
		G.research["prime"] = true
		_test_prison()
		_test_mage()
		G.gold += G.cost_of("buvette")
		G.start_build("buvette")
		_ghost_at(-8, 14)
		G.try_place()
		G.cancel_build()
		var bv = G.find_b("buvette")
		var bv_ok: bool = bv != null and bv.connected
		for b in G.buildings:
			b.build_k = 1.0
		for i in G.advs.size():
			if i % 2 == 0:
				G.advs[i].tipsy = 6.0
		var staff: Array = G.vills.filter(func(v): return not v.magic)
		for v in staff:
			v.morale = 30.0
		if staff.size():
			staff[0].morale = 0.5
		print("[autotest] personnel : buvette posée %s, %d héros éméchés, %d habitants à bout" % ["ok" if bv_ok else "ERREUR", G.advs.filter(func(a): return a.drunk()).size(), staff.size()])
	if test_step == 2 and test_t > 46 and not line_seen.has("prison"):
		line_seen["prison"] = 1
		var pr = G.find_b("prison")
		var held: int = pr.inmates.size() if pr != null else 0
		var esc: int = G.advs.filter(func(a): return a.state == "escort").size()
		print("[autotest] prison : arrestations %d, détenus %d, en route %d, gardes en ronde %d : %s" % [G.city.arrests, held, esc, G.guard_list(true).size(), "ok" if held + esc > 0 else "ERREUR"])
	if test_step == 2 and test_t > 30 and not line_seen.has("fronde"):
		line_seen["fronde"] = 1
		G.start_fronde()
		var fm: Array = G.fronde.get("ms", [])
		print("[autotest] fronde : %d frondeurs, revendication « %s », panneau %s" % [fm.size(), G.fronde.ask[1] if G.fronde.size() else "?", "ok" if G.hud.fronde_p.visible else "ERREUR"])
	if test_step == 2 and test_t > 36 and not line_seen.has("fronde_fin"):
		line_seen["fronde_fin"] = 1
		var fm: Array = G.fronde.get("ms", []).duplicate()
		var on: int = fm.filter(func(v): return v.state == "fronde").size()
		G.gold += 500
		G.end_fronde("ceder")
		print("[autotest] fronde : %d manifestaient, réponse « céder » : %s" % [on, "ok" if G.fronde.is_empty() and fm.all(func(v): return v.state != "fronde" and v.placard == null) else "ERREUR"])
	if test_step == 2 and test_t > 40 and not line_seen.has("démolition") and G.find_b("archerie") != null:
		# démolir un bâtiment devant lequel on fait la queue ne doit laisser personne en plan
		line_seen["démolition"] = 1
		var ar = G.find_b("archerie")
		var q: Array = G.advs.filter(func(a): return a.party == null and a.g.visible and a.state == "walk").slice(0, 2)
		for a in q:
			a.enqueue(ar)
		G.demolish(ar)
		print("[autotest] démolition devant %d héros en file : %s" % [q.size(), "ok" if q.all(func(a): return not G.advs.has(a) or a.action != "queue" or G.buildings.has(a.tb)) else "ERREUR"])
	if test_step == 2:
		for b in G.buildings:
			if b.floor_i > 0:
				acc_line[b.id] = maxi(acc_line.get(b.id, 0), b.line_count())
				if b.guests.size() > b.room():
					print("[autotest] ERREUR : %s à %d héros" % [b.id, b.guests.size()])
		var full: Array = G.buildings.filter(func(b): return b.floor_i > 0 and b.guests.any(func(a): return a.state == "dungeon" or a.state == "dungeonWait"))
		if test_t > 50 and not has_meta("demoli") and full.size():
			set_meta("demoli", true)
			var fb = full[0]
			var fi: int = fb.floor_i
			var inn: Array = fb.guests.duplicate()
			var nm: int = G.cave.floors[fi].m.size()
			G.demolish(fb)
			G.cave._step_access()
			print("[autotest] accès démoli (%s) avec %d héros : sortis %s, niveau fermé %s, monstres gardés %s" % [fb.id, inn.size(), "ok" if inn.all(func(a): return not G.advs.has(a) or (a.g.visible and a.state != "dungeon" and a.state != "dungeonWait")) else "ERREUR", "ok" if not G.cave.floors[fi].open else "ERREUR", "ok" if G.cave.floors[fi].m.size() == nm else "ERREUR"])
	if test_step == 2 and test_t > 60 and _bf != 1:
		print("[autotest] donjon, plus longues files : %s ; niveaux des héros : %s" % [acc_line, G.advs.map(func(a): return a.level)])
		test_step = 3
		for e in G.enemies:
			print("[autotest] ennemi en ", e.g.position, " pv ", e.hp)
		print("[autotest] taverne pv : ", G.taverne().hp if G.taverne() != null else -1, " ; bâtiments : ", G.buildings.size(), " ; stocks : ", G.buildings.map(func(b): return "%s %d/%d" % [b.id, b.inp, b.out]))
		var cv: Cave = G.cave
		print("[autotest] bière=%d nourriture=%d niveaux du donjon : %s ; hors route : %d ; héros sur les routes des employés : %d" % [G.beer, G.food, cv.floors.map(func(f): return "%d/%d" % [f.wins, f.tries]), grass_hits, staff_hits])
		var prods := G.buildings.filter(func(b): return D.PRODUCERS.has(b.id) and b.connected)
		var short := prods.filter(func(b): return G.haulers_of(b).size() < G.haul_n())
		print("[autotest] transporteurs attitrés : palier %d, %d bâtiments producteurs, %d à court : %s ; ville : %s (%d héros), menace %d" % [G.haul_n(), prods.size(), short.size(), "ok" if short.is_empty() else "ERREUR %s" % [short.map(func(b): return "%s %d/%d" % [b.id, G.haulers_of(b).size(), G.haul_n()])], G.town_name(), G.advs.size(), roundi(G.threat)])
		print("[autotest] livraisons par l'entrée des employés : ", G.delivered, " ; bière en cave par taverne : ", G.buildings.filter(func(b): return b.id == "taverne").map(func(b): return b.beer_left()))
		var stuck: Array = G.advs.filter(func(a): return a.state == "queue" and (a.tb == null or not a.tb.line.any(func(e): return e.ms.has(a))))
		print("[autotest] files d'attente : longueurs max %s ; héros perdus hors file : %d" % [line_seen, stuck.size()])
		var fok: bool = ["mine", "bucheron", "mandragore", "rucher"].all(func(id): return field_seen.get(id, [false, false]) == [true, true])
		print("[autotest] récolte au gisement (au bord, rapporte au tas) : %s %s" % [field_seen, "ok" if fok else "ERREUR"])
		print("[autotest] flâneries : %d au lac, %d dans les prés ; saynètes au grand air : %d à deux, %d en solo" % [G.outings.lac, G.outings.pre, G.outings.sayn, G.outings.solo])
		print("[autotest] saletés : %d en ville, %d balayées, propreté %d %%, charme %d %%" % [G.city.dirt.size(), G.city.swept, G.city.cleanliness(), G.city.charm()])
		print("[autotest] doléances (%d au total) : %s" % [G.city.gripes_total, G.city.top_gripes()])
		var cy: City = G.city
		print("[autotest] personnel : moral moyen %.0f (min %.0f), bousculades %d (chargements perdus %d), ardoises %d (%d or), démissions %d, pauses %d, arrestations %d, frondes %d, héros éméchés %d/%d ; moral, 5 dernières min : %s" % [cy.staff_morale(), G.vills.filter(func(v): return not v.magic).reduce(func(m, v): return minf(m, v.morale), 100.0), cy.bumps, cy.spilled, cy.tabs, cy.unpaid, cy.quits, cy.breaks, cy.arrests, cy.frondes, G.advs.filter(func(a): return a.drunk()).size(), G.advs.size(), cy.staff_sums().map(func(x): return "%s %+.0f" % [x[0], x[1]])])
		print("[autotest] récits=%d (total %d) ; classes attirées : %s" % [G.tales, G.tales_total, G.unlocked])
		# Activite : bâtiments producteurs en marche, et vignettes d'arrêt affichées
		var act_on := []
		var act_why := {}
		for b in G.buildings:
			if Activite.has(b.id) and not b.act.is_empty():
				if b.act.on:
					act_on.append(b.id)
				elif b.act.lbl.show:
					act_why[b.id] = b.act.why
		print("[autotest] activité : en marche %s ; à l'arrêt avec vignette %s" % [act_on, act_why])
		print("[autotest] guild_tried=" + str(G.advs.filter(func(a): return a.guild_tried).size()) + " solos=" + str(G.advs.filter(func(a): return a.party == null).size()) + " ; camp : %d séances, %d héros entraînés ; place des bagarres : %d combats ; guilde : %d inscrits, %d groupes formés ; groupes : %d ; drapeaux : %s" % [G.find_b("camp").fights if G.find_b("camp") != null else -1, G.advs.filter(func(a): return a.trained > 0).size(), G.find_b("arene").fights, G.find_b("guilde").queue.size(), G.find_b("guilde").formed, G.parties.size(), G.buildings.filter(func(b): return b.needs).map(func(b): return b.flag_state.substr(0, 1))])
		print("[autotest] t=%.0f s  or=%d  gagné=%d  aventuriers=%d  habitants=%d  gardes=%d  ennemis=%d  vagues=%d  donjon rang %d  rep=%.1f" % [sim_t, G.gold, G.earned, G.advs.size(), G.vills.size(), G.guard_list().size(), G.enemies.size(), G.waves_won, G.cave.lvl, G.rep])
		print("[autotest] départs : %s ; recettes : %s ; droit d'entrée %d or" % [G.city.departures.keys().map(func(k): return "%s %d" % [k, G.city.departures[k].size()]), G.income, G.entry_fee])
		get_tree().quit()

## ----------------------------------------------------------- test des entrées (souris simulée)
func _mouse(sp: Vector2, button: int, pressed: bool) -> void:
	var m := InputEventMouseMotion.new()
	m.position = sp
	m.global_position = sp
	Input.parse_input_event(m)
	if button:
		var e := InputEventMouseButton.new()
		e.position = sp
		e.global_position = sp
		e.button_index = button
		e.pressed = pressed
		Input.parse_input_event(e)

func _click(sp: Vector2) -> void:
	_mouse(sp, MOUSE_BUTTON_LEFT, true)
	_mouse(sp, MOUSE_BUTTON_LEFT, false)

func _btn_center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _bld_btn(id: String) -> Button:
	return G.hud.cards[id].b

## Boutons de la caméra, envoyés au gestionnaire d'entrées comme le ferait la souris.
func _test_camera() -> void:
	var ck := func(n: String, ok: bool): print("[uitest] caméra, %s : %s" % [n, "ok" if ok else "ERREUR"])
	var send := func(btn: int, pressed: bool, rel: Vector2):
		var e: InputEventMouse
		if btn:
			e = InputEventMouseButton.new()
			e.button_index = btn
			e.pressed = pressed
		else:
			e = InputEventMouseMotion.new()
			e.relative = rel
		e.position = Vector2(700, 450)
		e.global_position = e.position
		get_viewport().push_input(e)
	var drag_with := func(btn: int, rel: Vector2):
		send.call(btn, true, Vector2.ZERO)
		for i in 10:
			send.call(0, false, rel / 10)
		send.call(btn, false, Vector2.ZERO)
	var t0 := cam_target
	var y0 := yaw
	G.start_build("taverne")
	drag_with.call(MOUSE_BUTTON_RIGHT, Vector2(260, 0))
	ck.call("droit maintenu pivote sans annuler la pose", absf(yaw - y0) > 1.0 and cam_target == t0 and G.build_mode == "taverne" and not rot)
	_place_cam()
	var under: Vector3 = ground_at(Vector2(700, 450))
	drag_with.call(MOUSE_BUTTON_MIDDLE, Vector2(120, 0))
	_place_cam()
	ck.call("milieu maintenu déplace (le sol suit la souris)", cam_target != t0 and not pan and cam.unproject_position(under).distance_to(Vector2(820, 450)) < 12)
	drag_with.call(MOUSE_BUTTON_RIGHT, Vector2.ZERO)
	ck.call("clic droit bref annule la pose", G.build_mode == "")
	var z0 := zoom
	send.call(MOUSE_BUTTON_WHEEL_UP, true, Vector2.ZERO)
	var z1 := zoom
	send.call(MOUSE_BUTTON_WHEEL_DOWN, true, Vector2.ZERO)
	ck.call("molette", z1 < z0 and zoom == z0)
	yaw = y0

func _uitest(real: float) -> void:
	test_t += real
	var steps := [
		func(): _click(_btn_center(G.hud.start_screen.find_children("*", "Button", true, false)[0])),
		func(): print("[uitest] départ, taverne en main : %s" % ("ok" if G.build_mode == "taverne" and not G.hud.tree.visible and G.has_research("base") else "ERREUR")),
		func(): _click(cam.unproject_position(Vector3(-20, 0, 6))),
		func():
			G.gold = 1000
			for r in ["ferme", "poste", "carriere", "tour"]:
				G.do_research(r, true),
		func(): _click(_btn_center(G.hud.tab_btns[G.hud.cat_of("taverne")])),
		func(): _click(_btn_center(_bld_btn("taverne"))),
		func(): _click(cam.unproject_position(Vector3(-14, 0, 6))),
		func():
			var e := InputEventKey.new()
			e.physical_keycode = KEY_ESCAPE
			e.pressed = true
			Input.parse_input_event(e),
		func(): _click(_btn_center(G.hud.tab_btns[G.hud.cat_of("route")])),
		func(): _click(_btn_center(_bld_btn("route"))),
		func():
			_mouse(cam.unproject_position(Vector3(-8, 0, 5)), MOUSE_BUTTON_LEFT, true)
			for z in [7, 9, 11]:
				_mouse(cam.unproject_position(Vector3(-8, 0, z)), 0, false)
			_mouse(cam.unproject_position(Vector3(-8, 0, 11)), MOUSE_BUTTON_LEFT, false),
		func(): _click(_btn_center(G.hud.tab_btns[G.hud.cat_of("champ")])),
		func(): _mouse(_btn_center(_bld_btn("champ")), 0, false),
		func(): print("[uitest] onglet=%d fiche='%s' (%s)" % [G.hud.cat, G.hud.h_title.text, G.hud.h_why.text]),
		func(): _click(_btn_center(G.hud.tab_btns[G.hud.cat_of("taverne")])),
		func(): _click(_btn_center(_bld_btn("taverne"))),
		func(): _click(cam.unproject_position(Vector3(-4, 0, 10))),
		func():
			print("[uitest] démarré=%s taverne=%s bâtiments=%s routes=%d or=%d mode='%s'" % [G.started, G.taverne() != null, G.buildings.map(func(b): return "%s%s" % [b.id, "" if b.connected else "(isolé)"]), G.ROADS.size(), G.gold, G.build_mode])
			_test_camera()
			cam_target = Vector3(-10, 0, 6)
			zoom = 30,
		func():
			# doléance (registre de l'écran TAB) : un clic ferme l'écran et montre le lieu
			G.spawn_adventurer(1)
			G.advs[0].gripe("taverne_pleine", G.buildings[1])
			G.hud.toggle_overview()
			G.hud.render_hud(),
		func(): _click(_btn_center(G.hud.book_rows[0].b)),
		func():
			print("[uitest] doléance, le clic montre le bâtiment : %s" % ("ok" if G.focus == G.buildings[1] and U.fdist(cam_target, G.buildings[1].pos) < 0.1 and not G.hud.ov.visible else "ERREUR")),
		func():
			# fiche de la tour : la fiche se recalcule entre l'appui et le relâchement, le clic sur « Boss 2 » doit compter
			G.gold = 5000
			var tw := Building.new("magetour", -14, 14)
			tw.build_k = 1.0
			tw.worker = G.vills[0] if G.vills.size() else Villager.new("Essai", 0x8040c0, tw.pos)
			G.buildings.append(tw)
			G.boss_lv = 1
			G.boss_cd = 0.0
			G.set_focus(tw)
			G.hud.render_hud(),
		func():
			var bb: Button = null
			for o in G.hud.info_opts.get_children():
				if o.visible and o.get_meta("opt", "") == "boss":
					bb = o
			G.cave.floors[1].open = true
			var w: String = Boss.why()
			if bb != null:
				var at := _btn_center(bb)
				_mouse(at, 0, false)
				_mouse(at, MOUSE_BUTTON_LEFT, true)
				Input.flush_buffered_events()
				G.hud.render_hud()
				_mouse(at, MOUSE_BUTTON_LEFT, false)
				Input.flush_buffered_events()
			print("[uitest] clic sur le bouton du 2e boss : %s %s" % ["ok" if G.boss_warn > 0 and G.boss_i == 1 else "ERREUR", w]),
		func():
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--uishot="):
					get_viewport().get_texture().get_image().save_png(a.substr(9))
			get_tree().quit(),
	]
	if test_t > 1.0 + ui_step * 0.7 and ui_step < steps.size():
		steps[ui_step].call()
		ui_step += 1


## Capture de contrôle (« --file ») : taverne comble, file d'attente dans la rue et saletés.
## Capture de contrôle (« --niveau=N ») : chaque bâtiment qui a des niveaux passe au niveau N.
func _stage_levels(n: int) -> void:
	for b in G.buildings:
		if b.max_lv() > 1 and b.build_k >= 1.0:
			b.lv = clampi(n, 1, b.max_lv())
			Parure.apply(b, false)
			b.draw_stock()

## Capture de contrôle (« --ecurie ») : chaque écurie garée complet.
func _stage_stable() -> void:
	for b in G.buildings:
		if b.id != "ecurie":
			continue
		for sp in b.g.get_meta("stalls"):
			var h := Chars.make_horse(U.pick([0x8a5a32, 0x5a3a22, 0xd8d0c0, 0x3a3a3a, 0xb07a40]))
			h.position = Vector3(sp[0], 0.2, sp[1])
			h.rotation.y = sp[2]
			h.scale = Vector3.ONE * 0.78
			b.g.add_child(h)

func _stage_line() -> void:
	var tv = G.taverne()
	G.force_mount = false
	for i in 28:
		G.spawn_adventurer(1)
		var a = G.advs[G.advs.size() - 1]
		a.entered = true
		a.purse = 99
		a.g.position = tv.door()
		if tv.has_room(1):
			a.service(tv)
		else:
			a.enqueue(tv)
			a.g.position = a.slot
	G.force_mount = null
	for i in 9:
		G.city.add_dirt(tv.door() + Vector3(U.rnd(-4, 9), 0, U.rnd(-3, 0.5)), ["chope", "crottin", "os"][i % 3])

## Capture de contrôle (« --balai ») : saletés autour du balai enchanté, caméra qui le suit.
func _stage_broom() -> void:
	var bv = null
	for v in G.vills:
		if v.magic:
			bv = v
	if bv == null:
		print("[autotest] --balai : pas de balai enchanté")
		return
	set_meta("broom", bv)
	var n0: int = G.city.dirt.size()
	for i in 24:
		G.city.add_dirt(bv.g.position + Vector3(U.rnd(-6, 6), 0, U.rnd(-6, 6)), ["chope", "crottin", "os"][i % 3])
	print("[autotest] --balai : %s en %s, %d saletés posées" % [bv.name, bv.g.position, G.city.dirt.size() - n0])

## Capture de contrôle (« --camp ») : un débutant de chaque classe à l'entraînement, caméra sur le camp.
## Capture de contrôle (« --rus ») : une brasserie verse ses tonneaux dans un ru enchanté qui passe sous une allée
## (canal couvert), un tourniquet partage le courant entre une taverne et un entrepôt.
## Avec --rusliens : le ru de la taverne passe en tunnel sous l'allée, un pont de ru venu d'un champ d'orge
## l'enjambe vers l'entrepôt, au-dessus d'une route des employés ; un champ d'orge alimente le pont de ru ; sur une case passent tunnel, ru et pont de ru.
func _stage_rus(links := false) -> void:
	var s := 1.0 if U.CAVE_POS.z < U.RZ else -1.0
	var X := floorf(float(U.RX - 30) / 2) * 2 + 1
	var Z := U.RZ + s * 10
	G.research["canaux"] = true
	for b in G.buildings.duplicate():
		b.remove()
	for v in G.vills.duplicate():
		v.g.visible = false
	for k in G.ROADS.keys() + G.SROADS.keys():
		var xz: PackedStringArray = k.split(",")
		var c := Vector3(float(xz[0]), 0, float(xz[1]))
		if G.SROADS.has(k):
			G.remove_staff_road(c)
		elif not G.ROADS[k].main:
			G.remove_road(c)
	for i in range(1, 11):
		G.place_road(Vector3(X, 0, U.RZ + s * 2 * i), false)
	G.compute_net()
	G.gold += 1000
	var br := Building.new("brasserie", X - 11, Z + s)
	G.buildings.append(br)
	var tv := Building.new("taverne", X + 8, Z)
	G.buildings.append(tv)
	var dp := Building.new("entrepot", X - 4, Z + s * 10)
	G.buildings.append(dp)
	G.compute_net()
	if links:
		G.research["ru_liens"] = true
		tv.remove()
		tv = Building.new("taverne", X + 13, Z)
		G.buildings.append(tv)
		var b2 := Building.new("champ", X - 4, Z - s * 8)
		G.buildings.append(b2)
		G.later(7.0, func(): b2.out = 40; b2.draw_stock())
		G.compute_net()
		Canal.put(Vector3(X - 8, 0, Z), Vector2i(1, 0))
		Canal.add_link("ru_tunnel", Vector3(X - 6, 0, Z), Vector3(X + 4, 0, Z))
		for x in [X + 6, X + 8]:
			Canal.put(Vector3(x, 0, Z), Vector2i(1, 0))
		for dz in [0, 2]:
			Canal.put(Vector3(X - 4, 0, Z + s * dz), Vector2i(0, int(s)))
		Canal.add_link("ru_pont", Vector3(X - 4, 0, Z - s * 4), Vector3(X - 4, 0, Z + s * 4))
		Canal.put(Vector3(X - 4, 0, Z + s * 6), Vector2i(0, int(s)))
		for x in [X - 6, X - 4, X - 2]:
			G.add_staff_road(Vector3(x, 0, Z - s * 2))
		G.later(7.0, func(): br.out = 40; br.draw_stock())
		print("[autotest] --rusliens : tunnel en z = %d de x = %d à %d, pont de ru en x = %d" % [Z, X - 6, X + 4, X - 4])
		return
	for i in 7:
		Canal.put(Vector3(X - 8 + i * 2, 0, Z), Vector2i(1, 0))
	for i in range(1, 4):
		Canal.put(Vector3(X - 4, 0, Z + s * 2 * i), Vector2i(0, int(s)))
	Canal.toggle_turn(Vector3(X - 4, 0, Z))
	# un pont enjambe le ru, une allée de terre passe dessus
	var pc := Vector3(X + 2, 0, Z)
	G.gold += D.BRIDGE_COST
	G.add_bridge(pc)
	for dz in [-6, -4, 4, 6]:
		if G.can_road(pc + Vector3(0, 0, dz)):
			G.add_road(pc + Vector3(0, 0, dz))
	G.later(7.0, func(): br.out = 40; br.draw_stock())
	print("[autotest] --rus : canal en z = %d, de x = %d à %d" % [Z, X - 8, X + 4])

## Capture de contrôle (« --raccords ») : sur un terrain libre au bord de la route principale, une allée de
## terre bordée de quatre bâtiments qui reçoivent une matière première, chacun avec son entrée des employés
## reliée par une route des employés (raccords terre / pavé, entrée / route, routes côte à côte, bout à bout).
func _stage_raccords() -> void:
	var s := 1.0 if U.CAVE_POS.z < U.RZ else -1.0
	var X := floorf(float(U.RX - 30) / 2) * 2 + 1
	# place nette : plus aucun bâtiment ni route (route principale exceptée)
	for b in G.buildings.duplicate():
		b.remove()
	for v in G.vills.duplicate():
		v.g.visible = false
	for k in G.ROADS.keys() + G.SROADS.keys():
		var xz: PackedStringArray = k.split(",")
		var c := Vector3(float(xz[0]), 0, float(xz[1]))
		if G.SROADS.has(k):
			G.remove_staff_road(c)
		elif not G.ROADS[k].main:
			G.remove_road(c)
	var put := func(id: String, x: float, z: float, a: float):
		var p := G.snap(Vector3(x, 0, z), id)
		var nb := Building.new(id, p.x, p.z)
		nb.set_facing(a)
		G.buildings.append(nb)
		return nb
	# allée des héros perpendiculaire à la route principale
	for i in range(1, 11):
		G.place_road(Vector3(X, 0, U.RZ + s * 2 * i), false)
	G.compute_net()
	put.call("forgeron", X - 3, U.RZ + s * 6, PI / 2)
	put.call("fonderie", X - 3, U.RZ + s * 14, PI / 2)
	put.call("taverne", X + 4, U.RZ + s * 6, -PI / 2)
	put.call("brasserie", X + 3, U.RZ + s * 14, -PI / 2)
	G.compute_net()
	for b in G.buildings:
		if absf(b.pos.x - X) < 12 and absf(b.pos.z - U.RZ - s * 10) < 12:
			G.link_entry(b)
	for b in G.buildings:
		if absf(b.pos.x - X) < 12 and absf(b.pos.z - U.RZ - s * 10) < 12:
			print("[autotest] --raccords : %s en %s, relié %s, entrée reliée %s" % [b.id, b.pos, b.connected, b.entry_linked()])
	# route des employés dans le prolongement de l'allée (bout à bout), puis le long de l'allée (côte à côte)
	for i in range(11, 14):
		G.add_staff_road(Vector3(X, 0, U.RZ + s * 2 * i))
	for i in range(8, 14):
		G.add_staff_road(Vector3(X + 2, 0, U.RZ + s * 2 * i))
	print("[autotest] --raccords : allée en x = %d, de z = %d à %d" % [X, U.RZ + s * 2, U.RZ + s * 20])
	# --niveau=N : étages ajoutés une fois les chantiers finis (porte de service comprise)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--niveau="):
			G.later(7.0, func(): _stage_levels(int(arg.get_slice("=", 1))))

func _stage_camp() -> void:
	var cp = G.find_b("camp")
	if cp == null:
		print("[autotest] --camp : pas de camp")
		return
	print("[autotest] --camp : camp en %s, ouvert %s" % [cp.pos, cp.is_open()])
	G.force_mount = false
	for i in 6:
		G.spawn_adventurer(1, ["guerrier", "ranger", "magicien", "clerc", "apprenti", "guerrier"][i])
		var a = G.advs[G.advs.size() - 1]
		a.entered = true
		a.purse = 99
		a.g.position = cp.door()
		a.service(cp)
	G.force_mount = null
	shot_cam = Vector3(cp.pos.x, cp.pos.z + 2, shot_cam.z)

## Capture de contrôle (« --flane=lac », « --flane=pre ») : trois héros flânent au bord d'un lac
## ou dans un pré, l'un d'eux lance une saynète (ricochets, papillon) ; caméra sur eux.
func _stage_stroll(kind: String) -> void:
	var sp: Dictionary = G._lake_spot(U.TOWN_C) if kind == "lac" else G._meadow_spot(U.TOWN_C)
	if sp.is_empty():
		var from: Array = U.LAKES.map(func(l): return l.c)
		for i in 40:
			from.append(Vector3(U.rnd(-90, 90), 0, U.rnd(-90, 90)))
		for c in from:
			sp = G._lake_spot(c) if kind == "lac" else G._meadow_spot(c)
			if not sp.is_empty():
				break
	if sp.is_empty():
		print("[autotest] --flane : aucun coin trouvé (%s)" % kind)
		return
	G.force_mount = false
	var fw: Vector3 = U.flat(sp.look - sp.p).normalized()
	var rt := Vector3(fw.z, 0, -fw.x)
	var who := []
	for i in 3:
		G.spawn_adventurer(1, ["guerrier", "ranger", "magicien"][i])
		var a = G.advs[G.advs.size() - 1]
		a.entered = true
		var q: Vector3 = sp.p + rt * (i - 1) * 1.5 - fw * absf(i - 1) * 0.6
		a.g.position = Vector3(q.x, U.height_at(q.x, q.z), q.z)
		a.stroll({"p": q, "kind": sp.kind, "look": sp.look})
		a.arrive()
		a.wait = 99
		who.append(a)
	G.force_mount = null
	var lines: Array = D.SCENES[sp.kind][0 if kind == "lac" else 3]
	G._start_scene([who[1], who[0]], lines, true)
	shot_cam = Vector3(sp.p.x, sp.p.z + 1.5, shot_cam.z)
	print("[autotest] --flane : %s en %s, regarde %s" % [sp.kind, sp.p, sp.look])

## Capture de contrôle (« --bestiaire ») : monstres, gobelin et chevaux alignés devant la caméra.
func _bestiaire(at: Vector3) -> void:
	for i in D.FLOORS.size():
		var m := Monster.new(i, 1 + i / 2, "Témoin", at + Vector3(-3.2 + (i % 3) * 2.6 - (i / 3) * 1.9, 0, 1.6 - (i % 3) * 2.6 - (i / 3) * 1.9))
		m.g.visible = true
		m.g.rotation.y = 0.9
	var e := Enemy.new(at + Vector3(-3.4, 0, -1.2), 1)
	e.g.rotation.y = 0.9
	for i in 2:
		var h := Chars.make_horse([0x8a5a32, 0xe8e0d0][i])
		h.position = at + Vector3(1.2 + i * 2.2, 0, 3.4 - i * 2.2)
		h.rotation.y = -0.5 + i * 2.6
		G.world.add_child(h)

## Capture de contrôle (« --foule ») : soixante héros mêlés, apprentis pour moitié, devant la caméra
## (lisibilité des classes : --shot=img.png --nohud --foule --cam=60,60,60, de près --cam=60,60,14).
func _foule(at: Vector3) -> Array:
	var hs := []
	var kinds := ["apprenti", "guerrier", "apprenti", "ranger", "apprenti", "magicien", "apprenti", "clerc"]
	seed(7)
	for i in 60:
		var a := i * 2.4
		var r := 0.9 * sqrt(i + 0.5)
		var cl: String = kinds[i % 8]
		var h := Adventurer.new(1, 10, at + Vector3(cos(a) * r, 0, sin(a) * r), cl, i == 13)
		h.entered = true
		h.g.rotation.y = randf() * TAU
		if cl != "apprenti":
			h.wep = {"id": {"guerrier": "epee", "ranger": "arc", "magicien": "baton", "clerc": "noueux"}[cl], "tier": 0}
		h.rebuild_equip()
		h.set_shame()
		h.anim.force = "file"
		hs.append(h)
	return hs

## Capture de contrôle (« --gestes ») : un héros par pose de HAnim.NAMES, alignés face à la caméra
## (avec « --alt » : le nom de la pose dans la bulle) ; « --gestes=n » : page n, 8 poses de près
## (caméra conseillée : --cam=60,60,6).
func _gestes(at: Vector3, page: int = -1) -> Array:
	var hs := []
	var ids := range(HAnim.NAMES.size()) if page < 0 else range(page * 8, mini(page * 8 + 8, HAnim.NAMES.size()))
	var ncol := 6 if page < 0 else 4
	var right := Vector3(1, 0, -1).normalized() * 1.7
	var near := Vector3(1, 0, 1).normalized() * 2.2
	var nrow := ceili(ids.size() / float(ncol))
	for j in ids.size():
		var i: int = ids[j]
		var e: Array = HAnim.NAMES[i]
		var col := j % ncol
		var row := j / ncol
		G.force_mount = e[0] == "cheval"
		var h := Adventurer.new(1, 10, at + right * (col - (ncol - 1) / 2.0) + near * (row - (nrow - 1) / 2.0), e[1])
		G.force_mount = null
		h.entered = true
		h.g.rotation.y = PI / 4
		if e[2] != "":
			h.wep = {"id": e[2], "tier": 0}
		if e[0] in ["garde", "attend"] and not D.WEAPONS.get(e[2], {}).get("two", 0):
			h.shield = "bois"
		h.naked = e[0] == "honte"
		h.injured = e[0] == "blesse"
		h.rebuild_equip()
		h.set_shame()
		if e[0] == "assomme":
			h.state = "dazed"
		h.anim.force = e[0]
		h.say(e[0], 999)
		hs.append(h)
	return hs

## ----------------------------------------------------------- mesure de performance (« --perf »)
## Ville complète, hasard fixé ; à lancer avec « --fixed-fps 30 --disable-vsync » pour une partie reproductible.
const PERF_WARM := 600
const PERF_FRAMES := 600
var perf_n := 0
var perf_acc := {}
var perf_frames: Array = []
var perf_last := 0
var perf_heroes := 0
var perf_warm := PERF_WARM

func _perf_frame(real: float) -> void:
	var vp := get_viewport().get_viewport_rid()
	if perf_n == 0:
		RenderingServer.viewport_set_measure_render_time(vp, true)
		test_t = 0.0
		G.gold = 9999
		for r in D.RESEARCH:
			G.research[r] = true
		for spot in PERF_TOWN:
			G.start_build(spot[0])
			_ghost_at(spot[1], spot[2])
			G.try_place()
		G.cancel_build()
		G.hud.render_build()
		for c in G.unlocked:
			G.unlocked[c] = true
		for i in 8:
			G.spawn_adventurer(3)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--perfheros="):
				perf_heroes = int(a.substr(12))
			if a.begins_with("--perfwarm="):
				perf_warm = int(a.substr(11))
		cam_target = Vector3(-5, 0, 2)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--perfcam="):
				var pc := a.substr(10).split_floats(",")
				cam_target = Vector3(pc[0], 0, pc[1])
				zoom = pc[2]
	if perf_n == perf_warm - 150 and perf_heroes == 0:
		G.announce_wave()
	# « --perfheros=N » : la ville est tenue à N héros (arrivées étalées), sans vague
	if perf_heroes > 0 and perf_n % 2 == 0 and G.advs.size() < perf_heroes:
		G.spawn_adventurer(randi() % 4)
	perf_n += 1
	var rec := perf_n > perf_warm
	var now := Time.get_ticks_usec()
	if rec:
		perf_frames.append(now - perf_last)
	perf_last = now
	var t := now
	var lap := func(k: String, t0: int) -> int:
		var n := Time.get_ticks_usec()
		if rec:
			perf_acc[k] = perf_acc.get(k, 0.0) + n - t0
		return n
	sim_t += real
	G.prof_on = true
	if not rec:
		G.PROF.clear()
	G.update(real, sim_t)
	t = lap.call("update", t)
	G.step_anims(real)
	G.step_timers(real)
	t = lap.call("anims", t)
	G.hud.step(real)
	t = lap.call("hud.step", t)
	hud_t -= real
	if hud_t <= 0:
		hud_t = 0.2
		G.hud.render_hud()
	t = lap.call("render_hud", t)
	_place_cam()
	Lbl.far = zoom >= BADGE_ZOOM
	G.far_view = zoom >= STATUE_ZOOM
	Lbl.update_all(cam)
	t = lap.call("labels", t)
	if rec:
		var mon := {"rendu cpu": RenderingServer.viewport_get_measured_render_time_cpu(vp) * 1000.0,
			"rendu gpu": RenderingServer.viewport_get_measured_render_time_gpu(vp) * 1000.0,
			"draw calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"objets": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
		for k in mon:
			perf_acc[k] = perf_acc.get(k, 0.0) + mon[k]
	if perf_n < perf_warm + PERF_FRAMES:
		return
	perf_frames.sort()
	var sum := 0
	for f in perf_frames:
		sum += f
	print("[perf] image : moyenne %.2f ms, médiane %.2f, 99e centile %.2f, max %.2f" % [sum / 1000.0 / perf_frames.size(), perf_frames[perf_frames.size() / 2] / 1000.0, perf_frames[int(perf_frames.size() * 0.99)] / 1000.0, perf_frames[-1] / 1000.0])
	for k in perf_acc:
		print("[perf] %-12s %10.1f" % [k, perf_acc[k] / PERF_FRAMES])
	for k in G.PROF:
		print("[perf]   %-10s %10.1f" % [k, float(G.PROF[k]) / PERF_FRAMES])
	print("[perf] bâtiments %d, aventuriers %d, habitants %d, gardes %d, ennemis %d, étiquettes %d, nœuds %d, or %d" % [G.buildings.size(), G.advs.size(), G.vills.size(), G.guard_list().size(), G.enemies.size(), Lbl.all.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), G.gold])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--perfshot="):
			get_viewport().get_texture().get_image().save_png(a.substr(11))
	get_tree().quit()

const PERF_TOWN := [["taverne", -21, 7], ["boutique", 35, 7], ["auberge", -2, 6], ["mine", 16, 6], ["fonderie", 4, 6], ["forgeron", 10, 6], ["bucheron", -20, -2], ["scierie", -2, -2], ["fripier", -44, -2], ["archerie", -14, -2], ["carriere", -8, -2], ["comptoir", -34, 6], ["ecurie", 4, -2], ["poste", 10, -2], ["tour", 15, -1], ["taverne", 29, 7], ["ferme", -26, -2], ["champ", -32, -2], ["brasserie", -38, -2], ["guilde", -28, 6], ["arene", -43, 9], ["mandragore", 38, -4], ["alambic", 38, -10], ["echoppe", 26, -2], ["rucher", 38, -16], ["ciergerie", 30, -10], ["temple", 22, 6]]
