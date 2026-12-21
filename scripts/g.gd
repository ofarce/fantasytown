extends Node
## État global et règles du jeu (autoload « G »).
## Routes, construction, vagues, saynètes, bagarres, héraut, mise à jour de la simulation.

var ui_font: Font

var main: Node3D
var world: Node3D
var hud
var camera: Camera3D

var gold := D.START_GOLD
## bière : somme des caves des tavernes (tonneaux `inp` et tonneau en perce `tap`), voir `take_beer`
var beer: int:
	get: return beers()
## bière de départ, versée dans la cave de la première taverne bâtie
var beer_start := 0
## livraisons faites par les feux follets, par matière (bilan des tests)
var delivered := {}
var food := 60
var food_t := 0.0
## jour du calendrier : un par cycle de nourriture (D.FOOD_CYCLE), affiché par l'éphéméride du HUD
var day := 1
## paie : minuterie et grève en cours (caisse insuffisante)
var pay_t := 0.0
var strike := false
## droit d'entrée au donjon, en or (réglé dans la colonne du donjon)
var entry_fee := D.ENTRY_FEE
## revendications de la Fronde : bière refusée aux héros (dry_t), place des bagarres fermée (arena_t)
var dry_t := 0.0
var arena_t := 0.0
## Fronde des Tabliers en cours : {t, ms (frondeurs), ask ([clé, texte]), cost} ou vide
var fronde := {}
var overview := false
var rep := 20.0
var threat := 0.0
var calm := 0.0
var earned := 0
## or gagné et dépensé par source depuis le début (relevés du --progtest)
var income := {}
## flux réels (or, nourriture) : [horloge de la ville, quantité], lus par `flow_rate` pour le compteur du HUD
var flows := {"or": [], "food": [], "beer": []}
const FLOW_WINDOW := 60.0
var outgo := {}
var wave := 0
var waves_won := 0
var countdown := -1.0
var over := false
var started := false
var speed := 1
var buildings: Array = []
var advs: Array = []
var enemies: Array = []
var vills: Array = []
var parties: Array = []
var unlocked := {}
## promotions vers chaque classe de niveau 2 (compteur)
var promos := {}
var selected: Array = []
var focus = null
var build_mode := ""
var spawn_t := 3.0
var force_mount = null
var force_race = null
var force_renown := false
## nombre de bâtiments posés par type depuis le début de la partie
var built := {}
## ateliers dont la rupture de stock a déjà été signalée
var shop_warned := {}
## arbre de recherche : recherches faites, récits de taverne en réserve et récoltés depuis le début
var research := {}
## recherches en cours, une par branche ("heros", "ville", "donjon") -> {id, t : temps écoulé, len : durée totale}
var studies := {}
## recherches mises en pause, déjà payées : id → {t, len} (reprises là où elles en étaient)
var paused := {}
var tales := 0
var tales_total := 0
## récits peu communs : exploits du donjon racontés à la taverne par les héros de classe 1
var rare := 0
var rare_total := 0
## récits épiques : exploits des classes de niveau 2, racontés à la taverne (3e monnaie de l'arbre)
var epic := 0
var epic_total := 0
## matériaux du donjon (D.MATERIALS) : stock commun ; objets de légende achetés, par classe
var mats := {}
var legends := {}
var legend_seen := {}
## réputation par classe (0 à 100) : pèse sur la classe des héros qui arrivent
var crep := {}
## récolte à la main en cours : {k : sorte de gisement, p : point cliqué, t : avancement en secondes} (vide sinon)
var harvest := {}
## unités récoltées à la main depuis le début (pour le bilan)
var harvested := {}
## vrai dès qu'un premier héros débutant est entré en ville : ouvre les chaînes des classes
var first_hero := false
var faction := ""
var scene_t := 3.0
var brawl_t := 25.0
var job_t := 0.0
## niveau de ville atteint (indice de D.TOWN)
var town_lv := 0
var muted := false
var cave: Cave
var city: City
var herald = null
## classes dont le premier héros est attendu (entrée remarquée à venir, `hero_entered`)
var herald_due := {}
var scenes: Array = []
## flâneries lancées (lac, pré) et saynètes au grand air, pour le bilan de --autotest
var outings := {"lac": 0, "pre": 0, "sayn": 0, "solo": 0}
var brawls: Array = []
var anims: Array = []
var timers: Array = []
var wall_warn := 0

func _init() -> void:
	# police de repli pour ★ ☆ ✓ → : sans elle, Godot parcourt toutes les polices du système
	# à chaque texte concerné (30 ms par caractère, sensible à l'arrivée d'un Héros de Renom)
	var sym := SystemFont.new()
	sym.font_names = PackedStringArray(["DejaVu Sans", "Noto Sans Symbols2", "Segoe UI Symbol"])
	sym.font_weight = 800
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Nunito", "Nunito Sans", "Ubuntu", "DejaVu Sans", "Sans-Serif"])
	f.font_weight = 800
	f.fallbacks = [sym]
	ui_font = f

## Remet tout l'état à zéro (nouvelle partie).
func reset() -> void:
	built = {}
	beer_start = D.START_BEER; delivered = {}; food = D.START_FOOD; food_t = 0.0; day = 1; pay_t = 0.0; strike = false; overview = false
	dry_t = 0.0; arena_t = 0.0; fronde = {}
	gold = D.START_GOLD; entry_fee = D.ENTRY_FEE; rep = 20.0; threat = 0.0; calm = 0.0; earned = 0; income = {}; outgo = {}; flows = {"or": [], "food": [], "beer": []}; wave = 0; waves_won = 0
	countdown = -1.0; over = false; started = false; speed = 1
	buildings = []; advs = []; enemies = []; vills = []; parties = []
	unlocked = {"ranger": false, "guerrier": false, "magicien": false, "clerc": false, "arbaletrier": false, "paladin": false, "lamesort": false, "druide": false, "traqueur": false, "necro": false}
	promos = {}
	selected = []; focus = null; build_mode = ""; spawn_t = 3.0
	shop_warned = {}; research = D.START_RESEARCH.duplicate(); studies = {}; paused = {}; tales = D.START_TALES; tales_total = 0; rare = 0; rare_total = 0; epic = 0; epic_total = 0; mats = {}; legends = {}; legend_seen = {}; harvest = {}; harvested = {}
	crep = {"ranger": 0.0, "guerrier": 0.0, "magicien": 0.0, "clerc": 0.0}; first_hero = false; faction = ""
	scene_t = 3.0; brawl_t = 25.0; job_t = 0.0; town_lv = 0
	if hud: hud.beer_seen = -1
	herald = null; herald_due = {}; scenes = []; outings = {"lac": 0, "pre": 0, "sayn": 0, "solo": 0}; brawls = []; anims = []; timers = []
	ROADS = {}; NET = {}; SROADS = {}; SNET = {}; BRIDGES = {}; RAMPS = {}
	Canal.clear_all()
	city = City.new()
	Lbl.all = []
	Fx.smokes = []
	Fx.sparks = []
	ghost = null
	dep_marks = null
	painting = false

## ----------------------------------------------------------- animations et minuteries
## node : si ce nœud est libéré, l'animation s'arrête sans rien appeler.
## Plans du champ de la caméra, relus une fois par image (`seen`).
var _fr: Array[Plane] = []
var _fr_frame := -1

## Le point p (à r près) est-il dans le champ de la caméra ? Sert à ne pas animer ce que personne ne voit.
func seen(p: Vector3, r: float = 3.0) -> bool:
	if camera == null or not camera.is_inside_tree():
		return true
	var f := Engine.get_process_frames()
	if f != _fr_frame:
		_fr_frame = f
		_fr = camera.get_frustum()
	for pl in _fr:
		if pl.distance_to(p) > r:
			return false
	return true

func anim(dur: float, fn: Callable, done: Callable = Callable(), node: Object = null) -> void:
	anims.append({"t": 0.0, "dur": dur, "fn": fn, "done": done, "node": node, "has_node": node != null})

func step_anims(dt: float) -> void:
	var i := anims.size() - 1
	while i >= 0:
		var a: Dictionary = anims[i]
		if a.has_node and not is_instance_valid(a.node):
			anims.remove_at(i)
			i -= 1
			continue
		a.t += dt
		var k := minf(a.t / a.dur, 1.0)
		a.fn.call(k)
		if k >= 1:
			anims.remove_at(i)
			if a.done.is_valid():
				a.done.call()
		i -= 1

## Comme setTimeout : temps réel.
func later(delay: float, fn: Callable) -> void:
	timers.append({"t": delay, "fn": fn})

func step_timers(dt: float) -> void:
	var i := timers.size() - 1
	while i >= 0:
		timers[i].t -= dt
		if timers[i].t <= 0:
			var f: Callable = timers[i].fn
			timers.remove_at(i)
			f.call()
		i -= 1

var _ore: Mesh
func ore_mesh() -> Mesh:
	if _ore == null:
		var m := SphereMesh.new()
		m.radius = 0.16
		m.height = 0.32
		m.radial_segments = 6
		m.rings = 3
		_ore = m
	return _ore

## ----------------------------------------------------------- requêtes
## Chopes en cave dans toutes les tavernes.
func beers() -> int:
	var n := 0
	for b in buildings:
		if b.id == "taverne":
			n += b.beer_left()
	return n

## Tire n chopes : d'abord à la taverne b, puis dans les caves les mieux garnies. Rend le nombre tiré.
func take_beer(n: int, b = null) -> int:
	var got := 0
	if b != null and b.id == "taverne":
		got += b.take_beer(n)
	while got < n:
		var best = null
		for t in buildings:
			if t.id == "taverne" and t.beer_left() > 0 and (best == null or t.beer_left() > best.beer_left()):
				best = t
		if best == null:
			break
		got += best.take_beer(n - got)
	return got

func taverne():
	for b in buildings:
		if b.id == "taverne":
			return b
	return null

func find_b(id: String):
	for b in buildings:
		if b.id == id:
			return b
	return null

func open_b(id: String):
	for b in buildings:
		if b.id == id and b.is_open():
			return b
	return null

## Temple ouvert où les héros peuvent aller se faire soigner : sa porte est sur leur réseau de routes
## (un temple relié seulement par une route des employés fabrique ses bâtons mais ne soigne personne).
func heal_b():
	for b in buildings:
		if b.id == "temple" and b.is_open() and b.hero_door():
			return b
	return null

## Bâtiment ouvert ayant de la place pour n clients, le plus proche de p.
func room_b(id: String, n: int, p: Vector3):
	var best = null
	var bd := 1e9
	for b in buildings:
		if b.id == id and b.is_open() and b.line.is_empty() and b.has_room(n):
			var d := U.fdist(b.pos, p)
			if d < bd:
				bd = d
				best = b
	return best

## Bâtiment ouvert dont la file d'attente peut accueillir n clients de plus : le moins encombré et le plus proche.
func line_b(id: String, n: int, p: Vector3):
	var best = null
	var bd := 1e9
	for b in buildings:
		if b.id == id and b.is_open() and b.line_count() + n <= D.LINE_MAX:
			var d: float = U.fdist(b.pos, p) + b.line_count() * 4
			if d < bd:
				bd = d
				best = b
	return best

func count_b(id: String) -> int:
	return buildings.filter(func(b): return b.id == id).size()

func nearest_building(p: Vector3):
	var best = null
	var bd := 1e9
	for x in buildings:
		var d := U.fdist(x.pos, p)
		if d < bd:
			bd = d
			best = x
	return best

func nearest_enemy(p: Vector3, r: float):
	var best = null
	var bd := r
	for e in enemies:
		var d := U.fdist(e.g.position, p)
		if d < bd:
			bd = d
			best = e
	return best

## Gardes : les feux follets du poste de garde (vivants, pas en partance). `active` : ni assommés ni en pause.
func guard_list(active := false) -> Array:
	return vills.filter(func(v): return v.guard() and (not active or v.on_duty()))

## Vague : ennemi visé par toute la garde (le même tant qu'il tient debout ; sinon le plus proche du groupe),
## et distance moyenne des gardes à lui (`guard_gap`, pour avancer en rang). Calculé une fois par image.
var guard_gap := 0.0
var _gt = null
var _gt_f := -1

func guard_target():
	var f := Engine.get_process_frames()
	if f == _gt_f:
		return _gt
	_gt_f = f
	var gs := guard_list(true)
	if gs.is_empty() or enemies.is_empty():
		_gt = null
		return null
	var c := Vector3.ZERO
	for v in gs:
		c += v.g.position
	c /= gs.size()
	if _gt == null or not enemies.has(_gt) or _gt.hp <= 0:
		_gt = nearest_enemy(c, 1e9)
	if _gt == null:
		return null
	guard_gap = 0.0
	for v in gs:
		guard_gap += U.fdist(v.g.position, _gt.g.position)
	guard_gap /= gs.size()
	return _gt

func defenders() -> Array:
	var out := guard_list(true)
	for m in cave.all():
		if m.alive:
			out.append(m)
	for a in advs:
		if a.g.visible and not a.injured and a.action != "leave":
			out.append(a)
	return out

func nearest_defender(p: Vector3, r: float):
	var best = null
	var bd := r
	for x in defenders():
		var d := U.fdist(x.g.position, p)
		if d < bd:
			bd = d
			best = x
	return best

## ----------------------------------------------------------- or et messages
## Note un flux récurrent (recette ou dépense) pour le compteur du HUD.
func flow(k: String, n: int) -> void:
	if n != 0 and city != null:
		flows[k].append([city.clock, n])

## Solde réel d'un cycle (30 s) d'après les dernières secondes de jeu : recettes moins paie, impôt et entretien.
func flow_rate(k: String) -> float:
	if city == null:
		return 0.0
	var l: Array = flows[k]
	while l.size() and city.clock - l[0][0] > FLOW_WINDOW:
		l.pop_front()
	var sum := 0.0
	for e in l:
		sum += e[1]
	return sum * D.PAY_CYCLE / clampf(city.clock, D.PAY_CYCLE, FLOW_WINDOW)

func add_gold(n: int, p = null, add_threat: bool = true, src: String = "?") -> void:
	gold += n
	flow("or", n)
	earned += n
	income[src] = income.get(src, 0) + n
	if add_threat and calm <= 0:
		threat = minf(100, threat + n * 0.12)
	if p != null:
		Lbl.float_text(p, "+%d" % n)
		Fx.coins(p + Vector3(0, -0.4, 0), ceili(n / 3.0))
	Fx.sfx("coin", p)
	if hud: hud.bump_gold()

func spend(n: int, src: String = "?") -> bool:
	if gold < n:
		message("Pas assez d'or. Les aventuriers ne vont pas se plumer tout seuls.")
		return false
	gold -= n
	outgo[src] = outgo.get(src, 0) + n
	if hud: hud.bump_gold()
	return true

func message(t: String, dur: float = 4.0, gold := false) -> void:
	if hud: hud.toast(t, dur, gold)
	else: print(t)

## ----------------------------------------------------------- aventuriers
func pick_race() -> String:
	if force_race != null:
		return force_race
	var tot := 0.0
	for k in D.RACES:
		tot += D.RACES[k].w
	var x := randf() * tot
	for k in D.RACES:
		x -= D.RACES[k].w
		if x <= 0:
			return k
	return "humain"

## Premier objet d'une classe : elle est attirée, et son premier représentant fait une entrée remarquée (class_herald).
func unlock_class(c: String) -> void:
	var C: Dictionary = D.CLASSES[c]
	unlocked[c] = true
	crep[c] = maxf(crep[c], D.CREP_START)
	var lines := [[C.why[0], C.why[1]], ["Des %ss arrivent" % C.n.to_lower(), "niveau 1 et plus"], ["Bonus de classe", C.bonus]]
	var w: String = D.RESEARCH[c].get("wep", "")
	if w != "":
		lines.append(["Ils achètent", "%s, %d or pièce" % [D.WEAPONS[w].n.to_lower(), D.WEAPONS[w].p]])
	if D.CLASS_TALE.has(c):
		lines.append(["Leurs exploits au donjon", "des récits peu communs"])
	lines.append(["Réputation des %ss" % C.n.to_lower(), "gardez des objets en rayon"])
	if hud: hud.reward("Nouvelle classe : %s !" % C.n, lines, 7.0, c)
	Fx.sfx("fanfare")
	message("Le bouche-à-oreille fonctionne : %s prennent la route de votre ville." % C.msg, 5)

## Réputation d'une classe : objets fabriqués (+), rayons vides (−). Plus elle est haute, plus la classe vient.
func class_rep(c: String, d: float, p = null) -> void:
	if not crep.has(c):
		return
	var old: float = crep[c]
	crep[c] = clampf(old + d, 0, 100)
	if p != null and int(old / 10) != int(crep[c] / 10):
		Lbl.float_text(p + Vector3(0, 4.2, 0), "%s réputation des %ss" % ["▲" if d > 0 else "▼", D.CLASSES[c].n.to_lower()], "lvl" if d > 0 else "")

## Un héros de classe 1 rentre vainqueur : il a un exploit à raconter ; à la taverne, il devient un récit peu commun.
func add_rare(p: Vector3, who: String = "") -> void:
	rare += 1
	rare_total += 1
	Lbl.float_text(p + Vector3(0, 3.4, 0), "+1 récit peu commun", "lvl")
	Fx.sfx("research", p)
	if hud: hud.bump_tales()
	if rare_total == 1:
		message("Premier récit peu commun : %s raconte son exploit au donjon ! Ces récits débloquent la mine, le bûcheron, le donjon et la suite de l'arbre (T)." % (who if who != "" else "un héros"), 8)

## Un héros de classe 2 rentre vainqueur : son exploit devient, à la taverne, un récit épique.
func add_epic(p: Vector3, who: String = "") -> void:
	epic += 1
	epic_total += 1
	Lbl.float_text(p + Vector3(0, 3.6, 0), "+1 récit épique", "lvl")
	Fx.sfx("research", p)
	Fx.burst(p + Vector3(0, 2.4, 0), 0xffd24a, 0.8)
	if hud: hud.bump_tales()
	if epic_total == 1:
		message("Premier récit épique : %s raconte un exploit digne des chansons ! Ces récits ouvrent les classes avancées et l'entrepôt spécialisé (T)." % (who if who != "" else "un héros"), 8)

## Premier héros d'une nouvelle classe : annoncé dès son départ, fêté à son entrée en ville (herald_entry).
func class_herald(a) -> void:
	herald_due[a.cls] = true
	message("Un premier %s est en route ! Il entrera en ville d'un instant à l'autre." % D.CLASSES[a.cls].n.to_lower(), 5)

## Entrée remarquée : la caméra zoome sur lui, il se présente, la ville l'acclame.
func herald_entry(a) -> void:
	herald_due.erase(a.cls)
	a.bub.alt_only = false
	a.say(U.pick({"guerrier": ["Il paraît qu'on forge des épées, ici ?", "Une épée, une bière, un donjon. Dans cet ordre."],
		"ranger": ["On m'a parlé d'arcs. Et de bière.", "Je viens pour l'archerie. Je reste pour la terrasse."],
		"magicien": ["Une baguette ? Ici ? Enfin la civilisation !", "Je sens de la mandragore. Bon signe."],
		"clerc": ["Un temple ! Les blessés seront bien gardés.", "Paix sur cette ville, et sur sa bière."]}.get(a.cls, ["Me voilà !"])), 5, "win")
	if main != null:
		main.zoom_on(a)
	set_focus(a)
	for i in 10:
		Fx.spark(a.g.position + Vector3(U.rnd(-1, 1), 1.5, U.rnd(-1, 1)))
	Fx.sfx("fanfare", a.g.position)
	message("%s, premier %s de la ville, fait son entrée !" % [a.name, D.CLASSES[a.cls].n.to_lower()], 5)
	_cheer(a.g.position, 30.0, 4)
	for b in advs:
		if b != a and b.g.visible and U.fdist(b.g.position, a.g.position) < 22 and randf() < 0.5:
			b.say(U.pick(["Hourra !", "Un vrai %s !" % D.CLASSES[a.cls].n.to_lower(), "Enfin du sérieux !", "Bienvenue !"]), 2.5, "win")
	later(8.0, func():
		if is_instance_valid(a.g):
			a.bub.alt_only = true)

## ----------------------------------------------------------- récolte à la main
## Gisement récoltable sous ce point (sorte de D.HARVEST), ou {} s'il n'y en a pas.
func harvest_spot(p: Vector3) -> Dictionary:
	for g in U.DEPOSITS:
		if D.HARVEST.has(g.k) and Vector2(p.x - g.c.x, p.z - g.c.z).length() < g.r + 1.0:
			return g
	return {}

## Recherche qui permet de récolter cette sorte à la main.
func harvest_research(k: String) -> String:
	for r in D.RESEARCH:
		if D.RESEARCH[r].get("harvest", "") == k:
			return r
	return ""

## Bâtiment le plus proche qui reçoit la récolte (fini, avec de la place), ou null.
func harvest_target(k: String, p: Vector3):
	var best = null
	for b in buildings:
		if b.id == D.HARVEST[k].to and b.build_k >= 1 and b.inp < b.cap("inp") and (best == null or U.fdist(b.pos, p) < U.fdist(best.pos, p)):
			best = b
	return best

