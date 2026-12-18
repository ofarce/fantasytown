class_name Activite
## Voir d'un coup d'œil qu'un bâtiment producteur travaille : « ce qui bouge travaille ».
## En activité, sa pièce géante (BLook.dress) s'anime, fenêtres, foyers et lampes sont allumés, il fume.
## À l'arrêt, tout s'éteint et s'immobilise ; si l'arrêt dure (`WAIT` s), une vignette de papier dit pourquoi
## (encre : il attend, plus de matière ou stock plein ; rouge : il est bloqué, sans employé, grève, pas de route).
## État par bâtiment dans `Building.act` ; appelé par `Building.update` (`step`). Planche : ActLook.

## bâtiments concernés (leurs pièces animables sont repérées par des métas, hors de la fusion de Bake)
const ANIM := ["champ", "brasserie", "ferme", "mine", "fonderie", "forgeron", "bucheron", "scierie", "archerie",
	"mandragore", "alambic", "echoppe", "rucher", "ciergerie", "temple", "carriere", "taverne", "auberge",
	"arbaleterie", "forge_benie"]
## ce qui manque à un atelier vide
const NEED := {"fonderie": "minerai", "scierie": "bois", "alambic": "mandragores", "ciergerie": "cire",
	"forgeron": "lingots", "archerie": "planches", "echoppe": "fioles", "temple": "cierges",
	"arbaleterie": "lingots et planches", "forge_benie": "lingots et cierges", "brasserie": "orge"}
## rouge réservé à ce qui bloque (charte du registre)
const RED := ["employe", "greve", "route"]
## secondes d'arrêt continu avant d'afficher la vignette (pas de clignotement pendant une livraison)
const WAIT := 3.0
## recalcul de l'état (secondes)
const TICK := 0.4

## matériau allumé → éteint, et l'inverse
static var COLD := {}
static var WARM := {}

static func has(id: String) -> bool:
	return ANIM.has(id)

## Le bâtiment travaille-t-il en ce moment ?
static func active(b) -> bool:
	if b.build_k < 1.0:
		return false
	match b.id:
		"taverne":
			return b.connected and b.beer_left() > 0
		"auberge":
			return b.is_open() and b.guests.size() > 0
		"ferme":
			return b.is_open()
	if D.GATHER.has(b.id):
		return b.is_open() and b.out < b.cap("out")
	return b.working

## Raison d'un arrêt qui mérite une vignette : [sorte, texte], ou [] (arrêt normal ou passager).
static func reason(b) -> Array:
	if b.build_k < 1.0 or Meteo.shut(b):
		return []
	if not b.connected:
		return ["route", "Pas de route"]
	if b.needs:
		if b.worker == null:
			return ["employe", "Sans employé"]
		if (G.strike and not b.worker.magic) or b.worker.state == "fronde":
			return ["greve", "En grève"]
		if not b.staff_ok() and b.worker.state == "work":
			return ["employe", "Employés d'appoint"]
	if b.id == "taverne":
		return ["vide", "Cave vide"] if b.beer_left() <= 0 else []
	if b.id == "auberge" or b.id == "ferme":
		return []
	if b.out >= b.cap("out") and b.cap("out") > 0:
		return ["plein", "Stock plein"]
	if D.TRANSFORM.has(b.id) or b.id == "brasserie":
		var ready: bool = b.mix_ready() if D.RECIPE.has(b.id) else b.inp >= (D.TRANSFORM[b.id][0] if D.TRANSFORM.has(b.id) else 1)
		if not ready:
			return ["vide", "Plus de " + NEED.get(b.id, "matière")]
	return []

