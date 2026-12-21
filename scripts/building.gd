class_name Building
extends RefCounted
## Un bâtiment posé : stocks, employé, production, défense, destruction.

var id: String
var d: Dictionary
var hp: float
var max_hp: float
var half: int
var cd := 0.0
var t := 0.0
var g: Node3D
var bar: Lbl
var stk: Lbl
## prison : héros enfermés (les escortes en route réservent leur cachot dans res_in)
var inmates: Array = []
var inp := 0
var out := 0
var res_in := 0
## atelier à deux entrées (D.RECIPE) : stock d'entrée par sorte ; inp en est le total
var mix := {}
## consignes de livraison (recherche « consignes ») : client → poids 0 (jamais) à 4, 2 par défaut ; envois comptés dans sent
var orders := {}
var sent := {}
## entrepôt spécialisé (recherche « entrepot_spe ») : sortes acceptées, vide = toutes ; une seule sorte : place doublée
var accept := {}
## Boutique : étals [{"w": arme (id de D.WEAPONS ou « bouclier », "" : libre), "n": pièces, "lock": arme réservée}]
var etals: Array = []
var _shelf_seen := ""
## taverne : chopes qui restent dans le tonneau en perce (la cave `inp` compte des tonneaux pleins)
var tap := 0
var res_out := 0
var prod := 0.0
var working := false
## animation d'activité, extinction et vignette d'arrêt (Activite)
var act := {}
var needs := false
var worker = null
## balais enchantés en plus du premier (cabane du balayeur, un par niveau au-delà du premier)
var brooms: Array = []
var horses: Array = []
var connected := false
var cells: Array = []
var _pile := -1
var is_v := false
## aventuriers attablés / logés / en route (taverne, auberge)
var guests: Array = []
## bains : habitants venus tremper les pieds (les héros sont dans guests)
var resting: Array = []

## Habitants en pause ici : la buvette les compte dans guests, les bains à part.
func break_list() -> Array:
	return guests if id == "buvette" else resting
## guilde : [aventurier, temps d'attente]
var queue: Array = []
var fights := 0
## niveau du donjon auquel ce bâtiment donne accès (-1 : aucun)
var floor_i := -1
## minuterie des effets d'un accès au donjon (rat attiré par le fromage)
var acc_t := 0.0
var formed := 0
## or payé à la construction (remboursé à la démolition)
var paid := 0
var door_pos = null
## entrée des employés (D.STAFF_IN) : case de la grille (-1 : aucune), flèche au sol, angle de la façade
var entry_k := -1
var entry_node: Node3D = null
## porte de service du modèle, au droit de l'entrée (enfant de g, hors fusion : elle suit l'entrée quand on tourne le bâtiment)
var sdoor: Node3D = null
var face_a := 0.0
## poste à pourvoir sans maison des follets libre à portée (fiche en rouge)
var homeless := false
var flag_cloth: MeshInstance3D = null
var flag_state := ""
var sel_ring: MeshInstance3D
var food_t := 0.0
## poste quitté (démission) : secondes avant l'arrivée d'un remplaçant
var hire_t := 0.0
## bâtiment producteur : ses transporteurs attitrés, et le délai avant de remplacer celui qui a démissionné
var haulers: Array = []
## employés d'appoint : un par niveau au-delà du premier (sans eux, le bâtiment ne tourne pas)
var helpers: Array = []
var haul_t := 0.0
## ferme : niveau d'agrandissement (1 à D.FARM_MAX_LV)
var lv := 1
## file d'attente dans la rue : {ms (héros), party (compagnie ou null), t (attente)} ; une compagnie attend en bloc
var line: Array = []
var _slots: Array = []
var _slot_ver := -1
var _shut_t := 0.0
## statue : race et nom du Héros de Renom représenté
var race := ""
var statue_of := ""
## chantier : 0 → 1 pendant la construction (le bâtiment n'ouvre qu'à 1, voir Site.build)
var build_k := 1.0
## façade tournée vers une route (une fois pour toutes)
var faced := false
## terre battue sous le bâtiment
var pad: MeshInstance3D = null
## entrepôt : matières en dépôt (sorte → quantité) et quantités déjà promises à un porteur
var store := {}
var res_store := {}

var pos: Vector3:
	get: return g.position

var name: String:
	get: return d.name

func _init(bid: String, x: float, z: float) -> void:
	id = bid
	d = D.B[id]
	max_hp = d.hp
	hp = max_hp
	half = D.half_of(id)
	t = U.rnd(0, 3)
	if id == "statue":
		race = G.city.renown.race
		statue_of = G.city.renown.name
	g = BMesh.make(id)
	Style.dress_building(g, float(D.HALF.get(id, 2)))
	g.position = Vector3(x, 0, z)
	G.world.add_child(g)
	bar = Lbl.hp_bar(g, 7.6 if id == "tour" else 5.2, true)
	bar.show = false
	Site.vary(self)
	pad = Site.pad(g.position, half)
	Fx.puff(Vector3(x, 0, z), "", 0xe8d8b8, 12)
	needs = D.needs_worker(id)
	connected = G.link_of(id, g.position, half)
	if id == "porte":
		var nb := func(dx: float, dz: float): return Nav.OCC.get(Nav.idx_of(Vector3(x + dx, 0, z + dz)))
		var wx := false
		var wz := false
		for b in [nb.call(2, 0), nb.call(-2, 0)]:
			if b != null and D.WALLISH.has(b.id): wx = true
		for b in [nb.call(0, 2), nb.call(0, -2)]:
			if b != null and D.WALLISH.has(b.id): wz = true
		var rx: bool = G.ROADS.has(G.rkey(Vector3(x + 2, 0, z))) or G.ROADS.has(G.rkey(Vector3(x - 2, 0, z)))
		if (wz and not wx) or (not wx and not wz and rx):
			g.rotation.y = PI / 2
	for ox in range(-half + 1, half, 2):
		for oz in range(-half + 1, half, 2):
			cells.append(Nav.idx_of(Vector3(x + ox, 0, z + oz)))
	for k in cells:
		Nav.set_occ(k, self)
	door_pos = G.depot_door_of(g.position, half) if D.STAFF_SOLE.has(id) else G.road_door(g.position, half)
	face_a = g.rotation.y
	face_road(false)
	place_entry()
	floor_i = D.floor_of(id)
	if id == "taverne" and G.beer_start > 0:
		inp = G.beer_start / D.KEG
		tap = G.beer_start % D.KEG
		G.beer_start = 0
	if needs:
		_make_flag()
	sel_ring = Gfx.ring(0xffd447)
	sel_ring.scale = Vector3(half * 1.25, 0.15, half * 1.25)
	g.add_child(sel_ring)
	sel_ring.visible = false
	if not D.WALLISH.has(id) and not D.DECOR.has(id):
		stk = Lbl.stock(g, 7.0 if id == "tour" else (2.2 if id == "arene" or id == "camp" else 4.6))
		draw_stock()
	Site.build(self)

func unlinked_text() -> String:
	if D.STAFF_SOLE.has(id):
		return "Non relié à une route des employés"
	return "Non relié (route ou route des employés)" if D.STAFF_LINK.has(id) else "Non relié à la route"

## Tourne la façade (+z du modèle) vers la route voisine ; `turn` : pivot animé (route posée après coup).
## Sans route contre lui, un bâtiment (même tourné à la main, ou repris d'une sauvegarde) pivotera à la prochaine.
func face_road(turn: bool) -> void:
	if Site.FIXED.has(id):
		return
	var a = G.face_angle(g.position, half, id)
	if a == null:
		if not D.DECOR.has(id):
			faced = false
		return
	if faced:
		return
	faced = true
	# déjà desservi par son entrée des employés : pivoter la couperait de sa route
	if D.STAFF_LINK.has(id) and G.road_door(g.position, half) == null and entry_linked():
		return
	if absf(wrapf(a - g.rotation.y, -PI, PI)) < 0.01:
		return
	face_a = a
	place_entry()
	if not turn:
		g.rotation.y = a
		return
	var gg := g
	var r0 := g.rotation.y
	var d := wrapf(a - r0, -PI, PI)
	var y0 := g.position.y
	G.anim(0.45, func(k: float):
		gg.rotation.y = r0 + d * U.ease_back(k)
		gg.position.y = y0 + sin(k * PI) * 0.35, Callable(), gg)