## Clic gauche sur un gisement : commence la récolte (vrai si le clic est pris).
func start_harvest(p: Vector3) -> bool:
	var g := harvest_spot(p)
	if g.is_empty():
		return false
	var H: Dictionary = D.HARVEST[g.k]
	var r := harvest_research(g.k)
	if r != "" and not research.has(r):
		message("%s : la recherche « %s » apprendra à vos habitants quoi en faire (T)." % [U.cap(D.DEPOSIT_N[g.k]), D.RESEARCH[r].n], 4)
		return true
	if harvest_target(g.k, p) == null:
		message("Bâtissez d'abord une %s qui a de la place : la récolte y est portée." % D.B[H.to].name.to_lower() if find_b(H.to) == null else "%s pleine : attendez qu'elle consomme son stock." % D.B[H.to].name, 4)
		return true
	harvest = {"k": g.k, "p": Vector3(p.x, U.height_at(p.x, p.z), p.z), "t": 0.0, "spark": 0.0}
	return true

func stop_harvest() -> void:
	harvest = {}

## Avancement de la récolte : une unité par D.HARVEST.sec, portée tout de suite au bâtiment qui la transforme.
func step_harvest(dt: float) -> void:
	if harvest.is_empty():
		return
	var H: Dictionary = D.HARVEST[harvest.k]
	harvest.t += dt
	harvest.spark -= dt
	if harvest.spark <= 0:
		harvest.spark = 0.25
		Fx.spark(harvest.p + Vector3(U.rnd(-0.6, 0.6), 0.6, U.rnd(-0.6, 0.6)))
	if harvest.t < H.sec:
		return
	harvest.t = 0
	var b = harvest_target(harvest.k, harvest.p)
	if b == null:
		message("%s pleine : la récolte attendra." % D.B[H.to].name, 3)
		stop_harvest()
		return
	b.inp += 1
	b.draw_stock()
	Fx.sfx(H.sfx, harvest.p)
	Lbl.float_text(harvest.p + Vector3(0, 2.2, 0), H.txt, "w")
	Lbl.float_text(b.pos + Vector3(0, 3.6, 0), H.txt, "g")
	harvested[harvest.k] = harvested.get(harvest.k, 0) + 1

## Part de la récolte en cours (0 à 1), -1 sans récolte.
func harvest_k() -> float:
	return clampf(harvest.t / D.HARVEST[harvest.k].sec, 0, 1) if not harvest.is_empty() else -1.0

## ----------------------------------------------------------- recherche
func has_research(id: String) -> bool:
	return research.has(id)

## Vitesse des transporteurs (recherche « Transporteurs rapides »).
func haul_fast() -> float:
	return 1.0 + D.HAUL_FAST * research_rank("vitesse")

## Production de tous les bâtiments (recherche « Rendement »).
func prod_fast() -> float:
	return 1.0 + D.PROD_FAST * research_rank("rendement")

## Débit des rus (recherche « Courant des rus ») : vitesse du courant et cadence de versement.
func canal_fast() -> float:
	return 1.0 + D.CANAL_FAST * research_rank("debit_ru")

## Rang d'une recherche répétable (0 : jamais faite).
func research_rank(id: String) -> int:
	var v = research.get(id, 0)
	return 1 if v is bool else int(v)

## Déjà au maximum ? (une recherche répétable ne l'est qu'à son rang maximal `max`, s'il y en a un)
func research_done(id: String) -> bool:
	var R: Dictionary = D.RESEARCH[id]
	if not R.get("repeat", false):
		return research.has(id)
	return R.has("max") and research_rank(id) >= R.max

## Prix en récits ordinaires (research_rare : en récits peu communs) ; une recherche répétable double à chaque rang
## (`step` : augmente du prix de base à chaque rang).
func research_cost(id: String) -> int:
	return _rank_k(id, D.RESEARCH[id].get("cost", 0))

func research_rare(id: String) -> int:
	return _rank_k(id, D.RESEARCH[id].get("rare", 0))

func research_epic(id: String) -> int:
	return _rank_k(id, D.RESEARCH[id].get("epic", 0))

func _rank_k(id: String, n: int) -> int:
	if not D.RESEARCH[id].get("repeat", false):
		return n
	if D.RESEARCH[id].get("step", false):
		return n * (research_rank(id) + 1)
	return n * (1 << mini(research_rank(id), 30))

## Prix lisible : « 15 récits + 2 peu communs ».
func price_text(o: int, r: int, e: int = 0) -> String:
	var t: Array = []
	if o > 0:
		t.append("%d récit%s" % [o, "s" if o > 1 else ""])
	if r > 0:
		t.append("%d peu commun%s" % [r, "s" if r > 1 else ""])
	if e > 0:
		t.append("%d épique%s" % [e, "s" if e > 1 else ""])
	return " + ".join(t) if t.size() else "gratuit"

## Pourquoi la recherche est bloquée (vide si ses conditions sont remplies, prix mis à part).
func research_lock(id: String) -> String:
	if is_studying(id):
		return "Recherche en cours…"
	for r in D.RESEARCH[id].req:
		if not research.has(r):
			return "Recherche requise : %s" % D.RESEARCH[r].n
	if D.HERO_CHAINS.has(id) and not first_hero:
		return "Attirez un premier héros en ville"
	if D.HERO_CHAINS.has(id) and town_lv < D.TOWN_CLASS:
		return "Il faut au moins un %s (%d héros en ville)" % [town_name(D.TOWN_CLASS), D.TOWN[D.TOWN_CLASS][1]]
	if (id == "guerrier" or id == "ranger") and not research.has("boutique"):
		return "Recherche requise : Boutique (pour vendre leurs armes)"
	return ""

func research_afford(id: String) -> bool:
	return tales >= research_cost(id) and rare >= research_rare(id) and epic >= research_epic(id)

func can_research(id: String) -> bool:
	return not research_done(id) and research_lock(id) == "" and (paused.has(id) or research_afford(id))

func is_paused(id: String) -> bool:
	return paused.has(id)

## Met en pause la recherche en cours de cette file : son avancement est gardé, elle se reprend sans repayer.
func pause_study(slot: String) -> void:
	if not studies.has(slot):
		return
	var S: Dictionary = studies[slot]
	paused[S.id] = {"t": S.t, "len": S.len}
	studies.erase(slot)
	if hud:
		hud.render_tree()
		hud.render_study()

func do_research(id: String, instant := false) -> bool:
	if research_done(id):
		return false
	var lock := research_lock(id)
	if lock != "":
		message(lock + ".")
		return false
	var R: Dictionary = D.RESEARCH[id]
	# reprise d'une recherche en pause : déjà payée, elle repart de son avancement
	if paused.has(id) and not instant:
		var ps := study_slot(id)
		var cur := studying(ps)
		pause_study(ps)
		studies[ps] = {"id": id, "t": paused[id].t, "len": paused[id].len}
		paused.erase(id)
		message("Recherche reprise : %s (%d %%)%s." % [R.n, roundi(study_k(ps) * 100), "" if cur == "" else ", « %s » mise en pause" % D.RESEARCH[cur].n], 5)
		if hud:
			hud.render_tree()
			hud.render_study()
		return true
	var cost := research_cost(id)
	var rc := research_rare(id)
	var ec := research_epic(id)
	if paused.has(id):
		# terminée d'office (tests) : rien à repayer
		cost = 0
		rc = 0
		ec = 0
		paused.erase(id)
	if tales < cost or rare < rc or epic < ec:
		var miss: Array = []
		if tales < cost:
			miss.append("%d récit%s ordinaire%s (racontés en terrasse)" % [cost - tales, "s" if cost - tales > 1 else "", "s" if cost - tales > 1 else ""])
		if rare < rc:
			miss.append("%d récit%s peu commun%s (exploits du donjon des guerriers et rangers)" % [rc - rare, "s" if rc - rare > 1 else "", "s" if rc - rare > 1 else ""])
		if epic < ec:
			miss.append("%d récit%s épique%s (exploits du donjon des classes de niveau 2)" % [ec - epic, "s" if ec - epic > 1 else "", "s" if ec - epic > 1 else ""])
		message("Il manque " + " et ".join(miss) + ".")
		return false
	tales -= cost
	rare -= rc
	epic -= ec
	if hud: hud.bump_tales()
	if not instant:
		var slot := study_slot(id)
		var cur := studying(slot)
		pause_study(slot)
		var dur: float = cost * D.RESEARCH_SEC + (rc + 2 * ec) * D.RESEARCH_RARE_SEC
		studies[slot] = {"id": id, "t": 0.0, "len": maxf(dur, D.RESEARCH_MIN)}
		message("Recherche lancée : %s. %s" % [R.n, ("« %s » est mise en pause : reprenez-la quand vous voulez." % D.RESEARCH[cur].n) if cur != "" else ("Les récits circulent…" if slot == "heros" else "Les artisans s'y mettent…")], 5)
		if hud:
			hud.render_tree()
			hud.render_study()
		return true
	finish_research(id)
	return true

## File de recherche : une par branche (héros, ville, donjon), qui avancent en parallèle.
func study_slot(id: String) -> String:
	return D.RESEARCH[id].branch

## Recherche en cours dans cette file ("" si aucune).
func studying(slot: String) -> String:
	return studies[slot].id if studies.has(slot) else ""

func is_studying(id: String) -> bool:
	return studying(study_slot(id)) == id

## Avancement (0 à 1) et secondes restantes d'une file.
func study_k(slot: String) -> float:
	return clampf(studies[slot].t / studies[slot].len, 0, 1) if studies.has(slot) else 0.0

func study_left(slot: String) -> int:
	return ceili(studies[slot].len - studies[slot].t) if studies.has(slot) else 0

func step_study(dt: float) -> void:
	if studies.is_empty():
		return
	for slot in studies.keys():
		studies[slot].t += dt * Meteo.study_k(slot)
		if studies[slot].t >= studies[slot].len:
			var id: String = studies[slot].id
			studies.erase(slot)
			finish_research(id, true)
	if hud:
		hud.render_study()

## Recherche acquise : applique ses effets.
## announce : bannière de fin (recherche menée à son terme, pas les déblocages immédiats des tests).
func finish_research(id: String, announce := false) -> void:
	var R: Dictionary = D.RESEARCH[id]
	research[id] = research_rank(id) + 1 if R.get("repeat", false) else true
	Fx.sfx("research")
	var names: Array = R.ids.filter(func(b): return D.B.has(b)).map(func(b): return D.B[b].name)
	if id == "vitesse":
		message("Transporteurs rapides (rang %d/%d) : +%d %% de vitesse." % [research_rank(id), R.max, roundi(haul_fast() * 100 - 100)], 6)
	elif id == "rendement":
		message("Rendement (rang %d/%d) : +%d %% de production pour tous les bâtiments." % [research_rank(id), R.max, roundi(prod_fast() * 100 - 100)], 6)
	elif id == "debit_ru":
		message("Courant des rus (rang %d/%d) : +%d %% de débit." % [research_rank(id), R.max, roundi(canal_fast() * 100 - 100)], 6)
	elif id == "etages":
		message("Étages (rang %d/%d) : les bâtiments peuvent monter jusqu'au niveau %d." % [research_rank(id), R.max, research_rank(id) + 1], 6)
	elif id == "agrandir":
		message("Niveaux agrandis (rang %d) : chaque accès au donjon a désormais %d fois plus de places." % [research_rank(id), 1 << research_rank(id)], 6)
		for b in buildings:
			if b.floor_i > 0:
				b.draw_stock()
	elif R.branch == "donjon":
		var fi := D.floor_of(R.ids[0])
		message("Accès débloqué : niveau %d, %s. À bâtir : %s." % [fi + 1, D.FLOORS[fi].n, ", ".join(names)], 6)
	elif R.has("palier"):
		message("Palier franchi : %s. À bâtir : %s." % [R.n, ", ".join(names)], 8)
		if hud and announce:
			hud.reward("Palier franchi : %s !" % R.n, [["Météo", "le ciel se détraque dès que le mage est en poste"], ["Attaques", "les jaloux reviennent ; la jauge de menace réapparaît"], ["Sur ordre", "grande attaque de %d ennemis, repoussée par les héros" % D.SIEGE_N], ["À bâtir", "une seule tour, %d or" % D.B[R.ids[0]].cost]], 9.0, R.ids, R.ids)
	else:
		message("Recherche terminée : %s.%s" % [R.n, (" Débloqué : %s." % ", ".join(names)) if names.size() else ""], 6)
	if D.HAUL_IDS.has(id) or id == "balai_taverne":
		assign_jobs()
	if hud:
		hud.render_build()
		hud.render_tree()
		hud.on_research_done(id)
		if announce:
			# plus de bannière de fin de recherche : les cartes neuves gardent leur badge « Nouveau ! »
			hud.mark_new(R.ids.filter(func(x): return D.B.has(x)))

## Lignes de la bannière de fin de recherche : ce qu'elle apporte, chiffres à l'appui.
func research_lines(id: String, names: Array) -> Array:
	var R: Dictionary = D.RESEARCH[id]
	var lines := []
	if R.branch == "donjon" and R.ids.size():
		var fi := D.floor_of(R.ids[0])
		var F: Dictionary = D.FLOORS[fi]
		lines.append(["Niveau %d" % (fi + 1), F.n])
		lines.append(["Monstres", "niveau %d et plus" % F.base])
		lines.append(["Places par accès", str(D.ROOM.get(R.ids[0], 5))])
		lines.append(["Butin des héros", "×%.1f par rapport au niveau 1" % (F.loot * F.base / (D.FLOORS[0].loot * D.FLOORS[0].base))])
		lines.append(["À bâtir", ", ".join(names)])
	else:
		for b in R.ids:
			var ln := building_promise(b)
			if ln.size():
				lines.append(ln)
	if R.has("item"):
		var w: Dictionary = D.WEAPONS[R.wep]
		lines.append(["Objet fabriqué", "%s, vendu %d or" % [R.item, w.p]])
		if D.CLASS2.has(id):
			var rec: Dictionary = D.RECIPE[D.CLASS2[id].shop]
			lines.append(["Recette", " + ".join(rec.keys().map(func(k): return "%d %s" % [rec[k], D.KIND[k][1 if rec[k] > 1 else 0]]))])
			lines.append(["Promotion", "%s de niveau %d qui l'achètent" % [" et ".join(D.CLASS2[id].from.map(func(x): return D.CLASSES[x].n.to_lower() + "s")).capitalize(), D.PROMO_LV]])
		else:
			lines.append(["Le premier fabriqué attire", "les %ss" % R.n.to_lower()])
	if R.has("harvest"):
		lines.append(["En attendant la récolte automatique", "clic maintenu sur %s" % D.DEPOSIT_N[R.harvest]])
	# une classe ouvre les recherches de sa chaîne dans la branche Ville
	var opens: Array = D.RESEARCH.keys().filter(func(k): return D.RESEARCH[k].req.has(id) and D.RESEARCH[k].branch != R.branch)
	if opens.size():
		lines.append(["À rechercher dans la branche Ville", ", ".join(opens.map(func(k): return D.RESEARCH[k].n))])
	if D.CLASS_TALE.has(id):
		lines.append(["Leurs exploits au donjon", "des récits peu communs"])
	match id:
		"base":
			lines.append(["Héros débutants", "en route"])
		"mine", "bucheron":
			lines.append(["Récolte à la main", "plus nécessaire"])
		"agrandir":
			lines.append(["Places par accès", "×%d" % (1 << research_rank(id))])
		"vitesse":
			lines.append(["Vitesse des transporteurs", "+%d %% (rang %d sur %d)" % [roundi(haul_fast() * 100 - 100), research_rank(id), D.RESEARCH[id].max]])
		"rendement":
			lines.append(["Production de tous les bâtiments", "+%d %% (rang %d sur %d)" % [roundi(prod_fast() * 100 - 100), research_rank(id), D.RESEARCH[id].max]])
		"debit_ru":
			lines.append(["Débit des rus", "+%d %% (rang %d sur %d)" % [roundi(canal_fast() * 100 - 100), research_rank(id), D.RESEARCH[id].max]])
		"ponts":
			lines.append(["Outil Pont", "%d or, sur une route droite" % D.BRIDGE_COST])
			lines.append(["Dessous", "les follets passent sans croiser les héros"])
		"arsenal":
			lines.append(["La forge vend aussi", "haches, masses, lances, boucliers"])
		"transport", "transport_2", "transport_3", "transport_4", "transport_5":
			lines.append(["Transporteurs", "%d par bâtiment producteur, posé ou à venir" % (D.HAUL_IDS.find(id) + 1)])
	return lines

## « 2 minerais », « 1 lingot », « 3 bâtons étranges ».
func _n_of(n: int, w: String) -> String:
	if n < 2:
		return "%d %s" % [n, w]
	return "%d %s" % [n, " ".join(Array(w.split(" ")).map(func(x): return x if x.ends_with("s") or x.ends_with("x") else x + "s"))]

## Promesse chiffrée d'un bâtiment : ce qu'il produit, ou ce qu'il rapporte.
func building_promise(b: String) -> Array:
	if not D.B.has(b):
		return []
	var nm: String = D.B[b].name
	if D.GATHER.has(b):
		return [nm, "%s toutes les %d s" % [D.GATHER[b][1], D.GATHER[b][0]]]
	if D.RECIPE.has(b):
		var rec: Dictionary = D.RECIPE[b]
		return [nm, "%s → %s en %d s" % [" + ".join(rec.keys().map(func(k): return "%d %s" % [rec[k], D.KIND[k][1 if rec[k] > 1 else 0]])), String(D.TRANSFORM[b][3]).trim_prefix("+"), D.TRANSFORM[b][2]]]
	if D.TRANSFORM.has(b):
		var t: Array = D.TRANSFORM[b]
		var i: String = Building.STOCK_NAMES.inp.get(b, "?").to_lower().trim_suffix("s")
		var o: String = String(t[3]).trim_prefix("+1 ")
		return [nm, "%s → %s en %d s" % [_n_of(t[0], i), _n_of(t[1], o), t[2]]]
	var pr: int = D.B[b].get("price", 0)
	if D.ROOM.has(b) and pr > 0:
		return [nm, "%d places, %d or par client" % [D.ROOM[b], pr]]
	if D.ROOM.has(b):
		return [nm, "%d places" % D.ROOM[b]]
	if pr > 0:
		return [nm, "%d or par client" % pr]
	if b == "ferme":
		return [nm, "+%d vivres toutes les 30 s" % D.FARM_FOOD]
	return [nm, "à bâtir"]

## Bâtiment débloqué par la recherche ? (route et démolition sont toujours disponibles)
func bld_known(id: String) -> bool:
	if id == "pont":
		return research.has("ponts")
	if id == "canal" or id == "tourniquet":
		return research.has("canaux")
	if id == "ru_pont" or id == "ru_tunnel":
		return research.has("ru_liens")
	var r := D.research_of(id)
	return r == "" or research.has(r)

## Armes que la ville sait (ou saura) fabriquer ; sans « Arsenal varié », la forge se limite à l'épée.
## Sans atelier précisé, pas les objets des classes de niveau 2 (on ne les choisit pas en arrivant).
func weapons_known(shop: String = "") -> Array:
	return D.WEAPONS.keys().filter(func(w):
		return (D.WEAPONS[w].shop == shop if shop != "" else not D.WEAPONS[w].has("cls2") and not D.WEAPONS[w].has("legend")) and (w == "epee" or D.WEAPONS[w].shop != "forgeron" or research.has("arsenal")))

func add_tale(p: Vector3) -> void:
	tales += 1
	tales_total += 1
	Lbl.float_text(p + Vector3(0, 3.4, 0), "+1 récit", "lvl")
	if hud: hud.bump_tales()
	if tales_total == 1:
		message("Un récit de taverne ! Les histoires partagées en terrasse font avancer la branche Héros (touche T).", 7)

func hero_entered(a) -> void:
	if herald_due.has(a.cls):
		herald_entry(a)
	if first_hero or a.cls != "apprenti":
		return
	first_hero = true
	message("%s est votre premier héros ! Les chaînes Guerrier et Ranger sont accessibles dans l'arbre (T) ; le Magicien et le Prêtre viendront avec les récits peu communs." % a.name, 7)
	if hud: hud.render_tree()

## Un atelier vient de fabriquer un objet : le tout premier attire la classe de héros
## (classe de niveau 2 : il ouvre la promotion, sans arrivée directe).
func item_crafted(cls: String, p = null) -> void:
	class_rep(cls, D.CREP_CRAFT, p)
	if D.CLASS2.has(cls):
		if not unlocked.get(cls, false):
			unlocked[cls] = true
			var C: Dictionary = D.CLASSES[cls]
			var K: Dictionary = D.CLASS2[cls]
			var from: String = " et ".join(K.from.map(func(x): return D.CLASSES[x].n.to_lower() + "s"))
			var lines := [[C.why[0], C.why[1]], ["Promotion", "%s de niveau %d qui l'achètent" % [from.capitalize(), D.PROMO_LV]],
				["Bonus de classe", C.bonus], ["Prix", "%d or pièce, à la Boutique" % D.WEAPONS[K.wep].p]]
			if hud: hud.reward("Promotion possible : %s !" % C.n, lines, 7.0, cls)
			Fx.sfx("fanfare")
			message("%s en rayon : les %s aguerris (niveau %d) vont vouloir devenir %ss." % [D.WEAPONS[K.wep].n, from, D.PROMO_LV, C.n.to_lower()], 6)
		return
	if not unlocked[cls]:
		unlock_class(cls)
		if taverne() != null:
			later(4.0, func():
				spawn_adventurer(1, cls)
				class_herald(advs[advs.size() - 1]))

