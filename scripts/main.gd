extends Node3D
## Scène principale : rendu (caméra iso, lumières, environnement), entrées, boucle de jeu.
## Lancer avec « -- --autotest » pour une partie simulée en accéléré qui affiche un bilan puis quitte.

const SKY := Color("#a9d3ee")
const CAM_OFF := Vector3(52, 56, 52)
const SUN_OFF := Vector3(-34, 60, 26)

var cam: Camera3D
var sun: DirectionalLight3D
var zoom := 60.0
var cam_target := Vector3(20, 0, -18)
var sim_t := 0.0
var hud_t := 0.0
var drag = null
var pan := false
var autotest := false
var test_t := 0.0
var test_step := 0
var shot_path := ""
var shot_cam := Vector3(0, 4, 42)
var uitest := false
var ui_step := 0

func _ready() -> void:
	randomize()
	G.reset()
	G.main = self
	autotest = OS.get_cmdline_user_args().has("--autotest")
	uitest = OS.get_cmdline_user_args().has("--uitest")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
			autotest = true
		if a.begins_with("--style="):
			Style.id = clampi(int(a.substr(8)), 0, 5)
		if a.begins_with("--cam="):
			var v := a.substr(6).split(",")
			shot_cam = Vector3(float(v[0]), float(v[1]), float(v[2]))
	_setup_render()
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
	Fx.init_sounds(self)
	G.build_tools()
	G.build_roads()
	G.cave.build()
	Nav.init_nav()
	G.pave_main()
	hud.render_build()
	hud.render_cave()
	hud.render_hud()
	if autotest and not uitest:
		hud.start_screen.visible = false
		G.started = true
		G.muted = true

func _setup_render() -> void:
	var env := Environment.new()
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

func _place_cam() -> void:
	cam.size = zoom
	cam.position = cam_target + CAM_OFF
	cam.look_at(cam_target, Vector3.UP)
	sun.position = cam_target + SUN_OFF
	sun.look_at(cam_target, Vector3.UP)

func _clamp_cam() -> void:
	cam_target.x = clampf(cam_target.x, -64, 66)
	cam_target.z = clampf(cam_target.z, -64, 64)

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
		G.hud.toggle_overview()
		get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				G.cancel_build()
				G.clear_sel()
				G.set_focus(null)
			KEY_P:
				G.hud.set_speed(0 if G.speed else 1)
			KEY_F1:
				G.spawn_adventurer(1)
			KEY_F2:
				if G.taverne() != null: G.announce_wave()
			KEY_F3:
				G.gold += 500
			KEY_F4:
				G.force_renown = true
				G.spawn_adventurer(1)
				G.force_renown = false
	if e is InputEventMouseMotion:
		_on_motion(e)
	elif e is InputEventMouseButton:
		_on_button(e)

func _on_motion(e: InputEventMouseMotion) -> void:
	var sp := e.position
	if pan:
		var k := zoom / get_viewport().get_visible_rect().size.y
		cam_target.x -= (e.relative.x * 0.7 + e.relative.y * 1.2) * k
		cam_target.z -= (-e.relative.x * 0.7 + e.relative.y * 1.2) * k
		_clamp_cam()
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
	if drag != null:
		var w := absf(sp.x - drag.x)
		var h := absf(sp.y - drag.y)
		if w + h > 8:
			var dr: Panel = G.hud.drag_rect
			dr.visible = true
			dr.position = Vector2(minf(drag.x, sp.x), minf(drag.y, sp.y))
			dr.size = Vector2(w, h)

