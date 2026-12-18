class_name Work
extends RefCounted
## Gestes de travail des employés qui œuvrent dehors : chaque métier a son poste dans l'emprise
## du bâtiment (coordonnées du modèle de bmesh.gd, +z = façade), son outil en main et son geste.
## Le geste ne joue que si le bâtiment produit ; sinon l'employé attend, outil baissé.
## Les cueilleurs portent chaque unité produite jusqu'au tas (méta « pile ») du bâtiment.
## Les autres employés (boutiques, temple, auberge…) travaillent à l'intérieur, invisibles.

## s : postes [x, z, x visé, z visé, geste, durée] visités tour à tour (sans point visé : vers le fond) ;
## anim : geste par défaut ; dwell : temps passé à chaque poste ; prop : l'outil posé dans le décor
## (méta « tool » du modèle) est pris en main ; carry : ce qui est porté au tas ;
## lane : z de l'allée de devant (champs : on y circule, on entre dans les rangs par là) ; gate : x du portillon
const POSTS := {
	"mine": {"s": [[-1.3, 1.4, -1.45, 0.3]], "anim": "pick", "prop": true, "carry": "ore"},
	"carriere": {"s": [[0.4, 2.05, 0.4, 1.25], [-0.5, 2.1, -0.5, 1.2]], "anim": "chisel", "dwell": 8.0, "carry": "stone"},
	"bucheron": {"s": [[0.8, 1.6, 1.6, 1.6]], "anim": "chop", "prop": true, "carry": "wood"},
	"scierie": {"s": [[-0.85, 1.55, -0.85, 0.75]], "anim": "push"},
	"mandragore": {"s": [[-0.95, 0.58, -0.95, 1.1], [0.35, 0.58, 0.35, 0.05], [1.05, 0.58, 1.05, 1.1]], "anim": "pull", "dwell": 7.0, "carry": "mandra"},
	"rucher": {"s": [[-1.2, 0.95, -1.2, 0.2], [1.2, 0.95, 1.2, 0.2]], "anim": "smoke", "dwell": 8.0, "carry": "wax"},
	"ferme": {"s": [[-1.24, 1.15], [0.62, 0.95], [-0.62, 0.2], [1.24, 0.0], [-1.24, -0.3]], "anim": "hoe", "dwell": 6.0, "lane": 1.62, "gate": 0.0},
	"champ": {"s": [[-1.125, 1.2], [0.375, 0.5], [-0.375, -0.4], [1.125, 0.9], [0.375, -1.1]], "anim": "scythe", "dwell": 6.0, "lane": 2.0, "carry": "orge"},
	"brasserie": {"s": [[0.75, 1.35, 1.3, 1.2, "tap", 6.0], [-0.05, 1.6, -1.0, 1.1, "check", 3.5]], "anim": "tap"},
	"forgeron": {"s": [[-0.42, 1.95, 0.3, 1.9, "hammer", 6.0], [-0.42, 1.95, -1.2, 1.8, "tend", 2.5]], "anim": "hammer"},
	"fonderie": {"s": [[-0.5, 1.95, -0.5, 1.2, "shovel", 7.0], [0.15, 1.95, 0.9, 1.7, "stir", 4.0]], "anim": "shovel"},
	"alambic": {"s": [[0.75, 1.75, 0.75, 1.1, "stir", 6.0], [-0.2, 1.75, -1.15, 1.1, "conjure", 4.0]], "anim": "stir"},
	"ciergerie": {"s": [[-0.4, 1.3, -1.2, 1.2, "dip", 7.0], [0.95, 1.95, 0.95, 1.4, "hang", 3.5]], "anim": "dip"},
	"archerie": {"s": [[-1.0, 1.75, 1.6, 1.9]], "anim": "shoot"},
	"forge_benie": {"s": [[0.18, 1.65, 0.9, 1.6, "hammer", 6.0], [-0.4, 1.9, -1.15, 1.55, "tend", 2.5]], "anim": "hammer"},
	"camp": {"s": [[1.5, 4.0, 0.0, 0.6]], "anim": "drill"},
}

## outil de chaque geste
const TOOL := {"pick": "pioche", "chop": "hache", "hoe": "houe", "hammer": "marteau", "tend": "marteau", "chisel": "maillet",
	"tap": "maillet", "check": "maillet", "shovel": "pelle", "stir": "louche", "scythe": "faux", "smoke": "enfumoir",
	"shoot": "arc", "dip": "meches"}