## Un héros vient d'être promu (classe de niveau 2) : la ville l'acclame, la caméra suit le tout premier.
func promoted(a, old: String) -> void:
	promos[a.cls] = promos.get(a.cls, 0) + 1
	var nm: String = D.CLASSES[a.cls].n.to_lower()
	a.say(U.pick({"paladin": ["Par la lumière… et par la masse !", "Je cogne, mais avec bénédiction.", "Le ciel est de mon côté. Et le métal aussi."],
		"arbaletrier": ["Fini le corps à corps : place au carreau !", "Je vise, je tire, je recharge. Je recharge encore.", "Ça, c'est une arme !"],
		"lamesort": ["L'épée dans une main, le grimoire dans l'autre. Et le bouclier ? Bonne question.", "Ma lame lit dans les pensées. Surtout les mauvaises.", "Tranchant ET érudit !"],
		"druide": ["Les ronces m'obéissent. Enfin, la plupart.", "Je sens la sève qui monte. Ou c'est la bière.", "Que les racines soient avec vous !"],
		"traqueur": ["Les morts n'ont qu'à bien se tenir. Debout, si possible.", "Un pieu, une prière, un problème de moins.", "La chasse est ouverte !"],
		"necro": ["Les âmes, c'est comme les chopes : on les collectionne.", "Ma lanterne brille. Ce n'est pas bon signe pour vous.", "Je parle aux morts. Ils sont plus polis que vous."]}.get(a.cls, ["Me voilà promu !"])), 4, "win")
	Lbl.float_text(a.g.position + Vector3(0, 3.0, 0), "Promu %s !" % nm, "lvl")
	for i in 12:
		Fx.spark(a.g.position + Vector3(U.rnd(-0.6, 0.6), U.rnd(0.4, 2.0), U.rnd(-0.6, 0.6)), true)
	Fx.sfx("fanfare" if promos[a.cls] == 1 else "research", a.g.position)
	if promos[a.cls] == 1:
		message("%s, ancien %s, devient le premier %s de la ville !" % [a.name, D.CLASSES[old].n.to_lower(), nm], 6)
		_cheer(a.g.position, 22.0, 3)
		if main != null:
			main.zoom_on(a)
	elif seen(a.g.position):
		message("%s devient %s." % [a.name, nm], 3)

## Aucun plafond d'aventuriers : seuls le rythme des arrivées (réputation) et les départs régulent la foule.
func spawn_adventurer(force_n: int = 0, force_cls: String = "") -> void:
	var base := cave.rating()
	var lvl0 := clampi(base + U.rndi(-1, 1), 1, 10)
	var n := force_n
	if n == 0:
		n = U.rndi(2, 5) if randf() < 0.45 else 1
	var ms := []
	for i in n:
		# débutants : poids 2 ; classes attirées : leur réputation (D.CREP_W points par unité de poids)
		var ws := {"apprenti": 2.0}
		for k in ["ranger", "guerrier", "magicien", "clerc"]:
			if unlocked[k]:
				ws[k] = crep[k] / D.CREP_W + Meteo.cls_extra(k)
		var cls: String = force_cls if force_cls != "" else _pick_w(ws)
		var lvl: int
		if cls == "apprenti":
			lvl = 0  # les débutants arrivent toujours niveau 0
		else:
			lvl = clampi(lvl0 + (U.rndi(-1, 0) if i else 0), 1, 10)
		var ren := randf() < 0.01 * Meteo.renown_k() or force_renown
		var pur := 15 + lvl * lvl * 10 + U.rndi(0, 15) + (25 if cls != "apprenti" else 20)
		if ren:
			lvl = mini(lvl0 + 5 + U.rndi(0, 2), 15)
			pur = (15 + lvl * lvl * 10) * 3
		var a := Adventurer.new(lvl, pur, U.SPAWN + Party.OFF[i % 5], cls, ren)
		if ren:
			city.renown = {"race": a.race, "name": a.name.replace("★", "").strip_edges()}
			a.say("Inclinez-vous : %s est en ville !" % a.name, 4, "win")
			message("Un Héros de Renom arrive : %s (niveau %d, bourse bien garnie) !" % [a.name, lvl], 6)
			Fx.sfx("fanfare")
		advs.append(a)
		adv_set[a] = true
		city.arrivals += 1
		ms.append(a)
	if n > 1:
		Party.new(ms)

func _pick_w(ws: Dictionary) -> String:
	var tot := 0.0
	for k in ws:
		tot += ws[k]
	var x := randf() * tot
	for k in ws:
		x -= ws[k]
		if x <= 0:
			return k
	return "apprenti"

func remove_adv(a) -> void:
	if a.party != null:
		a.party.remove(a)
	rep = clampf(rep + (a.sat - 50) / 15.0, 0, 100)
	city.left(a.left_why if a.left_why != "" else ("mecontent" if a.sat < 30 else "comble"))
	advs.erase(a)
	adv_set.erase(a)
	a.g.queue_free()
	if focus == a:
		set_focus(null)

## ----------------------------------------------------------- accès au donjon
## Accès qui convient le mieux à un héros ou à une compagnie : défi à sa mesure, classe à l'aise, trajet et file courts.
## can_line : accepte de faire la queue ; fuzz : part de caprice (0 pour un simple pronostic).
## Renvoie {f: niveau, b: bâtiment d'accès (null : par la grotte)}
func pick_access(ms: Array, can_line: bool = true, fuzz: float = 0.3) -> Dictionary:
	var best := {"f": 0, "b": null}
	var bs := -1e9
	var n := ms.size()
	var lv := 0.0
	for m in ms:
		lv += float(m.level) / n
	var opts := [best]
	for b in buildings:
		if b.floor_i > 0 and b.is_open() and n <= b.room() and cave.floors[b.floor_i].on and not access_refuses(b, ms):
			# « NE PAS TIRER » : une part des héros lit le panneau (pas dans un simple pronostic)
			if fuzz > 0 and randf() < D.acc(b.id, "shy", 0.0):
				continue
			opts.append({"f": b.floor_i, "b": b})
	for o in opts:
		var K: Dictionary = D.FLOORS[o.f]
		var s := 0.0
		if o.b != null:
			var waiting: int = o.b.line_count()
			if waiting > 0 or not o.b.has_room(n):
				if not can_line or waiting + n > D.LINE_MAX:
					continue
				s -= 0.15 + 0.06 * waiting
		var ch: Dictionary = cave.chance_at(ms, o.f, access_bonus(o.b, ms))
		s += 0.0 if ch.empty else 1.0 - absf(ch.chance - 0.65) * 1.5
		# un vétéran s'ennuie en haut, un débutant ne descend pas tout en bas
		s -= 0.1 * maxf(0, lv - K.base - 2) + 0.2 * maxf(0, K.base - lv - 2)
		if K.has("cls") or K.has("cls2"):
			s += 0.4 * ms.filter(func(m): return D.floor_fav(K, m.cls)).size() / n
		s -= U.fdist(ms[0].g.position, o.b.door() if o.b != null else cave.entrance) / 300.0
		s += randf() * fuzz
		if s > bs:
			bs = s
			best = o
	return best

## ----------------------------------------------------------- types d'accès (D.KINDS, D.ACCESS)
## Réussite ajoutée par l'entrée : son type, plus un bonus de classe ou de race.
func access_bonus(b, ms: Array) -> float:
	if b == null or not D.ACCESS.has(b.id) or ms.is_empty():
		return 0.0
	var s: float = D.acc(b.id, "pts", 0.0)
	var n := float(ms.size())
	var c = D.acc(b.id, "cls")
	if c != null:
		s += D.acc(b.id, "cls_pts", 0.0) * ms.filter(func(m): return m.cls == c).size() / n
	var r = D.acc(b.id, "race")
	if r != null:
		s += D.acc(b.id, "race_pts", 0.0) * ms.filter(func(m): return m.race == r).size() / n
	return s

## L'entrée refuse ce héros ou cette compagnie : trop faible pour sauter, ou tenue incorrecte.
func access_refuses(b, ms: Array) -> bool:
	var base: int = D.FLOORS[b.floor_i].base
	if D.acc(b.id, "min_lv", false) and ms.any(func(m): return m.level < base):
		return true
	return D.acc(b.id, "dress", false) and ms.any(func(m): return m.naked)

## Durée d'une visite au donjon selon l'entrée.
func access_stay(b) -> float:
	return D.acc(b.id, "stay", 1.0) if b != null and b.floor_i > 0 else 1.0

## ----------------------------------------------------------- droit d'entrée au donjon
func set_entry_fee(n: int) -> void:
	entry_fee = maxi(D.ENTRY_FEE_MIN, n)

## Prix d'entrée que le héros a trouvé correct.
func fee_fair(a) -> float:
	return (D.ENTRY_FAIR + a.level * D.ENTRY_FAIR_LV) * (2.0 if a.renown else 1.0)

## Le héros accepte-t-il de payer l'entrée ? Trop pauvre, ou prix au-delà du correct : il hésite, et au double il refuse.
func fee_accepts(a) -> bool:
	if a.purse < entry_fee:
		return false
	var t := fee_fair(a)
	return entry_fee <= t or randf() > (entry_fee - t) / t

## Le héros paie l'entrée en passant la porte (rien s'il n'a plus de quoi : il est déjà engagé).
func entry_pay(a, p: Vector3) -> void:
	if a.purse < entry_fee:
		return
	a.purse -= entry_fee
	add_gold(entry_fee, p, true, "entree")
	var t := fee_fair(a)
	if entry_fee > t * 0.5:
		a.mood(-minf(6.0, ceilf(6.0 * (entry_fee / t - 0.5))), "entree")

## Un héros franchit l'entrée : entretien, péage, frisson, effets propres.
func access_enter(b, a) -> void:
	if not D.ACCESS.has(b.id):
		return
	var top: Vector3 = b.pos + Vector3(0, 3.4, 0.6)
	var fee: int = D.acc(b.id, "fee", 0)
	if fee > 0 and gold >= fee:
		gold -= fee
		outgo["entretien"] = outgo.get("entretien", 0) + fee
		flow("or", -fee)
		Lbl.float_text(top, "-%d or" % fee, "r")
		if hud: hud.bump_gold()
	var toll: int = D.acc(b.id, "toll", 0)
	if toll > 0 and a.purse >= toll:
		a.purse -= toll
		add_gold(toll, top, false, "donjon")
	var md: float = D.acc(b.id, "mood", 0.0)
	if md != 0:
		a.mood(md, "frisson" if md > 0 else "soupe")
	var xc = D.acc(b.id, "xp_cls")
	if xc != null and a.cls == xc:
		a.gain_xp(1)
	var now := Time.get_ticks_msec() / 1000.0
	if D.acc(b.id, "cheer", 0) > 0 and now - float(b.get_meta("cheer_t", -99.0)) > 6.0:
		b.set_meta("cheer_t", now)
		Lbl.float_text(top, "Plouf !")
		_cheer(b.door(), 12.0, D.acc(b.id, "cheer", 0))
	var every: int = D.acc(b.id, "tales", 0)
	if every > 0:
		var nj: int = b.get_meta("jumps", 0) + 1
		b.set_meta("jumps", nj)
		if nj % every == 0:
			tales += 1
			tales_total += 1
			Lbl.float_text(top, "+1 récit", "g")
			if hud: hud.render_build()
	var ore: int = D.acc(b.id, "ore", 0)
	if ore > 0:
		var fd = null
		for x in buildings:
			if x.id == "fonderie" and x.is_open() and x.inp < x.cap("inp") and (fd == null or U.fdist(x.pos, b.pos) < U.fdist(fd.pos, b.pos)):
				fd = x
		if fd != null:
			fd.inp = mini(fd.cap("inp"), fd.inp + ore)
			fd.draw_stock()
			Lbl.float_text(fd.pos + Vector3(0, 3.4, 0.6), "+%d minerais" % ore, "g")

## Issue d'une expédition passée par l'entrée b : butin, retraite, XP en plus, effets à la sortie.
func access_result(b, ms: Array, r: Dictionary) -> Dictionary:
	if b == null or not D.ACCESS.has(b.id):
		return r
	r = r.duplicate()
	r.xp = D.acc(b.id, "xp", 0.0)
	if r.win:
		_drop_mat(b)
		Boss.on_dungeon_win()
		r.loot = ceili(r.loot * D.acc(b.id, "loot", 1.0))
		if D.acc(b.id, "bell", 0) > 0:
			Lbl.float_text(b.pos + Vector3(0, 4.0, 0.6), "Dong !")
			_cheer(b.door(), 20.0, D.acc(b.id, "bell", 0))
	else:
		r.safe = D.acc(b.id, "safe", false) or randf() < D.acc(b.id, "retreat", 0.0)
		var to = D.acc(b.id, "lost_to")
		if to != null:
			var tb = heal_b() if to == "temple" else open_b(to)
			if tb != null:
				r.to = tb.door()
	return r

## Victoire par un accès : parfois, son matériau remonte avec les héros (casse-cou : deux fois plus souvent).
func _drop_mat(b) -> void:
	for m in D.MATERIALS:
		if D.MATERIALS[m].from == b.id and randf() < D.MAT_DROP * (2.0 if D.acc(b.id, "kind", "") == "cas" else 1.0):
			add_mat(m, b.pos)

func add_mat(m: String, p = null) -> void:
	mats[m] = mats.get(m, 0) + 1
	if p != null:
		Lbl.float_text(p + Vector3(0, 4.0, 0), "+1 %s" % D.MATERIALS[m].n.to_lower(), "lvl")
		Fx.burst(p + Vector3(0, 2.5, 0), D.MATERIALS[m].col, 0.7)
	if mats[m] == 1 and not legend_seen.has(m):
		legend_seen[m] = true
		message("Les héros remontent du %s ! Ce matériau du donjon sert aux objets de légende (branche Ville)." % D.MATERIALS[m].n.to_lower(), 7)

## Premier objet de légende en rayon : annonce.
func legend_crafted(w: String) -> void:
	if legend_seen.has(w):
		return
	legend_seen[w] = true
	var W: Dictionary = D.WEAPONS[w]
	var C: Dictionary = D.CLASSES[W.legend]
	if hud: hud.reward("Objet de légende : %s !" % W.n, [["En rayon", "à la Boutique, %d or pièce" % W.p], ["Pour qui", "les %s de niveau %d" % [C.msg.trim_prefix("des "), D.LEGEND_LV]], ["Effet", "+%d de puissance" % W.pow]], 7.0, W.legend)
	Fx.sfx("fanfare")

## Un héros s'offre un objet de légende.
func legend_bought(a) -> void:
	legends[a.cls] = legends.get(a.cls, 0) + 1
	a.say(U.pick(["Il me va comme un gant. Un gant de légende.", "On chantera mon nom. Et le prix, aussi.", "Enfin une arme à ma hauteur !"]), 4, "win")
	Lbl.float_text(a.g.position + Vector3(0, 3.0, 0), "Objet de légende !", "lvl")
	for i in 14:
		Fx.spark(a.g.position + Vector3(U.rnd(-0.6, 0.6), U.rnd(0.4, 2.2), U.rnd(-0.6, 0.6)), i % 2 == 0)
	if legends.values().reduce(func(x, y): return x + y, 0) == 1:
		Fx.sfx("fanfare", a.g.position)
		message("%s brandit le premier objet de légende de la ville !" % a.name, 6)
	_cheer(a.g.position, 14.0, 3)

## Satisfaction offerte aux héros proches (cloche, plongeon).
func _cheer(p: Vector3, rad: float, n: float) -> void:
	for a in advs:
		if a.g.visible and U.fdist(a.g.position, p) < rad:
			a.mood(n, "spectacle")

## ----------------------------------------------------------- habitants
func add_villager(nm: String, tunic: int, p: Vector3, intro: String, from = null, magic: bool = false) -> Villager:
	var v := Villager.new(nm, tunic, p, intro, from, magic)
	if not magic:
		v.home = house_for(p)
	vills.append(v)
	return v

## ----------------------------------------------------------- maisons des feux follets
## Habitants logés dans la maison h.
func residents(h) -> Array:
	return vills.filter(func(v): return v.home == h and not v.gone)

func house_ok(h) -> bool:
	return buildings.has(h) and h.id == "maison" and h.connected and (h.build_k >= 1.0 or auto_entry)

## Maison libre la plus proche de p ; `near` : à D.HOUSE_R au plus (poste d'un employé). null : aucune.
func house_for(p: Vector3, near: bool = false):
	var best = null
	var bd := 1e9
	for h in buildings:
		if not house_ok(h) or residents(h).size() >= h.house_cap():
			continue
		var d := U.fdist(h.pos, p)
		if (not near or d <= D.HOUSE_R) and d < bd:
			bd = d
			best = h
	return best

## Lits libres dans toutes les maisons.
func free_beds() -> int:
	var n := 0
	for h in buildings:
		if house_ok(h):
			n += maxi(0, h.house_cap() - residents(h).size())
	return n

## Maison démolie : ses habitants cherchent un autre toit (à portée de leur poste), sinon quittent la ville.
func rehouse(h) -> void:
	for v in vills.duplicate():
		if v.home != h or v.gone:
			continue
		var nh = house_for(v.job.pos if v.job != null else v.g.position, v.job != null)
		if nh != null:
			v.home = nh
		else:
			evict(v)

## Plus de toit : l'habitant s'en va, son poste attend une nouvelle maison.
func evict(v) -> void:
	var b = v.job
	v.release()
	if v.carry > 0:
		v.carry = 0
		v.show_load()
	if v.w != null:
		v._end_work()
	if v.brk != null:
		v._end_break()
	v.home = null
	v.gone = true
	v.g.visible = true
	v.state = "gone"
	v.say(U.pick(["Plus de toit ? Je m'en vais.", "Dormir dehors ? Je suis un feu follet, pas un champignon !", "Adieu, la ville !"]), 4, "sad")
	if b != null and buildings.has(b):
		v.job = null
		if v.helper:
			b.helpers.erase(v)
		elif b.worker == v:
			b.worker = null
		b.draw_stock()
		Lbl.float_text(b.pos + Vector3(0, 3.8, 0), "Sans toit !", "r")
	message("%s n'a plus de maison et quitte la ville. Bâtissez une maison des follets à 10 cases au plus de son poste." % v.first, 5)

## Modes de test : une maison gratuite à portée du poste b, posée d'office (vrai si réussi).
func _auto_house(b) -> bool:
	# loin de la route principale et des gisements, où les tests posent leurs bâtiments ; puis une route des employés jusqu'au réseau
	var best = null
	var bs := -1e9
	var r := int(D.HOUSE_R) - 2
	for dx in range(-r, r + 1, 2):
		for dz in range(-r, r + 1, 2):
			var p := Vector3(roundf((b.pos.x + dx) / 2) * 2, 0, roundf((b.pos.z + dz) / 2) * 2)
			var d := U.fdist(p, b.pos)
			var front := p + Vector3(1, 0, D.half_of("maison") + 1)
			var sc := absf(p.z - U.RZ) - d * 0.3
			if sc > bs and d <= D.HOUSE_R - 1 and can_place(p, "maison") and not U.on_deposit(p, 8.0) and (SNET.has(rkey(front)) or can_road(front)):
				bs = sc
				best = p
	if best == null:
		return false
	var h := Building.new("maison", best.x, best.z)
	buildings.append(h)
	_lay_staff_path(best + Vector3(1, 0, D.half_of("maison") + 1), true)
	h.connected = linked_staff(h.pos, h.half)
	h.door_pos = road_door(h.pos, h.half)
	if h.door_pos == null:
		h.door_pos = staff_door_of(h.pos, h.half)
	return h.connected

func remove_villager(v) -> void:
	v.release()
	if v.brk != null and buildings.has(v.brk):
		v.brk.break_list().erase(v)
		v.brk.draw_stock()
	if v.scene != null:
		for sc in scenes:
			if sc.actors.has(v):
				sc.i = sc.lines.size()
				sc.t = 0.0
	vills.erase(v)
	if focus == v:
		set_focus(null)
	Fx.puff(v.g.position, "", 0xe8d8b8, 5)
	v.g.queue_free()

## Moral à zéro : l'habitant rend son tablier et quitte la ville. Un remplaçant reprend le poste après D.REHIRE s ;
## un transporteur parti est remplacé par un autre cousin.
func quit_job(v) -> void:
	if v.gone:
		return
	city.quits += 1
	v.gripe("demission")
	var b = v.job
	v.release()
	if v.carry > 0:
		v.carry = 0
		v.show_load()
	if v.w != null:
		v._end_work()
	if v.brk != null:
		v._end_break()
	v.gone = true
	v.g.visible = true
	v.state = "gone"
	v.say(U.pick(["J'en ai assez ! Je rends mon tablier !", "Débrouillez-vous avec vos héros !", "Je retourne chez ma mère. Elle, au moins, ne vomit pas dans la rue."]), 4, "sad")
	if b != null and buildings.has(b) and v.helper:
		v.job = null
		b.helpers.erase(v)
		b.hire_t = D.REHIRE
		b.draw_stock()
		Lbl.float_text(b.pos + Vector3(0, 3.8, 0), "Démission !", "r")
		message("%s rend son tablier : %s s'arrête en attendant un remplaçant (%d s)." % [v.first, b.d.name, int(D.REHIRE)], 6)
	elif b != null and buildings.has(b):
		v.job = null
		b.worker = null
		b.hire_t = D.REHIRE
		b.draw_stock()
		Lbl.float_text(b.pos + Vector3(0, 3.8, 0), "Démission !", "r")
		message("%s rend son tablier : %s ferme en attendant un remplaçant (%d s)." % [v.first, b.d.name, int(D.REHIRE)], 6)
	else:
		if v.post != null and buildings.has(v.post):
			v.post.haul_t = D.REHIRE
		message("%s, transporteur, rend son tablier. Un remplaçant arrivera dans %d s." % [v.first, int(D.REHIRE)], 5)

