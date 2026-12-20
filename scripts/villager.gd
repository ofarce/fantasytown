class_name Villager
extends RefCounted
## Habitant, un feu follet (voir Follet) : employé d'un bâtiment, ou transporteur entre les bâtiments.
## Sans transporteur, l'employé d'un bâtiment de chaîne porte lui-même sa production au bâtiment suivant.

var name: String
var first: String
var is_v := true
var job = null
## maison des follets où il loge (null : balai enchanté, ou sans toit)
var home = null
## transporteur attitré : le bâtiment producteur dont il livre la production (null : transporteur libre)
var post = null
## employé d'appoint (niveaux du bâtiment) : travaille à l'intérieur, ne livre pas
var helper := false
var state := "idle"
var pjob = null
var carry := 0
var kind := ""
var t := 0.0
## temps de logique en attente (hors champ : tous les G.LAZY_DT)
var lag := 0.0
var speed := 3.3
var scene = null
var wait := 0.5
var tunic: int
var c: Dictionary
var g: Node3D
var pack: Node3D
var bub: Lbl
var bt := 0.0
var tag: Lbl
var ring: MeshInstance3D
var idle_to = null
## balayeur : saleté visée, temps de balayage, balai
var sweep = null
var sweep_t := 0.0
var broom: Node3D = null
## balai enchanté (employé de la cabane du balayeur) : pas de personnage, un balai magique de la taille d'un héros
var magic := false
## animation du balai : pivot (poignée), botte de paille, phase et amplitudes lissées
var bpiv: Node3D
var bbr: Node3D
var bph := 0.0
var bamp := 0.0
var bfreq := 0.0
var blean := 0.0
var bhov := 0.0
var btw := 0.0
var bspark := 0.0
const BROOM_L := 1.68
const SWEEP_DUR := 1.6
## métier dont il porte la coiffe et la couleur (Follet.JOBS), coiffe gardée de sa vie de héros
var look := ""
var keep := ""
## profil d'aventurier conservé : race, classe, niveau, équipement, palmarès
var prof := {}
## gestes de travail au poste (métiers en plein air, voir Work.POSTS)
var w: Work = null
## moral (0 à 100, voir D.MORALE_*) et dernière cause notable de variation
var morale := D.MORALE_START
var morale_why := ""
## prochaines sensations (horloge de City) : saleté, bousculade ; pause : délai, buvette visée
var dirt_cd := 0.0
var bump_cd := 0.0
var break_cd := 0.0
var brk = null
var feel_t := 0.0
## démission : à traiter au prochain pas (quit), puis départ vers la sortie (gone)
var quit := false
var gone := false
## état repris une fois sorti du poste (livraison ou pause)
var after_exit := "pick"
## Fronde des Tabliers : place devant la taverne, pancarte
var fronde_p := Vector3.ZERO
var placard: Node3D = null
## garde (employé du poste de garde) : PV, assommé, ivrogne visé, prisonnier escorté, mission en cours
## (duty : « patrol » ronde, « brawl » bagarre à séparer), point visé, halte, ennemi, coup suivant
var hp := D.GUARD_HP
var ko := 0.0
var catch = null
var prisoner = null
var duty := "patrol"
var beat = null
var duty_t := 0.0
var foe = null
var hit_cd := 0.0
var spot_t := 0.0
var off_road := false
var hpbar: Lbl = null

const WORKS_OUTSIDE := ["mine", "bucheron", "carriere", "ferme", "champ", "mandragore", "rucher", "balayeur", "camp"]

func _init(nm: String, tun: int, p: Vector3, intro: String = "", from = null, mb: bool = false) -> void:
	name = nm
	first = nm.split(" ")[0]
	tunic = tun
	t = U.rnd(0, 9)
	if from != null:
		prof = {"race": from.race, "cls": from.cls, "level": from.level, "power": from.power(), "equip": from.equip_text(),
			"aff": from.aff, "exped": from.exped, "wins": from.wins, "losses": from.losses, "purse": from.purse,
			"skin": from.skin, "horse": from.horse_name if from.horse != null else "", "xp": from.xp}
	else:
		prof = {"race": "humain", "cls": "apprenti", "born": true, "level": 1, "power": 1.5, "equip": "une fourche", "aff": U.pick(D.WEAPONS.keys()),
			"exped": 0, "wins": 0, "losses": 0, "purse": U.rndi(3, 15), "skin": U.pick(D.RACES.humain.skin), "horse": "", "xp": 0}
	magic = mb
	if magic:
		prof.equip = "sa propre paille"
		c = _make_magic_broom()
		g = c.g
		g.position = p
		G.world.add_child(g)
	else:
		# un héros reconverti devient follet à son tour : il garde sa carrure et la coiffe de sa classe
		c = Follet.make("", D.RACES[prof.race].sc * 0.95)
		if from != null:
			keep = Follet.SOUVENIR.get(prof.cls, "seau")
			Follet.dress(c, "", keep)
		g = c.g
		g.position = p
		G.world.add_child(g)
	pack = Node3D.new()
	# chargement porté devant, à bout de bras (la flamme est derrière)
	pack.position = Vector3(0, 0.24, 0.5)
	c.b.add_child(pack)
	bub = Lbl.bubble(g, 2.6)
	tag = Lbl.tag(g, -0.35, nm)
	tag.show = false
	ring = Gfx.ring(0x9ad0ff)
	g.add_child(ring)
	if intro != "":
		say(intro, 4)

func spd() -> float:
	var k := G.haul_fast() if job == null and not magic else (1.3 if guard() else 1.0)
	if not magic:
		k *= D.WISP_SPD
	return speed * k * (1.0 if G.on_road(g.position) else 0.67) * work_k()

## Variation du moral, consignée avec sa cause (clé de D.STAFF_MOODS). Le balai enchanté ne se plaint jamais.
func mood(d: float, why: String) -> void:
	if magic or gone:
		return
	var m0 := morale
	morale = clampf(morale + d, 0, 100)
	G.city.staff_mood(why, morale - m0)
	if absf(d) >= 1:
		morale_why = why
	if morale <= 0:
		quit = true