## angle de l'outil dans la main (0 : manche dans l'axe du bras levé, PI : prolonge le bras tendu)
const GRIP := {"pioche": 2.74, "hache": 2.74, "houe": 2.6, "marteau": 3.0, "maillet": 3.0, "pelle": 2.6, "louche": 3.5,
	"faux": 2.9, "enfumoir": 1.57, "arc": 1.57, "meches": 2.8}
## outils tenus de la main gauche
const LEFT := ["arc", "enfumoir"]

const STATUS := {"pick": "Pioche la roche", "chop": "Fend des bûches", "hoe": "Bine le potager", "hammer": "Bat le fer",
	"tend": "Attise la forge", "chisel": "Taille la pierre", "tap": "Cercle les tonneaux", "check": "Surveille la cuve",
	"shovel": "Charge le fourneau", "stir": "Remue la mixture", "scythe": "Fauche l'orge", "smoke": "Enfume les ruches",
	"shoot": "Essaie un arc", "dip": "Trempe les mèches", "hang": "Suspend les cierges", "pull": "Arrache des mandragores",
	"push": "Pousse la grume", "conjure": "Murmure à la cuve", "drill": "Hurle des ordres"}

## Récolte au gisement (U.DEPOSITS, sorte D.DEPOSIT) : l'employé va piocher le filon, abattre un arbre du bosquet,
## arracher les mandragores du rond de sorcière ou cueillir les fleurs du pré ; il rapporte sa charge au tas.
## geste sur place ; écart entre le pied de l'obstacle et l'employé ; part du rayon où l'on cherche (sans points notés)
const FIELD := {"mine": {"anim": "pick", "gap": 0.55, "k": 0.6}, "bucheron": {"anim": "chop", "gap": 0.75, "k": 0.7},
	"mandragore": {"anim": "pull", "gap": 0.45, "k": 0.55}, "rucher": {"anim": "pull", "gap": 0.45, "k": 0.6}}
const FIELD_STATUS := {"mine": "Pioche le filon", "bucheron": "Abat un arbre du bosquet", "mandragore": "Arrache des mandragores",
	"rucher": "Cueille des fleurs pour les abeilles"}
## temps de geste minimal au gisement avant de rapporter, unités portées au plus
const FIELD_MIN := 4.0
const FIELD_LOAD := 3

const WALK := 1.7

var v
var b
var post: Dictionary
var c: Dictionary
var tool: Node3D = null
var tool_id := ""
var item: Node3D = null
var path: Array = []
var after := ""
## walk : en chemin ; post : au poste ; drop : dépose au tas ; done : sorti
var mode := "walk"
var si := 0
var dwell := 0.0
var ph := 0.0
var pu := 0.0
var last_out := 0
var drop_t := 0.0
## au gisement (FIELD) ; temps passé à son poste
var field := false
var at_post := 0.0
## pose visée : bras droit, bras gauche, penché, torsion, accroupi
var pose := [0.0, 0.0, 0.0, 0.0, 0.0]
var cur := [0.0, 0.0, 0.0, 0.0, 0.0]

func _init(vil, bld) -> void:
	v = vil
	b = bld
	post = POSTS[b.id]
	if FIELD.has(b.id):
		var fs := _field_spots()
		if fs.size():
			post = post.duplicate(true)
			post.s = fs
			post.anim = FIELD[b.id].anim
			post.dwell = 9.0
			field = true
	c = vil.c
	Chars.rig_arms(c)
	last_out = b.out
	si = randi() % post.s.size()
	if post.get("prop") and b.g.has_meta("tool"):
		(b.g.get_meta("tool") as Node3D).visible = false
	_set_tool(TOOL.get(_anim(), ""))
	_go(_route(_local(v.g.position), _spot_p()), "post")