## Un habitant bousculé appelle la garde : le garde libre le plus proche (à 40 au plus) ramasse l'ivrogne.
func report_drunk(a, v) -> void:
	var gs := guard_list(true)
	if not a.arrestable() or gs.any(func(o): return o.catch == a or o.prisoner == a):
		return
	var best = null
	var bd := 40.0
	for gd in gs:
		var l := U.fdist(gd.g.position, a.g.position)
		if gd.free_guard() and l < bd:
			bd = l
			best = gd
	if best != null:
		best.catch = a
		v.say(U.pick(["Garde ! Par ici, un ivrogne !", "Je vous le signale, celui-là !", "GAAARDE !"]), 2.5)

## ----------------------------------------------------------- prison
## Poste de garde dont le secteur (D.PATROL_R) couvre p (null : aucun).
func post_near(p: Vector3):
	var best = null
	var bd := D.PATROL_R
	for b in buildings:
		var d := U.fdist(b.pos, p)
		if b.id == "poste" and d <= bd:
			bd = d
			best = b
	return best

## La prison b tourne-t-elle ? Reliée, geôlier au travail, dans le secteur d'un poste de garde.
func prison_ok(b) -> bool:
	return b != null and buildings.has(b) and b.id == "prison" and b.is_open() and post_near(b.pos) != null

## Prison ouverte la plus proche de p avec un cachot libre (null : aucune).
func prison_for(p: Vector3):
	var best = null
	var bd := 1e9
	for b in buildings:
		if prison_ok(b) and b.inmates.size() + b.res_in < D.PRISON_CAP:
			var d := U.fdist(b.pos, p)
			if d < bd:
				bd = d
				best = b
	return best

## Case de route des héros reliée la plus proche de p (p lui-même à défaut) : un prisonnier libéré y retrouve la rue.
func nearest_road(p: Vector3) -> Vector3:
	var best := p
	var bd := 1e9
	var c := cell_of(p)
	for dx in range(-24, 26, 2):
		for dz in range(-24, 26, 2):
			var q := c + Vector3(dx, 0, dz)
			if NET.has(rkey(q)) and not BRIDGES.has(rkey(q)):
				var d := U.fdist(q, p)
				if d < bd:
					bd = d
					best = q
	return best

## ----------------------------------------------------------- Fronde des Tabliers
## Moral moyen trop bas trop longtemps : le personnel pose les outils et manifeste devant la taverne.
func step_fronde(dt: float) -> void:
	if dry_t > 0: dry_t -= dt
	if arena_t > 0: arena_t -= dt
	if fronde.size():
		fronde.t += dt
		fronde.ms = fronde.ms.filter(func(v): return vills.has(v) and not v.gone)
		if fronde.ms.is_empty():
			fronde = {}
			if hud: hud.render_fronde()
		elif fronde.t > D.FRONDE_TIMEOUT:
			end_fronde("rien")
		return
	var m: float = city.staff_morale()
	var n: int = vills.filter(func(v): return not v.magic and not v.gone).size()
	if m >= 0 and m < D.FRONDE_BELOW and n >= D.FRONDE_MIN:
		city.low_t += dt
	else:
		city.low_t = 0.0
	if city.low_t >= D.FRONDE_HOLD and city.clock >= city.fronde_cd and taverne() != null:
		start_fronde()

func start_fronde() -> void:
	var tv = taverne()
	if tv == null or fronde.size():
		return
	# les gardes ne manifestent pas : c'est eux qu'on envoie
	var ms: Array = vills.filter(func(v): return not v.magic and not v.gone and not v.guard())
	if ms.is_empty():
		return
	var asks: Array = D.FRONDE_ASKS.filter(func(x): return x[0] != "bagarres" or find_b("arene") != null)
	fronde = {"t": 0.0, "ms": ms, "ask": U.pick(asks), "cost": D.FRONDE_PAY * ms.size()}
	city.frondes += 1
	city.low_t = 0.0
	var c: Vector3 = tv.door()
	for i in ms.size():
		var a := TAU * i / ms.size()
		ms[i].join_fronde(c + Vector3(cos(a), 0, sin(a)) * (1.6 + (i % 2) * 0.9))
	message("LA FRONDE DES TABLIERS ! %d habitants posent les outils devant la taverne. Ateliers à l'arrêt tant que vous n'avez pas répondu." % ms.size(), 8)
	Fx.sfx("research", c)
	if hud: hud.render_fronde()

## Réponse du joueur : « payer », « ceder », « gardes » (ou « rien » : ils se lassent).
func end_fronde(how: String) -> void:
	if fronde.is_empty():
		return
	var ms: Array = fronde.ms
	var gain := 0.0
	match how:
		"payer":
			if not spend(fronde.cost, "fronde"):
				return
			gain = D.FRONDE_GAIN
			message("Vous payez %d or : les tabliers rentrent au travail, ravis." % fronde.cost, 6)
		"ceder":
			if fronde.ask[0] == "prime" and not spend(5 * ms.size(), "fronde"):
				return
			gain = D.FRONDE_CEDE
			if fronde.ask[0] == "sec":
				dry_t = D.FRONDE_DRY
			elif fronde.ask[0] == "bagarres":
				arena_t = D.FRONDE_ARENA
			message("Vous cédez : %s. Les tabliers rentrent au travail." % fronde.ask[1].to_lower(), 6)
		"gardes":
			if guard_list().is_empty():
				return
			message("Les gardes dispersent la Fronde. Le travail reprend… dans un silence glacial.", 6)
		_:
			gain = -10.0
			message("Personne ne leur répond : les tabliers rentrent bredouilles, et le moral avec.", 6)
	for v in ms:
		if how == "gardes":
			v.mood(minf(0, D.FRONDE_CRUSH - v.morale), "fronde")
		else:
			v.mood(gain, "fronde")
		v.leave_fronde()
	fronde = {}
	city.fronde_cd = city.clock + D.FRONDE_CD
	if hud: hud.render_fronde()

## Chaque bâtiment relié à la route vient avec son employé, déjà sur le pas de la porte.
## ----------------------------------------------------------- niveaux de ville
func town_name(i: int = -1) -> String:
	return D.TOWN[town_lv if i < 0 else i][0]

## Le nombre de héros en ville fait monter la ville d'un niveau (jamais redescendre).
func step_town() -> void:
	while town_lv < D.TOWN.size() - 1 and advs.size() >= D.TOWN[town_lv + 1][1]:
		town_lv += 1
		var lines := [["Héros en ville", "%d" % advs.size()]]
		if town_lv == D.TOWN_CLASS:
			lines.append(["Classes de héros", "Guerrier et Ranger à rechercher (T)"])
		if town_lv == D.TOWN_WAVES:
			lines.append(["Attention", "vagues d'attaque et bagarres de rue" if D.WAVES else "bagarres de rue"])
		if town_lv < D.TOWN.size() - 1:
			lines.append(["Prochain niveau", "%s à %d héros" % [town_name(town_lv + 1), D.TOWN[town_lv + 1][1]]])
		Fx.sfx("fanfare", null)
		if hud:
			hud.reward("La ville devient : %s" % town_name(), lines, 6.0)
		else:
			print("[ville] ", town_name())

## Chargement d'une sauvegarde : les habitants sont rendus tels quels, aucune embauche pendant la pose.
var hold_jobs := false

func assign_jobs() -> void:
	if _linking or hold_jobs:
		return
	for b in buildings.duplicate():
		if b.id == "taverne" and b.build_k >= 1.0 and research.has("balai_taverne"):
			# recherche « Balais de taverne » : un balai enchanté qui nettoie le devant de la taverne
			b.brooms = b.brooms.filter(func(mb): return vills.has(mb))
			if b.brooms.is_empty():
				b.brooms.append(_wake_broom(b))
		if b.id == "balayeur" and b.connected and b.build_k >= 1.0:
			# niveaux de la cabane : un balai de plus par niveau
			b.brooms = b.brooms.filter(func(mb): return vills.has(mb))
			while vills.has(b.worker) and b.brooms.size() < b.lv - 1:
				b.brooms.append(_wake_broom(b))
		b.homeless = false
		# poste de garde : il lui faut aussi son entrée des employés reliée
		if b.needs and b.connected and not vills.has(b.worker) and b.hire_t <= 0 and (b.id != "poste" or b.entry_linked()):
			if b.id == "balayeur":
				# pas d'employé à la cabane du balayeur : un balai enchanté s'éveille et sort tout seul
				b.worker = _wake_broom(b)
				b.draw_stock()
				continue
			# un feu follet ne prend un poste qu'à portée d'une maison qui a un lit libre
			var h = house_for(b.pos, true)
			if h == null and auto_entry and _auto_house(b):
				h = house_for(b.pos, true)
			if h == null:
				b.homeless = true
				continue
			# la maison posée d'office a relancé assign_jobs (compute_net) : le poste est peut-être déjà pourvu
			if vills.has(b.worker):
				continue
			var v := add_villager(D.wisp_name(), U.pick(D.TUNICS), h.door(), "Je prends le poste à : %s !" % b.d.name)
			v.home = h
			v.job = b
			v.state = "toWork"
			b.worker = v
			b.draw_stock()
		_assign_helpers(b)
		_assign_haulers(b)

## Un feu follet de plus par niveau du bâtiment (logé à portée, comme l'employé).
func _assign_helpers(b) -> void:
	b.helpers = b.helpers.filter(func(v): return vills.has(v) and not v.gone)
	# niveau baissé ou poste démoli : rien à faire ; seulement quand l'employé principal est là
	if not b.connected or b.build_k < 1.0 or not vills.has(b.worker) or b.hire_t > 0:
		return
	while b.helpers.size() < b.staff_need():
		var h = house_for(b.pos, true)
		if h == null and auto_entry and _auto_house(b):
			h = house_for(b.pos, true)
		if h == null:
			b.homeless = true
			return
		b.helpers = b.helpers.filter(func(x): return vills.has(x) and not x.gone)
		if b.helpers.size() >= b.staff_need():
			return
		var v := add_villager(D.wisp_name(), U.pick(D.TUNICS), h.door(), "Je viens prêter main-forte à : %s !" % b.d.name)
		v.home = h
		v.job = b
		v.helper = true
		v.state = "toWork"
		b.helpers.append(v)

func _wake_broom(b) -> Villager:
	var mb := add_villager("%s le Balai" % U.pick(["Fridolin", "Brindille", "Balthazar", "Paillette", "Frotte-Pavé", "Plumeau", "Ramasse-Miette", "Poussière", "Escoubette"]), 0, b.door(), "Fsht ! Un balai enchanté s'éveille !", null, true)
	mb.job = b
	mb.state = "toWork"
	return mb

## ----------------------------------------------------------- transporteurs attitrés
## Paliers de la recherche « Transporteurs » : un transporteur par bâtiment producteur et par palier.
func haul_n() -> int:
	return D.HAUL_IDS.filter(func(r): return research.has(r)).size()

## Transporteurs vivants de b.
func haulers_of(b) -> Array:
	return b.haulers.filter(func(v): return vills.has(v) and not v.gone)

## Bâtiment producteur relié qui attend un transporteur (null : aucun).
func _post_wanting(p: Vector3):
	var best = null
	var bd := 1e9
	for b in buildings:
		if D.PRODUCERS.has(b.id) and b.connected and b.build_k >= 1.0 and b.haul_t <= 0 and haulers_of(b).size() < haul_n() and house_for(b.pos, true) != null:
			var d := U.fdist(b.pos, p)
			if d < bd:
				bd = d
				best = b
	return best

## Chaque bâtiment producteur reçoit ses transporteurs (logés à 10 cases au plus), dès la recherche et pour chaque bâtiment posé ensuite.
func _assign_haulers(b) -> void:
	if not D.PRODUCERS.has(b.id) or not b.connected or b.build_k < 1.0:
		return
	b.haulers = haulers_of(b)
	while b.haulers.size() < haul_n() and b.haul_t <= 0:
		var h = house_for(b.pos, true)
		if h == null and auto_entry and _auto_house(b):
			h = house_for(b.pos, true)
		if h == null:
			b.homeless = true
			return
		b.haulers = haulers_of(b)
		if b.haulers.size() >= haul_n():
			return
		var v := add_villager(D.wisp_name(), U.pick(D.TUNICS), h.door(), "Je livre pour : %s !" % b.d.name)
		v.home = h
		v.post = b
		b.haulers.append(v)

## Un héros reconverti devient transporteur d'un bâtiment qui en manque (sinon transporteur libre).
func give_post(v) -> void:
	var b = _post_wanting(v.g.position)
	if b == null:
		return
	v.post = b
	v.home = house_for(b.pos, true)
	b.haulers.append(v)

## Manque-t-il des transporteurs ? (après la recherche, un bâtiment producteur en attend un et une maison a un lit à portée)
func need_haulers() -> bool:
	return haul_n() > 0 and _post_wanting(U.TOWN_C) != null

## ----------------------------------------------------------- Tour du mage fou
## Grande attaque en cours (provoquée depuis la tour) et repos du mage avant la suivante.
var siege := false
## ruines des bâtiments détruits (scripts/ruine.gd) et offre « Tout réparer » après une bataille
var ruins: Array = []
## boss de fin de partie (scripts/boss.gd) : boss en ville, nombre de boss vaincus, boss annoncé et son décompte, repos du mage, victoires sur le dragon
var boss = null
var boss_lv := 0
var boss_i := -1
var boss_warn := -1.0
var boss_cd := 0.0
var dragon_wins := 0
var repair_ask := false
## pouvoirs de la tour (scripts/mage.gd) : folie du mage (0 à 100), sorts en cours et en recharge (id → secondes), commandes de météo récentes
var folie := 0.0
var spell_t := {}
var spell_cd := {}
var wx_orders := 0.0
var siege_cd := 0.0
var sieges := 0

## La Tour du mage fou achevée, son mage embauché (null sinon) : elle seule détraque la météo et réveille les vagues.
func mage():
	for b in buildings:
		if b.id == "magetour" and b.build_k >= 1.0 and b.worker != null:
			return b
	return null

func waves_on() -> bool:
	return mage() != null or (D.WAVES and town_lv >= D.TOWN_WAVES)

## Pourquoi le mage ne peut pas provoquer de grande attaque maintenant (vide : il peut).
func siege_why() -> String:
	if mage() == null:
		return "Le mage n'est pas à son poste."
	if countdown >= 0 or enemies.size() or boss_warn >= 0:
		return "Une attaque est déjà en cours."
	if siege_cd > 0:
		return "Le mage reprend son souffle : encore %d s." % ceili(siege_cd)
	return ""

func siege_size() -> int:
	return mini(D.SIEGE_N + D.SIEGE_STEP * sieges, D.SIEGE_MAX)

## Grande attaque : beaucoup d'ennemis, de trois côtés ; les héros de toute la ville accourent (D.SIEGE_R).
func start_siege() -> bool:
	var why := siege_why()
	if why != "":
		message(why, 3)
		return false
	siege = true
	Mage.add_folie(Mage.FOLIE.siege)
	wave += 1
	threat = 0
	countdown = D.SIEGE_WARN
	faction = U.pick(D.FACTIONS)
	var m = mage()
	Fx.puff(m.pos + Vector3(0, 7, 0), "Oups.", 0xc89af0, 14, true)
	Fx.sfx("gong")
	spawn_herald("Oyez ! Le mage a encore insulté quelqu'un : %s arrivent en nombre, %d au bas mot !" % [faction, siege_size()])
	message("Le mage fou a vexé tout le voisinage : grande attaque dans %d secondes !" % int(D.SIEGE_WARN), 6)
	return true

## ----------------------------------------------------------- vagues
func announce_wave() -> void:
	wave += 1
	threat = 0
	countdown = 30
	faction = U.pick(D.FACTIONS)
	spawn_herald("Oyez, oyez ! Par décret du parchemin n°4782, alinéa 12, sous-section B… %s attaquent dans 30 secondes !" % faction)
	message("Un héraut arrive avec de mauvaises nouvelles…")

func spawn_wave() -> void:
	var n := siege_size() if siege else mini(1 + wave, 6)
	var a := U.rnd(0, 6.28)
	for i in n:
		# grande attaque : trois colonnes, de trois côtés de la ville
		var ang := a + U.rnd(-0.35, 0.35) + (i % 3) * TAU / 3.0 * float(siege)
		var p := Vector3(2 + cos(ang) * (U.TOWN_R + 16), 0, sin(ang) * (U.TOWN_R + 16))
		if U.fdist(p, U.CAVE_POS) < 12:
			p += Vector3(-8, 0, 8)
		for t in 8:
			if U.lake_sd(p.x, p.z) > 2.0:
				break
			p = p.lerp(U.TOWN_C, 0.12)
		p.y = U.height_at(p.x, p.z)
		enemies.append(Enemy.new(p, wave))
	message("%s attaquent !" % U.cap(faction))
	Fx.sfx("gong")

func wave_won() -> void:
	waves_won += 1
	calm = 180
	Ruine.ask()
	if siege:
		siege = false
		sieges += 1
		siege_cd = D.SIEGE_CD
		tales += D.SIEGE_TALES
		tales_total += D.SIEGE_TALES
		rare += D.SIEGE_RARE
		rare_total += D.SIEGE_RARE
		message("Grande attaque repoussée : +%d récits, +%d récit peu commun. On en parlera longtemps." % [D.SIEGE_TALES, D.SIEGE_RARE], 6)
		if hud: hud.bump_tales()
	hud.banner("")
	message("La bière coule à nouveau !", 3)
	var g := 80 + 50 * wave
	var tv = taverne()
	var tp: Vector3 = tv.pos if tv != null else U.TOWN_C
	var extra := (g - D.WAVE_GOLD_MAX) / 100
	add_gold(mini(g, D.WAVE_GOLD_MAX), tp + Vector3(0, 4.5, 0), false, "vague")
	# au-delà du plafond, la victoire se raconte plus qu'elle ne se paie
	if extra > 0:
		tales += extra
		tales_total += extra
		Lbl.float_text(tp + Vector3(0, 5.6, 0), "+%d récit%s" % [extra, "s" if extra > 1 else ""], "lvl")
		if hud: hud.bump_tales()
	rep = clampf(rep + 5, 0, 100)
	for a in advs:
		if a.g.visible:
			a.mood(10, "vague")
			a.say(U.pick(["On a gagné !", "Tournée générale !", "Quelle ville !"]), 3, "win")
	hud.reward("Vague %d repoussée !" % wave, [["Butin des vaincus", "+%d or" % g], ["Réputation", "+5"], ["Les héros présents", "ravis"], ["Accalmie", "3 min"]], 6)
	Fx.sfx("fanfare")

func game_over() -> void:
	over = true
	var txt := "Les aventuriers iront boire ailleurs. Vous avez encaissé %d or et repoussé %d vague%s." % [earned, waves_won, "s" if waves_won > 1 else ""]
	later(1.2, func(): hud.show_over(txt))

## ----------------------------------------------------------- héraut
func spawn_herald(text: String) -> void:
	var c := Chars.make_char(0xf2c230)
	c.g.position = U.SPAWN
	world.add_child(c.g)
	var b: Node3D = c.b
	Gfx.part(b, Gfx.cyl(0.38, 0.38, 0.1, 14), 0x8a2a8a, 0, 1.4, 0)
	Gfx.part(b, Gfx.cyl(0.22, 0.25, 0.3, 14), 0x8a2a8a, 0, 1.58, 0)
	var plume := Gfx.part(b, Gfx.sph(0.14, 8), 0xffffff, 0.24, 1.78, -0.05)
	plume.scale = Vector3(0.6, 1.8, 0.6)
	plume.rotation.z = -0.5
	var scroll := Gfx.part(b, Gfx.box(0.6, 0.05, 0.03), 0xf6ebcd, 0, 0.62, 0.36)
	var bub := Lbl.bubble(c.g, 3.2)
	herald = {"c": c, "scroll": scroll, "bub": bub, "text": text, "state": "in", "w": 0.0, "t": 0.0}

func update_herald(dt: float) -> void:
	var h = herald
	if h == null:
		return
	h.t += dt
	var moving := false
	var hg: Node3D = h.c.g
	if h.state == "in":
		var tv = taverne()
		var dest: Vector3 = tv.door() + Vector3(2.2, 0, 0.8) if tv != null else U.TOWN_C
		moving = not Nav.move_to(hg, dest, 4.2, dt)
		if not moving:
			h.state = "read"
			h.w = 7.5
			h.bub.say(h.text, "herald")
			Fx.sfx("gong")
			var sc: Node3D = h.scroll
			anim(2.5, func(k: float):
				sc.scale.y = 1 + k * 34
				sc.position.y = 0.62 - k * 0.6)
	elif h.state == "read":
		h.w -= dt
		if h.w <= 0:
			h.state = "out"
			h.bub.say("… et c'est tout. Bonne journée !", "herald")
	else:
		moving = not Nav.move_to(hg, U.SPAWN, 4.2, dt)
		if not moving:
			hg.queue_free()
			herald = null
			return
		if h.t > 3:
			h.bub.show = U.fdist(hg.position, U.TOWN_C) < 14
	Chars.walk_anim(h.c, h.t, moving)

## ----------------------------------------------------------- saynètes
func at_tavern(a) -> bool:
	return not a.is_v and a.state == "inside" and a.tb != null and a.tb.id == "taverne"