## Note une plainte du personnel dans le registre des doléances.
func gripe(kind: String) -> void:
	G.city.gripe(kind, self, job)

## Cadence de travail : pleine au-dessus de D.MORALE_SLOW, jusqu'à D.MORALE_SLOW_K quand le moral est à zéro.
func work_k() -> float:
	if magic or morale >= D.MORALE_SLOW:
		return 1.0
	return lerpf(D.MORALE_SLOW_K, 1.0, morale / D.MORALE_SLOW)

## Bousculé par un ivrogne : une pièce du chargement tombe et se perd.
func spill() -> void:
	if carry <= 0 or pjob == null or state != "drop":
		return
	carry -= 1
	G.city.spilled += 1
	Lbl.float_text(g.position + Vector3(0, 2.2, 0), "−1 %s" % D.KIND[kind][0], "r")
	Fx.puff(g.position, "", 0xd8c8a0, 3)
	show_load()
	if carry == 0:
		pjob.to.res_in = maxi(0, pjob.to.res_in - pjob.n)
		pjob = null
		state = "idle"
		wait = 0.5

## Moral en berne : part souffler à la buvette la plus proche s'il y a de la place.
func _try_break() -> bool:
	if magic or break_cd > G.city.clock or morale >= D.BREAK_BELOW or carry > 0:
		return false
	var best = null
	var bd := 1e9
	for b in G.buildings:
		var ok: bool = (b.id == "buvette" and b.build_k >= 1.0 and b.connected) or (b.id == "bains" and b.is_open())
		if ok and b.break_list().size() < D.BREAK_ROOM:
			var l := U.fdist(b.pos, g.position)
			if l < bd:
				bd = l
				best = b
	if best == null:
		return false
	brk = best
	best.break_list().append(self)
	best.draw_stock()
	g.visible = true
	c.b.rotation.x = 0
	if randf() < 0.5:
		say(U.pick(["Je vais tremper mes pieds.", "Un bain, et je reviens. Promis.", "Ils m'ont usé, ces héros."] if best.id == "bains" else ["Je fais une pause. Une vraie.", "Je reviens dans cinq minutes. Peut-être.", "Si on me cherche, je suis à la buvette.", "Ils m'ont usé, ces héros."]), 2.5)
	if w != null:
		state = "exit"
		after_exit = "toBreak"
		w.leave()
	else:
		state = "toBreak"
	return true

## Fronde des Tabliers : pose tout, pancarte à la main, et file manifester devant la taverne.
func join_fronde(p: Vector3) -> void:
	release()
	carry = 0
	show_load()
	if brk != null:
		_end_break()
	g.visible = true
	c.b.rotation.x = 0
	fronde_p = p
	if w != null:
		# il quitte son poste par la porte, pas à travers champs
		state = "exit"
		after_exit = "fronde"
		w.leave()
	else:
		state = "fronde"
	if placard == null:
		placard = Node3D.new()
		placard.position = Vector3(0.5, 0, 0.08)
		c.b.add_child(placard)
		Gfx.part(placard, Gfx.cyl(0.035, 0.035, 2.1, 6), 0x7a5030, 0, 1.05, 0)
		Gfx.sign_board(placard, U.pick(["GRÈVE !", "DES PAUSES !", "À BAS LES IVROGNES", "NOS TABLIERS VALENT DE L'OR", "RESPECT !"]), 1.2, 0.5, 0, 2.05, 0.05, 0, "#8a2a1a")
	say(U.pick(["On pose les outils !", "Tous à la taverne !", "Assez !"]), 2.5)

func leave_fronde() -> void:
	if placard != null:
		placard.queue_free()
		placard = null
	if after_exit == "fronde":
		after_exit = "idle"
	if state == "fronde":
		state = "idle"
		wait = U.rnd(0.2, 1.5)

func _end_break() -> void:
	if brk != null and G.buildings.has(brk):
		brk.break_list().erase(self)
		brk.draw_stock()
		g.position = brk.door()
	brk = null
	g.visible = true
	g.set_meta("nav", {})
	break_cd = G.city.clock + D.BREAK_CD
	state = "idle"
	wait = 0.3

func say(text: String, dur: float = 2.5, cls: String = "") -> void:
	bub.say(text, cls)
	bt = dur

func focus(on: bool) -> void:
	tag.show = on
	ring.visible = on

## arme dessinée pour chaque sorte livrée à la Boutique
const ITEM_OF := {"arme": "epee", "arcs": "arc", "bagu": "baton", "noue": "noueux", "arba": "arbalete", "beni": "benie",
	"rune": "runique", "ronce": "ronces", "pieu": "pieux", "lant": "lanterne",
	"l_rune": "w_mithril", "l_arba": "w_repet", "l_ronce": "w_corail", "l_pieu": "w_spectre", "l_beni": "w_jugement", "l_lant": "w_astral"}