## Petit drapeau d'activité : vert = employé au travail, orange = employé absent, rouge = pas d'employé.
func _make_flag() -> void:
	var f := Node3D.new()
	var h := 6.2 if id == "tour" else 3.6
	f.position = Vector3(half - 0.35, 0, half - 0.35)
	g.add_child(f)
	Gfx.part(f, Gfx.cyl(0.05, 0.06, h, 6), 0x5a3720, 0, h / 2, 0)
	Gfx.part(f, Gfx.sph(0.09, 6), 0xffd447, 0, h + 0.05, 0, {"outline": false})
	var pivot := Node3D.new()
	pivot.position = Vector3(0, h - 0.3, 0)
	f.add_child(pivot)
	flag_cloth = Gfx.part(pivot, Gfx.box(0.7, 0.45, 0.04), 0xd4432c, 0.37, 0, 0)
	f.set_meta("pivot", pivot)
	g.set_meta("wflag", f)

func flag_kind() -> String:
	if worker == null:
		return "red"
	return "green" if is_open() else "orange"

func _update_flag() -> void:
	if flag_cloth == null:
		return
	var k := flag_kind() if connected else "red"
	if k != flag_state:
		flag_state = k
		flag_cloth.material_override = Gfx.mat({"green": 0x4cc23a, "orange": 0xf29a1e, "red": 0xd4432c}[k])
	(g.get_meta("wflag").get_meta("pivot") as Node3D).rotation.y = sin(t * 3.2) * 0.3

func room() -> int:
	if floor_i > 0:
		return roundi(D.ROOM.get(id, 999) * D.acc(id, "room", 1.0)) * (1 << mini(G.research_rank("agrandir"), 20))
	return lv_cap(D.ROOM.get(id, 999))

## Capacité de base augmentée de 50 % par niveau (bâtiments recevant du public).
func lv_cap(n: int) -> int:
	if not D.PUBLIC.has(id):
		return n
	return int(round(n * (1.0 + D.PUBLIC_LV_CAP * (lv - 1))))

## Clients servis à la fois au comptoir.
func counter() -> int:
	return lv_cap(D.COUNTER.get(id, 0))

## Places de l'écurie.
func stable_slots() -> int:
	return lv_cap(D.STABLE_SLOTS)

## Niveau suivant : 0 si impossible (pas de niveau pour ce bâtiment, ou niveau maximal).
func up_cost() -> int:
	if id == "ferme":
		return farm_up_cost()
	if id == "balayeur":
		return int(d.cost) * lv if lv < D.BROOM_MAX_LV else 0
	if id == "maison":
		return int(d.cost) * lv if lv < D.HOUSE_MAX_LV else 0
	if id == "champ" or id == "poste":
		return int(d.cost) * lv if lv < D.PUBLIC_MAX_LV else 0
	# Tour du mage fou : un sort par étage (Mage.SPELLS), à moitié prix de la tour
	if id == "magetour":
		return int(d.cost) * lv / 2 if lv < D.PUBLIC_MAX_LV else 0
	if not D.PUBLIC.has(id) or lv >= D.PUBLIC_MAX_LV:
		return 0
	return int(d.cost) * lv

## Capacité actuelle, en clair (fiche, texte flottant).
func cap_text() -> String:
	if D.COUNTER.has(id):
		return "%d clients servis à la fois" % counter()
	if id == "ecurie":
		return "%d stalles" % stable_slots()
	if id == "balayeur":
		return "%d balai%s enchanté%s" % [lv, "s" if lv > 1 else "", "s" if lv > 1 else ""]
	if id == "maison":
		return "%d lits" % house_cap()
	if id == "poste":
		return "%d gardes" % (staff_need() + 1)
	if id == "champ":
		return "%s bottes d'orge par minute, stock de %d" % [String.num(60.0 / D.GATHER.champ[0] * D.RES_SPEED * field_k(), 1).replace(".", ","), cap("out")]
	return "%d places" % room()

## Maison des follets : D.HOUSE_CAP lits par niveau.
func house_cap() -> int:
	return D.HOUSE_CAP * lv

func max_lv() -> int:
	if id == "balayeur":
		return D.BROOM_MAX_LV
	if id == "maison":
		return D.HOUSE_MAX_LV
	if id == "champ" or id == "poste" or id == "magetour":
		return D.PUBLIC_MAX_LV
	return D.FARM_MAX_LV if id == "ferme" else (D.PUBLIC_MAX_LV if D.PUBLIC.has(id) else 1)

func has_room(n: int = 1) -> bool:
	return guests.size() + n <= room()

func focus(on: bool) -> void:
	sel_ring.visible = on
	bar.show = on or hp < max_hp
	if on:
		bar.set_hp(hp / max_hp)

func status_text() -> String:
	if build_k < 1.0:
		return "En chantier…"
	if D.DECOR.has(id):
		return "À la gloire de %s" % statue_of if id == "statue" else "Embellit le quartier"
	if not connected:
		return unlinked_text()
	if not needs:
		return "En service"
	if worker == null:
		return "Employé parti, remplaçant dans %d s" % ceili(hire_t) if hire_t > 0 else "Sans employé"
	if is_open():
		return "%s travaille" % worker.first
	return "%s : %s" % [worker.first, worker.status_text().to_lower()]

func is_open() -> bool:
	if id == "poste":
		# les gardes sont dehors, de ronde : il suffit qu'il y en ait un en service
		return build_k >= 1.0 and connected and entry_linked() and not G.strike and guards().any(func(v): return v.on_duty())
	return build_k >= 1.0 and connected and not Meteo.shut(self) and (not needs or (worker != null and worker.job == self and (worker.state == "work" or worker.state == "sweep") and (not G.strike or worker.magic) and staff_ok()))

## Employés d'appoint demandés par le niveau (la cabane du balayeur a ses balais à la place ;
## le poste de garde : D.GUARD_PER_LV gardes par niveau, l'employé principal compris).
func staff_need() -> int:
	if id == "poste":
		return D.GUARD_PER_LV * lv - 1
	return lv - 1 if needs and id != "balayeur" else 0

## Gardes du poste : son employé et ses employés d'appoint, vivants.
func guards() -> Array:
	return ([worker] + helpers).filter(func(v): return v != null and G.vills.has(v) and not v.gone)

## Employés d'appoint présents et au travail.
func helpers_in() -> int:
	return helpers.filter(func(v): return G.vills.has(v) and not v.gone and v.job == self and v.state == "work").size()

func staff_ok() -> bool:
	return helpers_in() >= staff_need()

## Pourquoi le bâtiment ne tourne pas alors qu'il a un employé (drapeau orange) ; vide s'il tourne.
func absence() -> String:
	if build_k < 1.0:
		return "chantier en cours"
	if not connected:
		return "bâtiment non relié"
	if id == "poste" and not entry_linked():
		return "entrée des employés non reliée : les gardes ne prennent pas leur service"
	if id == "prison" and G.post_near(pos) == null:
		return "aucun poste de garde à portée"
	if Meteo.shut(self):
		return "fermé à cause du temps"
	if worker == null:
		return "aucun employé"
	if G.strike and not worker.magic:
		return "grève : la paie n'a pas été versée"
	if worker.state != "work" and worker.state != "sweep":
		match worker.state:
			"toWork": return "l'employé arrive au travail"
			"exit", "pick", "drop": return "l'employé est parti livrer"
			"toBreak", "break": return "l'employé est en pause aux bains" if worker.brk != null and worker.brk.id == "bains" else "l'employé est en pause à la buvette"
			"fronde": return "l'employé manifeste devant la taverne"
			"ko": return "%s est assommé" % worker.first
			"gone": return "l'employé a démissionné"
		return "l'employé est absent (%s)" % worker.status_text().to_lower()
	if not staff_ok():
		var miss := staff_need() - helpers_in()
		var away := helpers.filter(func(v): return G.vills.has(v) and not v.gone and v.state != "work").size()
		if away > 0:
			return "%d employé%s d'appoint en route ou en pause" % [away, "s" if away > 1 else ""]
		return "il manque %d employé%s d'appoint (niveau %d : %d feux follets)%s" % [miss, "s" if miss > 1 else "", lv, lv, " : aucune maison à portée" if homeless else ""]
	return ""