func _on_button(e: InputEventMouseButton) -> void:
	var sp := e.position
	if e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + (3 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -3), 12, 100)
			return
		if G.over:
			return
		if e.button_index == MOUSE_BUTTON_MIDDLE:
			pan = true
			return
		if D.PAINT.has(G.build_mode):
			if e.button_index == MOUSE_BUTTON_LEFT:
				G.painting = true
				var p = ground_at(sp)
				if p != null:
					G.paint_at(G.cell_of(p), false)
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				G.cancel_build()
			return
		if G.build_mode != "":
			if e.button_index == MOUSE_BUTTON_LEFT:
				G.try_place()
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				G.cancel_build()
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			drag = sp
		elif e.button_index == MOUSE_BUTTON_RIGHT and G.selected.size():
			var p = ground_at(sp)
			if p == null:
				return
			for i in G.selected.size():
				var a := i * 2.4
				var r := 1.1 + i * 0.25 if i else 0.0
				G.selected[i].move_order(p + Vector3(cos(a) * r, 0, sin(a) * r))
			_order_marker(p)
	else:
		if e.button_index == MOUSE_BUTTON_LEFT:
			G.painting = false
		if e.button_index == MOUSE_BUTTON_MIDDLE:
			pan = false
		if e.button_index != MOUSE_BUTTON_LEFT or drag == null:
			return
		G.hud.drag_rect.visible = false
		var w := absf(sp.x - drag.x)
		var h := absf(sp.y - drag.y)
		if w + h > 8:
			var r := Rect2(Vector2(minf(drag.x, sp.x), minf(drag.y, sp.y)), Vector2(w, h))
			G.clear_sel()
			G.selected = G.guards.filter(func(g): return g.active() and r.has_point(screen_of(g.g.position)))
			for g in G.selected:
				g.sel(true)
			if G.selected.size():
				var pl := "s" if G.selected.size() > 1 else ""
				G.message("%d garde%s sélectionné%s. Clic droit pour les déplacer." % [G.selected.size(), pl, pl], 2.5)
		else:
			var gd = pick_at(sp, G.guards.filter(func(x): return x.active()))
			G.clear_sel()
			if gd != null:
				G.selected = [gd]
				gd.sel(true)
				G.set_focus(null)
			else:
				var who = pick_at(sp, G.advs + G.vills)
				if who == null:
					var p = ground_at(sp)
					if p != null:
						who = Nav.OCC.get(Nav.idx_of(p))
						if who != null and D.WALLISH.has(who.id):
							who = null
				G.set_focus(who)
		drag = null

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
	var mx := 0.0
	var my := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): my -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): my += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): mx -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): mx += 1
	var vp := get_viewport()
	var m := vp.get_mouse_position()
	var sz := vp.get_visible_rect().size
	if drag == null and not pan and DisplayServer.window_is_focused() and Rect2(Vector2.ZERO, sz).has_point(m):
		var E := 6.0
		if m.x < E: mx -= 1
		elif m.x > sz.x - E: mx += 1
		if m.y < E: my -= 1
		elif m.y > sz.y - E: my += 1
	if mx == 0 and my == 0:
		return
	var s := 22 * dt * zoom / 30
	var r := Vector3(1, 0, -1).normalized()
	var f := Vector3(-1, 0, -1).normalized()
	cam_target += r * mx * s - f * my * s
	_clamp_cam()

## ----------------------------------------------------------- boucle
func _process(delta: float) -> void:
	var real := minf(delta, 0.05)
	if autotest:
		_autotest(real)
	if uitest:
		_uitest(real)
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
	_place_cam()
	Lbl.update_all(cam)

## ----------------------------------------------------------- partie automatique (tests)
var grass_hits := 0

func expected_spent() -> int:
	var t := 0
	for b in G.buildings:
		t += b.d.cost
	return t - D.B.taverne.cost - D.B.ferme.cost
var grass_max_tav := 0

## Compte les personnages qui marchent hors des routes (devrait rester à 0).
func _check_grass() -> void:
	for t in G.buildings.filter(func(b): return b.id == "taverne"):
		grass_max_tav = maxi(grass_max_tav, t.guests.size())
		if t.guests.size() > 6:
			print("[autotest] ERREUR : taverne à %d clients" % t.guests.size())
	for a in G.advs + G.vills:
		if not a.g.visible:
			continue
		if not a.is_v and (a.state == "inside" or a.state == "brawl" or a.state == "dazed" or a.state == "fight" or a.action == "enter" or a.action == "exit"):
			continue
		if not a.is_v and a.off_ok:
			continue
		if a.is_v and (a.state == "work" or a.state == "sleep"):
			continue
		var near := false
		for o in [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5)]:
			if Nav.walkable(Nav.idx_of(a.g.position + o)):
				near = true
		if not near:
			if grass_hits < 5:
				print("[autotest] hors route : %s (%s/%s) en %s" % [a.name, a.state, a.get("action") if not a.is_v else "", a.g.position])
				if a.g.has_meta("nav"):
					var nv: Dictionary = a.g.get_meta("nav")
					print("   nav : ", nv.get("pts"), " i=", nv.get("i"), " but=", nv.get("goal"), " cible=", a.get("target"))
			grass_hits += 1