## Appelé à chaque mise à jour du bâtiment.
static func step(b, dt: float) -> void:
	if b.build_k < 1.0:
		return
	var s: Dictionary = b.act
	if s.is_empty():
		_setup(b)
		s = b.act
	s.tk -= dt
	if s.tk <= 0.0:
		s.tk = TICK
		var on := active(b)
		if on != s.on:
			s.on = on
			_light(b, on)
		var why: Array = [] if on else reason(b)
		var key: String = "" if why.is_empty() else why[1]
		if key != s.why:
			s.why = key
			s.why_t = 0.0
			if not why.is_empty():
				(s.lbl.ctrl as Panne).set_why(why[0], why[1])
		s.why_t += TICK
		s.lbl.show = s.why != "" and s.why_t >= WAIT
	if not G.seen(b.pos, 6.0):
		return
	s.t += dt
	if s.on:
		for L in s.lights:
			if is_instance_valid(L) and L.has_meta("e0"):
				L.light_energy = L.get_meta("e0") * (0.85 + sin(s.t * 11.0 + L.position.x) * 0.1 + randf() * 0.1)
		play(b.g, b.id, s, dt)
	elif not s.off.is_empty():
		settle(s, dt)

static func _setup(b) -> void:
	var s := state(b.g)
	var lbl := Lbl._attach(b.g, top(b.g) - 0.2, Panne.new(), "panne")
	lbl.show = false
	s.lbl = lbl
	s.tk = randf() * TICK
	s.on = true
	b.act = s
	_light(b, active(b))
	s.on = active(b)

## État d'animation d'un modèle (aussi pour la planche).
static func state(g: Node3D) -> Dictionary:
	var lights := g.find_children("*", "OmniLight3D", true, false)
	for L in lights:
		L.set_meta("e0", L.light_energy)
	return {"t": randf() * 3.0, "off": {}, "lights": lights, "on": false, "why": "", "why_t": 0.0, "tk": 0.0}

## haut du modèle, en hauteur locale
static func top(n: Node3D) -> float:
	var y := 0.0
	var st: Array = [n]
	while st.size():
		var c: Node = st.pop_back()
		if c is MeshInstance3D and c.mesh != null and c.visible:
			y = maxf(y, (c.global_transform * c.get_aabb()).end.y)
		st.append_array(c.get_children())
	return clampf(y - n.global_position.y, 3.0, 9.0)

## Allume ou éteint le bâtiment : matériaux lumineux (fenêtres, foyers, flammes, fioles) et lampes.
static func _light(b, on: bool) -> void:
	var skip := {}
	for p in b.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v = b.get(p.name)
			if v is Node and v != b.g:
				skip[v] = true
	if b.g.has_meta("wflag"):
		skip[b.g.get_meta("wflag")] = true
	light(b.g, on, skip)

static func light(n: Node, on: bool, skip: Dictionary = {}) -> void:
	for c in n.get_children():
		if skip.has(c):
			continue
		if c is Light3D:
			c.visible = on
		elif c is MeshInstance3D:
			var m = c.material_override
			if m != null:
				if on and WARM.has(m):
					c.material_override = WARM[m]
				elif not on and m is StandardMaterial3D and m.emission_enabled and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					c.material_override = _cold(m)
		light(c, on, skip)

static func _cold(m: StandardMaterial3D) -> StandardMaterial3D:
	if COLD.has(m):
		return COLD[m]
	var d: StandardMaterial3D = m.duplicate()
	d.emission_enabled = false
	if d.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		# flamme, braise : cendre grise
		d.albedo_color = Color("#4a4440")
		d.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	elif d.albedo_color.is_equal_approx(Style.tint(U.col(0xffd37a))):
		# vitre : sombre, sans lumière derrière
		d.albedo_color = Color("#3c3a44")
	else:
		d.albedo_color = d.albedo_color.darkened(0.45)
	COLD[m] = d
	WARM[d] = m
	return d

## Décalage appliqué à une pièce (position, rotation, échelle) par rapport à sa pose : additif, pour que
## une pièce déplacée par ailleurs garde son décalage.
static func _pose(s: Dictionary, n: Node3D, dp := Vector3.ZERO, dr := Vector3.ZERO, ks := Vector3.ONE) -> void:
	var o: Array = s.off.get(n, [Vector3.ZERO, Vector3.ZERO, Vector3.ONE])
	n.position += dp - o[0]
	n.rotation += dr - o[1]
	n.scale = n.scale / o[2] * ks
	s.off[n] = [dp, dr, ks]