## Cadence de production : celle de l'employé (moral en berne : plus lent).
func pace() -> float:
	return (worker.work_k() if needs and worker != null else 1.0) * Meteo.prod_k(self) * G.prod_fast() * Mage.prod_k()

func cap(k: String) -> int:
	var n: int = D.STOCK[id].get(k, 0) if D.STOCK.has(id) else 0
	return roundi(n * field_k()) if id == "champ" else n

## Champ d'orge : +50 % de récolte (et de stock) par niveau.
func field_k() -> float:
	return 1.0 + D.PUBLIC_LV_CAP * (lv - 1) if id == "champ" else 1.0

## Stock détaillé pour la fiche : [libellé, quantité, capacité (0 = réserve globale), rôle].
const STOCK_NAMES := {
	"inp": {"taverne": "Tonneaux", "brasserie": "Orge", "fonderie": "Minerai", "forgeron": "Lingots", "archerie": "Planches", "temple": "Cierges", "scierie": "Bûches", "alambic": "Mandragores", "echoppe": "Essence", "ciergerie": "Cire",
		"lg_lame": "Lames runiques", "lg_arba": "Arbalètes", "lg_druide": "Bâtons de ronces", "lg_traqueur": "Pieux bénits", "lg_paladin": "Masses bénites", "lg_necro": "Lanternes d'âmes"},
	"out": {"brasserie": "Tonneaux", "champ": "Orge", "mine": "Minerai", "fonderie": "Lingots", "bucheron": "Bûches", "carriere": "Pierres",
		"scierie": "Planches", "mandragore": "Mandragores", "alambic": "Essence", "rucher": "Cire", "ciergerie": "Cierges",
		"forgeron": "Armes", "archerie": "Arcs", "echoppe": "Baguettes", "temple": "Bâtons étranges", "arbaleterie": "Arbalètes", "forge_benie": "Masses bénites",
		"fourbisseur": "Lames runiques", "serre": "Bâtons de ronces", "tonnelier": "Pieux bénits", "funebre": "Lanternes d'âmes",
		"lg_lame": "Lames de mithril", "lg_arba": "Arbalètes à répétition", "lg_druide": "Bâtons de corail", "lg_traqueur": "Pieux spectraux", "lg_paladin": "Masses du Jugement", "lg_necro": "Lanternes astrales"},
}

const STOCK_RES := {"Orge": "orge", "Minerai": "ore", "Lingots": "ing", "Bûches": "wood", "Planches": "plank", "Pierres": "stone",
	"Mandragores": "mandra", "Essence": "ess", "Cire": "wax", "Cierges": "candle", "Tonneaux": "beer",
	"Lames runiques": "rune", "Arbalètes": "arba", "Bâtons de ronces": "ronce", "Pieux bénits": "pieu", "Masses bénites": "beni", "Lanternes d'âmes": "lant"}

func stock_lines() -> Array:
	var out_l := []
	if D.STAFF_ONLY.has(id):
		for k in store:
			if store[k] > 0:
				out_l.append([D.KIND[k][1].capitalize(), store[k], 0, "en dépôt"])
		out_l.append(["Place libre", depot_room(), depot_cap(), "sur %d" % depot_cap()])
	if STOCK_NAMES.inp.has(id):
		out_l.append([STOCK_NAMES.inp[id], inp, cap("inp"), "en cave, %d chopes de %d" % [beer_left(), D.KEG] if id == "taverne" else "à transformer"])
	if D.RECIPE.has(id):
		for k in D.RECIPE[id]:
			out_l.append([D.KIND[k][1].capitalize(), mix.get(k, 0), cap_of(k), "%d par objet" % D.RECIPE[id][k]])
	if D.LEGEND.has(id):
		var mt: String = D.LEGEND[id].mat
		out_l.append([D.MATERIALS[mt].n, G.mats.get(mt, 0), 0, "en réserve, 1 par objet (rapporté du donjon)"])
	if STOCK_NAMES.out.has(id):
		out_l.append([STOCK_NAMES.out[id], out, cap("out"), "à livrer à la Boutique" if D.SHOPS.has(id) else "prêt à livrer"])
	if id == "ferme":
		out_l.append(["Nourriture", G.food, 0, "réserve de la ville"])
	if id == "boutique":
		for i in n_etals():
			var e: Dictionary = etals[i]
			var w: String = e.w if e.w != "" else e.lock
			out_l.append(["Étal %d" % (i + 1), e.n, D.ETAL_CAP, (etal_label(w) + (" (réservé)" if e.lock != "" else "")) if w != "" else "libre"])
	return out_l

