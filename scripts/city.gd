class_name City
extends RefCounted
## Vie de la ville : doléances des héros, saleté des rues, décor et ambiance.

## une doléance est oubliée au bout de ce délai (secondes de jeu)
const MEMORY := 30.0
## sauf la saleté, vite oubliée : la rue balayée, on n'y pense plus
const MEMORY_K := {"sale": 10.0}
const DIRT_MAX := 80
## sans balayeur, les rats finissent par faire le ménage
const DIRT_LIFE := 240.0
const FEEL_EVERY := 12.0

var clock := 0.0
## type -> {identifiant du héros -> {t, who, text, b, pos}} : un héros ne compte qu'une fois par type
var gripes := {}
## saletés : {p, k (case), n (nœud), t (naissance), by (balayeur), skip (inaccessible jusqu'à)}
var dirt: Array = []
var filth := {}  # case -> nombre de saletés
var decors: Array = []
var swept := 0
## dernier Héros de Renom venu en ville : modèle des statues
var renown := {"race": "humain", "name": "Héros Inconnu"}
var _tick := 0.0
var gripes_total := 0

## ----- suivi de la satisfaction (écran TAB)
## période d'un relevé et nombre de relevés gardés (15 min de jeu)
const SAMPLE := 10.0
const SAMPLES := 90
## fenêtre des causes : variations des 5 dernières minutes de jeu
const MOOD_WINDOW := 300.0
## relevés : {t, sat (moyenne), n (héros en ville), rep, arr, dep}
var history: Array = []
## cause -> [[instant, variation], …]
var moods := {}
## raison -> [instants des départs]
var departures := {}
var arrivals := 0
var _left := 0
## ----- personnel : journal du moral (cause -> [[instant, variation], …]) et compteurs de la partie
var staff := {}
var bumps := 0
var spilled := 0
var tabs := 0
var unpaid := 0
var quits := 0
var breaks := 0
var arrests := 0
var frondes := 0
## secondes passées sous le seuil de la Fronde, prochaine Fronde possible (horloge)
var low_t := 0.0
var fronde_cd := 0.0
var _sample_t := 0.0

func update(dt: float) -> void:
	clock += dt
	_tick -= dt
	if _tick > 0:
		return
	_tick = 0.5
	_sample_t -= 0.5
	if _sample_t <= 0:
		_sample_t = SAMPLE
		_sample()
	decors = G.buildings.filter(func(b): return D.DECOR.has(b.id))
	for k in gripes.keys():
		for id in gripes[k].keys():
			if clock - gripes[k][id].t > MEMORY_K.get(k, MEMORY):
				gripes[k].erase(id)
		if gripes[k].is_empty():
			gripes.erase(k)
	for d in dirt.duplicate():
		if d.by != null and (not G.vills.has(d.by) or d.by.sweep != d):
			d.by = null
		if clock - d.t > DIRT_LIFE or not Nav.RG[d.k]:
			remove_dirt(d)

## ----------------------------------------------------------- satisfaction
func mood(why: String, d: float) -> void:
	if absf(d) < 0.001:
		return
	if not moods.has(why):
		moods[why] = []
	var l: Array = moods[why]
	# la file d'attente use la patience par petites touches : on les regroupe par seconde
	if l.size() and clock - l[-1][0] < 1.0 and signf(l[-1][1]) == signf(d):
		l[-1][1] += d
	else:
		l.append([clock, d])

## Variation du moral d'un employé (cause : clé de D.STAFF_MOODS), regroupée par seconde comme pour les héros.
func staff_mood(why: String, d: float) -> void:
	if absf(d) < 0.001:
		return
	if not staff.has(why):
		staff[why] = []
	var l: Array = staff[why]
	if l.size() and clock - l[-1][0] < 1.0 and signf(l[-1][1]) == signf(d):
		l[-1][1] += d
	else:
		l.append([clock, d])

## Moral moyen du personnel (employés et transporteurs ; -1 s'il n'y a personne).
func staff_morale() -> float:
	var vs: Array = G.vills.filter(func(v): return not v.magic and not v.gone)
	if vs.is_empty():
		return -1.0
	var tot := 0.0
	for v in vs:
		tot += v.morale
	return tot / vs.size()

## Pertes de moral les plus lourdes des 5 dernières minutes : [[cause, total], …].
func staff_sums() -> Array:
	var out := []
	for k in staff:
		var tot := 0.0
		for e in staff[k]:
			tot += e[1]
		out.append([k, tot])
	out.sort_custom(func(x, y): return x[1] < y[1])
	return out

## Ce qu'un employé ressent, une fois par seconde : saleté sous ses pieds, décor autour de son poste.
func feel_staff(v) -> void:
	if v.g.visible and clock >= v.dirt_cd and filth.has(Nav.idx_of(v.g.position)) and dirt.any(func(d): return U.fdist(d.p, v.g.position) < 0.7):
		v.dirt_cd = clock + FEEL_EVERY
		v.mood(-1.5, "sale")
		if v.bt <= 0 and randf() < 0.4:
			v.say(U.pick(["Ils jettent leurs chopes n'importe où !", "Encore du crottin…", "Je ne suis pas payé pour patauger."]), 2.5, "sad")
	var a := minf(ambiance(v.job.door() if v.job != null else v.g.position), 2.0)
	if a > 0:
		v.mood(D.MORALE_DECOR * a, "decor")