func show_load() -> void:
	Gfx.clear_children(pack)
	for i in carry:
		if kind == "ore":
			Gfx.part(pack, G.ore_mesh(), 0x4a4650, (i % 2) * 0.24 - 0.12, (i / 2) * 0.2, 0)
		elif kind == "orge":
			Gfx.part(pack, Gfx.cyl(0.1, 0.12, 0.45, 8), 0xf0cc50, 0, i * 0.2, 0)
		elif kind == "wood":
			Gfx.part(pack, Gfx.cyl(0.08, 0.08, 0.55, 8), 0x8a5a2a, 0, i * 0.15, 0).rotation.z = PI / 2
		elif kind == "plank":
			Gfx.part(pack, Gfx.box(0.8, 0.06, 0.18), 0xd8a860, 0, i * 0.08, 0)
		elif kind == "mandra":
			Gfx.part(pack, Gfx.sph(0.12, 8), 0xc89a6a, (i % 2) * 0.22 - 0.11, (i / 2) * 0.2, 0)
			Gfx.part(pack, Gfx.cone(0.08, 0.2, 5), 0x4f9a3a, (i % 2) * 0.22 - 0.11, (i / 2) * 0.2 + 0.18, 0)
		elif kind == "ess":
			Gfx.part(pack, Gfx.cyl(0.04, 0.1, 0.28, 8), 0, i * 0.2 - 0.2, 0.05, 0, {"mat": Gfx.glow(Color(1.1, 0.6, 2.0)), "cast": false})
		elif kind == "wax":
			Gfx.part(pack, Gfx.cyl(0.15, 0.15, 0.12, 6), 0xf2c040, 0, i * 0.13, 0)
		elif kind == "candle":
			Gfx.part(pack, Gfx.cyl(0.05, 0.06, 0.4, 8), 0xf6ecd0, i * 0.14 - 0.14, 0.05, 0)
		elif kind == "beer":
			Gfx.part(pack, Gfx.cyl(0.14, 0.14, 0.32, 10), 0x8a5a2a, 0, 0.16 + i * 0.34, 0)
			Gfx.part(pack, Gfx.cyl(0.155, 0.155, 0.05, 10), 0x4a4650, 0, 0.16 + i * 0.34, 0)
		elif ITEM_OF.has(kind):
			# armes pour la Boutique : couchées en travers, en fagot
			var w := Chars.build_weapon(ITEM_OF[kind], 0)
			w.scale = Vector3.ONE * 0.5
			w.rotation = Vector3(0, 0, PI / 2)
			w.position = Vector3(0.35, i * 0.1, 0)
			pack.add_child(w)
		else:
			Gfx.part(pack, Gfx.box(0.36, 0.11, 0.16), 0xd8dce6, 0, i * 0.12, 0, {"em": 0x8aa0ff, "emi": 0.2})

func release() -> void:
	var j = pjob
	if j == null:
		return
	if j.from != null and not carry:
		_unreserve(j)
	if j.to != null:
		j.to.res_in = maxi(0, j.to.res_in - j.n)
	pjob = null

## Rend ce qui était promis au porteur à la source (stock d'un bâtiment ou d'un entrepôt).
func _unreserve(j) -> void:
	if D.STAFF_ONLY.has(j.from.id):
		j.from.res_store[j.kind] = maxi(0, j.from.res_store.get(j.kind, 0) - j.n)
	else:
		j.from.res_out = maxi(0, j.from.res_out - j.n)

## Meilleure livraison : d'un producteur (only : celui-là seulement) à un client de sa zone ; à défaut de client
## qui a de la place, à un entrepôt de sa zone ; et d'un entrepôt à un client de sa zone (dest : ce client seulement,
## sans livraison directe ; employé ou transporteur qui vient chercher sa matière).
func find_job(only = null, patient := false, dest = null):
	var bj = null
	var bs := -1e9
	var deps: Array = Chaland.depots().filter(func(dp): return dp.connected and dp.build_k >= 1.0)
	for ch in D.CHAINS:
		var srcs: Array
		if dest != null:
			srcs = []
		elif only != null:
			srcs = [only] if only.id == ch[0] else []
		else:
			srcs = G.buildings.filter(func(b): return b.id == ch[0] and b.connected)
		for f in srcs:
			var a: int = f.out - f.res_out
			if a <= 0:
				continue
			var room := false
			for tb in G.buildings:
				if tb.id != ch[1] or not tb.can_receive() or not Chaland.serves(f, tb):
					continue
				var r: int = tb.room_in(ch[2])
				if r <= 0:
					continue
				var ord: bool = f.orders_on()
				# consigne « jamais » : ce client n'est pas livré par ce fournisseur
				if ord and f.order_w(tb.id) == 0:
					continue
				room = true
				var n := mini(3, mini(a, r))
				# transporteur : on attend un chargement complet (3), sauf stock plein ou destination à sec
				if (only == null or patient) and n < 3 and f.out < f.cap("out") and tb.in_total(ch[2]) + tb.res_in > 0:
					continue
				var dry: int = D.RECIPE[tb.id][ch[2]] if D.RECIPE.has(tb.id) else (D.TRANSFORM.get(tb.id, [1])[0] if D.RAW.has(ch[2]) else 4)
				var sc := n * 10 - U.fdist(g.position, f.pos) * 0.3 - U.fdist(f.pos, tb.pos) * 0.2 + (25 if tb.in_total(ch[2]) < dry else 0)
				if ord:
					sc += f.order_bonus(tb.id)
				if sc > bs:
					bs = sc
					bj = {"from": f, "to": tb, "n": n, "kind": ch[2]}
			# aucun client n'a de place (ou aucun à portée) : le surplus part à l'entrepôt
			if room:
				continue
			for dp in deps:
				if not Chaland.in_depot(dp, f.pos):
					continue
				var n := mini(3, mini(a, dp.depot_room(ch[2])))
				if n <= 0 or (n < 3 and f.out < f.cap("out")):
					continue
				var sc := n * 10 - U.fdist(g.position, f.pos) * 0.3 - U.fdist(f.pos, dp.pos) * 0.2 - 20
				if sc > bs:
					bs = sc
					bj = {"from": f, "to": dp, "n": n, "kind": ch[2]}
		# entrepôt → client de sa zone (porteurs libres, ou celui qui vient chercher pour dest)
		if only != null and dest == null:
			continue
		for dp in deps:
			var a: int = dp.depot_avail(ch[2])
			if a <= 0:
				continue
			for tb in ([dest] if dest != null else G.buildings):
				if tb.id != ch[1] or not tb.can_receive() or not (Chaland.FREE.has(tb.id) or Chaland.in_depot(dp, tb.pos)):
					continue
				var r: int = tb.room_in(ch[2])
				var n := mini(3, mini(a, r))
				if n <= 0:
					continue
				var sc := n * 10 - U.fdist(g.position, dp.pos) * 0.3 - U.fdist(dp.pos, tb.pos) * 0.2 + (25 if tb.in_total(ch[2]) < D.DEPOT_FETCH else 0)
				if sc > bs:
					bs = sc
					bj = {"from": dp, "to": tb, "n": n, "kind": ch[2]}
	if bj == null:
		return null
	if D.STAFF_ONLY.has(bj.from.id):
		bj.from.res_store[bj.kind] = bj.from.res_store.get(bj.kind, 0) + bj.n
	else:
		bj.from.res_out += bj.n
		if bj.from.orders_on() and not D.STAFF_ONLY.has(bj.to.id):
			bj.from.note_sent(bj.to.id, bj.n)
	bj.to.res_in += bj.n
	return bj