func step_scenes(dt: float) -> void:
	var i := scenes.size() - 1
	while i >= 0:
		var sc: Dictionary = scenes[i]
		sc.t -= dt
		if sc.t > 0:
			i -= 1
			continue
		var gone := false
		for a in sc.actors:
			if not is_instance_valid(a.g) or not a.g.is_inside_tree() or not a.g.visible or (not vills.has(a) if a.is_v else not advs.has(a)):
				gone = true
		if sc.i >= sc.lines.size() or gone:
			# histoire racontée jusqu'au bout en terrasse : un récit de plus
			if sc.i >= sc.lines.size() and not gone:
				for a in sc.actors:
					if at_tavern(a):
						add_tale(a.g.position)
						break
				# discussion au grand air menée à son terme : un peu de bonheur
				for a in sc.actors:
					if not a.is_v and a.outing != "":
						a.mood(4, "balade")
			for a in sc.actors:
				a.scene = null
			scenes.remove_at(i)
			i -= 1
			continue
		var ln: Array = sc.lines[sc.i]
		sc.i += 1
		sc.actors[ln[0]].say(ln[1], 2.8)
		if ln.size() > 2:
			scene_fx(ln[2], sc.actors[ln[0]], sc.actors)
		sc.t = 3.0
		i -= 1
	scene_t -= dt
	if scene_t > 0:
		return
	scene_t = U.rnd(2, 4)
	var pool := []
	for a in advs:
		if a.g.visible and a.scene == null and a.state == "inside":
			pool.append(a)
	for v in vills:
		if v.g.visible and v.scene == null and v.state == "idle" and v.idle_to == null:
			pool.append(v)
	pool.shuffle()
	# au grand air, les saynètes ont leurs propres places : elles ne prennent pas celles de la taverne
	var outs := pool.filter(func(x): return not x.is_v and x.outing != "")
	if outs.size() and scenes.filter(func(sc): return sc.get("out", false)).size() < 3:
		_outdoor_scene(outs)
	if scenes.filter(func(sc): return not sc.get("out", false)).size() >= 3:
		return
	pool = pool.filter(func(x): return not outs.has(x))
	# les clients de la taverne parlent en premier : ce sont leurs histoires qui comptent
	pool = pool.filter(at_tavern) + pool.filter(func(x): return not at_tavern(x))
	for a in pool:
		var b = null
		for x in pool:
			if x != a and U.fdist(x.g.position, a.g.position) < 4.5:
				b = x
				break
		if b == null:
			continue
		var actors := [a, b]
		var set_name := "gen"
		if a.is_v and b.is_v:
			set_name = "vv"
		elif a.is_v or b.is_v:
			set_name = "vill"
			actors = [a, b] if a.is_v else [b, a]
		elif a.injured != b.injured:
			set_name = "shame"
			actors = [b, a] if a.injured else [a, b]
		elif a.party != null and a.party == b.party and randf() < 0.6:
			set_name = "party"
		elif randf() < 0.6:
			var has := func(r: String): return a if a.race == r else (b if b.race == r else null)
			var other := func(x): return b if x == a else a
			var e = has.call("elfe") if has.call("elfe") != null else (has.call("elfe_bois") if has.call("elfe_bois") != null else has.call("elfe_noir"))
			var n = has.call("nain")
			var o = has.call("orc")
			var l = has.call("lezard")
			if e != null and n != null and e != n:
				set_name = "elfnain"
				actors = [e, n]
			elif o != null and other.call(o).race != "orc":
				set_name = "orc"
				actors = [o, other.call(o)]
			elif l != null and other.call(l).race != "lezard":
				set_name = "lezard"
				actors = [other.call(l), l]
			elif a.cls == "clerc" or b.cls == "clerc":
				set_name = "soin"
				actors = [a, b] if a.cls == "clerc" else [b, a]
			elif a.cls == "magicien" or b.cls == "magicien":
				set_name = "mage"
				actors = [a, b] if a.cls == "magicien" else [b, a]
		_start_scene(actors, U.pick(D.SCENES[set_name]))
		return

## Une saynète parmi les héros qui flânent (pool : héros au lac ou dans les prés).
func _outdoor_scene(pool: Array) -> void:
	for a in pool:
		var out: String = a.outing
		var b = null
		for x in pool:
			if x != a and x.outing == out and U.fdist(x.g.position, a.g.position) < 4.5:
				b = x
				break
		if b == null:
			# seul au bord de l'eau ou dans l'herbe : il se parle à lui-même
			if randf() < 0.3:
				var solo: Array = D.SCENES["solo_" + out].filter(func(l): return _scene_ok(l, [a]))
				if solo.size():
					outings.solo += 1
					_start_scene([a], U.pick(solo), true)
					return
			continue
		# saynète du lac ou du pré, selon ce qu'il y a autour (canards, lapin, nain…)
		var opts := []
		for l in D.SCENES[out]:
			for ord in [[a, b], [b, a]]:
				if _scene_ok(l, ord):
					opts.append([l, ord])
					break
		if opts.size():
			var o: Array = U.pick(opts)
			outings.sayn += 1
			_start_scene(o[1], o[0], true)
			return

func _start_scene(actors: Array, lines: Array, outdoor: bool = false) -> void:
	for x in actors:
		x.scene = true
		x.idle_to = null
	if actors.size() > 1:
		U.face(actors[0].g, actors[1].g.position)
		U.face(actors[1].g, actors[0].g.position)
	scenes.append({"actors": actors, "lines": lines, "i": 0, "t": 0.0, "out": outdoor})

## Condition d'une saynète au grand air (3e élément d'une réplique) pour ces acteurs.
func _scene_ok(lines: Array, actors: Array) -> bool:
	var fa = world.fauna
	var p: Vector3 = actors[0].g.position
	for ln in lines:
		if ln.size() < 3:
			continue
		match ln[2]:
			"canard":
				if not fa.ducks_near(p): return false
			"lapin":
				if fa.bunny_near(p) == null: return false
			"cerf":
				if not fa.deer_near(p): return false
			"nain":
				if actors[1].race != "nain" or actors[0].race == "nain": return false
			"lezard":
				if actors[1].race != "lezard" or actors[0].race == "lezard": return false
			"lessive":
				if not actors[1].naked or actors[0].naked: return false
	return true

## Effet d'une réplique au grand air : ricochets, poisson, canards, lapin, papillon, sieste.
func scene_fx(tag: String, a, actors: Array) -> void:
	var fa = world.fauna
	var p: Vector3 = a.g.position
	if not a.is_v:
		if tag == "zzz":
			for x in actors:
				if not x.is_v:
					x.anim.gesture(tag)
		else:
			a.anim.gesture(tag)
	var dir: Vector3 = a.out_look - p if not a.is_v and a.out_look != Vector3.ZERO else Vector3(sin(a.g.rotation.y), 0, cos(a.g.rotation.y))
	match tag:
		"ricochet":
			fa.skip_stone(p, dir, 7 if actors.size() > 1 else 1)
		"poisson":
			later(0.8, func(): fa.jump_near(p, dir))
		"canard":
			fa.lure_ducks(p)
		"lapin":
			later(1.2, func(): fa.scare_bunny(p))
		"papillon":
			fa.call_butterfly(actors[actors.size() - 1].g.position)
		"zzz":
			for x in actors:
				var q: Vector3 = x.g.position + Vector3(0, 2.3, 0)
				later(3.2, func(): Lbl.float_text(q, "Zzz…", "w"))

## ----------------------------------------------------------- flânerie (lac, prés)
## Un coin où flâner pour a : rive d'un lac ou pré sans bâtiment, près des routes et pas trop loin.
## Rejoint de préférence un héros qui flâne déjà, pour qu'ils discutent. {} si rien.
func stroll_spot(a, join: bool = true) -> Dictionary:
	var here: Vector3 = a.g.position
	var mates := [] if not join else advs.filter(func(x): return x != a and x.outing != "" and x.state == "inside" and x.scene == null and U.fdist(x.g.position, here) < 50)
	if mates.size() and randf() < 0.7:
		var m = U.pick(mates)
		var side := Vector3(cos(m.g.rotation.y), 0, -sin(m.g.rotation.y)) * (1.6 if randf() < 0.5 else -1.6)
		for q in [m.g.position + side, m.g.position - side, m.g.position + side * 0.7 - (m.out_look - m.g.position).normalized() * 1.2]:
			if _stroll_cell_ok(q, m.outing == "lac"):
				return {"p": q, "kind": m.outing, "look": m.out_look}
	if randf() < 0.6:
		var lk := _lake_spot(here)
		if not lk.is_empty():
			return lk
	return _meadow_spot(here)

## Case d'herbe libre, à plat, dans la ville.
func _stroll_cell_ok(q: Vector3, shore: bool) -> bool:
	if absf(q.x) > U.TOWN_R - 4 or absf(q.z) > U.TOWN_R - 4:
		return false
	var k := Nav.idx_of(q)
	if Nav.ncost(k, Nav.FREE) != 1 or Nav.RG[k] or Nav.OCC.has(k):
		return false
	if U.hill_h(q.x, q.z) > 0.25 or U.on_deposit(q, 2.5):
		return false
	# ni dans les bosquets de la ville (même règle que World : buissons loin des chemins)
	if Style.lush() and U.on_path(q.x, q.z) >= 8.0 and U.fbm(q.x * 0.07 + 3, q.z * 0.07) >= 0.44:
		return false
	var sd := U.lake_sd(q.x, q.z)
	# un pré, c'est de l'herbe : pas la terre nue qui borde la route principale
	return sd > 0.8 and (sd < 3.0 if shore else (sd > 6.0 and U.on_path(q.x, q.z) > 10.0))

## Aucun bâtiment à moins de r, mais une route à moins de near (pour rentrer vite).
func _quiet(q: Vector3, r: int, near: int) -> bool:
	var c := Nav.idx_of(q)
	var road := false
	for dz in range(-near, near + 1):
		for dx in range(-near, near + 1):
			var k := c + dz * Nav.GN + dx
			if k < 0 or k >= Nav.GN * Nav.GN:
				continue
			if maxi(absi(dx), absi(dz)) <= r and Nav.OCC.has(k):
				return false
			if Nav.walkable(k):
				road = true
	return road

func _reachable(from: Vector3, to: Vector3) -> bool:
	var s := Nav.idx_of(from)
	var e := Nav.idx_of(to)
	var ids := Nav.g_free.get_id_path(Vector2i(s % Nav.GN, s / Nav.GN), Vector2i(e % Nav.GN, e / Nav.GN))
	return ids.size() >= 2 and ids.size() < 60

func _lake_spot(here: Vector3) -> Dictionary:
	var lakes := U.LAKES.filter(func(l): return l.r >= 3.0 and U.fdist(l.c, here) < 60)
	if lakes.is_empty():
		return {}
	var l: Dictionary = U.pick(lakes)
	for t in 24:
		var ang := U.rnd(0, TAU)
		var d := Vector3(cos(ang), 0, sin(ang))
		# du centre vers la rive
		var q: Vector3 = l.c
		var ok := false
		for i in 80:
			q = Vector3(l.c.x, 0, l.c.z) + d * (i * 0.5)
			var sd := U.lake_sd(q.x, q.z)
			if sd > 1.4:
				ok = sd < 3.0
				break
		if not ok or not _stroll_cell_ok(q, true) or not _quiet(q, 1, 12) or not _reachable(here, q):
			continue
		var look := Wildlife.water_ahead(q, -d, 1.0)
		return {"p": Vector3(q.x, 0, q.z), "kind": "lac", "look": look if look != q else Vector3(l.c.x, 0, l.c.z)}
	return {}

func _meadow_spot(here: Vector3) -> Dictionary:
	for t in 30:
		var ang := U.rnd(0, TAU)
		var q := here + Vector3(cos(ang), 0, sin(ang)) * U.rnd(6, 34)
		if not _stroll_cell_ok(q, false) or not _quiet(q, 3, 5) or not _reachable(here, q):
			continue
		# pas collé à la route : au moins une case d'herbe tout autour
		var c := Nav.idx_of(q)
		if [c - 1, c + 1, c - Nav.GN, c + Nav.GN].any(func(k): return Nav.walkable(k)):
			continue
		var la := U.rnd(0, TAU)
		return {"p": q, "kind": "pre", "look": q + Vector3(cos(la), 0, sin(la)) * 4.0}
	return {}

## ----------------------------------------------------------- bagarres entre groupes
func step_brawls(dt: float) -> void:
	var i := brawls.size() - 1
	while i >= 0:
		var br: Dictionary = brawls[i]
		br.t -= dt
		var alive := func(ms: Array): return ms.filter(func(m): return advs.has(m) and m.bhp > 0)
		var A: Array = alive.call(br.am)
		var Bm: Array = alive.call(br.bm)
		var everyone: Array = br.am + br.bm
		if br.get("gather", false):
			br.gt += dt
			var spots: Array = br.spots
			var ok := true
			for m in everyone:
				if advs.has(m) and m.brawl == br and U.fdist(m.g.position, spots[everyone.find(m)]) > 0.8:
					ok = false
			if ok or br.gt > 25:
				br.gather = false
				br.t = br.dur
				Lbl.float_text(br.arena.pos + Vector3(0, 3, 0), "QUE LA BAGARRE COMMENCE !", "r")
				Fx.sfx("gong")
			i -= 1
			continue
		if br.guard == null and br.arena == null:
			# un garde de ronde à portée accourt et sépare les bagarreurs
			for gd in guard_list(true):
				if gd.free_guard() and everyone.any(func(m): return U.fdist(m.g.position, gd.g.position) < D.SIGHT + 3):
					br.guard = gd
					br.t = minf(br.t, 4)
					gd.intervene(br.am[0].g.position)
					break
		if br.t > 0 and A.size() and Bm.size():
			i -= 1
			continue
		brawls.remove_at(i)
		var win = br.bm if A.is_empty() else (br.am if Bm.is_empty() else null)
		var lose = br.bm if win == br.am else (br.am if win == br.bm else null)
		for m in everyone:
			if not advs.has(m):
				continue
			m.brawl = null
			m.bhp = 0
			m.c.b.rotation.z = 0
			m.c.b.position.y = 0
			m.bub.show = false
			if win != null and win.has(m): m.mood(5, "bagarre_gagnee")
			elif lose != null and lose.has(m): m.mood(-8, "bagarre")
			else: m.mood(-2, "bagarre")
			m.state = "idle"
			m.decide(false)
		if br.arena != null:
			var wp2 = br.a if win == br.am else (br.b if win == br.bm else null)
			rep = clampf(rep + 1, 0, 100)
			if G.buildings.has(br.arena):
				br.arena.fights += 1
				br.arena.draw_stock()
			if wp2 != null and wp2.ms.size():
				wp2.ms[0].say(U.pick(["Champions de la place !", "Qui veut la revanche ?", "Belle bagarre, sans rancune !"]), 3.5, "win")
			message("Place des Bagarres : %s l'emporte devant la foule !" % wp2.name if wp2 != null else "Place des Bagarres : match nul, la foule en redemande.", 4)
		elif br.guard != null:
			message("La garde sépare les bagarreurs. « Circulez ! »", 3)
			if br.am.size():
				br.am[0].say("C'est eux qui ont commencé !", 3)
		else:
			var wp = br.a if win == br.am else (br.b if win == br.bm else null)
			if wp != null and wp.ms.size():
				wp.ms[0].say(U.pick(["Cette ville est à nous !", "Et que ça vous serve de leçon !", "Qui veut encore une beigne ?"]), 3.5, "win")
			message("%s remporte la bagarre de rue !" % wp.name if wp != null else "Match nul dans la bagarre de rue. Tout le monde a mal.", 4)
		i -= 1
	brawl_t -= dt
	if brawl_t > 0 or brawls.size() or town_lv < D.TOWN_WAVES:
		return
	brawl_t = U.rnd(18, 30)
	var free := func(p): return p.ms.size() and p.ms.all(func(m): return m.g.visible and m.brawl == null and m.scene == null and m.state != "fight" and m.action != "leave" and m.state != "dungeonWait")
	var ps := parties.filter(free)
	var arena = null
	for x in buildings:
		if x.id == "arene" and x.connected and arena_t <= 0:
			arena = x
			break
	for a_i in ps.size():
		for b_i in range(a_i + 1, ps.size()):
			var a = ps[a_i]
			var b = ps[b_i]
			if arena == null and not a.ms.any(func(m): return b.ms.any(func(n): return U.fdist(m.g.position, n.g.position) < 9)):
				continue
			if randf() > (0.7 if arena != null else 0.5):
				continue
			var br := {"a": a, "b": b, "am": a.ms.duplicate(), "bm": b.ms.duplicate(), "dur": 16.0, "t": 16.0, "guard": null, "arena": arena, "gather": arena != null, "gt": 0.0, "spots": []}
			var ev: Array = br.am + br.bm
			for m in ev:
				m.step_out()
				m.brawl = br
				m.bhp = 15 + 5 * m.level + D.RACES[m.race].hp * 0.5
				m.state = "brawl"
				m.cd = U.rnd(0, 0.6)
				if arena != null:
					var side := -1.0 if br.am.has(m) else 1.0
					var k: int = (br.am if side < 0 else br.bm).find(m)
					br.spots.append(arena.pos + Vector3(side * 2.2, 0, (k - 2) * 1.2))
					m.pay(D.B.arene.price, "arene")
			if arena != null:
				a.ms[0].say(U.pick(["%s ! Rendez-vous à la Place des Bagarres !" % b.name, "On règle ça sur la place, %s !" % b.name]), 3.5)
				message("%s et %s filent à la Place des Bagarres !" % [a.name, b.name], 4)
				brawls.append(br)
				return
			a.ms[0].say(U.pick(["Hé, %s ! Cette grotte est à nous !" % b.name, "%s ? Bande de minables !" % b.name, "Vous nous piquez nos monstres !"]), 3)
			later(1.2, func():
				if b.ms.size():
					b.ms[0].say(U.pick(["Viens là, si t'es un héros !", "On va voir qui est le minable !", "BAGARRE !"]), 3))
			message("Bagarre de rue : %s contre %s !" % [a.name, b.name], 4)
			brawls.append(br)
			return

## ----------------------------------------------------------- routes
var ROADS := {}
var NET := {}
var dirt_mm: MultiMesh  # toutes les routes (terre battue), route principale comprise
## routes des employés (pavées, réservées aux feux follets) : clé → {i}
var SROADS := {}
## cases que les feux follets atteignent depuis la route principale (routes et routes des employés)
var SNET := {}
## ponts (recherche « Ponts ») : clé de la case → {"axis": 0 tablier le long de x, 1 le long de z ; "node"}.
## La route d'origine passe dessous (axe perpendiculaire), une autre passe dessus : pas de carrefour.
var BRIDGES := {}
## rampes des ponts (clé de la case → clé du pont) : les deux cases du tablier de part et d'autre de la route
## enjambée. Le tablier fait route à lui seul : rampes et pont se suivent tout droit, une rampe se raccorde
## aux routes voisines comme une case de route et sert de porte aux bâtiments qui la bordent.
var RAMPS := {}
## rus enchantés : case → {c, flow, turn, node, items, rot, spin} (voir Canal)
var CANALS := {}
## ponts et tunnels de ru : clé → lien (voir Canal.add_link) ; cases enjambées → {sorte → clé du lien}
var RU_LINKS := {}
var RU_SPAN := {}
## pont ou tunnel de ru en cours de pose : case de l'entrée (null : pas encore cliquée)
var ru_from = null
var staff_mm: MultiMesh
## matériau des routes des employés (aussi le pavage des cours de service, Building.entry_mark)
var staff_mat: Material
## modes de test : chaque entrée des employés est reliée d'office par une route des employés (`link_entry`)
var auto_entry := false
var _linking := false
var road_mask_img: Image
var road_mask: ImageTexture

func cell_of(p: Vector3) -> Vector3:
	return Vector3(floorf(p.x / 2) * 2 + 1, 0, floorf(p.z / 2) * 2 + 1)

func rkey(c: Vector3) -> String:
	return "%d,%d" % [roundi(c.x), roundi(c.z)]

func on_road(p: Vector3) -> bool:
	return ROADS.has(rkey(cell_of(p)))

func build_roads() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(2, 0.08, 2)
	road_mask_img = Image.create(Nav.GN, Nav.GN, false, Image.FORMAT_RGBA8)
	road_mask = ImageTexture.create_from_image(road_mask_img)
	if world.grass_mat != null:
		world.grass_mat.set_shader_parameter("mask", road_mask)
		world.grass_mat.set_shader_parameter("has_mask", true)
	# le sol est percé sous les canaux (alpha du masque)
	if world.ground_mat != null:
		world.ground_mat.set_shader_parameter("rmask", road_mask)
		world.ground_mat.set_shader_parameter("has_rmask", true)
	dirt_mm = MultiMesh.new()
	dirt_mm.transform_format = MultiMesh.TRANSFORM_3D
	dirt_mm.use_colors = true
	dirt_mm.mesh = box
	dirt_mm.instance_count = 9000
	dirt_mm.visible_instance_count = 0
	_road_mmi(dirt_mm, Style.road_material(false, road_mask) if Style.painted() else _dirt_mat())
	staff_mm = MultiMesh.new()
	staff_mm.transform_format = MultiMesh.TRANSFORM_3D
	staff_mm.use_colors = true
	staff_mm.mesh = box
	staff_mm.instance_count = 9000
	staff_mm.visible_instance_count = 0
	staff_mat = Style.road_material(true, road_mask) if Style.painted() else _dirt_mat()
	_road_mmi(staff_mm, staff_mat)