## Retour en douceur à la pose de repos.
static func settle(s: Dictionary, dt: float) -> void:
	var k := minf(1.0, dt * 4.0)
	for n in s.off.keys():
		if not is_instance_valid(n):
			s.off.erase(n)
			continue
		var o: Array = s.off[n]
		_pose(s, n, o[0].lerp(Vector3.ZERO, k), o[1].lerp(Vector3.ZERO, k), o[2].lerp(Vector3.ONE, k))
		if o[0].length() + o[1].length() + (o[2] - Vector3.ONE).length() < 0.002:
			_pose(s, n, Vector3.ZERO, Vector3.ZERO, Vector3.ONE)
			s.off.erase(n)

## Pièce tournante : ses enfants passent sous un pivot placé au centre `o` (rotation autour de z local).
static func _pivot(e: Node3D, o: Vector3) -> Node3D:
	var pv := Node3D.new()
	pv.position = o
	var kids := e.get_children()
	e.add_child(pv)
	for k in kids:
		e.remove_child(k)
		pv.add_child(k)
		(k as Node3D).position -= o
	return pv

## Petit éclat qui saute et retombe (copeau, goutte de mousse, sciure).
static func _bit(p: Vector3, col: Color, v: Vector3, sz := 0.09) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Gfx.box(sz, sz, sz)
	m.material_override = Gfx.mat(col, {"outline": false})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = p
	G.world.add_child(m)
	G.anim(0.8, func(k: float):
		m.position = p + v * k + Vector3(0, -5.0 * k * k, 0)
		m.rotation = Vector3(k * 9, k * 7, 0), m.queue_free, m)

## Fumée et étincelles du modèle (planche : le jeu les gère dans Building.update).
static func smoke(g: Node3D, dt: float) -> void:
	for f in g.get_meta("fx", []):
		if f.has("smoke") and randf() < dt * 2.2:
			Fx.smoke(g.to_global(f.smoke), 0x8c8580 if f.get("dark") else 0xe0dbd5, 1.2 if f.get("dark") else 0.9)
		if f.has("sparks") and randf() < dt * 6:
			Fx.spark(g.to_global(f.sparks), f.get("magic", false))