func role() -> String:
	if gone:
		return "ancien employé, en partance"
	if guard():
		return "garde : %s" % job.d.name
	if magic:
		return "balai enchanté : %s" % job.d.name if job != null else "balai enchanté au chômage"
	if job != null:
		var fem := first.ends_with("e") or first.ends_with("ette") or first.ends_with("ille")
		return "employé%s : %s" % ["e" if fem else "", job.d.name]
	return "transporteur : %s" % post.d.name if _ok(post) else "transporteur"

func race_name() -> String:
	return D.RACES[prof.race].n

func cls_name() -> String:
	return D.CLASSES[prof.cls].n

func status_text() -> String:
	if guard() and state == "work":
		if foe != null or G.enemies.size():
			return "Défend la ville avec la garde"
		if prisoner != null:
			return "Mène %s en prison" % prisoner.name
		if catch != null:
			return "Court après %s" % catch.name
		if duty == "brawl":
			return "Sépare des bagarreurs"
		return "Fait sa ronde"
	match state:
		"ko": return "Assommé (%d s)" % ceili(ko)
		"work":
			if w != null:
				return w.status()
			return "Guette la moindre miette" if job != null and job.id == "balayeur" else "Au travail"
		"exit": return "Part livrer"
		"sweep": return ("Fsht ! Fsht ! Balaie la rue" if sweep_t > 0 else "File vers une saleté") if magic else "Balaie les rues"
		"toWork": return "Va au travail"
		"pick": return "Va chercher une livraison"
		"drop": return "Livre"
		"toBreak": return "Va tremper les pieds aux bains" if brk != null and brk.id == "bains" else "Va souffler à la buvette"
		"break": return "Les pieds dans l'eau aux bains" if brk != null and brk.id == "bains" else "En pause à la buvette"
		"gone": return "A rendu son tablier"
		"fronde": return "Manifeste devant la taverne"
	return "Attend"

func _make_broom() -> void:
	if magic:
		return
	broom = Node3D.new()
	broom.position = Vector3(0.36, 0, 0.34)
	broom.rotation.x = 0.35
	c.b.add_child(broom)
	Gfx.part(broom, Gfx.cyl(0.03, 0.03, 1.3, 6), 0x8a5a2a, 0, 0.75, 0)
	Gfx.part(broom, Gfx.cyl(0.06, 0.2, 0.36, 8), 0xe0c070, 0, 0.1, 0)

## Balai magique à hauteur de héros : manche, pommeau lumineux, ligature, botte de paille souple et deux yeux.
## Il pivote autour de sa poignée (bpiv), la paille (bbr) suit le mouvement avec un temps de retard.
func _make_magic_broom() -> Dictionary:
	var root := Node3D.new()
	var b := Node3D.new()
	root.add_child(b)
	bpiv = Node3D.new()
	bpiv.position.y = BROOM_L
	b.add_child(bpiv)
	var wood := 0x8a5a2a
	# manche (du haut de la paille au pommeau) et pommeau orné
	Gfx.part(bpiv, Gfx.cyl(0.075, 0.095, 1.3, 8), wood, 0, -0.27, 0)
	Gfx.part(bpiv, Gfx.cyl(0.11, 0.09, 0.12, 8), 0x5a3a1e, 0, 0.42, 0)
	Gfx.part(bpiv, Gfx.sph(0.14, 10), 0, 0, 0.57, 0, {"mat": Gfx.glow(Color(1.6, 0.8, 2.6)), "cast": false})
	# filet d'étoiles en spirale le long du manche
	for i in 5:
		var a := i * 1.3
		Gfx.part(bpiv, Gfx.sph(0.03, 5), 0, cos(a) * 0.09, -0.75 + i * 0.22, sin(a) * 0.09, {"mat": Gfx.glow(Color(2.4, 1.8, 0.6)), "outline": false, "cast": false})
	# botte de paille : ligature rouge, cône évasé, brins qui dépassent
	bbr = Node3D.new()
	bbr.position.y = -0.88
	bpiv.add_child(bbr)
	Gfx.part(bbr, Gfx.cyl(0.2, 0.2, 0.14, 12), 0xc84a3a, 0, 0.03, 0)
	Gfx.part(bbr, Gfx.cyl(0.205, 0.205, 0.05, 12), 0x7a2a20, 0, -0.08, 0, {"outline": false})
	Gfx.part(bbr, Gfx.cyl(0.2, 0.46, 0.62, 14), 0xe0c070, 0, -0.38, 0).scale = Vector3(1, 1, 0.6)
	for i in 11:
		var x := -0.4 + i * 0.08
		var st := Gfx.part(bbr, Gfx.box(0.05, 0.2, 0.05), 0xc8a050 if i % 2 else 0xf0d080, x, -0.72, U.rnd(-0.1, 0.1), {"outline": false})
		st.rotation.z = x * 0.7
	# deux yeux ronds au-dessus de la ligature : il voit très bien la saleté
	for x in [-0.08, 0.08]:
		Gfx.part(bbr, Gfx.sph(0.08, 10), 0xffffff, x, 0.2, 0.1, {"outline": false, "cast": false})
		Gfx.part(bbr, Gfx.sph(0.04, 8), 0x161010, x, 0.21, 0.165, {"outline": false, "cast": false})
	if Style.painted():
		root.scale = Vector3.ONE * 1.1
	return {"g": root, "b": b}