## Postes au gisement le plus proche : trois arbres, roches ou touffes du côté du bâtiment
## ([x, z, x visé, z visé] dans le repère du modèle) ; vide sans gisement de la sorte.
func _field_spots() -> Array:
	var kind: String = D.DEPOSIT[b.id]
	var dep = null
	var bd := 1e9
	for d in U.DEPOSITS:
		if d.k != kind:
			continue
		var dd: float = U.fdist(d.c, b.pos) - d.r
		if dd < bd:
			bd = dd
			dep = d
	if dep == null or bd > 12.0:
		return []
	var F: Dictionary = FIELD[b.id]
	var pts: Array = dep.get("spots", [])
	if pts.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2(dep.c.x, dep.c.z))
		for i in 12:
			var q: Vector2 = Vector2(dep.c.x, dep.c.z) + Vector2.from_angle(rng.randf_range(0, TAU)) * sqrt(rng.randf()) * dep.r * F.k
			pts.append([Vector3(q.x, 0, q.y), 0.25])
	# les plus proches du bâtiment d'abord
	var cand := pts.duplicate()
	cand.sort_custom(func(x, y): return U.fdist(x[0], b.pos) < U.fdist(y[0], b.pos))
	var out := []
	for pt in cand:
		if out.size() >= 3:
			break
		var o: Vector3 = pt[0]
		var dir := Vector3(b.pos.x - o.x, 0, b.pos.z - o.z).normalized()
		var st: Vector3 = o + dir * (pt[1] + F.gap)
		# ni sur une route, ni dans un bâtiment, ni dans l'eau
		var ck := G.rkey(G.cell_of(st))
		if G.ROADS.has(ck) or G.SROADS.has(ck) or G.CANALS.has(ck) or U.lake_sd(st.x, st.z) < 0.5:
			continue
		if G.buildings.any(func(o2): return o2 != b and absf(o2.pos.x - st.x) < o2.half and absf(o2.pos.z - st.z) < o2.half):
			continue
		if out.any(func(s0): return Vector2(s0[6], s0[7]).distance_to(Vector2(st.x, st.z)) < 0.9):
			continue
		var ls: Vector3 = b.g.to_local(st)
		var lo: Vector3 = b.g.to_local(o)
		out.append([ls.x, ls.z, lo.x, lo.z, F.anim, 9.0, st.x, st.z])
	return out.map(func(s0): return s0.slice(0, 6))

## ----------------------------------------------------------------- repères
func _local(p: Vector3) -> Vector2:
	var l: Vector3 = b.g.to_local(p)
	return Vector2(l.x, l.z)

func _world(x: float, z: float, y: float = 0.0) -> Vector3:
	var p: Vector3 = b.g.to_global(Vector3(x, 0, z))
	p.y = U.height_at(p.x, p.z) + y
	return p

func _spot() -> Array:
	return post.s[si]

func _spot_p() -> Vector2:
	return Vector2(_spot()[0], _spot()[1])

func _anim() -> String:
	var s := _spot()
	return s[4] if s.size() > 4 else post.anim

func _look() -> Vector3:
	var s := _spot()
	return _world(s[2], s[3]) if s.size() > 2 else _world(s[0], s[1] - 1.0)

func _dwell() -> float:
	var s := _spot()
	return s[5] if s.size() > 5 else post.get("dwell", 8.0)

## Chemin du point local a au point local d (par l'allée de devant et le portillon dans les champs).
func _route(a: Vector2, d: Vector2) -> Array:
	if field:
		return _detour(a, d).map(func(p: Vector2): return _world(p.x, p.y))
	var pts := []
	if post.has("lane"):
		var L: float = post.lane
		var a_out := a.y > L + 0.25
		var d_out := d.y > L + 0.25
		if not a_out:
			pts.append(Vector2(a.x, L))
		if post.has("gate") and (a_out or d_out):
			if a_out:
				pts.append(Vector2(post.gate, a.y))
			pts.append(Vector2(post.gate, L))
			if d_out:
				pts.append(Vector2(post.gate, d.y))
		if not d_out:
			pts.append(Vector2(d.x, L))
	pts.append(d)
	return pts.map(func(p: Vector2): return _world(p.x, p.y))

## Chemin de a à d (repère du modèle) qui sort de l'emprise par le côté le plus proche et en fait le tour
## par ses coins plutôt que de traverser les murs.
func _detour(a: Vector2, d: Vector2) -> Array:
	var E: float = b.half + 0.4
	var inside := func(p: Vector2) -> bool: return absf(p.x) < b.half - 0.05 and absf(p.y) < b.half - 0.05
	var out_of := func(p: Vector2) -> Vector2:
		return Vector2(signf(p.x) * E, p.y) if absf(p.x) > absf(p.y) else Vector2(p.x, signf(p.y) * E)
	var cross := func(p: Vector2, q: Vector2) -> bool:
		for i in range(1, 16):
			var m := p.lerp(q, i / 16.0)
			if absf(m.x) < E - 0.45 and absf(m.y) < E - 0.45:
				return true
		return false
	var pts := []
	var a2 := a
	if inside.call(a):
		a2 = out_of.call(a)
		pts.append(a2)
	var d_in: bool = inside.call(d)
	var d2: Vector2 = out_of.call(d) if d_in else d
	if cross.call(a2, d2):
		var corners := [Vector2(E, E), Vector2(-E, E), Vector2(E, -E), Vector2(-E, -E)]
		var best := []
		var bl := 1e9
		for c1 in corners:
			if not cross.call(a2, c1) and not cross.call(c1, d2):
				var l: float = a2.distance_to(c1) + c1.distance_to(d2)
				if l < bl:
					bl = l
					best = [c1]
			for c2 in corners:
				if c2 != c1 and (c1.x == c2.x or c1.y == c2.y) and not cross.call(a2, c1) and not cross.call(c2, d2):
					var l2: float = a2.distance_to(c1) + c1.distance_to(c2) + c2.distance_to(d2)
					if l2 < bl:
						bl = l2
						best = [c1, c2]
		pts.append_array(best)
	pts.append(d2)
	if d_in:
		pts.append(d)
	return pts