func draw_stock() -> void:
	# bâtiment rasé pendant qu'un client y était encore attendu : plus d'étiquette à dessiner
	if stk == null or hp <= 0 or not is_instance_valid(g):
		return
	var rows := []
	if not connected:
		rows.append([unlinked_text(), "no"])
	if id == "ecurie": rows.append(["Chevaux %d/%d" % [horses.size(), stable_slots()], "ok"])
	if id == "taverne": rows.append(["Attablés %d/%d" % [guests.size(), room()], "away" if guests.size() >= room() else "ok"])
	if id == "camp": rows.append(["Élèves %d/%d" % [guests.size(), room()], "away" if guests.size() >= room() else "ok"])
	if id == "auberge": rows.append(["Clients %d/%d" % [guests.size(), room()], "away" if guests.size() >= room() else "ok"])
	if line.size(): rows.append(["File d'attente : %d" % line_count(), "away"])
	if id == "balayeur": rows.append(["Saletés dans la zone : %d" % G.city.dirt_near(self).size(), "ok"])
	if id == "maison": rows.append(["Habitants %d/%d" % [G.residents(self).size(), house_cap()], "away" if G.residents(self).size() >= house_cap() else "ok"])
	if id == "buvette": rows.append(["En pause %d/%d" % [guests.size(), D.BREAK_ROOM], "away" if guests.size() >= D.BREAK_ROOM else "ok"])
	if id == "bains":
		rows.append(["Baigneurs %d/%d" % [guests.size(), room()], "away" if guests.size() >= room() else "ok"])
		if resting.size(): rows.append(["Personnel au bain %d/%d" % [resting.size(), D.BREAK_ROOM], "ok"])
	if needs and worker != null and not worker.magic and worker.morale < D.MORALE_SLOW: rows.append(["Moral de %s : %d %%" % [worker.first, roundi(worker.morale)], "no" if worker.morale < D.MORALE_RUDE else "away"])
	if floor_i > 0: rows.append(["Niveau %d · %d/%d héros" % [floor_i + 1, guests.size(), room()], "away" if guests.size() >= room() else "ok"])
	if id == "guilde" and queue.size(): rows.append(["Cherchent un groupe : %d" % queue.size(), "ok"])
	if id == "arene" and fights: rows.append(["Bagarres : %d" % fights, "ok"])
	if id == "poste" and worker != null: rows.append(["Gardes %d/%d" % [guards().size(), staff_need() + 1], "ok" if guards().size() > staff_need() else "away"])
	if id == "prison": rows.append(["Détenus %d/%d" % [inmates.size(), D.PRISON_CAP], "away" if inmates.size() >= D.PRISON_CAP else "ok"])
	if D.STAFF_ONLY.has(id):
		rows.append(["Stock %d/%d" % [depot_total(), depot_cap()], "away" if depot_room() <= 0 else "ok"])
		for k in store:
			if store[k] > 0:
				rows.append(["%s %d" % [D.KIND[k][1].capitalize(), store[k]], "", k])
	if STOCK_NAMES.inp.has(id): rows.append(["%s %d/%d" % [STOCK_NAMES.inp[id], inp, cap("inp")], "", STOCK_RES.get(STOCK_NAMES.inp[id], "")])
	if D.LEGEND.has(id):
		var mt: String = D.LEGEND[id].mat
		rows.append(["%s %d" % [D.MATERIALS[mt].n, G.mats.get(mt, 0)], "no" if G.mats.get(mt, 0) <= 0 else "", ""])
	if D.RECIPE.has(id):
		for k in D.RECIPE[id]:
			rows.append(["%s %d/%d" % [D.KIND[k][1].capitalize(), mix.get(k, 0), cap_of(k)], "no" if mix.get(k, 0) < D.RECIPE[id][k] else "", k])
	if STOCK_NAMES.out.has(id): rows.append(["%s %d/%d" % [STOCK_NAMES.out[id], out, cap("out")], "", STOCK_RES.get(STOCK_NAMES.out[id], "")])
	if id == "boutique":
		if enseigne_name() != "": rows.append([enseigne_name(), "ok"])
		for i in n_etals():
			var e: Dictionary = etals[i]
			if e.w != "": rows.append(["%s %d/%d" % [etal_label(e.w), e.n, D.ETAL_CAP], "ok" if e.n > 0 else "away"])
		_draw_shelves()
	stk.set_rows(rows)
	stk.show = rows.size() > 0
	if _pile == out:
		return
	_pile = out
	if not g.has_meta("pile"):
		return
	var pile: Node3D = g.get_meta("pile")
	Gfx.clear_children(pile)
	for i in out:
		var nc := {"cast": false}
		if id == "carriere":
			Gfx.part(pile, Gfx.box(0.36, 0.3, 0.36), 0xc8c4b8 if i % 2 else 0xb4b0a4, (i % 3 - 1) * 0.4, 0.15 + (i / 6) * 0.3, ((i / 3) % 2) * 0.4 - 0.2, nc)
		elif id == "bucheron":
			Gfx.part(pile, Gfx.cyl(0.13, 0.13, 0.9, 8), 0x8a5a2a if i % 2 else 0x9a6434, 0, 0.13 + (i / 3) * 0.24, (i % 3 - 1) * 0.27, nc).rotation.z = PI / 2
		elif id == "mine":
			Gfx.part(pile, G.ore_mesh(), 0x4a4650, (i % 3 - 1) * 0.28, 0.15 + (i / 3) * 0.22, ((i * 7) % 3 - 1) * 0.15, nc)
		elif id == "champ":
			Gfx.part(pile, Gfx.cyl(0.14, 0.16, 0.6, 8), 0xf0cc50, (i % 3 - 1) * 0.32, 0.3, (i / 3) * -0.32, nc)
		elif id == "scierie":
			Gfx.part(pile, Gfx.box(0.9, 0.07, 0.2), 0xd8a860 if i % 2 else 0xc89850, 0, 0.05 + (i / 3) * 0.09, (i % 3 - 1) * 0.23, nc)
		elif id == "mandragore":
			Gfx.part(pile, Gfx.sph(0.14, 8), 0xc89a6a, (i % 3 - 1) * 0.32, 0.14 + (i / 6) * 0.24, ((i / 3) % 2) * 0.3 - 0.15, nc)
			Gfx.part(pile, Gfx.cone(0.1, 0.22, 5), 0x4f9a3a, (i % 3 - 1) * 0.32, 0.34 + (i / 6) * 0.24, ((i / 3) % 2) * 0.3 - 0.15, nc)
		elif id == "alambic":
			Gfx.part(pile, Gfx.cyl(0.04, 0.1, 0.28, 8), 0, (i % 5 - 2) * 0.24, 0.14, (i / 5) * -0.26, {"mat": Gfx.glow(Color(1.1, 0.6, 2.0)), "cast": false})
		elif id == "rucher":
			Gfx.part(pile, Gfx.cyl(0.15, 0.15, 0.12, 6), 0xf2c040 if i % 2 else 0xe0a828, (i % 3 - 1) * 0.34, 0.07 + (i / 3) * 0.13, 0, nc)
		elif id == "ciergerie":
			Gfx.part(pile, Gfx.cyl(0.05, 0.06, 0.36, 8), 0xf6ecd0, (i % 5 - 2) * 0.17, 0.18, (i / 5) * -0.2, nc)
		else:
			Gfx.part(pile, Gfx.box(0.36, 0.12, 0.16), 0xd8dce6, (i % 2) * 0.4 - 0.2, 0.06 + (i / 4) * 0.13, ((i / 2) % 2) * 0.2 - 0.1, {"cast": false, "em": 0x8aa0ff, "emi": 0.2})

## ----------------------------------------------------------- entrée des employés
## Case juste derrière le bâtiment, à l'opposé de la façade : cour pavée (même pavage que les routes des
## employés, raccordée par le masque des routes) et flèche vers la porte de service du modèle.
func place_entry() -> void:
	if not D.STAFF_IN.has(id):
		return
	var dir := Vector3(sin(face_a), 0, cos(face_a))
	var c := G.cell_of(pos - dir * (half + 1))
	var k := Nav.idx_of(c)
	if sdoor == null:
		sdoor = BMesh.service_door(g)
	if k == entry_k:
		return
	if entry_k >= 0 and Nav.ENT.get(entry_k) == self:
		Nav.set_ent(entry_k, null)
	entry_k = k
	if not Nav.ENT.has(k):
		Nav.set_ent(k, self)
	if entry_node == null:
		entry_node = _make_entry()
	entry_node.position = Vector3(c.x, U.height_at(c.x, c.z), c.z)
	entry_node.rotation.y = face_a
	# la porte de service se met en face de la case (décalée d'une case pour les bâtiments de 2×2)
	var baked := g.has_meta(Bake.META)
	Bake.unbake(self)
	BMesh.place_service_door(sdoor, (c - pos).rotated(Vector3.UP, -face_a).x)
	if baked:
		Bake.bake(self)
	if G.world.has_method("clear_flora"):
		G.world.clear_flora(c.x - 1.2, c.z - 1.2, c.x + 1.2, c.z + 1.2)
	G.update_road_mask()

func _make_entry() -> Node3D:
	var n := entry_mark(0x2f7fc8, "", false)
	G.world.add_child(n)
	return n

## Flèche peinte qui pointe vers le bâtiment (+z), sur une dalle (fantôme de pose) ou sur le pavage
## de la cour de service (`slab` faux : une case de route des employés, plus la bordure de l'emprise).
## `col` : couleur de la flèche ; `label` : étiquette flottante (fantôme de pose : « Employés », « Clients »).
static func entry_mark(col: int = 0x2f7fc8, label: String = "", slab: bool = true) -> Node3D:
	var n := Node3D.new()
	var o := {"cast": false}
	var y := 0.09
	if slab:
		Gfx.part(n, Gfx.box(1.84, 0.06, 1.84), 0xcfc6b0, 0, 0.04, 0, o)
	else:
		# pavage : géométrie de route des employés, dessinée par le masque (bords irréguliers communs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2, 0.08, 3.2)
		mi.mesh = bm
		mi.position = Vector3(0, 0.025, 0.6)
		mi.material_override = G.staff_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		y = 0.075
		o["outline"] = false
	var a := 1.0 if slab else 0.62
	var z0 := 0.0 if slab else -0.3
	Gfx.part(n, Gfx.box(0.3 * a, 0.04, 1.1 * a), col, 0, y, z0 - 0.15 * a, o)
	# pointe en chevron, vers +z
	for sd in [-1, 1]:
		var m := Gfx.part(n, Gfx.box(0.3 * a, 0.04, 0.8 * a), col, sd * 0.22 * a, y + 0.005, z0 + 0.5 * a, o)
		m.rotation.y = -sd * PI / 4
	if label != "":
		var l := Label3D.new()
		l.text = label
		l.font = Registre.reg
		l.font_size = 80
		l.pixel_size = 0.02
		l.outline_size = 22
		l.modulate = U.col(col).lightened(0.55)
		l.outline_modulate = Color("#1a120a")
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.position = Vector3(0, 1.9, 0)
		n.add_child(l)
	return n

## Orientation choisie à la pose (R ou molette) : la façade ne pivote plus vers la route.
func set_facing(a: float) -> void:
	faced = true
	face_a = a
	g.rotation.y = a
	place_entry()

## L'entrée existe-t-elle (case libre, sans route des héros) ?
func entry_free() -> bool:
	if entry_k < 0:
		return false
	var c := Nav.cell_pos(entry_k)
	return not Nav.STATIC[entry_k] and Nav.OCC.get(entry_k) == null and not G.ROADS.has(G.rkey(c)) and Nav.ENT.get(entry_k) == self

## Un feu follet peut-il l'atteindre depuis la route principale ?
func entry_linked() -> bool:
	if not entry_free():
		return false
	var c := Nav.cell_pos(entry_k)
	for dd in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
		if G.SNET.has(G.rkey(c + dd)):
			return true
	return false