## Animation continue du balai : vol stationnaire, déplacement penché, coups de balai.
## Toutes les grandeurs suivent leur cible en douceur pour qu'aucun changement d'état ne saccade.
func _broom_anim(dt: float, moving: bool) -> void:
	if not g.visible:
		return
	var sweeping := state == "sweep" and sweep_t > 0
	var t_amp := 0.0
	var t_freq := 1.6
	var t_lean := 0.0
	var t_hov := 0.12 + sin(t * 1.8) * 0.05
	if sweeping:
		t_amp = 0.5
		t_freq = 9.5
		t_lean = -0.32
		t_hov = 0.0
	elif moving:
		t_amp = 0.07
		t_freq = 4.0
		t_lean = 0.38
		t_hov = 0.32 + sin(t * 3.2) * 0.07
	else:
		t_amp = 0.06
	var k := 1.0 - exp(-dt * 7.0)
	bamp = lerpf(bamp, t_amp, k)
	bfreq = lerpf(bfreq, t_freq, k)
	blean = lerpf(blean, t_lean, k)
	bhov = lerpf(bhov, t_hov, 1.0 - exp(-dt * 5.0))
	var prev := cos(bph)
	bph += bfreq * dt
	var sw := bamp * sin(bph)
	bpiv.rotation = Vector3(blean, 0, sw)
	# la paille traîne derrière le manche et ploie au retour
	var flex := -cos(bph) * bamp * 0.55
	if moving and not sweeping:
		flex += sin(t * 9.0) * 0.12
	bbr.rotation = Vector3(-blean * 0.35 + (0.12 if moving and not sweeping else 0.0), 0, flex)
	# la poignée descend d'autant que le balai s'incline : la paille reste au ras du sol
	var drop := BROOM_L * (1.0 - cos(sw) * cos(blean))
	bpiv.position.y = BROOM_L - drop
	btw = lerpf(btw, sin(bph) * 0.22 if sweeping else 0.0, k)
	c.b.rotation.y = btw
	c.b.position.y = bhov
	var tip: Vector3 = bbr.to_global(Vector3(0, -0.75, 0))
	if sweeping:
		# fin de coup : petit nuage de poussière, la saleté glisse et rapetisse
		if signf(prev) != signf(cos(bph)):
			Fx.smoke(tip + Vector3(0, 0.1, 0), 0xd8c8a0, 0.35)
			if sweep != null and is_instance_valid(sweep.n):
				var n: Node3D = sweep.n
				var side := g.global_transform.basis.x * signf(sin(bph)) * 0.18
				n.position += side
				n.scale = Vector3.ONE * clampf(1.0 - sweep_t / SWEEP_DUR, 0.15, 1.0)
	bspark -= dt
	if bspark <= 0 and (moving or sweeping):
		bspark = U.rnd(0.12, 0.3)
		Fx.spark(tip + Vector3(U.rnd(-0.15, 0.15), 0.1, U.rnd(-0.15, 0.15)), true)

## Va à la saleté visée, la balaie, puis cherche la suivante.
func _sweep_step(dt: float) -> bool:
	if sweep == null or not G.city.dirt.has(sweep):
		sweep = G.city.claim_dirt(self)
		sweep_t = 0.0
		if not magic:
			c.b.rotation.y = 0
		if sweep == null:
			state = "toWork"
			return false
	# le balai magique s'arrête un peu avant : sa paille tombe pile sur la saleté
	var reach := 0.55 if magic else 0.0
	if sweep_t <= 0 and U.fdist(g.position, sweep.p) > reach and not Nav.move_to(g, sweep.p, spd() * (1.35 if magic else 1.2), dt, false, true):
		return true
	if U.fdist(g.position, sweep.p) > 1.5:
		# aucune route n'y mène : on réessaiera plus tard
		sweep.skip = G.city.clock + 30
		sweep.by = null
		sweep = null
		return false
	if magic and sweep_t <= 0:
		U.face(g, sweep.p)
	sweep_t += dt
	if not magic:
		c.b.rotation.y = sin(sweep_t * 9) * 0.45
	if sweep_t > (SWEEP_DUR if magic else 1.2):
		if magic:
			Fx.smoke(sweep.n.global_position + Vector3(0, 0.15, 0), 0xe8dcc0, 0.6)
		else:
			Fx.puff(g.position, "", 0xd8c8a0, 3)
		G.city.remove_dirt(sweep)
		G.city.swept += 1
		sweep = null
		sweep_t = 0.0
		if randf() < 0.12:
			if magic:
				say(U.pick(["Fsht ! Fsht !", "*frotte frotte*", "Pas un brin de paille de travers.", "Personne ne me tient, et pourtant je balaie mieux que vous.", "Du crottin. Encore. Du. Crottin."]))
			else:
				say(U.pick(["Qui a encore fait ça ?", "C'était propre il y a deux minutes !", "Du crottin. Encore du crottin.", "Je balaie, donc je suis."]))
	return false

## L'employé part livrer sa production : toujours s'il n'y a aucun transporteur,
## sinon seulement quand le stock déborde et qu'aucun transporteur n'est libre.
func _self_haul() -> void:
	var avail: int = job.out - job.res_out
	var haulers: Array = G.haulers_of(job)
	if haulers.is_empty():
		haulers = G.vills.filter(func(v): return v.job == null and v.post == null and not v.gone and not v.magic)
	var go := false
	if haulers.is_empty():
		go = avail >= 3 or (avail >= 1 and job.out >= job.cap("out"))
	else:
		go = avail >= 6 and not haulers.any(func(v): return v.state == "idle")
	if not go:
		return
	var pj = find_job(job)
	if pj == null:
		return
	if pj.from != job:
		_unreserve(pj)
		pj.to.res_in -= pj.n
		return
	pjob = pj
	kind = pj.kind
	state = "pick"
	if w != null:
		# il quitte son poste et regagne la porte avant de partir
		state = "exit"
		w.leave()
	g.visible = true
	c.b.rotation.x = 0
	if not haulers.is_empty():
		say("Personne pour livrer ? J'y vais moi-même.", 2.5)
	elif randf() < 0.35:
		say(U.pick(["Je porte ça à : %s." % pj.to.d.name, "Si on veut que ce soit bien fait…", "Pas de transporteur, pas de pause."]), 2.5)
	job.draw_stock()