func _go(pts: Array, then: String) -> void:
	path = pts
	after = then
	mode = "walk"

func _busy() -> bool:
	if b.id == "camp":
		return b.guests.size() > 0
	if b.id == "ferme":
		return b.is_open()
	if D.GATHER.has(b.id):
		return b.is_open() and b.out < b.cap("out")
	return b.working

## L'employé peut partir livrer : seulement depuis son poste, les mains vides.
func can_leave() -> bool:
	return mode == "post"

func leave() -> void:
	_go(_route(_local(v.g.position), _local(b.door())), "out")

func status() -> String:
	if mode == "walk" and after == "drop" or mode == "drop":
		return "Porte au tas"
	if mode != "post":
		return "Va au gisement" if field else "Va à son poste"
	if field and _busy():
		return FIELD_STATUS[b.id]
	return STATUS.get(_anim(), "Au travail") if _busy() else "Attend du travail"

## ------------------------------------------------------------------ boucle
## Avance d'une image ; renvoie vrai si l'employé marche.
func step(dt: float) -> bool:
	ph += dt
	match mode:
		"walk":
			if path.is_empty():
				_arrive()
				return false
			var tgt: Vector3 = path[0]
			var d: Vector3 = tgt - v.g.position
			d.y = 0
			var stp := WALK * dt
			if d.length() <= stp:
				v.g.position = tgt
				path.pop_front()
			else:
				v.g.position += d.normalized() * stp
				v.g.position.y = U.height_at(v.g.position.x, v.g.position.z)
				v.g.rotation.y = atan2(d.x, d.z)
			_rest(-0.15)
			return true
		"post":
			_work(dt)
		"drop":
			drop_t -= dt
			pose = [-0.6, -0.6, 0.45, 0.0, -0.12]
			if drop_t <= 0:
				v.carry = 0
				v.show_load()
				_go(_route(_local(v.g.position), _spot_p()), "post")
	return false

func _arrive() -> void:
	match after:
		"post":
			mode = "post"
			at_post = 0.0
			dwell = _dwell()
			ph = 0.0
			pu = 0.0
			_set_tool(TOOL.get(_anim(), ""))
		"drop":
			mode = "drop"
			drop_t = 0.5
			U.face(v.g, b.g.to_global((b.g.get_meta("pile") as Node3D).position))
		"out":
			mode = "done"

func _work(dt: float) -> void:
	U.face(v.g, _look())
	at_post += dt
	var busy := _busy()
	if busy:
		_gesture(_anim(), dt)
	else:
		_rest(-0.25)
		_hold_item(false)
		if randf() < dt * 0.02:
			if D.GATHER.has(b.id) and b.out >= b.cap("out"):
				v.say(U.pick(["Le tas déborde : qui vient livrer ?", "Plus de place pour poser quoi que ce soit.", "J'attends qu'on vide le tas."]), 2.5)
			elif D.TRANSFORM.has(b.id) or b.id == "brasserie":
				v.say(U.pick(["Plus rien à travailler…", "On attend la livraison !", "Je me tourne les pouces."]), 2.5)
	# une unité produite : on la porte au tas
	if b.out < last_out:
		last_out = b.out
	if post.has("carry") and b.out > last_out and b.g.has_meta("pile") and (not field or at_post >= FIELD_MIN or not busy):
		var got := mini(FIELD_LOAD, b.out - last_out) if field else 1
		last_out = b.out
		_hold_item(false)
		v.carry = got
		v.kind = post.carry
		v.show_load()
		var pp: Vector3 = (b.g.get_meta("pile") as Node3D).position
		var pl := Vector2(pp.x, pp.z)
		var sp := _spot_p()
		var to := pl + (sp - pl).normalized() * 0.75 if sp.distance_to(pl) > 0.8 else sp
		_go(_route(sp, to), "drop")
		return
	dwell -= dt
	if post.s.size() > 1 and dwell <= 0 and (not busy or pu > 0.85 or pu < 0.1):
		var p0 := _spot_p()
		si = (si + 1) % post.s.size()
		_hold_item(false)
		_go(_route(p0, _spot_p()), "post")