## ----------------------------------------------------------- cave de la taverne
func beer_left() -> int:
	return inp * D.KEG + tap

## Sert jusqu'à n chopes ; on met un tonneau en perce quand le précédent est vide. Rend le nombre servi.
func take_beer(n: int) -> int:
	var got := 0
	while got < n:
		if tap <= 0:
			if inp <= 0:
				break
			inp -= 1
			tap = D.KEG
			draw_stock()
		var k := mini(tap, n - got)
		tap -= k
		got += k
	return got

## ----------------------------------------------------------- entrepôt
func depot_total() -> int:
	var n := 0
	for k in store:
		n += store[k]
	return n

## ----------------------------------------------------------------- boutique : étals

## Nombre d'étals selon le niveau (4, +1 par niveau, 8 au plus) ; le tableau suit.
func n_etals() -> int:
	var n := mini(D.ETAL_MAX, D.ETAL_N + lv - 1)
	while etals.size() < n:
		etals.append({"w": "", "n": 0, "lock": ""})
	return n

## Atelier d'une arme (ou des boucliers).
static func etal_shop(w: String) -> String:
	return "forgeron" if w == "bouclier" else D.WEAPONS[w].shop

## Sorte livrée (D.SHOP_KIND) qui garnit l'étal de l'arme w.
static func etal_kind(w: String) -> String:
	return D.SHOP_KIND[etal_shop(w)]

## Armes que la ville sait fabriquer pour cette sorte (boucliers compris pour la forge, avec l'Arsenal varié).
static func kind_weapons(k: String) -> Array:
	var shop: String = D.SHOP_KIND.find_key(k)
	var ws: Array = G.weapons_known(shop)
	if shop == "forgeron" and G.has_research("arsenal"):
		ws.append("bouclier")
	return ws

## Étal libre : ni arme posée ni réservation.
func _etal_free(e: Dictionary) -> bool:
	return e.w == "" and e.lock == ""

## Place pour la sorte k sur les étals (ceux de ses armes, plus les étals libres ou réservés à l'une d'elles).
func shelf_room(k: String) -> int:
	var r := 0
	var ws := kind_weapons(k)
	for i in n_etals():
		var e: Dictionary = etals[i]
		var w: String = e.w if e.w != "" else e.lock
		if (w != "" and ws.has(w) and etal_kind(w) == k) or _etal_free(e):
			r += D.ETAL_CAP - e.n
	return r

## Range n pièces de la sorte k : d'abord sur les étals de ses armes, puis sur un étal réservé ou libre,
## auquel on donne l'arme la moins présente en rayon (à égalité, la plus demandée par les héros en ville).
## Rend le nombre de pièces rangées.
func shelve(k: String, n: int) -> int:
	var ws := kind_weapons(k)
	if ws.is_empty():
		return 0
	var put := 0
	var tries := 0
	while put < n and tries < 40:
		tries += 1
		var best := -1
		for i in n_etals():
			var e: Dictionary = etals[i]
			if e.w != "" and ws.has(e.w) and e.n < D.ETAL_CAP and (best < 0 or e.n < etals[best].n):
				best = i
		if best < 0:
			# nouvel étal : réservé d'abord, libre ensuite
			for i in n_etals():
				var e: Dictionary = etals[i]
				if e.w == "" and e.lock != "" and ws.has(e.lock):
					e.w = e.lock
					best = i
					break
			if best < 0:
				var w := _pick_weapon(ws)
				for i in n_etals():
					if _etal_free(etals[i]):
						etals[i].w = w
						best = i
						break
		if best < 0:
			break
		etals[best].n += 1
		put += 1
		G.item_crafted(D.SHOPS[etal_shop(etals[best].w)], pos)
		if D.WEAPONS.get(etals[best].w, {}).has("legend"):
			G.legend_crafted(etals[best].w)
	draw_stock()
	return put

func _pick_weapon(ws: Array) -> String:
	var bw := ""
	var bs := 1e9
	for w in ws:
		var on := 0
		for e in etals:
			if e.w == w:
				on += 1
		var want := 0
		for a in G.advs:
			if a.aff == w or (w == "bouclier" and a.cls == "guerrier") or (D.WEAPONS.get(w, {}).has("cls2") and a.can_promote(D.WEAPONS[w].cls2)) or (D.WEAPONS.get(w, {}).has("legend") and a.can_legend(w)):
				want += 1
		var sc := on * 100.0 - want
		if sc < bs:
			bs = sc
			bw = w
	return bw

## Pièces en rayon pour l'arme w (« bouclier » : boucliers).
func units(w: String) -> int:
	var n := 0
	for e in etals:
		if e.w == w:
			n += e.n
	return n

## Prend n pièces de l'arme w ; un étal vidé redevient libre (ou attend son arme réservée).
func take(w: String, n: int) -> void:
	for e in etals:
		if n <= 0:
			break
		if e.w == w:
			var k := mini(n, e.n)
			e.n -= k
			n -= k
			if e.n == 0:
				e.w = ""
	draw_stock()

## Total des pièces en rayon.
func shelf_total() -> int:
	var n := 0
	for e in etals:
		n += e.n
	return n

## Enseigne : classe dont au moins ENSEIGNE_N étals portent les armes, « bazar » si plusieurs classes, sinon "".
func enseigne() -> String:
	var per := {}
	for i in n_etals():
		var e: Dictionary = etals[i]
		var w: String = e.w if e.w != "" else e.lock
		if w == "":
			continue
		var c: String = D.SHOPS[etal_shop(w)]
		per[c] = per.get(c, 0) + 1
	for c in per:
		if per[c] >= D.ENSEIGNE_N:
			return c
	return "bazar" if per.size() >= 2 else ""

func enseigne_name() -> String:
	var e := enseigne()
	return "Bazar" if e == "bazar" else D.ENSEIGNE.get(e, "")

## Réservation d'un étal : libre → chaque arme connue → libre (clic dans la fiche).
func cycle_lock(i: int) -> void:
	var ws := []
	for k in D.SHOP_KIND.values():
		for w in kind_weapons(k):
			if not ws.has(w):
				ws.append(w)
	var e: Dictionary = etals[i]
	var at := ws.find(e.lock)
	e.lock = ws[at + 1] if at + 1 < ws.size() else ""
	if e.n == 0:
		e.w = ""
	draw_stock()

static func etal_label(w: String) -> String:
	if w == "bouclier":
		return "Boucliers"
	return D.WEAPONS[w].aff.trim_prefix("les ").capitalize()

## Garnit les présentoirs du modèle (les quatre premiers étals) : un à trois exemplaires selon le stock,
## feutre et bannière à la couleur de la filière (gris : étal libre).
func _draw_shelves() -> void:
	if g == null or not g.has_meta("etals"):
		return
	var sig := str(etals)
	if sig == _shelf_seen:
		return
	_shelf_seen = sig
	var boards: Array = g.get_meta("etals")
	for i in boards.size():
		var e: Dictionary = etals[i] if i < etals.size() else {"w": "", "n": 0, "lock": ""}
		var w: String = e.w if e.w != "" else e.lock
		var col: int = Follet.TINT[{"clerc": "pretre"}.get(D.SHOPS[etal_shop(w)], D.SHOPS[etal_shop(w)])] if w != "" else 0x9a948a
		BoutLook.fill(boards[i], e.w, ceili(e.n / 2.0), col)

## ----------------------------------------------------------------- livraisons

## Porte sur une route des héros (et non seulement sur une route des employés).
func hero_door() -> bool:
	return door_pos != null and G.NET.has(G.rkey(door_pos))

## Place pour une livraison de la sorte k, livraisons en route comprises.
func room_in(k: String) -> int:
	if id == "boutique":
		return shelf_room(k) - res_in
	if D.STAFF_ONLY.has(id):
		return depot_room(k)
	if D.RECIPE.has(id):
		return cap_of(k) - mix.get(k, 0) - pending(k) if D.RECIPE[id].has(k) else 0
	return cap("inp") - inp - res_in

## Atelier à deux entrées : place de la sorte k (RECIPE_CAP objets d'avance).
func cap_of(k: String) -> int:
	return D.RECIPE[id].get(k, 0) * D.RECIPE_CAP