## L'employé d'un atelier à court de matière va la chercher à l'entrepôt (relais), si aucun de ses transporteurs n'est libre.
func _fetch() -> void:
	var low: bool = job.inp + job.res_in < D.DEPOT_FETCH
	if D.RECIPE.has(job.id):
		# atelier à deux entrées : il lui manque l'une des deux matières (de quoi faire deux objets)
		var rec: Dictionary = D.RECIPE[job.id]
		low = rec.keys().any(func(k): return job.mix.get(k, 0) + job.pending(k) < rec[k] * 2)
	if not low or Chaland.depots().is_empty():
		return
	if not D.CHAINS.any(func(ch): return ch[1] == job.id and not Chaland.FREE.has(ch[1])):
		return
	if G.haulers_of(job).any(func(v): return v.state == "idle"):
		return
	var pj = find_job(null, false, job)
	if pj == null:
		return
	pjob = pj
	kind = pj.kind
	state = "pick"
	if w != null:
		state = "exit"
		w.leave()
	g.visible = true
	c.b.rotation.x = 0
	if randf() < 0.5:
		say(U.pick(["Plus rien à travailler : je file à l'entrepôt.", "L'entrepôt en a, paraît-il.", "Je reviens, je vais au dépôt."]), 2.5)
	job.draw_stock()

func _ok(b) -> bool:
	return b != null and G.buildings.has(b)

func update(dt: float) -> void:
	t += dt
	if quit:
		quit = false
		G.quit_job(self)
		return
	var moving := false
	var jid: String = job.id if job != null else ""
	if not magic and not gone and jid != look:
		look = jid
		Follet.dress(c, look, "" if jid == "poste" else keep)
	if not magic and not gone:
		feel_t -= dt
		if feel_t <= 0:
			feel_t = 1.0
			G.city.feel_staff(self)
			if morale < D.MORALE_RUDE and bt <= 0 and g.visible and randf() < 0.06:
				say(U.pick(["Encore un ivrogne et je rends mon tablier.", "Ils boivent, et c'est moi qui trinque.", "Héros, mon œil.", "Je mérite une augmentation. Ou une sieste."]), 3, "sad")
		if state in ["work", "sweep", "pick", "drop", "exit"]:
			mood(-D.MORALE_WEAR * dt, "usure")
	if bt > 0:
		bt -= dt
		if bt <= 0:
			bub.show = false
	if job != null and not _ok(job): job = null
	if brk != null and not G.buildings.has(brk) and (state == "toBreak" or state == "break"):
		_end_break()
	if w != null and (job == null or (state != "work" and state != "exit")):
		_end_work()
	if pjob != null and ((not _ok(pjob.from) and state == "pick") or not _ok(pjob.to)):
		release()
		carry = 0
		show_load()
		state = "idle"
	match state:
		"idle":
			if job != null:
				state = "toWork"
				g.visible = true
			else:
				wait -= dt
				if wait <= 0 and scene == null and _try_break():
					pass
				elif wait <= 0 and scene == null:
					pjob = find_job(post, true) if _ok(post) else find_job()
					# transporteur d'un atelier : rien à livrer, il va chercher sa matière à l'entrepôt
					if pjob == null and _ok(post) and post.inp + post.res_in < post.cap("inp") / 2:
						pjob = find_job(null, false, post)
					if pjob != null:
						state = "pick"
						kind = pjob.kind
						g.visible = true
						idle_to = null
					else:
						wait = 1.5
						# il attend à l'abri : dans le bâtiment qu'il dessert, sinon chez lui (jamais au milieu de la route)
						var den = post if _ok(post) else (home if _ok(home) else null)
						if den != null and g.visible:
							idle_to = den.door()
						elif den == null:
							g.visible = true
							var dd := U.TOWN_C + Vector3(U.rnd(-2.5, 2.5), 0, U.rnd(0.3, 2.5))
							if U.fdist(dd, g.position) > 2:
								idle_to = dd
				if idle_to != null and scene == null:
					moving = not Nav.move_to(g, idle_to, spd() * 0.5, dt, false, true)
					if not moving:
						# arrivé à la porte de son bâtiment : il entre et attend dedans
						if (_ok(post) and U.fdist(idle_to, post.door()) < 0.5) or (not _ok(post) and _ok(home) and U.fdist(idle_to, home.door()) < 0.5):
							g.visible = false
						idle_to = null
		"toWork":
			if job == null:
				state = "idle"
			else:
				moving = not Nav.move_to(g, job.door(), spd(), dt, false, true)
				if not moving:
					state = "work"
					# le balai enchanté attend dans sa cabane, pas sur la route ; le garde part aussitôt en ronde
					if guard():
						duty = "patrol"
						beat = null
						duty_t = U.rnd(0.5, 2.0)
					elif helper or magic:
						g.visible = false
					elif Work.POSTS.has(job.id):
						w = Work.new(self, job)
					elif not WORKS_OUTSIDE.has(job.id):
						g.visible = false
					if job.id == "balayeur" and broom == null:
						_make_broom()
					job.draw_stock()
		"work":
			if job == null:
				g.visible = true
				state = "idle"
			elif guard():
				moving = _guard_step(dt)
			else:
				if w != null:
					moving = w.step(dt)
				elif WORKS_OUTSIDE.has(job.id):
					U.face(g, job.pos)
				if job.id == "balayeur" or (magic and job.id == "taverne"):
					wait -= dt
					if wait <= 0:
						wait = 0.8
						sweep = G.city.claim_dirt(self)
						if sweep != null:
							sweep_t = 0.0
							state = "sweep"
							g.visible = true
				if not helper and randf() < dt and (w == null or w.can_leave()) and D.CHAINS.any(func(ch): return ch[0] == job.id):
					_self_haul()
				if state == "work" and not helper and randf() < dt * 0.5 and (w == null or w.can_leave()):
					_fetch()
				if state == "work" and randf() < dt * 0.5 and (w == null or w.can_leave()):
					_try_break()
		"exit":
			if w == null:
				state = after_exit
				after_exit = "pick"
			else:
				moving = w.step(dt)
				if w.mode == "done":
					_end_work()
					state = after_exit
					after_exit = "pick"
		"toBreak":
			if brk == null:
				_end_break()
			else:
				moving = not Nav.move_to(g, brk.door(), spd(), dt, false, true)
				if not moving:
					state = "break"
					wait = D.BREAK_DUR
					g.visible = false
					G.city.breaks += 1
					if brk.id == "bains":
						mood(D.BATH_GAIN, "bains")
						Lbl.float_text(brk.pos + Vector3(0, 3.2, 0.6), U.pick(["Ahhh, l'eau tiède…", "Pieds au chaud !", "Plouf."]), "g")
					elif G.take_beer(1) > 0:
						mood(D.BREAK_GAIN, "pause")
						Lbl.float_text(brk.pos + Vector3(0, 3.2, 0.6), U.pick(["Pause !", "Santé, les collègues !", "Ahhh…"]), "g")
					else:
						mood(D.BREAK_GAIN * 0.5, "pause")
						Lbl.float_text(brk.pos + Vector3(0, 3.2, 0.6), "Même pas une bière…", "w")
		"break":
			wait -= dt
			if wait <= 0:
				_end_break()
				if randf() < 0.4:
					say(U.pick(["Requinqué !", "Allez, on y retourne.", "Ça va mieux. Pourvu qu'ils ne boivent pas trop."]), 2.5, "win")
		"fronde":
			moving = not Nav.move_to(g, fronde_p, spd(), dt, false, true)
			if not moving:
				var tv = G.taverne()
				if tv != null:
					U.face(g, tv.pos)
				if bt <= 0 and randf() < dt * 0.15:
					say(U.pick(["Des pauses ! Des pauses !", "À bas les ivrognes !", "Nos tabliers valent de l'or !", "On bosse, ils boivent !", "Patron, on veut vous parler !"]), 2.5)
		"ko":
			ko -= dt
			if ko <= 0:
				hp = D.GUARD_HP
				if hpbar != null:
					hpbar.show = false
				g.position = job.door() if job != null else g.position
				g.set_meta("nav", {})
				g.visible = true
				state = "work" if job != null else "idle"
				duty = "patrol"
				beat = null
				say(U.pick(["Pansement posé, je reprends !", "Une flamme, ça se rallume.", "Où est passé ce gobelin ?"]), 2.5)
		"gone":
			moving = not Nav.move_to(g, U.SPAWN, spd() * 1.1, dt, false, true)
			if not moving:
				G.remove_villager(self)
				return
		"sweep":
			if job == null:
				if not magic:
					c.b.rotation.y = 0
				state = "idle"
			else:
				moving = _sweep_step(dt)
		"pick":
			moving = not Nav.move_to(g, pjob.from.door(), spd(), dt, false, true)
			if not moving:
				var j = pjob
				var depot: bool = D.STAFF_ONLY.has(j.from.id)
				var n := mini(j.n, j.from.store.get(kind, 0) if depot else j.from.out)
				if depot:
					j.from.store[kind] = j.from.store.get(kind, 0) - n
				else:
					j.from.out -= n
				_unreserve(j)
				j.from.draw_stock()
				carry = n
				show_load()
				if n == 0:
					j.to.res_in = maxi(0, j.to.res_in - j.n)
					pjob = null
					state = "idle"
				else:
					state = "drop"
					if randf() < 0.3:
						if kind == "ore": say(U.pick(["Ouf, c'est lourd.", "Du bon caillou !"]))
						elif kind == "wood": say(U.pick(["Attention, ça pique !", "Du bon bois sec."]))
						elif kind == "orge": say(U.pick(["De quoi brasser une bonne cuvée !", "Ça gratte, l'orge."]))
						elif kind == "plank": say(U.pick(["Planches toutes fraîches !", "Attention à la tête !"]))
						elif kind == "mandra": say(U.pick(["Elle crie encore !", "Chut, petite, chut…"]))
						elif kind == "ess": say(U.pick(["Ne pas secouer…", "Ça pétille. C'est normal ?"]))
						elif kind == "wax": say(U.pick(["Une abeille m'a suivi.", "Ça colle !"]))
						elif kind == "candle": say(U.pick(["Qui a du feu ?", "Livraison de lumière !"]))
						elif kind == "beer": say(U.pick(["Ça gargouille là-dedans.", "La soif n'attend pas !"]))
						else: say(U.pick(["Livraison de lingots !", "Attention, ça brille."]))
		"drop":
			moving = not Nav.move_to(g, pjob.to.staff_door(), spd() * (0.85 if kind == "ore" else 1.0), dt, false, true)
			if not moving:
				var j = pjob
				j.to.res_in = maxi(0, j.to.res_in - j.n)
				j.to.receive(kind, carry)
				j.to.draw_stock()
				Lbl.float_text(j.to.pos + Vector3(0, 3.4, 1.4), "+%d %s" % [carry, D.KIND[kind][1 if carry > 1 else 0]], "g" if kind == "ing" else "w")
				carry = 0
				show_load()
				pjob = null
				state = "idle"
				wait = 0.3
	if magic:
		_broom_anim(dt, moving)
		return
	# hors champ : ni flamme ni gestes (Work.apply s'ajoute à la pose de Follet.anim, les deux vont ensemble)
	if not G.seen(g.position):
		return
	Follet.anim(c, t, dt, moving, 0.0 if gone else morale, w != null, carry > 0)
	if w != null:
		w.apply(dt)