## ------------------------------------------------------------------ outils
func _set_tool(id: String) -> void:
	if id == tool_id:
		return
	if tool != null:
		tool.queue_free()
		tool = null
	tool_id = id
	if id == "":
		return
	var left := LEFT.has(id)
	var pv: Node3D = c.la if left else c.ra
	tool = make_tool(id)
	tool.position = Vector3(-0.08 if left else 0.08, -0.22, 0.06)
	tool.rotation.x = GRIP[id]
	pv.add_child(tool)

func _tip() -> Vector3:
	if tool == null:
		return (c.ra as Node3D).to_global(Vector3(0.08, -0.22, 0.06))
	return tool.to_global(Vector3(0, tool.get_meta("tip"), 0))

func _hand(left: bool = false) -> Vector3:
	return ((c.la if left else c.ra) as Node3D).to_global(Vector3(-0.08 if left else 0.08, -0.22, 0.06))

## Mandragore tenue à bout de bras (arrachage).
func _hold_item(on: bool) -> void:
	if on and item == null and b.id == "rucher":
		# bouquet de lavande et de boutons d'or cueilli au pré
		item = Node3D.new()
		item.position = Vector3(0.08, -0.22, 0.06)
		(c.ra as Node3D).add_child(item)
		for k in 5:
			var st := Gfx.part(item, Gfx.cyl(0.012, 0.012, 0.36, 4), 0x4f8a3a, (k - 2) * 0.03, -0.12, 0, {"outline": false, "cast": false})
			st.rotation.z = (k - 2) * 0.12
			Gfx.part(item, Gfx.cone(0.04, 0.14, 5), 0x9a6ae0 if k % 2 == 0 else 0xf2c040, (k - 2) * 0.05, 0.08, 0, {"outline": false, "cast": false}).rotation.x = PI
	elif on and item == null:
		# tenue par les feuilles, la racine pend sous la main (redressée à chaque image par apply)
		item = Node3D.new()
		item.position = Vector3(0.08, -0.22, 0.06)
		(c.ra as Node3D).add_child(item)
		Gfx.part(item, Gfx.sph(0.14, 8), 0xc89a6a, 0, -0.3, 0).scale = Vector3(1, 1.25, 0.9)
		for ex in [-0.05, 0.05]:
			Gfx.part(item, Gfx.sph(0.025, 6), 0x1a1008, ex, -0.26, 0.12, {"outline": false, "cast": false})
		Gfx.part(item, Gfx.box(0.07, 0.05, 0.02), 0x6a1a1a, 0, -0.34, 0.13, {"outline": false, "cast": false})
		for k in 3:
			Gfx.part(item, Gfx.cone(0.05, 0.3, 5), 0x4f9a3a, (k - 1) * 0.06, -0.06, 0, {"outline": false}).rotation.z = (k - 1) * 0.4
	elif not on and item != null:
		item.queue_free()
		item = null