func left(why: String) -> void:
	if not departures.has(why):
		departures[why] = []
	departures[why].append(clock)
	_left += 1

func _sample() -> void:
	var advs: Array = G.advs.filter(func(x): return x.entered)
	var tot := 0.0
	for a in advs:
		tot += a.sat
	history.append({"t": clock, "sat": tot / advs.size() if advs.size() else -1.0, "n": advs.size(), "rep": G.rep, "arr": arrivals, "dep": _left})
	arrivals = 0
	_left = 0
	if history.size() > SAMPLES:
		history.pop_front()
	for k in moods.keys():
		moods[k] = moods[k].filter(func(e): return clock - e[0] <= MOOD_WINDOW)
		if moods[k].is_empty():
			moods.erase(k)
	for k in staff.keys():
		staff[k] = staff[k].filter(func(e): return clock - e[0] <= MOOD_WINDOW)
		if staff[k].is_empty():
			staff.erase(k)
	for k in departures.keys():
		departures[k] = departures[k].filter(func(t): return clock - t <= MOOD_WINDOW)
		if departures[k].is_empty():
			departures.erase(k)

## Bilan des causes sur la fenêtre : [[cause, total, nombre], …], des pertes les plus lourdes aux gains les plus forts.
func mood_sums() -> Array:
	var out := []
	for k in moods:
		var tot := 0.0
		for e in moods[k]:
			tot += e[1]
		out.append([k, tot, moods[k].size()])
	out.sort_custom(func(x, y): return x[1] < y[1])
	return out

## ----------------------------------------------------------- doléances
func gripe(kind: String, a, b = null) -> void:
	if not gripes.has(kind):
		gripes[kind] = {}
	gripes_total += 1
	gripes[kind][a.get_instance_id()] = {"t": clock, "who": a.name, "text": a.bub.label.text if a.bt > 0 else "", "b": b, "pos": a.g.position}

## Doléances en cours, de la plus partagée à la moins partagée : [type, nombre de héros].
func top_gripes() -> Array:
	var out := []
	for k in gripes:
		out.append([k, gripes[k].size()])
	out.sort_custom(func(x, y): return x[1] > y[1] or (x[1] == y[1] and x[0] < y[0]))
	return out

func last_gripe(kind: String) -> Dictionary:
	var best := {}
	for e in gripes.get(kind, {}).values():
		if best.is_empty() or e.t >= best.t:
			best = e
	return best

## Lieu concerné : le bâtiment le plus cité s'il existe encore, sinon l'endroit de la dernière plainte.
func gripe_place(kind: String) -> Dictionary:
	var n := {}
	for e in gripes.get(kind, {}).values():
		if e.b != null and G.buildings.has(e.b):
			n[e.b] = n.get(e.b, 0) + 1
	var b = null
	for x in n:
		if b == null or n[x] > n[b]:
			b = x
	if b != null:
		return {"b": b, "pos": b.pos}
	var l := last_gripe(kind)
	return {"b": null, "pos": l.pos} if l.size() else {}

## ----------------------------------------------------------- saleté
func add_dirt(p: Vector3, kind: String) -> void:
	# le monte-plats remonte la vaisselle : rien ne traîne alentour
	if G.buildings.any(func(b): return D.acc(b.id, "clean", 0.0) > 0 and U.fdist(b.pos, p) < D.acc(b.id, "clean", 0.0)):
		return
	var k := Nav.idx_of(p)
	if dirt.size() >= DIRT_MAX or not Nav.RG[k] or filth.get(k, 0) >= 3:
		return
	var n := Node3D.new()
	n.position = Vector3(p.x, 0.07, p.z)
	n.rotation.y = U.rnd(0, TAU)
	var o := {"cast": false}
	match kind:
		"crottin":
			for q in [[-0.1, 0.07, 0.0, 0.12], [0.12, 0.07, 0.05, 0.12], [0.0, 0.07, -0.13, 0.11], [0.01, 0.19, -0.02, 0.1]]:
				Gfx.part(n, Gfx.sph(q[3], 8), 0x6b4a22, q[0], q[1], q[2], o)
		"os":
			Gfx.part(n, Gfx.cyl(0.035, 0.035, 0.34, 6), 0xf3ead6, 0, 0.05, 0, o).rotation.z = PI / 2
			for x in [-0.18, 0.18]:
				Gfx.part(n, Gfx.sph(0.065, 6), 0xf3ead6, x, 0.06, 0.03, o)
			Gfx.part(n, Gfx.sph(0.13, 8), 0xa8642c, -0.06, 0.08, 0, o)
		_:
			Gfx.part(n, Gfx.cyl(0.34, 0.34, 0.015, 14), 0xc98a2a, 0.22, 0.0, 0, {"cast": false, "outline": false})
			Gfx.part(n, Gfx.cyl(0.12, 0.12, 0.28, 10), 0x9a6434, -0.05, 0.12, 0, o).rotation.z = PI / 2
			Gfx.part(n, Gfx.cyl(0.125, 0.125, 0.04, 10), 0xc8ccd6, 0.05, 0.12, 0, o).rotation.z = PI / 2
	G.world.add_child(n)
	dirt.append({"p": Vector3(p.x, 0, p.z), "k": k, "n": n, "t": clock, "by": null, "skip": 0.0})
	filth[k] = filth.get(k, 0) + 1