## ----------------------------------------------------------- garde
func guard() -> bool:
	return job != null and job.id == "poste" and not magic and not gone

## En service : ni assommé, ni en pause, ni en route vers le poste.
func on_duty() -> bool:
	return guard() and state == "work"

## Disponible pour une nouvelle mission (délation, bagarre).
func free_guard() -> bool:
	return on_duty() and catch == null and prisoner == null and duty == "patrol" and G.enemies.is_empty() and job.is_open()

## Bagarre de rue signalée en p : il accourt et sépare les bagarreurs.
func intervene(p: Vector3) -> void:
	duty = "brawl"
	beat = p
	duty_t = 8.0
	say(U.pick(["Holà ! On se calme !", "Garde ! Séparez-vous !", "Pas de ça dans ma rue !"]), 2.5)

## Coup reçu (ennemis d'une vague) : à zéro, assommé D.GUARD_KO s, puis il reprend au poste.
func hit(d: float) -> void:
	if not on_duty():
		return
	hp -= d
	if hpbar == null:
		hpbar = Lbl.hp_bar(g, 2.3)
	hpbar.show = true
	hpbar.set_hp(maxf(0.0, hp) / D.GUARD_HP)
	if hp <= 0:
		Fx.puff(g.position, "Garde K.O. !")
		catch = null
		prisoner = null
		foe = null
		hpbar.show = false
		state = "ko"
		ko = D.GUARD_KO
		g.visible = false