## Pièces de la sorte k promises par un porteur en route.
func pending(k: String) -> int:
	var n := 0
	for v in G.vills:
		if v.pjob != null and v.pjob.to == self and v.pjob.kind == k:
			n += v.pjob.n
	return n

## Stock d'entrée (pour juger d'une destination « à sec ») ; k : celui de cette sorte (atelier à deux entrées).
func in_total(k: String = "") -> int:
	if D.RECIPE.has(id) and k != "":
		return mix.get(k, 0)
	return shelf_total() if id == "boutique" else inp

## Reçoit n pièces de la sorte k (porteur ou ru).
func receive(k: String, n: int) -> void:
	if id == "boutique":
		shelve(k, n)
		G.delivered[k] = G.delivered.get(k, 0) + n
		return
	if D.STAFF_ONLY.has(id):
		store[k] = store.get(k, 0) + n
	elif D.RECIPE.has(id):
		mix[k] = mini(cap_of(k), mix.get(k, 0) + n)
		inp = _mix_total()
		G.delivered[k] = G.delivered.get(k, 0) + n
	else:
		inp = mini(cap("inp"), inp + n)
		G.delivered[k] = G.delivered.get(k, 0) + n
	draw_stock()

## Place encore libre, livraisons en route comprises.
func depot_room(k: String = "") -> int:
	if k != "" and not depot_takes(k):
		return 0
	return depot_cap() - depot_total() - res_in

## Place totale de l'entrepôt : doublée s'il n'accepte qu'une seule matière.
func depot_cap() -> int:
	return D.DEPOT_CAP * (2 if accept.size() == 1 else 1)

func depot_takes(k: String) -> bool:
	return accept.is_empty() or accept.has(k)

## Coche ou décoche une matière de l'entrepôt spécialisé.
func toggle_accept(k: String) -> void:
	if accept.has(k):
		accept.erase(k)
	else:
		accept[k] = true

## Matières qu'un entrepôt peut recevoir : produits des chaînes (hors bière), dans l'ordre des chaînes.
static func depot_kinds() -> Array:
	var out := []
	for ch in D.CHAINS:
		if ch[2] != "beer" and not out.has(ch[2]):
			out.append(ch[2])
	return out

## Consignes de livraison : actives pour un fournisseur de plusieurs sortes de clients, une fois la recherche faite.
func orders_on() -> bool:
	return G.research.has("consignes") and Chaland.clients(id).size() >= 2

func order_w(c: String) -> int:
	return orders.get(c, 2)

func cycle_order(c: String) -> void:
	orders[c] = (order_w(c) + 1) % 5

## Part visée pour ce client (poids / somme des poids).
func order_share(c: String) -> float:
	var tot := 0
	for x in Chaland.clients(id):
		tot += order_w(x)
	return order_w(c) / float(tot) if tot > 0 else 0.0

## Bonus de choix d'une livraison : en retard sur sa part visée, le client passe devant.
func order_bonus(c: String) -> float:
	var tot := 0
	for x in sent:
		tot += sent[x]
	var got: float = sent.get(c, 0) / float(tot) if tot > 0 else 0.0
	return 80.0 * (order_share(c) - got)

func note_sent(c: String, n: int) -> void:
	sent[c] = sent.get(c, 0) + n
	var tot := 0
	for x in sent:
		tot += sent[x]
	# mémoire courte : les vieux envois s'effacent
	if tot > 40:
		for x in sent:
			sent[x] = sent[x] / 2

## Quantité de la sorte k qu'un porteur peut encore venir prendre.
func depot_avail(k: String) -> int:
	return store.get(k, 0) - res_store.get(k, 0)

## Où l'on livre la matière première : l'entrée des employés, sinon la porte.
## Entrepôt : son entrée sert aux rus ; les porteurs ne l'empruntent que si elle est reliée.
func staff_door() -> Vector3:
	if id == "entrepot" and not entry_linked():
		return door()
	return Nav.cell_pos(entry_k) if D.STAFF_IN.has(id) and entry_k >= 0 else door()

## Peut-on lui livrer sa matière première ? (entrepôt : sa porte suffit, l'entrée est facultative)
func can_receive() -> bool:
	return connected and (not D.STAFF_IN.has(id) or id == "entrepot" or entry_linked())

## Porte : la case de route reliée la plus proche du bâtiment (on ne marche pas dans l'herbe).
func door() -> Vector3:
	if door_pos != null:
		return door_pos
	return pos + Vector3(0, 0, half + 0.9)

## Places assises en terrasse (taverne), en coordonnées du monde.
func seat(i: int) -> Dictionary:
	var ss: Array = g.get_meta("seats")
	var s: Array = ss[i % ss.size()]
	# places en plus (niveaux) : debout, un pas derrière la place d'origine
	var back := Vector2(s[0] - s[2], s[1] - s[3]).normalized() * 0.75 * (i / ss.size())
	return {"p": g.to_global(Vector3(s[0] + back.x, 0, s[1] + back.y)), "look": g.to_global(Vector3(s[2], 0, s[3]))}

## Camp d'entraînement : le mannequin du poste i encaisse un coup.
## Fait vaciller un mannequin du camp ; renvoie sa position (point d'impact) ou null.
func whack(i: int):
	if not g.has_meta("dummies"):
		return null
	var ds: Array = g.get_meta("dummies")
	var dm: Node3D = ds[i % ds.size()]
	if not is_instance_valid(dm):
		return null
	var side := 1.0 if randf() < 0.5 else -1.0
	G.anim(0.5, func(k: float): dm.rotation.z = side * 0.35 * sin(k * PI * 2) * (1 - k), func(): dm.rotation.z = 0, dm)
	return dm.global_position + Vector3(0, 1.15, 0)

func free_seat() -> int:
	var used := guests.map(func(a): return a.seat)
	for i in room():
		if not used.has(i):
			return i
	return 0

## ----------------------------------------------------------- file d'attente
func line_count() -> int:
	var n := 0
	for e in line:
		n += e.ms.size()
	return n

## Clients actuellement au comptoir (ou qui s'y rendent, leur tour venu).
func busy() -> int:
	return G.advs.filter(func(a): return a.tb == self and a.turn and (a.state == "inside" or a.state == "walk") and a.action == "service").size()

func join_line(a) -> void:
	for e in line:
		if e.ms.has(a):
			return
	var whole: bool = D.ROOM.has(id) and a.party != null
	line.append({"ms": a.party.ms if whole else [a], "party": a.party if whole else null, "t": 0.0})
	_place_line()
	draw_stock()

## Places dans la rue : la file part de la porte, longe la façade puis suit la route.
func line_slots() -> Array:
	if _slot_ver == Nav.NAVVER:
		return _slots
	_slot_ver = Nav.NAVVER
	_slots = []
	var c := G.cell_of(door())
	var d := pos - c
	var toward := Vector3(signf(d.x), 0, 0) if absf(d.x) > half else Vector3(0, 0, signf(d.z))
	var best := []
	for s in [1, -1]:
		var dir: Vector3 = Vector3(absf(toward.z), 0, absf(toward.x)) * s
		var seen := {G.rkey(c): true}
		var cur := c
		var out_s := []
		while out_s.size() < D.LINE_MAX:
			var nx = null
			for dd in [dir, Vector3(dir.z, 0, dir.x), Vector3(-dir.z, 0, -dir.x)]:
				var q: Vector3 = cur + dd * 2
				if G.ROADS.has(G.rkey(q)) and not seen.has(G.rkey(q)):
					nx = q
					dir = dd
					break
			if nx == null:
				break
			cur = nx
			seen[G.rkey(cur)] = true
			var off := toward if absf(dir.dot(toward)) < 0.1 else Vector3(absf(dir.z), 0, absf(dir.x))
			for k in [-0.5, 0.5]:
				out_s.append(cur + dir * k + off * 0.55)
		if out_s.size() > best.size():
			best = out_s
	_slots = best if best.size() else [c]
	return _slots

func _place_line() -> void:
	var sl := line_slots()
	var i := 0
	for e in line:
		for m in e.ms:
			var q: Vector3 = sl[mini(i, sl.size() - 1)]
			if m.slot != q:
				m.slot = q
				m.g.set_meta("nav", {})  # nouveau chemin : sinon il couperait les virages par l'herbe
			i += 1