## Un pas d'animation de la pièce géante.
static func play(n: Node3D, id: String, s: Dictionary, dt: float) -> void:
	var tt: float = s.t
	var e: Node3D = n.get_meta("embleme") if n.has_meta("embleme") else null
	if e == null or not is_instance_valid(e):
		return
	match id:
		"forgeron":
			# marteau levé lentement, abattu d'un coup : étincelles à l'impact
			var m: Node3D = n.get_meta("marteau")
			var k := fmod(tt, 0.9) / 0.9
			var lift := k / 0.75 if k < 0.75 else 1.0 - (k - 0.75) / 0.25
			_pose(s, m, Vector3.ZERO, Vector3(0, 0, lift * 1.4))
			if k > 0.97 and not s.get("hit", false):
				s.hit = true
				for i in 5:
					Fx.spark(e.to_global(Vector3(-0.2, 1.2, 0.3)))
			elif k < 0.5:
				s.hit = false
		"fonderie":
			# lingots qui palpitent
			_pose(s, e, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * (1.0 + sin(tt * 4.0) * 0.06))
		"mine", "scierie":
			if not s.has("pv"):
				s.pv = _pivot(e, Vector3(0, 0.3 if id == "mine" else 0.35, 0))
			(s.pv as Node3D).rotation.z -= dt * (1.6 if id == "mine" else 7.0)
			if id == "scierie" and randf() < dt * 10:
				_bit(e.to_global(Vector3(0, -0.9, 0.2)), Color("#e8c890"), Vector3(randf_range(-1.5, 1.5), 1.5, randf_range(0.5, 1.5)), 0.07)
		"bucheron":
			# la cognée se relève et retombe, copeaux
			var k := fmod(tt, 1.1) / 1.1
			var lift := k / 0.7 if k < 0.7 else 1.0 - (k - 0.7) / 0.3
			_pose(s, e, Vector3.ZERO, Vector3(0, 0, lift * 0.55))
			if k > 0.96 and not s.get("hit", false):
				s.hit = true
				for i in 4:
					_bit(e.to_global(Vector3(0.6, 0.4, 0)), Color("#d8a868"), Vector3(randf_range(-1.5, 1.5), 2.2, randf_range(-0.5, 1.5)))
			elif k < 0.5:
				s.hit = false
		"archerie":
			# flèche qui file dans la cible et y vibre
			var ar: Node3D = n.get_meta("fleche")
			var k := fmod(tt, 1.8)
			var fly := maxf(0.0, 1.0 - k / 0.15)
			var o: Array = s.off.get(ar, [Vector3.ZERO, Vector3.ZERO, Vector3.ONE])
			var rest_b: Basis = Basis.from_euler(ar.rotation - o[1])
			var quiver := sin(k * 50) * 0.12 * maxf(0.0, 1.0 - (k - 0.15) / 0.8) if k > 0.15 else 0.0
			_pose(s, ar, rest_b.z.normalized() * fly * 2.2, Vector3(quiver, 0, 0))
			_pose(s, e, Vector3.ZERO, Vector3(sin(k * 30) * 0.05 * maxf(0.0, 1.0 - (k - 0.15) / 0.4) if k > 0.15 else 0.0, 0, 0))
		"brasserie", "taverne":
			# le foudre (la chope) déborde : mousse qui coule, léger tressaut
			var q := sin(tt * 3.0) * 0.03
			_pose(s, e, Vector3.ZERO, Vector3.ZERO, Vector3(1.0 + q, 1.0 - q, 1.0 + q))
			if randf() < dt * 5:
				var o := Vector3(0, 0.42, 0.95) if id == "brasserie" else Vector3(randf_range(-0.5, 0.5), 1.35, 0.55)
				_bit(e.to_global(o), Color("#fff8e8"), Vector3(randf_range(-0.3, 0.3), 0.4, 0.6), 0.12)
		"alambic":
			_pose(s, e, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * (1.0 + sin(tt * 5.0) * 0.04))
			if randf() < dt * 5:
				Fx.spark(e.to_global(Vector3(0, 2.7, 0)), true)
		"rucher":
			# l'abeille fait des huit autour de la ruche, ailes qui battent
			var a := tt * 1.4
			_pose(s, e, Vector3(sin(a) * 1.1, sin(a * 2.0) * 0.35 + 0.2, sin(a * 2.0) * 0.6), Vector3(0, cos(a) * 0.9, 0))
			for c in e.get_children():
				if c is MeshInstance3D and absf(c.scale.z - 0.2) < 0.01:
					c.rotation.x = signf(c.position.z) * (0.5 + sin(tt * 45.0) * 0.6)
		"mandragore":
			# elle hurle : bonds et tremblement
			var k := absf(sin(tt * 3.5))
			_pose(s, e, Vector3.ZERO, Vector3(0, 0, sin(tt * 23.0) * 0.05), Vector3(1.0 - k * 0.08, 1.0 + k * 0.14, 1.0 - k * 0.08))
		"ciergerie":
			for f in n.get_meta("flammes", []):
				_pose(s, f, Vector3.ZERO, Vector3.ZERO, Vector3(1.0 + sin(tt * 13.0 + f.position.x) * 0.12, 1.0 + sin(tt * 9.0 + f.position.x * 3) * 0.2, 1.0))
		"echoppe":
			for st in n.get_meta("etoiles", []):
				_pose(s, st, Vector3.ZERO, Vector3(0, 0, fmod(tt * 1.5, TAU)), Vector3.ONE * (1.0 + sin(tt * 4.0 + st.position.y * 3.0) * 0.18))
			if randf() < dt * 4:
				Fx.spark(n.to_global(Vector3(randf_range(-0.5, 1.5), 3.4, randf_range(-0.5, 1.0))), true)
		"temple":
			_pose(s, e, Vector3(0, sin(tt * 2.0) * 0.15, 0), Vector3.ZERO, Vector3.ONE * (1.0 + sin(tt * 2.0) * 0.08))
			if randf() < dt * 3:
				Fx.spark(n.to_global(Vector3(randf_range(-0.6, 0.6), 5.0, -0.35)))
		"ferme":
			# coq girouette qui tourne au vent
			_pose(s, e, Vector3.ZERO, Vector3(0, sin(tt * 0.9) * 1.2, 0))
		"champ":
			_pose(s, e, Vector3.ZERO, Vector3(sin(tt * 1.3) * 0.05, 0, sin(tt * 1.8) * 0.08))
		"carriere":
			# la grue pivote, va-et-vient
			_pose(s, e, Vector3.ZERO, Vector3(0, sin(tt * 0.8) * 0.45, 0))
		"auberge":
			_pose(s, e, Vector3(0, sin(tt * 1.5) * 0.2, 0), Vector3(0, 0, sin(tt * 1.5) * 0.08))