## Une étape de service : défense en groupe, escorte, ivrogne, bagarre, sinon ronde. Rend vrai s'il marche.
func _guard_step(dt: float) -> bool:
	hit_cd -= dt
	var open: bool = job.is_open()
	if G.enemies.size() and open:
		g.visible = true
		catch = null
		prisoner = null
		off_road = true
		return _defend(dt)
	foe = null
	# retour de bataille : hors des routes, il rejoint son poste à travers champs, puis reprend la ronde
	if off_road:
		if not Nav.staff_walkable(Nav.idx_of(g.position)):
			g.visible = true
			return not Nav.move_to(g, job.door(), spd(), dt, true)
		off_road = false
		beat = null
		g.set_meta("nav", {})
	if not open and prisoner == null:
		# poste fermé (grève, entrée des employés non reliée) : il rentre et attend dedans
		catch = null
		var mv := not Nav.move_to(g, job.door(), spd(), dt, false, true)
		if not mv:
			g.visible = false
		return mv
	g.visible = true
	if prisoner != null:
		return _escort(dt)
	if catch != null and not (G.advs.has(catch) and catch.arrestable()):
		catch = null
	spot_t -= dt
	if catch == null and duty == "patrol" and spot_t <= 0 and G.has_research("couvre"):
		# couvre-feu : environ une fois par seconde, il cherche un ivrogne en vue
		spot_t = 1.0
		catch = _spot_drunk()
	if catch != null:
		return _collar(dt)
	if duty == "brawl":
		duty_t -= dt
		if duty_t <= 0 or beat == null:
			duty = "patrol"
			beat = null
			return false
		if U.fdist(beat, g.position) > 1.6:
			return not Nav.move_to(g, beat, spd() * 1.2, dt, false, true)
		return false
	return _patrol(dt)

## Couvre-feu : ivrogne arrêtable en vue, que personne d'autre ne vise.
func _spot_drunk():
	var best = null
	var bd := D.SIGHT
	for a in G.advs:
		var l := U.fdist(a.g.position, g.position)
		if l < bd and a.arrestable() and not G.guard_list().any(func(o): return o.catch == a):
			bd = l
			best = a
	return best

## Rejoint l'ivrogne ; au contact, l'arrête (prison libre) ou le sermonne.
func _collar(dt: float) -> bool:
	if U.fdist(catch.g.position, g.position) > 1.3:
		Nav.move_to(g, catch.g.position, spd() * 1.1, dt, false, true)
		return true
	var pr = G.prison_for(g.position)
	if pr != null:
		pr.res_in += 1
		catch.arrest(self, pr)
		prisoner = catch
		say(U.pick(["Allez, au trou !", "Direction le cachot, mon gaillard.", "On va dégriser au frais."]), 2.5)
	else:
		catch.scold()
		say(U.pick(["Circulez ! Et sans tituber.", "Pas de prison ? Estimez-vous heureux.", "Que je ne vous y reprenne pas !"]), 2.5)
	catch = null
	return false

## Mène son prisonnier à la prison (porte sur la route des employés).
func _escort(dt: float) -> bool:
	var pr = prisoner.jail if G.advs.has(prisoner) and prisoner.guard == self else null
	if not G.prison_ok(pr):
		prisoner = null
		return false
	var mv := not Nav.move_to(g, pr.door(), spd() * 0.75, dt, false, true)
	if not mv and U.fdist(prisoner.g.position, g.position) < 2.6:
		prisoner.lock_up(pr)
		Lbl.float_text(pr.pos + Vector3(0, 3.4, 0), "Au cachot !", "w")
		prisoner = null
		duty_t = U.rnd(1.0, 2.5)
	return mv

## Ronde : d'un point de route à l'autre, dans le secteur du poste, avec de courtes haltes.
func _patrol(dt: float) -> bool:
	if duty_t > 0:
		duty_t -= dt
		if bt <= 0 and randf() < dt * 0.04:
			say(U.pick(["Rien à signaler.", "Circulez.", "L'œil ouvert, la flamme droite.", "Pas d'ivrogne en vue… pour l'instant."]), 2.5)
		if duty_t <= 0 and randf() < 0.3 and _try_break():
			return false
		return false
	if beat == null:
		beat = _beat_spot()
	var mv := not Nav.move_to(g, beat, spd() * 0.7, dt, false, true)
	if not mv:
		beat = null
		duty_t = U.rnd(1.5, 4.0)
	return mv

## Case de route des héros au hasard dans le secteur du poste (sa porte à défaut).
func _beat_spot() -> Vector3:
	for i in 24:
		var a := randf() * TAU
		var q := G.cell_of(job.pos + Vector3(cos(a), 0, sin(a)) * U.rnd(4.0, D.PATROL_R))
		if G.NET.has(G.rkey(q)) and not G.BRIDGES.has(G.rkey(q)):
			return q
	return job.door()

## Vague : toute la garde vise le même ennemi (G.guard_target) et avance en rang, chacun à sa place autour de lui.
func _defend(dt: float) -> bool:
	var tg = G.guard_target()
	foe = tg
	if tg == null:
		return false
	var tp: Vector3 = tg.g.position
	var d: float = U.fdist(tp, g.position) - tg.body
	if d > 1.5:
		# en groupe : celui qui a trop d'avance attend que les autres le rattrapent
		if d > 4.0 and d < G.guard_gap - 4.0:
			U.face(g, tp)
			return false
		var gs := G.guard_list(true)
		var a := TAU * maxi(0, gs.find(self)) / maxf(1, gs.size())
		Nav.move_to(g, tp + Vector3(cos(a), 0, sin(a)) * (1.1 + tg.body), spd() * 1.15, dt, true)
		return true
	U.face(g, tp)
	if hit_cd <= 0:
		hit_cd = 0.9
		tg.hit(D.GUARD_DMG, self)
		Fx.sfx("swing", g.position)
		var ra: Node3D = c.ra
		ra.rotation.x = -1.4
	return false

func _end_work() -> void:
	w.finish()
	w = null