## Dans la file, on regarde le dos de celui de devant ; le premier regarde la porte.
func line_look(a) -> Vector3:
	var prev := door()
	for e in line:
		for m in e.ms:
			if m == a:
				return prev
			prev = m.slot
	return prev

func _line_ok(e: Dictionary) -> bool:
	if e.party != null:
		return G.parties.has(e.party) and e.party.act == "queue" and e.party.b == self
	var a = e.ms[0]
	return G.is_adv(a) and a.tb == self and _in_line(a)

func _in_line(a) -> bool:
	return a.action == "queue" and a.brawl == null and (a.state == "walk" or a.state == "queue")

func _step_line(dt: float) -> void:
	if line.is_empty():
		_shut_t = 0.0
		return
	var n := line_count()
	line = line.filter(_line_ok)
	_shut_t = 0.0 if is_open() else _shut_t + dt
	if _shut_t > 4:
		for e in line.duplicate():
			e.ms[0].say("Fermé ?! On faisait la queue pour rien !", 3, "sad")
			_quit(e, "ferme")
		return
	var bard: bool = G.city.bard_near(door()) or Meteo.calm()
	for e in line.duplicate():
		e.t += dt * (0.4 if bard else Meteo.line_k())
		if e.t > D.LINE_CALM and not bard:
			for m in e.ms:
				m.mood(-0.4 * dt, "file")
			if not e.has("yell"):
				e.yell = true
				_quarrel(e.ms[0])
		var m0 = e.ms[0]
		if m0.bt <= 0 and randf() < dt * 0.05:
			m0.say(U.pick(["♪ … et le slime n'avait plus de chapeau ♪", "Elle est bien, sa chanson.", "Encore ! … Enfin, la file avance ?"] if bard else ["Ça avance, oui ?", "J'étais là avant !", "On m'attend, dans cette grotte.", "Qui a pété ?", "Il a pris DEUX places, lui."]), 2.5, "win" if bard else "")
		if e.t > D.LINE_PATIENCE:
			m0.say(U.pick(["J'en ai assez d'attendre !", "Je vieillis à vue d'œil, ici !", "Je reviendrai quand ce sera vide. Donc jamais."]), 3, "sad")
			for m in e.ms:
				m.mood(-4, "file")
			_quit(e, "file")
	_serve()
	if n != line_count():
		draw_stock()
	_place_line()

## Un client agacé engueule l'employé du comptoir, qui encaisse.
func _quarrel(a) -> void:
	if worker == null or worker.magic or not needs or randf() > 0.5:
		return
	a.say(U.pick(["Plus vite, là-dedans !", "C'est pour aujourd'hui ?!", "Vous dormez, au comptoir ?", "Je connais le patron, vous savez !"]), 2.5, "sad")
	Lbl.float_text(pos + Vector3(0, 3.4, 0.6), U.pick(["Je n'ai que deux mains !", "Chacun son tour !", "Patience, l'ami !", "On se calme !"]), "w")
	worker.mood(-3, "querelle")
	worker.gripe("querelle")

func _quit(e: Dictionary, why: String) -> void:
	line.erase(e)
	if why == "file" and worker != null and needs:
		worker.mood(-2, "querelle")
	for m in e.ms.duplicate():
		m.gripe(why, self)
		m.line_cd = 40.0
	if e.party != null:
		e.party.quit_line()
	else:
		e.ms[0].decide()

## Fait entrer ceux dont c'est le tour. Un petit groupe peut doubler une grande compagnie,
## mais plus au bout de 12 s d'attente : les places lui sont alors réservées.
func _serve() -> void:
	if not is_open():
		return
	if D.COUNTER.has(id):
		var free: int = counter() - busy()
		while free > 0 and line.size():
			var a = line.pop_front().ms[0]
			a.turn = true
			a.go(door() + Vector3(U.rnd(-0.6, 0.6), 0, U.rnd(-0.4, 0.4)), "service")
			free -= 1
		return
	# certaines entrées servent d'abord les duos (seau) ou les compagnies (barque)
	var pr: int = D.acc(id, "prio", 0) if floor_i > 0 else 0
	var order := line
	if pr > 0:
		var first := func(e): return e.ms.size() == 2 if pr == 2 else e.party != null
		order = line.filter(first) + line.filter(func(e): return not first.call(e))
	for e in order:
		if has_room(e.ms.size()) and e.ms.all(_in_line):
			line.erase(e)
			if e.party != null:
				e.party.go("service", self)
			else:
				e.ms[0].service(self)
			return
		if e == line[0] and e.t > 12:
			return

func _produce(dt: float, every: float, text: String, cls: String, nsparks: int, spread: float, dz: float) -> void:
	prod += dt * pace() * D.RES_SPEED * field_k()
	if prod >= every:
		prod = 0
		out += 1
		draw_stock()
		Lbl.float_text(pos + Vector3(0, 3.2, 1), text, cls)
		for i in nsparks:
			Fx.spark(pos + Vector3(U.rnd(-spread, spread), 0.8, dz))

func _mix_total() -> int:
	var n := 0
	for k in mix:
		n += mix[k]
	return n

## L'atelier à deux entrées a-t-il de quoi faire un objet ?
func mix_ready() -> bool:
	for k in D.RECIPE[id]:
		if mix.get(k, 0) < D.RECIPE[id][k]:
			return false
	return true

## Ateliers et transformateurs : consomme l'entrée, produit l'objet suivant.
func _transform(dt: float) -> void:
	var tr: Array = D.TRANSFORM[id]
	var rec: bool = D.RECIPE.has(id)
	# atelier de légende : il lui faut aussi un matériau du donjon en réserve
	var mat: String = D.LEGEND[id].mat if D.LEGEND.has(id) else ""
	working = is_open() and (mix_ready() if rec else inp >= tr[0]) and out < cap("out") and (mat == "" or G.mats.get(mat, 0) > 0)
	if not working:
		return
	prod += dt * pace() * (1.0 if D.SHOPS.has(id) else D.RES_SPEED)
	if prod < tr[2]:
		return
	prod = 0
	if rec:
		for k in D.RECIPE[id]:
			mix[k] -= D.RECIPE[id][k]
		inp = _mix_total()
	else:
		inp -= tr[0]
	if mat != "":
		G.mats[mat] -= 1
	out += tr[1]
	draw_stock()
	Lbl.float_text(pos + Vector3(0, 3.2, 1), tr[3], "g")

## ferme : nourriture produite par cycle et prix du prochain niveau (0 : niveau maximal)
func farm_food() -> int:
	return D.FARM_FOOD + D.FARM_LV_FOOD * (lv - 1)

func farm_up_cost() -> int:
	return 0 if lv >= D.FARM_MAX_LV else D.FARM_LV_COST * lv