## Masque des routes : rouge = route, bleu = bâtiment (un texel par case).
func update_road_mask() -> void:
	if road_mask == null:
		return
	road_mask_img.fill(Color.BLACK)
	# vert : routes des employés (pavées, voir Style.road_material)
	for k in ROADS.keys() + SROADS.keys():
		var xz: PackedStringArray = k.split(",")
		road_mask_img.set_pixel((int(xz[0]) + Nav.GH - 1) / 2, (int(xz[1]) + Nav.GH - 1) / 2, Color(1, 1 if SROADS.has(k) else 0, 0))
	# bleu : emprise des bâtiments (l'herbe y disparaît, et s'écrase tout autour)
	for b in buildings:
		if world.has_method("clear_flora"):
			world.clear_flora(b.pos.x - b.half - 0.4, b.pos.z - b.half - 0.4, b.pos.x + b.half + 0.4, b.pos.z + b.half + 0.4)
		var px := roundi(b.pos.x)
		var pz := roundi(b.pos.z)
		for ox in range(-b.half + 1, b.half, 2):
			for oz in range(-b.half + 1, b.half, 2):
				var tx := (px + ox + Nav.GH - 1) / 2
				var tz := (pz + oz + Nav.GH - 1) / 2
				if tx >= 0 and tz >= 0 and tx < Nav.GN and tz < Nav.GN:
					var c := road_mask_img.get_pixel(tx, tz)
					c.b = 1.0
					road_mask_img.set_pixel(tx, tz, c)
	# cours de service : l'entrée des employés est pavée comme une route des employés, et le pavage
	# mord sur la bordure de l'emprise jusqu'à la porte de service
	for b in buildings:
		if b.entry_k < 0 or not b.entry_free():
			continue
		var ec := Nav.cell_pos(b.entry_k)
		_mask_or(ec, Color(1, 1, 0))
		var dir: Vector3 = b.pos - ec
		dir = Vector3(signf(dir.x), 0, 0) * 2 if absf(dir.x) > absf(dir.z) else Vector3(0, 0, signf(dir.z)) * 2
		_mask_or(ec + dir, Color(0, 0.8, 0))
	Canal.mask(road_mask_img)
	road_mask.update(road_mask_img)

func _mask_or(c: Vector3, add: Color) -> void:
	var tx := (roundi(c.x) + Nav.GH - 1) / 2
	var tz := (roundi(c.z) + Nav.GH - 1) / 2
	if tx < 0 or tz < 0 or tx >= Nav.GN or tz >= Nav.GN:
		return
	var c0 := road_mask_img.get_pixel(tx, tz)
	road_mask_img.set_pixel(tx, tz, Color(maxf(c0.r, add.r), maxf(c0.g, add.g), maxf(c0.b, add.b), c0.a))

func _road_mmi(mm: MultiMesh, mat: Material) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -1, -200), Vector3(400, 2, 400))
	world.add_child(mi)

## Terre battue : brun mêlé de mottes claires, cailloux et touffes sombres (texture en coordonnées monde).
func _dirt_mat() -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var base := Color("#9b7a4e")
	for y in 64:
		for x in 64:
			# bruit rendu raccordable (la texture se répète sans couture)
			var fx := x / 64.0
			var fy := y / 64.0
			var n := (U.fbm(x * 0.12, y * 0.12) * (1 - fx) * (1 - fy) + U.fbm((x - 64) * 0.12, y * 0.12) * fx * (1 - fy)
				+ U.fbm(x * 0.12, (y - 64) * 0.12) * (1 - fx) * fy + U.fbm((x - 64) * 0.12, (y - 64) * 0.12) * fx * fy)
			img.set_pixel(x, y, base.lerp(Color("#b8956a"), clampf(n, 0, 1) * 0.6).darkened(randf() * 0.07))
	for i in 40:
		var cx := randi() % 64
		var cy := randi() % 64
		var col := Color("#c9b28c") if randf() < 0.6 else Color("#6e5434")
		img.set_pixel(cx, cy, col)
		img.set_pixel((cx + 1) % 64, cy, col.darkened(0.15))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	Style.apply_mat(mat)
	return mat

## Les follets veulent être tranquilles : une maison ne touche aucune route des héros
## (ni rampe de pont), sur aucun de ses côtés ; les routes des employés, oui.
func hero_road_by(p: Vector3, h: float) -> bool:
	for k in ROADS.keys() + RAMPS.keys():
		var xz: PackedStringArray = k.split(",")
		var dx := absf(float(xz[0]) - p.x)
		var dz := absf(float(xz[1]) - p.z)
		if (dx < h + 1.01 and dz < h - 0.01) or (dz < h + 1.01 and dx < h - 0.01):
			return true
	return false

## Case de route des héros qui longerait une maison des follets.
func house_by(c: Vector3) -> bool:
	for b in buildings:
		if b.id == "maison":
			var dx := absf(b.pos.x - c.x)
			var dz := absf(b.pos.z - c.z)
			if (dx < b.half + 1.01 and dz < b.half - 0.01) or (dz < b.half + 1.01 and dx < b.half - 0.01):
				return true
	return false

func can_road(c: Vector3) -> bool:
	if absf(c.x) > U.TOWN_R - 1 or absf(c.z) > U.TOWN_R - 1 or ROADS.has(rkey(c)) or SROADS.has(rkey(c)):
		return false
	# une entrée des employés reste fermée aux héros
	if Nav.ENT.has(Nav.idx_of(c)):
		return false
	# entrée ou sortie d'un pont ou d'un tunnel de ru : on ne la couvre pas
	if Canal.is_mouth(rkey(c)):
		return false
	if U.fdist(c, U.CAVE_POS) < 9 or not U.land_ok(c, 1.0):
		return false
	for b in buildings:
		if absf(b.pos.x - c.x) < b.half and absf(b.pos.z - c.z) < b.half:
			return false
	return true

var road_last = null  # dernière case tracée pendant un glisser
var _calm_msg := 0  # pas de rappel « follets tranquilles » à chaque case d'un glisser

## Les chemins de terre se posent case par case (1×1), gratuitement.
func add_road(c: Vector3) -> void:
	# un pont reste tel quel : la route passe dessus
	if BRIDGES.has(rkey(c)):
		return
	# les follets veulent être tranquilles
	if house_by(c):
		if Time.get_ticks_msec() > _calm_msg:
			_calm_msg = Time.get_ticks_msec() + 4000
			message("Les follets veulent être tranquilles : pas de route des héros contre leur maison (une route des employés, oui).")
		return
	# une route des héros remplace la route des employés tracée là
	if SROADS.has(rkey(c)):
		_linking = true
		remove_staff_road(c)
		_linking = false
	if not can_road(c):
		return
	place_road(c, false)
	compute_net()
	Canal.refresh(c)
	Fx.sfx("road")

## Route des employés : mêmes règles qu'un chemin, case par case et gratuite ; les héros n'y passent pas.
func add_staff_road(c: Vector3) -> void:
	if not can_road(c):
		return
	var i := staff_mm.visible_instance_count
	staff_mm.set_instance_transform(i, Transform3D(Basis(), Vector3(c.x, 0.025, c.z)))
	staff_mm.set_instance_color(i, Color(0.82, 0.86, 0.95) if not Style.painted() else Color(1, 1, 1).darkened(randf() * 0.05))
	SROADS[rkey(c)] = {"i": i}
	if world.has_method("clear_flora"):
		world.clear_flora(c.x - 1.4, c.z - 1.4, c.x + 1.4, c.z + 1.4)
	Nav.set_staff(Nav.idx_of(c), true)
	staff_mm.visible_instance_count = i + 1
	compute_net()
	Canal.refresh(c)
	Fx.sfx("road")

func remove_staff_road(c: Vector3) -> void:
	var k := rkey(c)
	if not SROADS.has(k):
		return
	if BRIDGES.has(k):
		remove_bridge(c)
	var r: Dictionary = SROADS[k]
	var last := staff_mm.visible_instance_count - 1
	if r.i != last:
		staff_mm.set_instance_transform(r.i, staff_mm.get_instance_transform(last))
		staff_mm.set_instance_color(r.i, staff_mm.get_instance_color(last))
		for kk in SROADS:
			if SROADS[kk].i == last:
				SROADS[kk].i = r.i
				break
	SROADS.erase(k)
	Nav.set_staff(Nav.idx_of(c), RAMPS.has(k))
	staff_mm.visible_instance_count = last
	compute_net()
	Canal.refresh(c)

## Trace une route des employés de l'entrée de b jusqu'au réseau (modes de test) ; vrai si l'entrée est reliée.
func link_entry(b) -> bool:
	if b.entry_k < 0 or b.entry_linked() or not b.entry_free():
		return b.entry_linked()
	_lay_staff_path(Nav.cell_pos(b.entry_k), false)
	return b.entry_linked()

## Modes de test : une maison dont la route des employés vient d'être recouverte en retrace une.
func _relink_houses() -> void:
	for h in buildings:
		if h.id != "maison" or linked_staff(h.pos, h.half):
			continue
		for d in [Vector3(1, 0, h.half + 1), Vector3(-1, 0, -h.half - 1), Vector3(h.half + 1, 0, 1), Vector3(-h.half - 1, 0, -1)]:
			var c: Vector3 = h.pos + d
			if (SNET.has(rkey(c)) or can_road(c)) and _lay_staff_path(c, true):
				break
		h.connected = linked_staff(h.pos, h.half)
		h.door_pos = road_door(h.pos, h.half)
		if h.door_pos == null:
			h.door_pos = staff_door_of(h.pos, h.half)

## Retire les routes des employés sous l'emprise d'un bâtiment (modes de test).
func _clear_staff(p: Vector3, h: int) -> void:
	_linking = true
	for k in SROADS.keys():
		var xz: PackedStringArray = k.split(",")
		if absf(float(xz[0]) - p.x) < h and absf(float(xz[1]) - p.z) < h:
			remove_staff_road(Vector3(float(xz[0]), 0, float(xz[1])))
	_linking = false

## Route des employés la plus courte de la case start jusqu'au réseau des follets (start pavée aussi si `with_start`).
func _lay_staff_path(start: Vector3, with_start: bool) -> bool:
	if with_start and SNET.has(rkey(start)):
		return true
	var prev := {rkey(start): null}
	var q := [start]
	var goal = null
	while q.size() and goal == null:
		var c: Vector3 = q.pop_front()
		for dd in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
			var n: Vector3 = c + dd
			var k := rkey(n)
			if prev.has(k) or prev.size() > 4000:
				continue
			if SNET.has(k):
				prev[k] = c
				goal = c
				break
			if can_road(n):
				prev[k] = c
				q.append(n)
	if goal == null:
		return false
	_linking = true
	var c = goal
	while c != null and rkey(c) != rkey(start):
		add_staff_road(c)
		c = prev[rkey(c)]
	if with_start:
		add_staff_road(start)
	_linking = false
	compute_net()
	return true

func place_road(c: Vector3, is_main: bool) -> void:
	var mm := dirt_mm  # la route principale a le même aspect que les chemins du joueur
	var i := mm.visible_instance_count
	mm.set_instance_transform(i, Transform3D(Basis(), Vector3(c.x, 0.025, c.z)))
	mm.set_instance_color(i, Color(1, 1, 1).darkened(randf() * 0.06))
	ROADS[rkey(c)] = {"i": i, "main": is_main}
	if world.has_method("clear_flora"):
		world.clear_flora(c.x - 1.4, c.z - 1.4, c.x + 1.4, c.z + 1.4)
	Nav.set_road(Nav.idx_of(c), true)
	mm.visible_instance_count = i + 1

func pave_main() -> void:
	var add := func(q: Vector3):
		if absf(q.x) <= U.TOWN_R - 1 and absf(q.z) <= U.TOWN_R - 1 and U.fdist(q, U.CAVE_POS) >= 9 and not ROADS.has(rkey(q)):
			place_road(q, true)
	var x := -int(U.TOWN_R) + 1
	while x <= U.RX:
		add.call(Vector3(x, 0, U.RZ))
		x += 2
	# colonne vers la grotte, au nord ou au sud de la route
	var dir := 1 if U.CAVE_POS.z > U.RZ else -1
	var z := U.RZ - 2 if dir < 0 else U.RZ + 2
	while (U.CAVE_POS.z - z) * dir > 0:
		add.call(Vector3(U.RX, 0, z))
		z += 2 * dir
	compute_net()

## cases bordant un bâtiment (côté sud d'abord, puis est, ouest, nord)
## (le milieu d'un pont ne sert jamais de porte ; ses rampes, si)
func _edge(p: Vector3, h: int) -> Array:
	var out := []
	var px := roundi(p.x)
	var pz := roundi(p.z)
	for side in [[0, 1], [1, 0], [-1, 0], [0, -1]]:
		for o in range(-h + 1, h, 2):
			var c := Vector2i(px + o, pz + side[1] * (h + 1)) if side[0] == 0 else Vector2i(px + side[0] * (h + 1), pz + o)
			if not BRIDGES.has("%d,%d" % [c.x, c.y]):
				out.append(c)
	return out

func linked(p: Vector3, h: int) -> bool:
	for c in _edge(p, h):
		if NET.has("%d,%d" % [c.x, c.y]):
			return true
	return false

## Bordé par une case du réseau des feux follets (route ou route des employés reliée) ?
func linked_staff(p: Vector3, h: int) -> bool:
	for c in _edge(p, h):
		if SNET.has("%d,%d" % [c.x, c.y]):
			return true
	return false

## Entrepôt (D.STAFF_ONLY) : bordé par une route des employés reliée au réseau des follets ? (une route des héros ne compte pas)
func linked_depot(p: Vector3, h: int) -> bool:
	return depot_door_of(p, h) != null

func depot_door_of(p: Vector3, h: int):
	for c in _edge(p, h):
		var k := "%d,%d" % [c.x, c.y]
		if SROADS.has(k) and SNET.has(k):
			return Vector3(c.x, 0, c.y)
	return null

## Le bâtiment id posé en p serait-il relié ? (route ; route des employés aussi pour D.STAFF_LINK ; seulement elle pour D.STAFF_ONLY)
func link_of(id: String, p: Vector3, h: int) -> bool:
	if D.STAFF_SOLE.has(id):
		return linked_depot(p, h)
	return linked_staff(p, h) if D.STAFF_LINK.has(id) else linked(p, h)

## Case du réseau des feux follets qui sert de porte à un bâtiment relié par une route des employés (null si aucune).
func staff_door_of(p: Vector3, h: int):
	for c in _edge(p, h):
		if SNET.has("%d,%d" % [c.x, c.y]):
			return Vector3(c.x, 0, c.y)
	return null

## Case de route reliée qui sert de porte (null si aucune).
func road_door(p: Vector3, h: int):
	var fallback = null
	for c in _edge(p, h):
		var k := "%d,%d" % [c.x, c.y]
		if NET.has(k):
			return Vector3(c.x, 0, c.y)
		if fallback == null and ROADS.has(k):
			fallback = Vector3(c.x, 0, c.y)
	return fallback

## Quart de tour qui tourne la façade (+z des modèles) vers la route voisine ; null sans route.
## Entrepôt : vers sa route des employés ; D.STAFF_LINK : vers la route, sinon vers la route des employés.
func face_angle(p: Vector3, h: int, id := ""):
	var dp = depot_door_of(p, h) if D.STAFF_SOLE.has(id) else road_door(p, h)
	if dp == null and D.STAFF_LINK.has(id):
		dp = staff_door_of(p, h)
	if dp == null:
		return null
	var d: Vector3 = dp - p
	if absf(d.x) > absf(d.z):
		return PI / 2 * signf(d.x)
	return 0.0 if d.z > 0 else PI

func compute_net() -> void:
	NET = _flood(ROADS.keys().filter(func(k): return ROADS[k].main), false)
	# réseau des feux follets : la route, plus les routes des employés qui s'y raccordent
	SNET = _flood(NET.keys(), true)
	for b in buildings:
		var was: bool = b.connected
		b.connected = link_of(b.id, b.pos, b.half)
		b.door_pos = depot_door_of(b.pos, b.half) if D.STAFF_SOLE.has(b.id) else road_door(b.pos, b.half)
		if b.door_pos == null and D.STAFF_LINK.has(b.id):
			b.door_pos = staff_door_of(b.pos, b.half)
		b.face_road(true)
		b.place_entry()
		if not was and b.connected and not D.DECOR.has(b.id):
			Lbl.float_text(b.pos + Vector3(0, 4, 0), "Relié à la route !", "g")
		b.draw_stock()
	update_road_mask()
	Interdit.refresh()
	assign_jobs()
	if auto_entry and not _linking:
		for b in buildings.duplicate():
			if D.STAFF_IN.has(b.id) and b.connected and not b.entry_linked():
				link_entry(b)
			elif (b.id == "maison" or D.STAFF_SOLE.has(b.id)) and not b.connected:
				_lay_staff_path(b.pos + Vector3(1, 0, b.half + 1), true)

## Réseau atteint depuis `seeds` : routes des héros (staff : routes des employés aussi).
## Un pont ne fait pas carrefour : on le traverse tout droit, dans l'axe par lequel on y est entré ;
## la route du dessous (axe perpendiculaire au tablier) doit être du bon type, le tablier prolonge la route qui y mène.
func _flood(seeds: Array, staff: bool) -> Dictionary:
	var out := {}
	var seen := {}
	var q := []
	for k in seeds:
		if BRIDGES.has(k):
			# pont sur la route principale : on n'en repart que le long de la route du dessous
			if ROADS.has(k) and ROADS[k].main:
				out[k] = true
				q.append([k, 1 - BRIDGES[k].axis])
			continue
		out[k] = true
		q.append([k, -1])
	# une entrée des employés libre fait partie du réseau des follets : pavée comme une route des employés,
	# on peut la traverser pour aller plus loin (champ → entrée de la brasserie → route)
	var ents := {}
	if staff:
		for b in buildings:
			if b.entry_k >= 0 and b.entry_free():
				ents[rkey(Nav.cell_pos(b.entry_k))] = true
	var road := func(k: String) -> bool: return ROADS.has(k) or (staff and (SROADS.has(k) or ents.has(k))) or RAMPS.has(k)
	while q.size():
		var it: Array = q.pop_back()
		var parts: PackedStringArray = it[0].split(",")
		var x := int(parts[0])
		var z := int(parts[1])
		for dd in [[2, 0, 0], [-2, 0, 0], [0, 2, 1], [0, -2, 1]]:
			if it[1] >= 0 and dd[2] != it[1]:
				continue
			var k := "%d,%d" % [x + dd[0], z + dd[1]]
			var ax := -1
			if BRIDGES.has(k):
				ax = dd[2]
				# entrée par le dessous : la route qui passe sous le tablier doit être du bon type
				if ax != BRIDGES[k].axis and not road.call(k):
					continue
				if seen.has(k + "|%d" % ax):
					continue
				seen[k + "|%d" % ax] = true
			elif not road.call(k) or out.has(k):
				continue
			out[k] = true
			q.append([k, ax])
	return out

func can_bridge(c: Vector3) -> bool:
	return bridge_why(c) == ""

## Pourquoi on ne peut pas poser de pont ici (vide si on peut).
func bridge_why(c: Vector3) -> String:
	var k := rkey(c)
	if BRIDGES.has(k):
		return "Il y a déjà un pont ici."
	var ru: bool = CANALS.has(k) and not ROADS.has(k) and not SROADS.has(k)
	if ru and CANALS[k].turn:
		return "Pas de pont sur un tourniquet."
	if Canal.is_mouth(k):
		return "Pas de pont sur l'entrée ni la sortie d'un pont ou d'un tunnel de ru."
	if RU_SPAN.get(k, {}).has("ru_pont"):
		return "Un pont de ru passe déjà au-dessus."
	if not ru and not ROADS.has(k) and not SROADS.has(k):
		return "Un pont se pose sur une route ou un ru : la nouvelle route passera par-dessus."
	var nx := _road_at(c + Vector3(2, 0, 0)) or _road_at(c - Vector3(2, 0, 0))
	var nz := _road_at(c + Vector3(0, 0, 2)) or _road_at(c - Vector3(0, 0, 2))
	if ru:
		# un ru file le long de son courant ; le tablier l'enjambe en travers
		nx = CANALS[k].flow.x != 0
		nz = not nx
	if nx == nz:
		return "Il faut une route bien droite (pas un carrefour ni un bout de route)."
	# le tablier enjambe la route (ou le ru) : ses deux rampes doivent être libres
	var d := Vector3(0, 0, 2) if nx else Vector3(2, 0, 0)
	for s in [c + d, c - d]:
		if not can_road(s) or RAMPS.has(rkey(s)) or CANALS.has(rkey(s)):
			return "Les deux côtés du pont doivent être libres (ni bâtiment, ni eau, ni route, ni ru)."
		if house_by(s):
			return "Les follets veulent être tranquilles : pas de rampe de pont contre leur maison."
		if RU_SPAN.get(rkey(s), {}).has("ru_pont"):
			return "Un pont de ru passe au-dessus d'un côté du pont."
	if gold < D.BRIDGE_COST:
		return "Pas assez d'or (%d)." % D.BRIDGE_COST
	return ""

func _road_at(c: Vector3) -> bool:
	var k := rkey(c)
	return ROADS.has(k) or SROADS.has(k) or BRIDGES.has(k) or RAMPS.has(k)