## Outil : manche selon +y, prise à l'origine, tête au bout (méta « tip »).
static func make_tool(id: String) -> Node3D:
	var t := Node3D.new()
	var P := Gfx.part
	var wood := 0x7a5030
	var iron := 0x9aa0a8
	var tip := 0.7
	match id:
		"pioche":
			P.call(t, Gfx.cyl(0.03, 0.03, 0.9, 6), wood, 0, 0.28, 0)
			for s in [-1.0, 1.0]:
				P.call(t, Gfx.box(0.06, 0.06, 0.36), iron, 0, 0.72 - 0.03, s * 0.17).rotation.x = s * 0.25
			tip = 0.72
		"hache":
			P.call(t, Gfx.cyl(0.03, 0.03, 0.85, 6), wood, 0, 0.27, 0)
			P.call(t, Gfx.box(0.05, 0.2, 0.26), iron, 0, 0.62, 0.1)
			P.call(t, Gfx.box(0.055, 0.24, 0.04), 0xd8dce6, 0, 0.62, 0.23, {"outline": false})
			tip = 0.62
		"houe":
			P.call(t, Gfx.cyl(0.028, 0.028, 1.2, 6), wood, 0, 0.42, 0)
			P.call(t, Gfx.box(0.24, 0.05, 0.22), iron, 0, 1.0, 0.1).rotation.x = 0.3
			tip = 1.0
		"marteau":
			P.call(t, Gfx.cyl(0.025, 0.025, 0.45, 6), wood, 0, 0.12, 0)
			P.call(t, Gfx.box(0.1, 0.1, 0.24), 0x5a5a62, 0, 0.34, 0.02)
			tip = 0.34
		"maillet":
			P.call(t, Gfx.cyl(0.025, 0.025, 0.42, 6), wood, 0, 0.11, 0)
			P.call(t, Gfx.cyl(0.08, 0.08, 0.24, 8), 0x9a6434, 0, 0.32, 0).rotation.x = PI / 2
			tip = 0.32
		"pelle":
			P.call(t, Gfx.cyl(0.028, 0.028, 1.0, 6), wood, 0, 0.32, 0)
			P.call(t, Gfx.box(0.24, 0.3, 0.03), 0x4a4a52, 0, 0.95, 0.02)
			tip = 1.0
		"louche":
			P.call(t, Gfx.cyl(0.025, 0.025, 1.0, 6), wood, 0, 0.32, 0)
			P.call(t, Gfx.box(0.12, 0.2, 0.03), 0x9a6434, 0, 0.88, 0)
			tip = 0.9
		"faux":
			P.call(t, Gfx.cyl(0.028, 0.028, 1.3, 6), wood, 0, 0.45, 0)
			P.call(t, Gfx.cyl(0.02, 0.02, 0.22, 5), wood, 0, 0.2, 0.1).rotation.x = PI / 2
			var bl := P.call(t, Gfx.box(0.72, 0.03, 0.09), 0xd8dce6, -0.34, 1.08, 0.02)
			bl.rotation.z = 0.18
			tip = 1.08
		"enfumoir":
			P.call(t, Gfx.cyl(0.09, 0.09, 0.24, 10), 0x8a8a92, 0, 0.12, 0)
			P.call(t, Gfx.cone(0.09, 0.14, 8), 0x6a6a72, 0, 0.31, 0)
			P.call(t, Gfx.box(0.1, 0.16, 0.04), 0x7a4a26, 0, 0.1, -0.11)
			tip = 0.38
		"arc":
			var bw := Chars.build_weapon("arc", 0)
			bw.position = Vector3(0, -0.95, 0)
			bw.rotation.y = PI / 2
			t.add_child(bw)
			tip = 0.0
		"meches":
			P.call(t, Gfx.cyl(0.02, 0.02, 0.6, 5), wood, 0, 0.25, 0)
			for i in 3:
				P.call(t, Gfx.cyl(0.04, 0.05, 0.3, 6), 0xf6ecd0, 0, 0.25 + i * 0.12, 0.18, {"outline": false}).rotation.x = PI / 2
			tip = 0.4
	t.set_meta("tip", tip)
	return t

## ------------------------------------------------------------------ gestes
## Coup porté : armé lent, frappe brève, arrêt, retour (u de 0 à 1, impact à 0.62).
static func _swing(u: float, rest: float, up: float, down: float) -> float:
	if u < 0.5:
		return lerpf(rest, up, smoothstep(0.0, 0.5, u))
	if u < 0.62:
		var k := (u - 0.5) / 0.12
		return lerpf(up, down, k * k)
	if u < 0.75:
		return down
	return lerpf(down, rest, smoothstep(0.75, 1.0, u))

func _rest(arm: float) -> void:
	pose = [arm, arm, 0.0, 0.0, 0.0]

## Rythme du geste : renvoie vrai quand la phase u franchit `at`.
func _cycle(period: float, at: float = 0.62) -> bool:
	var u := fmod(ph, period) / period
	var hit := (pu < at and u >= at) or (pu > u and u >= at)
	pu = u
	return hit