func update(dt: float) -> void:
	t += dt
	if stk != null and randf() < dt * 4:
		draw_stock()
	if D.GATHER.has(id) and is_open() and out < cap("out"):
		var gt: Array = D.GATHER[id]
		_produce(dt, gt[0], gt[1], "w", gt[2], gt[3], gt[4])
	if D.TRANSFORM.has(id):
		_transform(dt)
	if haul_t > 0:
		haul_t -= dt
	if hire_t > 0:
		hire_t -= dt
	if id == "ferme" and is_open():
		food_t += dt * pace()
		if food_t >= D.FOOD_CYCLE:
			food_t = 0
			G.food += farm_food()
			G.flow("food", farm_food())
			Lbl.float_text(pos + Vector3(0, 3.4, 0.6), "+%d nourriture" % farm_food(), "g")
	if id == "brasserie":
		working = is_open() and inp >= 1 and out < cap("out")
		if working:
			prod += dt * pace() * D.RES_SPEED
			if prod >= 6:
				prod = 0
				inp -= 1
				out += 1
				draw_stock()
				Lbl.float_text(pos + Vector3(0, 3.4, 0.6), "+1 tonneau", "g")
	if D.ROOM.has(id) and not guests.is_empty():
		var n := guests.size()
		guests = guests.filter(func(a): return G.is_adv(a) and a.tb == self and (a.state == "inside" or a.state == "dungeon" or a.state == "dungeonWait" or (a.state == "walk" and a.action == "service")))
		if n != guests.size():
			draw_stock()
	if id == "guilde":
		_match(dt)
	# l'odeur de fromage attire des rats au niveau 2
	var rat: int = D.acc(id, "rat", 0) if floor_i > 0 else 0
	if rat > 0 and is_open() and G.cave.floors[floor_i].on:
		acc_t += dt
		if acc_t >= rat:
			acc_t = 0.0
			if G.cave.add_monster(floor_i, D.FLOORS[floor_i].base) != null:
				Lbl.float_text(pos + Vector3(0, 3.4, 0.6), "Un rat attiré par le fromage", "g")
	if D.ROOM.has(id) or D.COUNTER.has(id):
		_step_line(dt)
	if id == "kiosque":
		_play_music(dt)
	_update_flag()
	# hors champ : ni lueur, ni fumée, ni drapeau qui bat
	if not G.seen(pos, 12.0):
		if Activite.has(id):
			Activite.step(self, dt)
		if id == "tour" and is_open():
			_tower(dt)
		return
	if id == "fonderie":
		var f := 1 + sin(t * 9) * 0.15 + randf() * 0.1 if working else 0.25
		var gl: MeshInstance3D = g.get_meta("glow")
		(gl.material_override as StandardMaterial3D).emission_energy_multiplier = 3 * f
		(g.get_meta("light") as OmniLight3D).light_energy = 2 * f
	var act_on: bool = act.get("on", true) or not Activite.has(id)
	if Activite.has(id):
		Activite.step(self, dt)
	for f in g.get_meta("fx"):
		if not act_on: continue
		if f.get("work") and not working: continue
		if f.get("rare") and (not is_open() or out >= cap("out") or randf() > 0.15): continue
		if needs and f.has("smoke") and not is_open(): continue
		if f.has("smoke") and randf() < dt * 2.2:
			Fx.smoke(g.to_global(f.smoke), 0x8c8580 if f.get("dark") else 0xe0dbd5, 1.2 if f.get("dark") else 0.9)
		if f.has("sparks") and randf() < dt * 6:
			Fx.spark(g.to_global(f.sparks), f.get("magic", false))
	if g.has_meta("flag"):
		(g.get_meta("flag") as Node3D).rotation.y = sin(t * 3) * 0.25
	if id == "tour" and is_open():
		_tower(dt)

## Tour de guet : tire sur l'ennemi le plus proche.
func _tower(dt: float) -> void:
	cd -= dt
	if cd <= 0:
		var e = G.nearest_enemy(pos, 11)
		if e != null:
			cd = 0.9
			Fx.shot(pos + Vector3(0, 4.8, 0), e.g.position + Vector3(0, 0.9, 0))
			e.hit(11)
			Fx.sfx("arrow", pos)
		else:
			cd = 0.25

## Le barde se balance et chante, faux mais fort.
func _play_music(dt: float) -> void:
	var bc: Dictionary = g.get_meta("bard")
	(bc.b as Node3D).rotation.z = sin(t * 3) * 0.1
	(bc.b as Node3D).position.y = absf(sin(t * 3)) * 0.06
	cd -= dt
	if cd <= 0:
		cd = U.rnd(5, 9)
		Lbl.float_text(pos + Vector3(0.45 + U.rnd(-0.5, 0.5), 2.6, 0.45), U.pick(["♪", "♫", "♪ ♫", "♪ la la la ♪"]), "lvl")

func hit(dmg: float) -> void:
	if hp <= 0:
		return
	hp -= dmg
	bar.show = true
	bar.set_hp(hp / max_hp)
	Fx.sfx("hit", pos)
	var p0 := pos.x
	var gg := g
	G.anim(0.12, func(k: float): gg.position.x = p0 + sin(k * 30) * 0.06 * (1 - k), func(): gg.position.x = p0, gg)
	if hp <= 0:
		Fx.sfx("crash", pos)
		Fx.puff(pos, "CRAC !", 0xb8a890, 8 if D.WALLISH.has(id) else 16)
		Ruine.note(self)
		remove()
		if id == "taverne" and G.taverne() == null:
			G.game_over()
		elif not D.WALLISH.has(id):
			G.message("%s : en ruine ! Les assurances ne couvrent pas les gobelins, mais on peut rebâtir." % d.name)

func remove() -> void:
	if not G.buildings.has(self):
		return
	G.buildings.erase(self)
	for k in cells:
		if Nav.OCC.get(k) == self:
			Nav.set_occ(k, null)
	if id == "maison":
		G.rehouse(self)
	if entry_k >= 0 and Nav.ENT.get(entry_k) == self:
		Nav.set_ent(entry_k, null)
	if entry_node != null:
		entry_node.queue_free()
		entry_node = null
		entry_k = -1
		G.update_road_mask()
	hp = 0
	var gg := g
	var s0 := g.scale
	G.anim(0.5, func(k: float): gg.scale = Vector3(s0.x, maxf(0.01, 1 - k) * s0.y, s0.z), gg.queue_free)
	if pad != null:
		var pd := pad
		G.anim(1.2, func(k: float): pd.set_instance_shader_parameter("grow", 1.0 - k), pd.queue_free, pd)
	if id == "prison":
		# prison rasée : les détenus s'en vont, sans payer l'amende
		for a in inmates.duplicate():
			a.leave_prison(false)
		inmates.clear()
	if worker != null:
		G.remove_villager(worker)  # l'employé part avec son bâtiment
		worker = null
	for hv in haulers + helpers:
		if G.vills.has(hv):
			G.remove_villager(hv)  # ses transporteurs et employés d'appoint aussi
	haulers.clear()
	helpers.clear()
	for mb in brooms:
		G.remove_villager(mb)
	brooms.clear()
	if floor_i > 0:
		_evict()
	for a in guests + queue.map(func(q): return q[0]):
		if G.is_adv(a) and a.tb == self and a.state == "inside":
			a.step_out()
			a.decide()
	guests = []
	queue = []
	for e in line.duplicate():
		if _line_ok(e):
			_quit(e, "ferme")
	line = []
	if G.focus == self:
		G.set_focus(null)
	G.compute_net()
	# follets restés dans l'emprise ou sur l'entrée : ils sautent sur la route la plus proche
	for v in G.vills:
		var k := Nav.idx_of(v.g.position)
		if not v.gone and not Nav.staff_walkable(k) and absf(v.g.position.x - pos.x) < half + 2.5 and absf(v.g.position.z - pos.z) < half + 2.5:
			var ns := Nav.nearest_free(k, Nav.STAFF)
			if ns != k:
				v.g.position = Nav.cell_pos(ns)
				v.g.position.y = U.height_at(v.g.position.x, v.g.position.z)
				v.g.remove_meta("nav")

## Accès détruit : tout le monde remonte, les monstres restent en bas.
func _evict() -> void:
	var inside := guests.filter(func(a): return G.is_adv(a) and a.tb == self and (a.state == "dungeon" or a.state == "dungeonWait"))
	guests = []
	for a in inside:
		a.g.visible = true
		a.g.position = door()
		a.state = "idle"
	for p in G.parties.duplicate():
		if p.b == self and p.act == "service":
			p.ms[0].say("L'entrée s'est écroulée ! On n'a rien touché !", 3, "sad")
			p.timer = 0.0
			p.act = "debrief"
			p.next()
	for a in inside:
		if a.party == null and a.state == "idle" and G.is_adv(a):
			a.say("Hé ! Je n'avais pas fini !", 3, "sad")
			a.decide()

## Guilde : regroupe les inscrits en compagnies.
func _match(dt: float) -> void:
	var n := queue.size()
	queue = queue.filter(func(q): return G.is_adv(q[0]) and q[0].tb == self and q[0].state == "inside" and q[0].party == null)
	for q in queue:
		q[1] += dt
	if queue.size() >= 2 and (queue.size() >= 4 or queue[0][1] > 8):
		var ms := []
		for q in queue.slice(0, 5):
			ms.append(q[0])
		queue = queue.slice(ms.size())
		for m in ms:
			m.step_out()
		var p := Party.new(ms)
		formed += 1
		Lbl.float_text(pos + Vector3(0, 4, 0), "Nouvelle compagnie : %s !" % p.name, "lvl")
		G.message("La guilde forme « %s » (%d membres)." % [p.name, ms.size()], 4)
		n = -1
	if n != queue.size():
		draw_stock()