## Vignette d'arrêt : rond de papier et pictogramme à l'encre (rouge si le bâtiment est bloqué), raison en dessous.
class Panne extends Control:
	var kind := ""
	var text := ""
	var ink := Registre.ENCRE
	func _init(k: String = "vide", s: String = "") -> void:
		set_why(k, s)
	func set_why(k: String, s: String) -> void:
		kind = k
		text = s
		ink = Registre.ROUGE if k in Activite.RED else Registre.ENCRE
		var w := maxf(44.0, Registre.txt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16)
		custom_minimum_size = Vector2(w, 66)
		size = custom_minimum_size
		queue_redraw()
	func _draw() -> void:
		var o := Vector2(size.x / 2, 21)
		draw_circle(o + Vector2(1.5, 2), 20, Color(0, 0, 0, 0.25))
		draw_circle(o, 20, ink)
		draw_circle(o, 17.5, Registre.PAPIER)
		match kind:
			"vide":
				# caisse ouverte, vide
				_crate(o)
			"plein":
				# caisse qui déborde
				for q in [Vector2(-5, -6), Vector2(1, -8), Vector2(6, -5), Vector2(-2, -12)]:
					draw_circle(o + q, 3.4, ink)
				_crate(o)
				draw_line(o + Vector2(-13, -15), o + Vector2(-9, -11), ink, 2.0, true)
				draw_line(o + Vector2(13, -15), o + Vector2(9, -11), ink, 2.0, true)
			"employe":
				# feu follet barré
				var p := PackedVector2Array([o + Vector2(0, -12), o + Vector2(6, -2), o + Vector2(6, 5), o + Vector2(0, 9), o + Vector2(-6, 5), o + Vector2(-6, -2)])
				draw_colored_polygon(p, Registre.ENCRE)
				draw_circle(o + Vector2(-2.3, 1), 1.6, Registre.PAPIER)
				draw_circle(o + Vector2(2.3, 1), 1.6, Registre.PAPIER)
				draw_line(o + Vector2(-12, -12), o + Vector2(12, 12), ink, 3.0, true)
			"greve":
				# pancarte levée
				draw_line(o + Vector2(0, -2), o + Vector2(0, 13), ink, 2.6)
				draw_rect(Rect2(o + Vector2(-10, -13), Vector2(20, 12)), ink)
				draw_rect(Rect2(o + Vector2(-8, -11), Vector2(16, 8)), Registre.PAPIER)
				draw_line(o + Vector2(-5, -7), o + Vector2(5, -7), ink, 1.6)
			"route":
				# chemin coupé
				draw_line(o + Vector2(-12, 9), o + Vector2(-3, -1), ink, 4.0, true)
				draw_line(o + Vector2(3, -5), o + Vector2(10, -12), ink, 4.0, true)
				draw_line(o + Vector2(-4, -9), o + Vector2(4, 3), ink, 1.8, true)
		var fs := 15
		var sw := Registre.txt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(Vector2((size.x - sw) / 2 - 6, 44), Vector2(sw + 12, 20))
		draw_rect(r, Registre.PAPIER)
		draw_rect(r, ink, false, 1.5)
		draw_string(Registre.txt, Vector2((size.x - sw) / 2, 59), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	func _crate(o: Vector2) -> void:
		var p := PackedVector2Array([o + Vector2(-11, -3), o + Vector2(11, -3), o + Vector2(9, 11), o + Vector2(-9, 11)])
		draw_colored_polygon(p, ink)
		draw_line(o + Vector2(-7, 3), o + Vector2(7, 3), Registre.PAPIER, 1.6)
		draw_line(o + Vector2(-13, -3), o + Vector2(-8, -9), ink, 2.2, true)
		draw_line(o + Vector2(13, -3), o + Vector2(8, -9), ink, 2.2, true)