func remove_dirt(d: Dictionary) -> void:
	if not dirt.has(d):
		return
	dirt.erase(d)
	filth[d.k] -= 1
	if filth[d.k] <= 0:
		filth.erase(d.k)
	d.n.queue_free()

## Saletés dans la zone de la cabane de balayeur b (rayon `D.BROOM_R`).
func dirt_near(b) -> Array:
	if b.id == "taverne":
		return dirt.filter(func(d): return in_front(b, d.p))
	return dirt.filter(func(d): return U.fdist(d.p, b.pos) <= D.BROOM_R)

## Devant la taverne b : la bande de la façade (une case de profondeur) et 2 cases de plus de chaque côté.
func in_front(b, p: Vector3) -> bool:
	var rel: Vector3 = p - b.g.position
	var fwd := rel.dot(b.g.global_transform.basis.z.normalized())
	var lat := rel.dot(b.g.global_transform.basis.x.normalized())
	return fwd >= b.half - 0.2 and fwd <= b.half + 2.6 and absf(lat) <= b.half + 4.6

## Saleté libre la plus proche dans la zone de sa cabane, réservée au balayeur v (null s'il n'y en a pas).
func claim_dirt(v):
	if v.job == null:
		return null
	var best = null
	var bd := 1e9
	for d in dirt_near(v.job):
		if d.by != null or d.skip > clock:
			continue
		var l := U.fdist(d.p, v.g.position)
		if l < bd:
			bd = l
			best = d
	if best != null:
		best.by = v
	return best

func cleanliness() -> int:
	return roundi(100 * (1 - dirt.size() / float(DIRT_MAX)))

## ----------------------------------------------------------- décor
func ambiance(p: Vector3) -> float:
	var s := 0.0
	for b in decors:
		if U.fdist(b.pos, p) < b.d.r:
			s += b.d.amb * Meteo.decor_k(b.id)
	return s

## Un barde joue-t-il assez près pour faire patienter une file ?
func bard_near(p: Vector3) -> bool:
	return decors.any(func(b): return b.id == "kiosque" and U.fdist(b.pos, p) < b.d.r)

## Part des bâtiments (hors décor et fortifications) dont la porte est dans un quartier décoré.
func charm() -> int:
	var bs := G.buildings.filter(func(b): return not D.DECOR.has(b.id) and not D.WALLISH.has(b.id))
	if bs.is_empty():
		return 0
	return roundi(100.0 * bs.filter(func(b): return ambiance(b.door()) > 0).size() / bs.size())

## Ce qu'un héros ressent là où il se trouve : dégoût devant la saleté, plaisir devant le décor.
func feel(a) -> void:
	if clock >= a.dirt_cd and filth.has(Nav.idx_of(a.g.position)) and dirt.any(func(d): return U.fdist(d.p, a.g.position) < 0.7):
		a.dirt_cd = clock + FEEL_EVERY
		a.mood(-2, "sale")
		if a.bt <= 0 and randf() < 0.5:
			a.say(U.pick(["J'ai marché dedans…", "Beurk ! Qui balaie, ici ?", "La grotte est plus propre.", "Mes bottes ! Mes SEULES bottes !"]), 2.5, "sad")
		a.gripe("sale")
	if clock < a.amb_cd:
		return
	a.amb_cd = clock + FEEL_EVERY
	var v := minf(ambiance(a.g.position), 2.0)
	if v > 0:
		# une statue de sa race flatte toujours un héros
		var st := decors.filter(func(b): return b.id == "statue" and b.race == a.race and U.fdist(b.pos, a.g.position) < b.d.r)
		if st.size():
			v += 1.5
		if a.sat < 80:
			a.mood(minf(80 - a.sat, v), "decor")
		if a.bt <= 0 and randf() < 0.1:
			a.say("%s, %s comme moi ! Quelle allure." % [st[0].statue_of, D.RACES[a.race].n.to_lower()] if st.size() else U.pick(["Joli quartier.", "Ça sent la rose. Enfin, surtout la bière.", "Ma mère adorerait cet endroit.", "Je me sens presque civilisé."]), 2.5, "win")
	elif a.sat < 50 and G.has_research("fleurs") and randf() < 0.12:
		if a.bt <= 0:
			a.say(U.pick(["C'est d'un triste, ici…", "Même la grotte a plus de charme.", "Un pot de fleurs, c'est trop demander ?"]), 2.5, "sad")
		a.gripe("morne")