func _autotest(real: float) -> void:
	test_t += real
	G.speed = 3
	if test_step == 0:
		test_step = 1
		print("[autotest] prix : taverne %d, ferme %d" % [G.cost_of("taverne"), G.cost_of("ferme")])
		G.gold = 5000
		G.start_build("taverne")
		G.ghost_move(Vector3(-21, 0, 7))
		G.try_place()
		for spot in [["maison", -14, 6], ["maison", -8, 6], ["auberge", -2, 6], ["temple", 4, 6], ["forgeron", 10, 6], ["mine", 16, 6], ["fonderie", 22, 6], ["bucheron", -20, -2], ["archerie", -14, -2], ["carriere", -8, -2], ["echoppe", -2, -2], ["ecurie", 4, -2], ["poste", 10, -2], ["tour", 15, -1], ["maison", 22, -2], ["taverne", 29, 7], ["ferme", -26, -2], ["champ", -32, -2], ["brasserie", -38, -2], ["guilde", -28, 6], ["arene", -43, 9]]:
			G.start_build(spot[0])
			G.ghost_move(Vector3(spot[1], 0, spot[2]))
			G.try_place()
		G.cancel_build()
		print("[autotest] or après pose : %d (attendu %d) ; prix suivants : taverne %d, ferme %d" % [G.gold, 5000 - expected_spent(), G.cost_of("taverne"), G.cost_of("ferme")])
		for i in 16:
			G.add_villager("Testeur %d" % i, 0x8a6a3a, U.TOWN_C + Vector3(i - 8, 0, 0), "")
		print("[autotest] bâtiments posés : ", G.buildings.size(), " ; reliés : ", G.buildings.filter(func(b): return b.connected).size())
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
			if arg.begins_with("--focus="):
				G.set_focus(G.find_b(arg.substr(8)))
			if arg == "--focusadv" and G.advs.size():
				G.set_focus(G.advs[0])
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
		if test_t > 15:
			get_viewport().get_texture().get_image().save_png(shot_path)
			print("[autotest] capture : ", shot_path)
			get_tree().quit()
		return
	if test_step >= 1 and test_step < 3:
		_check_grass()
	if test_step == 1 and test_t > 10 and test_t < 10.2:
		var h = G.find_b("maison")
		G.set_focus(h)
		h.upgrade()
		h.upgrade()
		for i in 2:
			G.spawn_adventurer(3)
		for i in 6:
			G.spawn_adventurer(1)
	if test_step == 1 and test_t > 20:
		test_step = 2
		G.recruit_guard()
		G.announce_wave()
	if test_step == 2 and test_t > 60:
		test_step = 3
		for e in G.enemies:
			print("[autotest] ennemi en ", e.g.position, " pv ", e.hp)
		print("[autotest] taverne pv : ", G.taverne().hp if G.taverne() != null else -1, " ; bâtiments : ", G.buildings.size(), " ; stocks : ", G.buildings.map(func(b): return "%s %d/%d" % [b.id, b.inp, b.out]))
		var cv: Cave = G.cave
		print("[autotest] bière=%d nourriture=%d maison niv.%d cap %d ; étages : %s ; hors route : %d" % [G.beer, G.food, G.find_b("maison").lvl, G.find_b("maison").res_cap(), cv.floors.map(func(f): return "%d/%d" % [f.wins, f.tries]), grass_hits])
		print("[autotest] guild_tried=" + str(G.advs.filter(func(a): return a.guild_tried).size()) + " solos=" + str(G.advs.filter(func(a): return a.party == null).size()) + " ; place des bagarres : %d combats ; guilde : %d inscrits, %d groupes formés ; groupes : %d ; drapeaux : %s" % [G.find_b("arene").fights, G.find_b("guilde").queue.size(), G.find_b("guilde").formed, G.parties.size(), G.buildings.filter(func(b): return b.needs).map(func(b): return b.flag_state.substr(0, 1))])
		print("[autotest] t=%.0f s  or=%d  gagné=%d  aventuriers=%d  habitants=%d  gardes=%d  ennemis=%d  vagues=%d  grotte niv.%d  rep=%.1f" % [sim_t, G.gold, G.earned, G.advs.size(), G.vills.size(), G.guards.size(), G.enemies.size(), G.waves_won, G.cave.lvl, G.rep])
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

func _uitest(real: float) -> void:
	test_t += real
	var steps := [
		func(): _click(_btn_center(G.hud.start_screen.find_children("*", "Button", true, false)[0])),
		func(): _click(cam.unproject_position(Vector3(-20, 0, 6))),
		func(): _click(_btn_center(_bld_btn("maison"))),
		func(): _click(cam.unproject_position(Vector3(-14, 0, 6))),
		func():
			var e := InputEventKey.new()
			e.physical_keycode = KEY_ESCAPE
			e.pressed = true
			Input.parse_input_event(e),
		func(): _click(_btn_center(_bld_btn("route"))),
		func():
			_mouse(cam.unproject_position(Vector3(-8, 0, 5)), MOUSE_BUTTON_LEFT, true)
			for z in [7, 9, 11]:
				_mouse(cam.unproject_position(Vector3(-8, 0, z)), 0, false)
			_mouse(cam.unproject_position(Vector3(-8, 0, 11)), MOUSE_BUTTON_LEFT, false),
		func(): _click(_btn_center(G.hud.tab_btns[3])),
		func(): _mouse(_btn_center(_bld_btn("tour")), 0, false),
		func(): print("[uitest] onglet=%d fiche='%s' (%s)" % [G.hud.cat, G.hud.h_title.text, G.hud.h_why.text]),
		func(): _click(_btn_center(G.hud.tab_btns[0])),
		func(): _click(_btn_center(_bld_btn("maison"))),
		func(): _click(cam.unproject_position(Vector3(-4, 0, 10))),
		func():
			print("[uitest] démarré=%s taverne=%s bâtiments=%s routes=%d or=%d mode='%s'" % [G.started, G.taverne() != null, G.buildings.map(func(b): return "%s%s" % [b.id, "" if b.connected else "(isolé)"]), G.ROADS.size(), G.gold, G.build_mode])
			cam_target = Vector3(-10, 0, 6)
			zoom = 30,
		func():
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--uishot="):
					get_viewport().get_texture().get_image().save_png(a.substr(9))
			get_tree().quit(),
	]
	if test_t > 1.0 + ui_step * 0.7 and ui_step < steps.size():
		steps[ui_step].call()
		ui_step += 1