func _gesture(a: String, dt: float) -> void:
	_set_tool(TOOL.get(a, ""))
	match a:
		"pick":
			var hit := _cycle(1.3)
			var th := _swing(pu, -1.2, -3.0, -0.85)
			pose = [th, th, _swing(pu, 0.05, -0.12, 0.32), 0.0, 0.0]
			if hit:
				var p := _tip()
				Fx.chips(p, 0x8a7e72, 5)
				if randf() < 0.5:
					Fx.spark(p)
				Fx.sfx("tap", p)
		"chop":
			var hit := _cycle(1.4)
			var th := _swing(pu, -1.0, -3.0, -0.55)
			pose = [th, th, _swing(pu, 0.05, -0.1, 0.42), 0.0, 0.0]
			if hit:
				Fx.chips(_tip(), 0xe8c890, 6)
				Fx.sfx("tap", _tip())
		"hoe":
			var hit := _cycle(1.25)
			var th := _swing(pu, -0.8, -2.3, -0.5)
			pose = [th, th, _swing(pu, 0.15, 0.0, 0.38), 0.0, 0.0]
			if hit:
				Fx.chips(_tip(), 0x6a4a2a, 4)
		"hammer":
			var hit := _cycle(0.75)
			pose = [_swing(pu, -1.3, -3.0, -1.15), -1.0, _swing(pu, 0.15, 0.06, 0.24), 0.0, 0.0]
			if hit:
				var p := _tip()
				for i in 4:
					Fx.spark(p)
				Fx.sfx("tap", p)
		"tend":
			_cycle(2.0)
			pose = [-0.4, -1.05 + sin(ph * 2.5) * 0.12, 0.18, 0.0, 0.0]
			if randf() < dt * 3:
				Fx.spark(_world(-1.2, 1.8, 0.75))
		"chisel":
			var hit := _cycle(0.55)
			pose = [_swing(pu, -1.5, -2.3, -1.3), -1.2, 0.45, 0.0, -0.05]
			if hit:
				var p := _tip()
				Fx.chips(p, 0xd0ccc0, 3)
				if randf() < 0.2:
					Fx.spark(p)
				if randf() < 0.4:
					Fx.sfx("tap", p)
		"tap":
			var hit := _cycle(0.9)
			pose = [_swing(pu, -1.3, -2.4, -1.35), -0.35, _swing(pu, 0.1, 0.05, 0.18), 0.0, 0.0]
			if hit and randf() < 0.5:
				Fx.sfx("tap", _tip())
		"check":
			_cycle(2.4)
			pose = [-0.2, -1.45, 0.08 + sin(ph * 1.7) * 0.05, 0.0, 0.0]
		"shovel":
			var hit := _cycle(2.0, 0.7)
			var u := pu
			var th: float
			var ln: float
			if u < 0.35:
				th = lerpf(-1.2, -0.35, smoothstep(0.0, 0.35, u))
				ln = lerpf(0.1, 0.5, smoothstep(0.0, 0.35, u))
			elif u < 0.6:
				th = lerpf(-0.35, -0.85, smoothstep(0.35, 0.6, u))
				ln = lerpf(0.5, 0.05, smoothstep(0.35, 0.6, u))
			elif u < 0.75:
				th = lerpf(-0.85, -1.25, smoothstep(0.6, 0.7, u))
				ln = 0.22
			else:
				th = lerpf(-1.25, -1.2, smoothstep(0.75, 1.0, u))
				ln = lerpf(0.22, 0.1, smoothstep(0.75, 1.0, u))
			pose = [th, th, ln, 0.0, 0.0]
			if hit:
				var p := _world(-0.5, 1.24, 0.8)
				for i in 4:
					Fx.spark(p)
				Fx.smoke(p + Vector3(0, 0.4, 0), 0x8c8580, 0.5)
		"stir":
			_cycle(1.6)
			var k := pu * TAU
			pose = [-1.1 + cos(k) * 0.15, -1.1 + cos(k) * 0.15, 0.25, sin(k) * 0.22, 0.0]
			if randf() < dt * 1.2:
				if b.id == "alambic":
					Fx.spark(_tip(), true)
				else:
					Fx.spark(_tip())
		"conjure":
			_cycle(1.0)
			pose = [-1.9 + sin(ph * 3.0) * 0.18, -1.9 + sin(ph * 3.0 + PI) * 0.18, -0.05, 0.0, 0.0]
			if randf() < dt * 2.5:
				Fx.spark(_hand(randf() < 0.5), true)
			if randf() < dt * 0.04:
				v.say(U.pick(["Bouillonne, ma belle…", "Abracada… non, pas ça.", "Ça sent la violette et le soufre."]), 2.2)
		"push":
			_cycle(1.8)
			var k := sin(ph * TAU / 1.8)
			pose = [-1.35 - k * 0.12, -1.35 - k * 0.12, 0.2 + k * 0.12, 0.0, 0.0]
		"pull":
			var hit := _cycle(2.6, 0.45)
			var u := pu
			var th: float
			var ln: float
			var cr: float
			if u < 0.4:
				var k := smoothstep(0.0, 0.4, u)
				th = lerpf(-0.3, -0.5, k)
				ln = lerpf(0.05, 0.6, k)
				cr = lerpf(0.0, -0.22, k)
				_hold_item(false)
			elif u < 0.55:
				var k := smoothstep(0.4, 0.55, u)
				th = lerpf(-0.5, -2.6, k)
				ln = lerpf(0.6, -0.15, k)
				cr = lerpf(-0.22, 0.0, k)
			elif u < 0.85:
				th = -2.6 + sin(ph * 30) * 0.06
				ln = -0.15
				cr = 0.0
			else:
				var k := smoothstep(0.85, 1.0, u)
				th = lerpf(-2.6, -0.3, k)
				ln = lerpf(-0.15, 0.05, k)
				cr = 0.0
			pose = [th, -0.3 if u > 0.45 else th, ln, 0.0, cr]
			if hit:
				_hold_item(true)
				Fx.chips(_hand(), 0x4f9a3a if b.id == "rucher" else 0x4a3424, 5)
				if b.id == "rucher":
					if randf() < 0.15:
						v.say(U.pick(["Pour vous, mesdames les abeilles.", "Ça sent bon le miel !", "Bzzz… non, c'est moi."]), 1.8)
				elif randf() < 0.3:
					v.say(U.pick(["AAAAAH !", "Elle hurle, elle hurle !", "Chut ! Chut !", "Aïe, elle mord !"]), 1.8)
		"smoke":
			var hit := _cycle(1.5, 0.5)
			pose = [-0.5, -1.3 + sin(pu * TAU) * 0.1, 0.1, sin(ph * 0.7) * 0.15, 0.0]
			if hit:
				Fx.smoke(_tip(), 0xe0dbd5, 0.4)
		"scythe":
			var hit := _cycle(1.6, 0.6)
			var u := pu
			var tw: float
			if u < 0.45:
				tw = lerpf(-0.6, 0.75, smoothstep(0.0, 0.45, u))
			elif u < 0.65:
				var k := (u - 0.45) / 0.2
				tw = lerpf(0.75, -0.75, k * (2.0 - k))
			else:
				tw = lerpf(-0.75, -0.6, smoothstep(0.65, 1.0, u))
			pose = [-0.65, -0.75, 0.28, tw, -0.04]
			if hit:
				Fx.chips(_tip(), 0xe8c040, 6)
		"dip":
			_cycle(2.2)
			var u := pu
			var k := smoothstep(0.2, 0.4, u) * (1.0 - smoothstep(0.65, 0.85, u))
			pose = [-1.2 + k * 0.2, -1.2 + k * 0.2, 0.1 + k * 0.35, 0.0, -k * 0.08]
		"hang":
			_set_tool("")
			_cycle(1.4)
			var k := sin(ph * TAU / 1.4)
			pose = [-2.7 + k * 0.25, -2.7 - k * 0.25, -0.12, 0.0, 0.04]
		"shoot":
			var hit := _cycle(2.6, 0.7)
			var u := pu
			var draw := smoothstep(0.3, 0.65, u) * (1.0 - smoothstep(0.7, 0.74, u))
			var aim := smoothstep(0.05, 0.3, u) * (1.0 - smoothstep(0.85, 1.0, u))
			pose = [lerpf(-0.3, -1.45, aim) + draw * 0.6, lerpf(-0.3, -1.57, aim), 0.0, aim * 0.35, 0.0]
			if hit:
				var tg := _world(1.6, 1.9, 1.15)
				Fx.shot(_hand(true) + Vector3(0, 0.1, 0), tg)
				Fx.sfx("arrow", tg)
		"drill":
			var hit := _cycle(3.0, 0.1)
			var u := pu
			var k := smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.55, 0.7, u))
			pose = [lerpf(-0.9, -2.3, k) + sin(ph * 12) * 0.1 * k, -0.9, lerpf(0.0, 0.12, k), 0.0, 0.0]
			if hit and randf() < 0.35:
				v.say(U.pick(["Plus fort ! Ce mannequin se moque de vous !", "On garde la garde haute !", "Un, deux ! Un, deux !", "Mon grand-père tapait plus fort, et il est mort.", "Le mannequin, c'est un rat. Un GROS rat.", "Moins de style, plus de coups !"]), 2.5)

## Pose appliquée après l'animation de marche (bras, buste, accroupi), lissée.
func apply(dt: float) -> void:
	var k := 1.0 - exp(-dt * 28.0)
	for i in 5:
		cur[i] = lerpf(cur[i], pose[i], k)
	(c.ra as Node3D).rotation.x = cur[0]
	(c.la as Node3D).rotation.x = cur[1]
	var bd: Node3D = c.b
	bd.rotation.x = cur[2]
	bd.rotation.y = cur[3]
	bd.position.y += cur[4]
	if item != null:
		item.rotation.x = -cur[0] - cur[2]

## Fin du travail : pose et outils rendus, outil du décor remis en place.
func finish() -> void:
	_set_tool("")
	_hold_item(false)
	(c.ra as Node3D).rotation.x = 0
	(c.la as Node3D).rotation.x = 0
	var bd: Node3D = c.b
	bd.rotation.x = 0
	bd.rotation.y = 0
	if mode == "drop" or after == "drop":
		v.carry = 0
		v.show_load()
	if post.get("prop") and is_instance_valid(b.g) and b.g.has_meta("tool"):
		(b.g.get_meta("tool") as Node3D).visible = true