func add_bridge(c: Vector3) -> void:
	var why := bridge_why(c)
	if why != "":
		message(why)
		return
	var k := rkey(c)
	# la route existante file le long d'un axe ; le tablier prend l'autre
	var along_x := _road_at(c + Vector3(2, 0, 0)) or _road_at(c - Vector3(2, 0, 0))
	if CANALS.has(k) and not ROADS.has(k) and not SROADS.has(k):
		along_x = CANALS[k].flow.x != 0
	var axis := 1 if along_x else 0
	gold -= D.BRIDGE_COST
	outgo["bâtiments"] = outgo.get("bâtiments", 0) + D.BRIDGE_COST
	var n := BMesh.bridge()
	n.position = Vector3(c.x, U.height_at(c.x, c.z), c.z)
	n.rotation.y = 0.0 if axis == 0 else PI / 2
	world.add_child(n)
	BRIDGES[k] = {"axis": axis, "node": n}
	# héros et follets peuvent fouler la case (dessus ou dessous) et les rampes
	for q in [c] + _ramps_of(c, axis):
		if q != c:
			RAMPS[rkey(q)] = k
			if world.has_method("clear_flora"):
				world.clear_flora(q.x - 1.2, q.z - 1.2, q.x + 1.2, q.z + 1.2)
		Nav.set_road(Nav.idx_of(q), true)
		Nav.set_staff(Nav.idx_of(q), true)
	Fx.sfx("build")
	for i in 6:
		Fx.puff(n.position + Vector3(U.rnd(-1.5, 1.5), 0.5, U.rnd(-1.5, 1.5)), "", 0xd8c8a0, 2)
	compute_net()
	message("Pont posé : tracez une route par-dessus, dans l'autre sens.", 4)

func remove_bridge(c: Vector3, refund := true) -> void:
	var k := rkey(c)
	if not BRIDGES.has(k):
		return
	var br: Dictionary = BRIDGES[k]
	if is_instance_valid(br.node):
		br.node.queue_free()
	BRIDGES.erase(k)
	for q in [c] + _ramps_of(c, br.axis):
		var qk := rkey(q)
		RAMPS.erase(qk)
		Nav.set_road(Nav.idx_of(q), ROADS.has(qk))
		Nav.set_staff(Nav.idx_of(q), SROADS.has(qk))
	if refund:
		gold += D.BRIDGE_COST
	compute_net()

## Les deux rampes d'un pont : de part et d'autre, dans l'axe du tablier (axis 0 : le long de x).
func _ramps_of(c: Vector3, axis: int) -> Array:
	var d := Vector3(2, 0, 0) if axis == 0 else Vector3(0, 0, 2)
	return [c - d, c + d]

## Pont sous la position p (null sinon).
func bridge_at(p: Vector3):
	if BRIDGES.is_empty():
		return null
	return BRIDGES.get(rkey(cell_of(p)))

## Hauteur du tablier à franchir pour qui avance de d en p (0 : pas sur un tablier ; on passe dessous
## quand on suit la route d'en bas). Tablier en dos d'âne sur trois cases, 1,7 au sommet.
func bridge_lift(p: Vector3, d: Vector3) -> float:
	if BRIDGES.is_empty():
		return 0.0
	for k in BRIDGES:
		var parts: PackedStringArray = k.split(",")
		var bx := float(parts[0])
		var bz := float(parts[1])
		var ax: int = BRIDGES[k].axis
		var along := p.x - bx if ax == 0 else p.z - bz
		var across := p.z - bz if ax == 0 else p.x - bx
		if absf(along) >= 3.0 or absf(across) >= 1.2:
			continue
		var da := absf(d.x) if ax == 0 else absf(d.z)
		var dc := absf(d.z) if ax == 0 else absf(d.x)
		if da < dc:
			return 0.0
		var t := along / 3.0
		return 1.7 * (1.0 - t * t)
	return 0.0

func remove_road(c: Vector3) -> void:
	var k := rkey(c)
	if not ROADS.has(k):
		return
	if BRIDGES.has(k):
		remove_bridge(c)
	var r: Dictionary = ROADS[k]
	var mm := dirt_mm
	var last := mm.visible_instance_count - 1
	if r.i != last:
		mm.set_instance_transform(r.i, mm.get_instance_transform(last))
		mm.set_instance_color(r.i, mm.get_instance_color(last))
		for kk in ROADS:
			if ROADS[kk].i == last:
				ROADS[kk].i = r.i
				break
	ROADS.erase(k)
	Nav.set_road(Nav.idx_of(c), RAMPS.has(k))
	mm.visible_instance_count = last
	compute_net()
	Canal.refresh(c)

## ----------------------------------------------------------- construction & sélection
var ghost: Node3D = null
var ghost_ok := false
var ghost_pos := Vector3.ZERO
var grid: MeshInstance3D
var foot: MeshInstance3D
var ghost_ok_m: StandardMaterial3D
var ghost_warn_m: StandardMaterial3D
var ghost_bad_m: StandardMaterial3D
var painting := false
## anneaux posés sur les gisements utiles au bâtiment en cours de pose
var dep_marks: Node3D = null

func build_tools() -> void:
	ghost_ok_m = Gfx.flat_mat(U.col(0x6dff7a), 0.45)
	ghost_warn_m = Gfx.flat_mat(U.col(0xffb03a), 0.45)
	ghost_bad_m = Gfx.flat_mat(U.col(0xff5a4a), 0.45)
	for m in [ghost_ok_m, ghost_warn_m, ghost_bad_m]:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	foot = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	foot.mesh = pm
	foot.material_override = ghost_ok_m
	foot.position.y = 0.06
	foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foot.visible = false
	world.add_child(foot)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var n := 56
	var s := 112.0
	for i in n + 1:
		var v := -s / 2 + s * i / n
		im.surface_add_vertex(Vector3(v, 0, -s / 2))
		im.surface_add_vertex(Vector3(v, 0, s / 2))
		im.surface_add_vertex(Vector3(-s / 2, 0, v))
		im.surface_add_vertex(Vector3(s / 2, 0, v))
	im.surface_end()
	grid = MeshInstance3D.new()
	grid.mesh = im
	grid.material_override = Gfx.flat_mat(Color.WHITE, 0.22)
	grid.position.y = 0.05
	grid.visible = false
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(grid)

func start_build(id: String) -> void:
	if over:
		return
	if not bld_known(id):
		message("À débloquer d'abord dans l'arbre de recherche (T) : %s." % D.RESEARCH[D.research_of(id)].n)
		return
	if id != "taverne" and id != "demolir" and id != "route" and id != "route_emp" and taverne() == null:
		message("D'abord la taverne ! On ne bâtit pas une ville sans bière.")
		return
	cancel_build()
	build_mode = id
	if D.PAINT.has(id):
		foot.scale = Vector3(2, 1, 2)
		foot.visible = true
		grid.visible = true
		hud.render_build()
		var tip: String = {"canal": "Glissez dans le sens du courant : depuis le flanc d'un producteur jusqu'au client (%d or la case). Échap pour finir." % D.CANAL_COST,
			"tourniquet": "Cliquez sur un canal pour y poser un tourniquet (%d or) : il partage les chargements entre ses sorties." % D.TOURNIQUET_COST,
			"ru_pont": "Cliquez l'entrée du pont de ru, puis sa sortie dans l'axe (%d cases au plus entre les deux, %d or la case). Le courant va de l'entrée vers la sortie." % [D.RU_LINK_MAX, D.RU_LINK_COST.ru_pont],
			"ru_tunnel": "Cliquez l'entrée du tunnel de ru, puis sa sortie dans l'axe (%d cases au plus entre les deux, %d or la case). Le courant va de l'entrée vers la sortie." % [D.RU_LINK_MAX, D.RU_LINK_COST.ru_tunnel],
			"pont": "Cliquez sur une route droite (%d or) : un pont l'enjambe, puis tracez une autre route par-dessus, dans l'autre sens. Pas de carrefour : les follets passent dessous sans croiser les héros. Échap pour finir." % D.BRIDGE_COST,
			"muraille": "Cliquez ou glissez pour bâtir la muraille (4 or + 1 pierre par bloc). Pensez aux portes ! Échap pour finir.",
			"demolir": "Cliquez sur un bâtiment ou une route pour le démolir : remboursé à 100 %. Glissez pour démolir plusieurs routes. Échap pour finir."}.get(id, "")
		if tip != "":
			message(tip, 6)
		return
	ghost = BMesh.make(id)
	_ghostify(ghost)
	world.add_child(ghost)
	_mark_deposits(D.DEPOSIT.get(id, ""))
	_mark_zones(id)
	var h := D.half_of(id) * 2
	foot.scale = Vector3(h + 0.3, 1, h + 0.3)
	foot.visible = true
	grid.visible = true
	hud.render_build()

## Anneaux verts sur les gisements de la sorte k (k vide : on les retire).
func _mark_deposits(k: String) -> void:
	if dep_marks != null and is_instance_valid(dep_marks):
		dep_marks.queue_free()
	dep_marks = null
	if k == "":
		return
	dep_marks = Node3D.new()
	world.add_child(dep_marks)
	for d in U.DEPOSITS:
		if d.k != k:
			continue
		var ring := TorusMesh.new()
		ring.inner_radius = d.r + 0.6
		ring.outer_radius = d.r + 1.0
		ring.rings = 32
		ring.ring_segments = 4
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.material_override = ghost_ok_m
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(d.c.x, U.height_at(d.c.x, d.c.z) + 0.15, d.c.z)
		m.scale = Vector3(1, 0.3, 1)
		dep_marks.add_child(m)

## Où poser id : terres fertiles éclairées, zones de chalandise des fournisseurs cerclées de vert.
func _mark_zones(id: String) -> void:
	Fertile.highlight(D.FERTILE.has(id))
	# poste d'un feu follet : zones des maisons qui ont un lit libre, en vert
	if D.needs_worker(id) and id != "balayeur":
		if dep_marks == null:
			dep_marks = Node3D.new()
			world.add_child(dep_marks)
		var any := false
		for h in buildings:
			if house_ok(h) and residents(h).size() < h.house_cap():
				Chaland.ring(h.pos, D.HOUSE_R, Chaland.VERT).reparent(dep_marks)
				any = true
		if not any:
			message("Aucune maison des follets n'a de lit libre : sans elle, %s n'aura pas d'employé." % D.B[id].name, 5)
	if (Chaland.supplier(id) == "" or Chaland.FREE.has(id)) and id != "prison":
		return
	if dep_marks == null:
		dep_marks = Node3D.new()
		world.add_child(dep_marks)
	var before := dep_marks.get_child_count()
	Chaland.mark(dep_marks, id)
	if dep_marks.get_child_count() == before:
		message(Chaland.why(id), 5)

func _ghostify(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.material_override = ghost_ok_m
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif c is Light3D or c is Label3D:
			c.visible = false
		_ghostify(c)

func _ghost_mat(n: Node, m: Material) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.material_override = m
		_ghost_mat(c, m)

func cancel_build() -> void:
	if ghost != null:
		ghost.queue_free()
	ghost = null
	ghost_rot = null
	for m in [ghost_ent, ghost_front]:
		if m != null:
			m.queue_free()
	ghost_ent = null
	ghost_front = null
	_mark_deposits("")
	Fertile.highlight(false)
	Chaland.follow("", null)
	foot.visible = false
	build_mode = ""
	ru_from = null
	grid.visible = false
	painting = false
	if hud: hud.render_build()

func snap(p: Vector3, id: String) -> Vector3:
	if D.half_of(id) % 2 == 0:
		return Vector3(roundf(p.x / 2) * 2, 0, roundf(p.z / 2) * 2)
	return Vector3(floorf(p.x / 2) * 2 + 1, 0, floorf(p.z / 2) * 2 + 1)

## Les accès au donjon et les tavernes se tiennent à distance.
func near_tavern(p: Vector3, id: String) -> bool:
	var access := D.floor_of(id) > 0
	if id != "taverne" and not access:
		return false
	return buildings.any(func(b): return (b.id == "taverne" if access else b.floor_i > 0) and U.fdist(b.pos, p) < D.ACCESS_GAP)

func can_place(p: Vector3, id: String) -> bool:
	var h := D.half_of(id)
	if absf(p.x) > U.TOWN_R - h or absf(p.z) > U.TOWN_R - h:
		return false
	if U.fdist(p, U.CAVE_POS) < 9.5 + h:
		return false
	if not U.land_ok(p, h):
		return false
	# les bâtiments peuvent se toucher (mitoyens), mais pas se chevaucher
	for b in buildings:
		if absf(b.pos.x - p.x) < b.half + h - 0.01 and absf(b.pos.z - p.z) < b.half + h - 0.01:
			return false
	for m in cave.floors[0].m:
		if U.fdist(m.home, p) < h + 1:
			return false
	for k in CANALS:
		var cp: Vector3 = CANALS[k].c
		if absf(cp.x - p.x) < h and absf(cp.z - p.z) < h:
			return false
	# pas encore de bâtiment sur un pont ou un tunnel de ru
	if Canal.spans(p, h):
		return false
	if near_tavern(p, id):
		return false
	# une seule Tour du mage fou par ville
	if id == "magetour" and find_b("magetour") != null:
		return false
	if D.DEPOSIT.has(id) and not U.near_deposit(p, h, D.DEPOSIT[id]):
		return false
	if D.FERTILE.has(id) and not U.fertile_ok(p, h):
		return false
	if id == "bains" and not U.near_water(p, h, D.BATH_WATER):
		return false
	if not Chaland.covered(p, id):
		return false
	if id != "porte":
		for k in ROADS:
			var xz: PackedStringArray = k.split(",")
			if absf(float(xz[0]) - p.x) < h and absf(float(xz[1]) - p.z) < h:
				return false
	# modes de test : les routes des employés tracées d'office cèdent la place (`_clear_staff`)
	for k in SROADS:
		var xz: PackedStringArray = k.split(",")
		if absf(float(xz[0]) - p.x) < h and absf(float(xz[1]) - p.z) < h and not auto_entry:
			return false
	for k in Nav.ENT:
		var e := Nav.cell_pos(k)
		if absf(e.x - p.x) < h and absf(e.z - p.z) < h:
			return false
	# ni sur un pont ni sur ses rampes
	for k in BRIDGES.keys() + RAMPS.keys():
		var xz: PackedStringArray = k.split(",")
		if absf(float(xz[0]) - p.x) < h and absf(float(xz[1]) - p.z) < h:
			return false
	if U.fdist(p, cave.entrance) < 2.5:
		return false
	if id == "maison" and hero_road_by(p, h):
		return false
	return true

func quarries() -> Array:
	return buildings.filter(func(b): return b.id == "carriere")

func stone_total() -> int:
	var t := 0
	for q in quarries():
		t += q.out
	return t

func use_stone(n: int) -> void:
	for q in quarries():
		var t := mini(n, q.out)
		q.out -= t
		n -= t
		q.draw_stock()
		if n == 0:
			break

func add_stone(n: int) -> bool:
	var qs := quarries()
	if qs.is_empty():
		return false
	qs[0].out += n
	qs[0].draw_stock()
	return true

## Prix en or : le premier exemplaire de certains bâtiments est gratuit.
func cost_of(id: String) -> int:
	if D.FIRST_FREE.has(id) and built.get(id, 0) == 0:
		return 0
	return D.B[id].cost

func can_afford(id: String) -> bool:
	return gold >= cost_of(id) and stone_total() >= D.B[id].get("stone", 0)

func paint_hover(c: Vector3) -> void:
	var m := build_mode
	foot.visible = true
	foot.scale = Vector3(2, 1, 2)
	foot.position = Vector3(c.x, 0.1, c.z)
	if m == "route" or m == "route_emp":
		foot.material_override = ghost_ok_m if (can_road(c) or (m == "route" and SROADS.has(rkey(c)) and not BRIDGES.has(rkey(c)))) and not (m == "route" and house_by(c)) else ghost_bad_m
	elif m == "canal":
		foot.material_override = ghost_ok_m if CANALS.has(rkey(c)) or (Canal.can_place(c) and gold >= D.CANAL_COST) else ghost_bad_m
	elif m == "tourniquet":
		foot.material_override = ghost_ok_m if CANALS.has(rkey(c)) else ghost_bad_m
	elif m == "ru_pont" or m == "ru_tunnel":
		if ru_from == null or ru_from == c:
			foot.material_override = ghost_ok_m if Canal.mouth_why(m, c) == "" else ghost_bad_m
		else:
			# de l'entrée au curseur : vert si le lien se pose
			var a: Vector3 = ru_from
			foot.position = Vector3((a.x + c.x) / 2, 0.1, (a.z + c.z) / 2)
			if absf(a.x - c.x) < 0.1 or absf(a.z - c.z) < 0.1:
				foot.scale = Vector3(absf(c.x - a.x) + 2, 1, absf(c.z - a.z) + 2)
			foot.material_override = ghost_ok_m if Canal.link_why(m, a, c) == "" else ghost_bad_m
	elif m == "pont":
		foot.material_override = ghost_ok_m if can_bridge(c) else ghost_bad_m
	elif m == "muraille":
		foot.material_override = ghost_ok_m if (can_place(c, "muraille") and can_afford("muraille")) else ghost_bad_m
	else:
		var b = Nav.OCC.get(Nav.idx_of(c))
		var r = ROADS.get(rkey(c))
		if r == null and SROADS.has(rkey(c)):
			r = {"main": false}
		if b != null:
			var h: float = b.half * 2 + 0.3
			foot.scale = Vector3(h, 1, h)
			foot.position = Vector3(b.pos.x, 0.12, b.pos.z)
			foot.material_override = ghost_warn_m if (b.id == "taverne" and count_b("taverne") <= 1) else ghost_bad_m
		elif r != null and not r.main:
			foot.material_override = ghost_bad_m
		elif CANALS.has(rkey(c)) or Canal.link_at(c) != "":
			foot.material_override = ghost_bad_m
		else:
			foot.visible = false

func paint_at(c: Vector3, dragging: bool) -> void:
	var m := build_mode
	if m == "route" or m == "route_emp":
		var put := add_road if m == "route" else add_staff_road
		# glisser vite saute des cases : on relie à la case précédente par un tracé en L (cases voisines par un côté)
		if dragging and road_last != null:
			var p: Vector3 = road_last
			while p.x != c.x:
				p.x += signf(c.x - p.x) * 2
				put.call(p)
			while p.z != c.z:
				p.z += signf(c.z - p.z) * 2
				put.call(p)
		else:
			put.call(c)
		road_last = c
		return
	if m == "pont":
		if not dragging:
			add_bridge(c)
		return
	if m == "canal":
		# le sens du tracé donne celui du courant : chaque pas réoriente la case quittée
		if dragging and road_last != null and road_last != c:
			var p: Vector3 = road_last
			while p.x != c.x or p.z != c.z:
				var s := Vector3(signf(c.x - p.x) * 2, 0, 0) if p.x != c.x else Vector3(0, 0, signf(c.z - p.z) * 2)
				var d := Vector2i(roundi(s.x / 2), roundi(s.z / 2))
				Canal.put(p, d)
				p += s
				Canal.put(p, d)
		elif not dragging:
			var old = CANALS.get(rkey(c))
			Canal.put(c, old.flow if old != null else Vector2i(1, 0))
		road_last = c
		return
	if m == "tourniquet":
		if not dragging:
			Canal.toggle_turn(c)
		return
	if m == "ru_pont" or m == "ru_tunnel":
		if dragging:
			return
		if ru_from == null:
			var why := Canal.mouth_why(m, c)
			if why != "":
				message(why)
				return
			ru_from = c
			message("Entrée posée : cliquez la sortie, dans l'axe (%d cases au plus entre les deux). Échap : annuler." % D.RU_LINK_MAX, 5)
		elif ru_from == c:
			ru_from = null
		elif Canal.add_link(m, ru_from, c):
			ru_from = null
		return
	if m == "muraille":
		if not can_place(c, "muraille"):
			return
		if not can_afford("muraille"):
			if Time.get_ticks_msec() - wall_warn > 2000:
				wall_warn = Time.get_ticks_msec()
				message("Plus de pierre ! Construisez ou faites tourner une carrière." if stone_total() < 1 else "Pas assez d'or.")
			return
		gold -= D.B.muraille.cost
		outgo["bâtiments"] = outgo.get("bâtiments", 0) + D.B.muraille.cost
		use_stone(1)
		var wb := Building.new("muraille", c.x, c.z)
		wb.paid = D.B.muraille.cost
		buildings.append(wb)
		Fx.sfx("build")
		compute_net()
		return
	var b = Nav.OCC.get(Nav.idx_of(c))
	if b != null and not dragging:
		demolish(b)
		return
	# un pont se démolit seul : la route du dessous reste
	if b == null and BRIDGES.has(rkey(c)):
		remove_bridge(c)
		return
	if b == null and SROADS.has(rkey(c)):
		remove_staff_road(c)
		return
	var r = ROADS.get(rkey(c))
	if r != null and b == null:
		if r.main:
			if not dragging:
				message("La route principale ne se démolit pas.")
			return
		remove_road(c)
		return
	# pont ou tunnel de ru : l'entrée ou la sortie, puis le pont (au-dessus), le ru, enfin le tunnel (dessous)
	if b == null:
		var lk := Canal.link_at(c)
		if lk != "":
			Canal.remove_link(lk)
			return
	if b == null and CANALS.has(rkey(c)):
		Canal.remove(c)

func demolish(b) -> void:
	if b.id == "taverne" and count_b("taverne") <= 1:
		message("On ne démolit pas la dernière taverne. C'est le cœur de la ville (et de la caisse).")
		return
	var st: int = b.d.get("stone", 0)
	b.remove()
	gold += b.paid
	if st:
		add_stone(st)
	Fx.puff(b.pos, "Démoli !", 0xb8a890, 10)
	Lbl.float_text(b.pos + Vector3(0, 2.5, 0), "+%d or%s" % [b.paid, (" +%d pierre%s" % [st, "s" if st > 1 else ""]) if st else ""], "g")
	hud.render_build()

## Orientation choisie pour le bâtiment en main (null : façade tournée vers la route, comme avant).
var ghost_rot = null
## repères du fantôme : entrée des employés (bleu, derrière) et façade des clients (or, devant)
var ghost_ent: Node3D = null
var ghost_front: Node3D = null

## R ou molette pendant la pose : quart de tour (dir = 1 ou -1).
func rotate_ghost(dir: int) -> void:
	if ghost == null or Site.FIXED.has(build_mode):
		return
	var base: float = ghost_rot if ghost_rot != null else ghost.rotation.y
	ghost_rot = wrapf(roundf(base / (PI / 2)) * (PI / 2) + dir * PI / 2, -PI, PI)
	ghost_move(ghost_pos)

## Angle du fantôme : choisi au clavier, sinon vers la route voisine.
func _ghost_angle(p: Vector3) -> float:
	if Site.FIXED.has(build_mode):
		return 0.0
	if ghost_rot != null:
		return ghost_rot
	var fa = face_angle(p, D.half_of(build_mode), build_mode)
	return fa if fa != null else 0.0

func ghost_move(p: Vector3) -> void:
	if ghost == null:
		return
	ghost_pos = snap(p, build_mode)
	Chaland.follow(build_mode, ghost_pos)
	ghost_ok = can_place(ghost_pos, build_mode)
	var gm: Material = ghost_bad_m
	if ghost_ok:
		gm = ghost_ok_m if (D.WALLISH.has(build_mode) or D.DECOR.has(build_mode) or link_of(build_mode, ghost_pos, D.half_of(build_mode))) else ghost_warn_m
	ghost.position = ghost_pos
	ghost.rotation.y = _ghost_angle(ghost_pos)
	var dir := Vector3(sin(ghost.rotation.y), 0, cos(ghost.rotation.y))
	var hh := D.half_of(build_mode) + 1
	if D.STAFF_IN.has(build_mode):
		if ghost_ent == null:
			ghost_ent = Building.entry_mark(0x2f7fc8, "Employés")
			world.add_child(ghost_ent)
		var c := cell_of(ghost_pos - dir * hh)
		ghost_ent.position = Vector3(c.x, U.height_at(c.x, c.z) + 0.02, c.z)
		ghost_ent.rotation.y = ghost.rotation.y
	# façade : là où les clients entrent et achètent (sauf décor, murailles et bâtiments sans façade)
	if not Site.FIXED.has(build_mode) and not D.DECOR.has(build_mode) and not D.WALLISH.has(build_mode):
		if ghost_front == null:
			ghost_front = Building.entry_mark(0xe0a020, "Porte" if D.STAFF_SOLE.has(build_mode) or D.STAFF_LINK.has(build_mode) else "Clients")
			world.add_child(ghost_front)
		var f := cell_of(ghost_pos + dir * hh)
		ghost_front.position = Vector3(f.x, U.height_at(f.x, f.z) + 0.02, f.z)
		ghost_front.rotation.y = ghost.rotation.y + PI
	foot.position = Vector3(ghost_pos.x, 0.06, ghost_pos.z)
	foot.material_override = gm
	_ghost_mat(ghost, gm)

func try_place() -> void:
	if not ghost_ok:
		var why := "Impossible de construire ici."
		if near_tavern(ghost_pos, build_mode):
			why = "Trop près : un accès au donjon et une taverne doivent garder leurs distances. Question d'odeur."
		elif U.on_deposit(ghost_pos, D.half_of(build_mode)):
			why = "On ne bâtit pas sur un gisement : il faut le laisser à portée de pioche ou de hache."
		elif not U.land_ok(ghost_pos, D.half_of(build_mode)):
			why = "On ne bâtit ni dans l'eau ni à flanc de colline."
		elif D.DEPOSIT.has(build_mode) and not U.near_deposit(ghost_pos, D.half_of(build_mode), D.DEPOSIT[build_mode]):
			why = "%s : à bâtir à côté d'%s (cerclé de vert)." % [D.B[build_mode].name, D.DEPOSIT_N[D.DEPOSIT[build_mode]]]
		elif D.FERTILE.has(build_mode) and not U.fertile_ok(ghost_pos, D.half_of(build_mode)):
			why = "%s : rien ne pousse ici. À bâtir entièrement sur une terre fertile (éclairée en vert)." % D.B[build_mode].name
		elif build_mode == "bains" and not U.near_water(ghost_pos, D.half_of(build_mode), D.BATH_WATER):
			why = "Des bains sans eau ? À bâtir au bord d'un lac."
		elif not Chaland.covered(ghost_pos, build_mode):
			why = Chaland.why(build_mode, ghost_pos)
		elif build_mode == "maison" and hero_road_by(ghost_pos, D.half_of(build_mode)):
			why = "Les follets veulent être tranquilles : leur maison ne touche aucune route des héros. Reliez-la par une route des employés."
		message(why)
		return
	var id := build_mode
	if D.B[id].get("stone", 0) > stone_total():
		message("Il faut %d pierres. Construisez une carrière !" % D.B[id].stone)
		return
	var price := cost_of(id)
	if not spend(price, "bâtiments"):
		return
	built[id] = built.get(id, 0) + 1
	if D.B[id].has("stone"):
		use_stone(D.B[id].stone)
	if auto_entry:
		_clear_staff(ghost_pos, D.half_of(id))
	var nb := Building.new(id, ghost_pos.x, ghost_pos.z)
	nb.paid = price
	if ghost_rot != null and not Site.FIXED.has(id):
		nb.set_facing(ghost_rot)
	if price == 0 and D.B[id].cost > 0:
		Lbl.float_text(nb.pos + Vector3(0, 4, 0), "Offerte !", "g")
	buildings.append(nb)
	Fx.sfx("build", nb.pos)
	# l'orientation choisie ne vaut que pour ce bâtiment : le suivant se tourne de nouveau seul vers la route
	ghost_rot = null
	compute_net()
	if auto_entry:
		_relink_houses()
		# un follet qui marchait sur la route des employés recouverte en sort
		for v in vills:
			if absf(v.g.position.x - nb.pos.x) < nb.half and absf(v.g.position.z - nb.pos.z) < nb.half:
				var q := nearest_road(v.g.position)
				v.g.position = Vector3(q.x, v.g.position.y, q.z)
				v.g.set_meta("nav", {})
	if not nb.connected and D.STAFF_SOLE.has(id):
		message("%s n'est relié à aucune route des employés : les feux follets n'y entreront pas. Les routes des héros ne comptent pas (touche E)." % D.B[id].name, 5)
	elif not nb.connected and not D.WALLISH.has(id) and not D.DECOR.has(id):
		message("Ce bâtiment (%s) n'est relié à aucune route : il ne fonctionnera pas. Pavez un chemin jusqu'à la route principale." % D.B[id].name, 5)
	if id == "taverne" and count_b("taverne") == 1:
		message("La taverne est ouverte ! Les premiers aventuriers arrivent.")
		spawn_t = 2
	if (id != "taverne" or count_b("taverne") > 1) and can_afford(id):
		hud.render_build()
	else:
		cancel_build()

func set_focus(a) -> void:
	if focus != null:
		focus.focus(false)
	focus = a
	Chaland.focus(a)
	if a != null:
		a.focus(true)
	if hud:
		if a is Building and a.floor_i > 0:
			hud.show_floor(a.floor_i)
		hud.show_info(a != null)

func clear_sel() -> void:
	for g in selected:
		g.sel(false)
	selected = []

## ----------------------------------------------------------- comptoir commercial
func sell(b, good: String, n: int, price: int) -> bool:
	if b == null or not b.connected:
		message("Le comptoir doit être relié à la route : les marchands ne marchent pas dans l'herbe.")
		return false
	var have: int = beer if good == "beer" else food
	if have < n:
		message("Pas assez de %s à vendre." % D.GOODS[good][1])
		return false
	if good == "beer":
		take_beer(n)
	else:
		food -= n
	add_gold(price, b.pos + Vector3(0, 3, 0), true, "comptoir")
	Fx.sfx("sell")
	return true

## ----------------------------------------------------------- niveaux des bâtiments
## Ferme : +50 nourriture par cycle ; bâtiments recevant du public (`D.PUBLIC`) : +50 % de capacité ; cabane du balayeur : +1 balai.
## Le bâtiment garde sa silhouette et gagne sa parure de niveau (`Parure.apply`).
func upgrade(b) -> bool:
	if b == null or b.build_k < 1.0 or b.max_lv() <= 1:
		return false
	var c: int = b.up_cost()
	if c == 0:
		message("%s est déjà aussi grand que possible." % b.name)
		return false
	if b.lv >= lv_cap(b):
		message("Niveau %d : il faut la recherche Étages, rang %d (arbre, branche Ville, touche T)." % [b.lv + 1, b.lv], 5)
		return false
	if not spend(c, "améliorations"):
		return false
	b.lv += 1
	assign_jobs()
	if b.staff_need() > 0:
		message("%s niveau %d : il faut %d feux follets pour le faire tourner." % [b.name, b.lv, b.staff_need() + 1], 5)
	if b.id == "champ":
		Lbl.float_text(b.pos + Vector3(0, 4, 0), "Champ niveau %d : %s !" % [b.lv, b.cap_text()], "lvl")
	elif b.id == "ferme":
		Lbl.float_text(b.pos + Vector3(0, 4, 0), "Ferme niveau %d : %d nourriture par cycle !" % [b.lv, b.farm_food()], "lvl")
	else:
		Lbl.float_text(b.pos + Vector3(0, 4, 0), "%s niveau %d : %s !" % [b.name, b.lv, b.cap_text()], "lvl")
	Parure.apply(b, true)
	b.draw_stock()
	Fx.sfx("coin")
	return true

## Niveau le plus haut permis par la recherche « Étages » (rang N : niveau N + 1).
func lv_cap(b) -> int:
	return mini(b.max_lv(), 1 + research_rank("etages"))

## ----------------------------------------------------------- nourriture
func step_food(dt: float) -> void:
	food_t += dt
	if food_t < D.FOOD_CYCLE:
		return
	food_t = 0
	day += 1
	var eaters := advs.filter(func(a): return a.entered and a.action != "leave")
	eaters.shuffle()
	var hungry := 0
	for a in eaters:
		if food > 0:
			var before := food
			food = maxi(0, food - Meteo.eat_k())
			flow("food", food - before)
			a.hungry = false
			if a.g.visible and randf() < 0.08:
				city.add_dirt(a.g.position, "os")
		else:
			a.hungry = true
			a.mood(-8, "faim")
			hungry += 1
			if randf() < 0.5:
				a.say(U.pick(["J'ai faim !", "Y'a rien à manger dans cette ville ?", "Mon ventre gargouille plus fort que les monstres."]), 3, "sad")
			a.gripe("faim")
	if hungry and Time.get_ticks_msec() - food_warn > 20000:
		food_warn = Time.get_ticks_msec()
		message("Plus de nourriture : %d aventurier%s affamé%s ! Construisez des fermes." % [hungry, "s" if hungry > 1 else "", "s" if hungry > 1 else ""], 5)

var food_warn := -100000

## ----------------------------------------------------------- paie
## Paie d'un cycle, par poste. Le balai enchanté travaille gratis ; les monstres des niveaux fermés ne sont pas payés.
func payroll() -> Dictionary:
	var r := {"employes": 0, "gardes": 0, "transporteurs": 0, "monstres": 0, "salaire": 0}
	var staff := 0
	var haul := 0
	var gds := 0
	for v in vills:
		if v.magic or v.gone:
			continue
		if v.guard():
			gds += 1
		elif v.job != null:
			staff += 1
		else:
			haul += 1
	# « l'administration » : plus la ville emploie de monde, plus chaque salaire coûte
	r.salaire = D.PAY.employe + staff / D.PAY_ADMIN
	r.employes = staff * r.salaire
	r.transporteurs = haul * D.PAY.transporteur
	if has_research("prime"):
		r.employes += staff * D.PRIME_PAY
		r.transporteurs += haul * D.PRIME_PAY
	r.gardes = gds * D.PAY.garde
	# les monstres du niveau 1 ne réclament rien tant qu'aucune chaîne n'a fabriqué son premier objet
	var paid_from := 0 if unlocked.values().has(true) else 1
	for f in range(paid_from, cave.floors.size()):
		if cave.floors[f].open:
			for m in cave.floors[f].m:
				r.monstres += D.PAY.monstre * m.level
	r.total = r.employes + r.gardes + r.transporteurs + r.monstres
	return r

## Toutes les D.PAY_CYCLE s, la ville paie tout son monde. Sans assez d'or : grève (bâtiments à l'arrêt,
## monstres à moitié de leur force), puis nouvel essai chaque seconde ; la paie due est versée dès que la caisse le permet.
func step_pay(dt: float) -> void:
	if not first_hero:
		return
	pay_t += dt
	if pay_t < (1.0 if strike else D.PAY_CYCLE):
		return
	pay_t = 0
	var n: int = payroll().total
	if n <= 0 or gold >= n:
		if n > 0:
			gold -= n
			outgo["paie"] = outgo.get("paie", 0) + n
			flow("or", -n)
			var tv = taverne()
			if tv != null:
				Lbl.float_text(tv.pos + Vector3(0, 5.2, 0), "−%d or (paie)" % n)
			if hud: hud.bump_gold()
			for v in vills:
				v.mood(D.MORALE_PAY, "paie")
				if has_research("prime"):
					v.mood(D.PRIME_GAIN, "prime")
		_levy_tax()
		if strike:
			strike = false
			message("Paie versée : tout le monde reprend le travail. Les monstres retrouvent leur mordant.", 5)
		return
	if not strike:
		strike = true
		message("GRÈVE ! La paie (%d or) n'est pas passée : ateliers à l'arrêt, monstres à moitié en forme. Elle repartira dès que la caisse le permettra." % n, 7)
		for b in buildings:
			if b.needs and b.worker != null and not b.worker.magic:
				Lbl.float_text(b.pos + Vector3(0, 3.4, 0), "Grève !")
		for v in vills:
			v.mood(D.MORALE_STRIKE, "greve")

## Impôt du Baron dû à la prochaine paie : une part de l'or au-delà de D.TAX_FREE.
func tax_due() -> int:
	return maxi(0, int((gold - D.TAX_FREE) * D.TAX_RATE))

## Le percepteur passe après la paie. Il ne prend que sur l'excédent : une ville qui dépense ne le voit jamais.
func _levy_tax() -> void:
	var n := tax_due()
	if n <= 0:
		return
	gold -= n
	outgo["impôt"] = outgo.get("impôt", 0) + n
	flow("or", -n)
	var tv = taverne()
	if tv != null:
		Lbl.float_text(tv.pos + Vector3(0, 6.2, 0), "−%d or (impôt du Baron)" % n)
	if outgo["impôt"] == n:
		message("Le percepteur du Baron a flairé votre trésor : %d %% de l'or au-delà de %d, à chaque paie. Dépensez, il repartira bredouille." % [roundi(D.TAX_RATE * 100), D.TAX_FREE], 7)

## ----------------------------------------------------------- boucle
## Mesure de performance (« --perf ») : temps passé dans chaque partie de `update`, en microsecondes cumulées.
var PROF := {}
var prof_on := false
var _lap_t := 0

func _lap(k: String) -> void:
	var n := Time.get_ticks_usec()
	if k != "":
		PROF[k] = PROF.get(k, 0) + n - _lap_t
	_lap_t = n

## cadence allégée : hors champ, la logique d'un héros ou d'un habitant tourne tous les LAZY_DT ; au-delà de CROWD
## héros à l'écran, les gestes se font tous les `anim_dt`, puis les déplacements tous les `move_dt`
const LAZY_DT := 0.15
const CROWD := 90
var tick := 0
var anim_dt := 0.0
var move_dt := 0.0
## figurines d'un seul bloc pour les héros qui marchent (Adventurer._lod) : seuils de foule à l'écran,
## vue très éloignée (`far_view`, tenue par main), temps de fabrication permis par image (µs)
const STATUE_ON := 180
const STATUE_OFF := 140
const LOD_USEC := 5000
var statues := false
## « --figurines » : figurines pour tous les héros qui marchent, quels que soient la foule et le zoom (contrôle visuel)
var force_statues := OS.get_cmdline_user_args().has("--figurines")
var far_view := false
var lod_left := 0
## héros présents, pour un test d'appartenance sans parcourir `advs` (refait à chaque image)
var adv_set := {}

func is_adv(a) -> bool:
	return adv_set.has(a)

## la caméra a bougé depuis l'image précédente : le champ est relu pour tout le monde
var cam_moved := true
var _cam_xf := Transform3D()
func update(dt: float, t: float) -> void:
	adv_set.clear()
	for a in advs:
		adv_set[a] = true
	if prof_on: _lap("")
	world.step(dt, t)
	Meteo.step(dt)
	Fx.step_smoke(dt)
	Fx.step_sparks(dt)
	cave.update(dt, t)
	if prof_on: _lap("monde")
	for b in buildings.duplicate():
		b.update(dt)
	Canal.update(dt)
	Interdit.update(dt)
	if prof_on: _lap("bâtiments")
	if not started or over:
		return
	step_study(dt)
	step_harvest(dt)
	if taverne() != null:
		spawn_t -= dt
		if spawn_t <= 0 and open_b("taverne") != null:
			spawn_t = maxf(3, 12 - rep / 10) * U.rnd(0.7, 1.3)
			spawn_adventurer()
		if calm > 0:
			calm -= dt
		else:
			threat = minf(100, threat + gold * 0.0001 * dt)
		# pas de jaloux avant le Petit bourg, ni du tout tant que les vagues sont désactivées : la menace reste à zéro
		# (ou tant que la Tour du mage fou n'est pas en service : elle seule les réveille)
		if not waves_on():
			threat = 0.0
		if threat >= 100 and countdown < 0 and enemies.is_empty() and boss_warn < 0:
			announce_wave()
	siege_cd = maxf(0.0, siege_cd - dt)
	Mage.step(dt)
	Ruine.step(dt)
	Boss.step(dt)
	# une grande attaque sans ennemis (partie rechargée) est finie
	if siege and countdown < 0 and enemies.is_empty():
		siege = false
	if countdown >= 0:
		countdown -= dt
		hud.banner("%s attaquent dans %d s" % [U.cap(faction), ceili(countdown)])
		if countdown <= 0:
			countdown = -1
			hud.banner("À L'ATTAQUE !")
			later(2.5, func():
				if countdown < 0 and enemies.size():
					hud.banner(""))
			spawn_wave()
	# Héros hors champ ou à l'intérieur : la logique ne tourne que tous les LAZY_DT (temps cumulé, seuil
	# décalé d'un héros à l'autre pour étaler la charge) ; en foule très dense, ceux de l'écran avancent
	# au plus 30 fois par seconde ; ceux qui se battent restent à pleine cadence.
	# Le champ de la caméra est relu une image sur quatre, ou dès que la caméra bouge.
	tick += 1
	var cam_ok := camera != null and camera.is_inside_tree()
	cam_moved = not cam_ok or not camera.global_transform.is_equal_approx(_cam_xf)
	if cam_ok:
		_cam_xf = camera.global_transform
	var n_seen := 0
	var ai := 0
	for a in advs.duplicate():
		ai += 1
		if not a.g.visible:
			a.on_screen = false
		elif (tick + ai) & 3 == 0 or cam_moved:
			a.on_screen = seen(a.g.position)
		var need := LAZY_DT
		if a.on_screen:
			n_seen += 1
			need = move_dt
		if a.lag + dt < need * a.lod_k and a.foe == null and a.brawl == null and a.state != "fight":
			a.lag += dt
			continue
		a.update(dt + a.lag)
		a.lag = 0.0
	# foule à l'écran : gestes moins souvent (Adventurer.update), puis déplacements à 30 par seconde (dès STATUE_OFF héros en vue)
	anim_dt = 0.0 if n_seen <= CROWD else (0.05 if n_seen <= CROWD * 3 else (0.07 if n_seen <= CROWD * 6 else 0.1))
	move_dt = 0.0 if n_seen <= STATUE_OFF else 0.03
	# figurines d'un bloc (Adventurer._lod) : au-delà de STATUE_ON héros à l'écran (retour sous STATUE_OFF), ou de très loin
	statues = n_seen > (STATUE_OFF if statues else STATUE_ON) or (cam_ok and far_view) or force_statues
	lod_left = LOD_USEC
	if prof_on: _lap("héros")
	for e in enemies.duplicate():
		e.update(dt)
	for v in vills.duplicate():
		ai += 1
		if v.lag + dt < LAZY_DT * (0.8 + 0.04 * (ai % 10)) and not (v.g.visible and seen(v.g.position)) and not v.guard():
			v.lag += dt
			continue
		# foule à l'écran : les follets en vue avancent eux aussi 30 fois par seconde au plus
		if v.lag + dt < move_dt and not v.guard():
			v.lag += dt
			continue
		v.update(dt + v.lag)
		v.lag = 0.0
	if prof_on: _lap("habitants")
	for p in parties.duplicate():
		p.update(dt)
	if prof_on: _lap("compagnies")
	city.update(dt)
	step_food(dt)
	step_pay(dt)
	step_fronde(dt)
	step_scenes(dt)
	step_brawls(dt)
	if prof_on: _lap("ville")
	job_t -= dt
	if job_t <= 0:
		job_t = 1
		assign_jobs()
		step_town()
		if prof_on: _lap("postes")
	update_herald(dt)
