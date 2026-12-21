class_name Boss
extends RefCounted
## Boss de fin de partie, invoqués un par un depuis la Tour du mage fou (`summon`, prix `cost`, annonce `WARN` s,
## état dans G : `boss` l'objet, `boss_lv` nombre de boss vaincus, `boss_i`, `boss_warn`, `boss_cd`, `dragon_wins`).
## Un boss est un ennemi comme les autres (dans `G.enemies` : héros, gardes, tours et monstres le frappent), en plus
## gros (`body`), avec une mécanique propre (`_special`, `hit`) et des classes qui le contrent (`counter` : dégâts ×2).
## Il marche droit vers la taverne la plus proche, frappe au passage les défenseurs à portée sans se détourner et
## casse ce qui le gêne ; vaincu : `_win` (récits, matériaux, bannière) ; s'il met la
## dernière taverne à mal ou tient `RAGE` s : `_lose` (il repart avec une part de la caisse). Dans les deux cas,
## `Ruine.ask` propose de tout réparer. Planche : `--shot=img.png --nohud --seed=0 --boss=tous --cam=-115,-115,40`.

const LIST := [
	{"id": "rat", "n": "Sa Majesté Ratatouille", "sub": "roi des rats", "fl": 1, "s": 4.00, "hp": 4000, "dmg": 14, "spd": 2.6, "counter": ["ranger"], "tip": "Chaque blessure libère des rats qui pillent le garde-manger. Les rangers le contrent."},
	{"id": "ogre", "n": "Gros-Bide l'Ogre", "sub": "ventre sur pattes", "fl": 4, "s": 3.25, "hp": 9000, "dmg": 20, "spd": 1.9, "counter": ["guerrier"], "tip": "Fonce sur la taverne et grossit à chaque bouchée (tavernes, fermes en chemin). Les guerriers le contrent."},
	{"id": "vase", "n": "Mère Vase", "sub": "troll des marais", "fl": 0, "s": 5.00, "hp": 15000, "dmg": 22, "spd": 1.7, "counter": ["magicien"], "tip": "Se régénère tant qu'on ne la brûle pas : magiciens, ou canicule."},
	{"id": "horde", "n": "Gorgrak", "sub": "et sa Grande Horde", "fl": -1, "s": 3.25, "hp": 22000, "dmg": 26, "spd": 2.2, "counter": ["garde"], "tip": "Arrive avec sa horde ; chaque héros assommé y ajoute un gobelin. Les gardes le contrent."},
	{"id": "comtesse", "n": "La Comtesse Nocturne", "sub": "dame vampire", "fl": 2, "s": 4.25, "hp": 30000, "dmg": 28, "spd": 2.8, "counter": ["clerc", "paladin"], "tip": "Boit la vie de ceux qu'elle frappe, relève des serviteurs ; pire sous la lune de sang. Prêtres et paladins la contrent."},
	{"id": "geant", "n": "Bourrin", "sub": "géant des collines", "fl": 7, "s": 3.75, "hp": 40000, "dmg": 34, "spd": 1.6, "counter": ["arbaletrier"], "tip": "Lance des rochers sur les bâtiments, de loin. Les arbalétriers le contrent."},
	{"id": "hydre", "n": "L'Hydre du Lac", "sub": "cinq têtes, pour l'instant", "fl": -1, "s": 2.12, "hp": 52000, "dmg": 36, "spd": 1.8, "counter": ["lamesort", "magicien"], "tip": "Sort d'un lac. Une tête coupée repousse en deux, sauf brûlée par une lame-sort ou un magicien."},
	{"id": "oeil", "n": "L'Œil-qui-Juge", "sub": "tyran flottant", "fl": -1, "s": 1.75, "hp": 64000, "dmg": 38, "spd": 2.0, "counter": ["traqueur"], "tip": "Ses rayons pétrifient les héros. Les traqueurs le contrent."},
	{"id": "liche", "n": "Le Liche-Archiviste", "sub": "en retard de trois siècles de classement", "fl": 3, "s": 3.75, "hp": 76000, "dmg": 42, "spd": 1.9, "counter": ["necro", "druide"], "tip": "Revient tant que son phylactère tient : chaque victoire au donjon pendant le combat le fêle. Nécromanciens et druides le contrent."},
	{"id": "dragon", "n": "Le Dragon", "sub": "propriétaire historique de la grotte", "fl": 9, "s": 6.25, "hp": 100000, "dmg": 48, "spd": 2.8, "counter": [], "tip": "Vole, souffle le feu sur les rues, puis se pose devant la taverne pour le duel final. Les Héros de Renom frappent double."},
]
const WARN := 20.0
const RAGE := 300.0
const CD := 120.0
const COST := 150
const REACH := 2.2
const HEROES := 60.0
## dégâts aux bâtiments : coup de balayage, rocher du géant, souffle du dragon (× dégâts du boss)
const WRECK := 1.5
const ROCK := 4.0
const FIRE := 1.5
## défaite : part de la caisse emportée (plafond par rang du boss)
const LOSS_K := 0.2
const LOSS_MAX := 400

var i := 0
var id := ""
var hp: float
var max_hp: float
var dmg: float
var speed: float
## entrave (ronces, racines, pieu cloué : Attaque) : secondes restantes au ralenti, durée réduite de moitié
var snare_t := 0.0
var body := 1.2
var cd := 0.0
var t := 0.0
var life := 0.0
var g: Node3D
var v: Node3D
var bar: Lbl
var minions: Array = []
var burn := 0.0
var sp := 0.0
var step_hp := 0.0
var regrow := 0
var heads := 5
var phyl := 5
var bites := 0
var landed := false
var s0 := 1.0
## hauteur visée par les tirs des héros (Attaque._aim)
var aim := 2.0

## ----------------------------------------------------------------- invocation
static func next_i() -> int:
	return mini(G.boss_lv, LIST.size() - 1)

static func cost(k: int) -> int:
	return Mage.price(COST * (k + 1))

static func why() -> String:
	var k := next_i()
	if G.mage() == null:
		return "Le mage n'est pas à son poste."
	if G.boss != null or G.boss_warn >= 0:
		return "Un boss à la fois."
	if G.countdown >= 0 or G.enemies.size():
		return "Une attaque est déjà en cours."
	if G.boss_cd > 0:
		return "Le mage reprend son souffle : encore %d s." % ceili(G.boss_cd)
	if not Meteo._floor_open(k + 1):
		return "Il faut ouvrir le niveau %d du donjon." % (k + 1)
	if G.taverne() == null:
		return "Sans taverne, personne ne viendra."
	return ""

static func summon() -> bool:
	var w := why()
	if w != "":
		G.message(w, 3)
		return false
	var k := next_i()
	if not G.spend(cost(k), "mage"):
		return false
	Mage.add_folie(Mage.FOLIE.siege)
	G.boss_i = k
	G.boss_warn = WARN
	G.message("Le mage ouvre un portail : %s, %s, approche. %s" % [LIST[k].n, LIST[k].sub, LIST[k].tip], 9)
	Fx.sfx("gong")
	return true

static func step(dt: float) -> void:
	G.boss_cd = maxf(0.0, G.boss_cd - dt)
	if G.boss_warn >= 0:
		G.boss_warn -= dt
		if G.hud: G.hud.banner("%s arrive dans %d s" % [LIST[G.boss_i].n, ceili(maxf(G.boss_warn, 0.0))])
		if G.boss_warn <= 0:
			G.boss_warn = -1.0
			spawn(G.boss_i)
	elif G.boss != null and G.hud:
		var b: Boss = G.boss
		G.hud.banner("%s · %d %%" % [LIST[b.i].n, ceili(100.0 * maxf(b.hp, 0.0) / b.max_hp)])

static func spawn(k: int) -> Boss:
	var a := U.rnd(0, TAU)
	var p := Vector3(2 + cos(a) * (U.TOWN_R + 14), 0, sin(a) * (U.TOWN_R + 14))
	if LIST[k].id == "hydre" and U.LAKES.size():
		# sort du lac le plus proche de la ville
		var best = null
		for l in U.LAKES:
			var lp := Vector3(l.c.x, 0, l.c.z)
			if best == null or U.fdist(lp, U.TOWN_C) < U.fdist(best, U.TOWN_C):
				best = lp
		p = best
		# elle émerge au bord, côté ville
		var to: Vector3 = (U.TOWN_C - p) * Vector3(1, 0, 1)
		var dir: Vector3 = to.normalized() if to.length() > 1.0 else Vector3(1, 0, 0)
		for n in 40:
			if U.lake_sd(p.x, p.z) > 2.5:
				break
			p += dir * 1.5
	else:
		if U.fdist(p, U.CAVE_POS) < 14:
			p += Vector3(-10, 0, 10)
		for n in 8:
			if U.lake_sd(p.x, p.z) > 3.0:
				break
			p = p.lerp(U.TOWN_C, 0.12)
	p.y = U.height_at(p.x, p.z)
	var b := Boss.new(k, p)
	G.boss = b
	G.enemies.append(b)
	G.message("%s est là !" % LIST[k].n, 5)
	Fx.sfx("gong")
	if b.id == "horde":
		for n in 10:
			b._minion(G.wave + 2)
	if b.id == "dragon" and Meteo.WX.has("dragon"):
		Meteo.order("dragon")
	if b.id == "liche":
		Meteo.order("neige")
	return b

func _init(k: int, p: Vector3, bare := false) -> void:
	i = k
	var L: Dictionary = LIST[k]
	id = L.id
	var again: int = G.dragon_wins if id == "dragon" else 0
	# plus la ville a de héros, plus le boss est coriace (HEROES héros : PV de base)
	max_hp = L.hp * (1.0 + 0.25 * again) * clampf(G.advs.size() / HEROES, 1.0, 8.0)
	hp = max_hp
	dmg = L.dmg * (1.0 + 0.15 * again)
	speed = L.spd
	step_hp = max_hp * (0.85 if id == "rat" else 0.8)
	g = Node3D.new()
	g.position = p
	v = figure(k)
	g.add_child(v)
	s0 = v.scale.x
	body = {"rat": 1.75, "ogre": 2.0, "vase": 2.25, "horde": 1.5, "comtesse": 1.6, "geant": 2.25, "hydre": 3.75, "oeil": 2.5, "liche": 1.5, "dragon": 3.25}[id]
	if bare:
		return
	G.world.add_child(g)
	bar = Lbl.hp_bar(g, body * 2.6 + 1.6, true)
	bar.show = true

## ----------------------------------------------------------------- modèles
static func figure(k: int) -> Node3D:
	var L: Dictionary = LIST[k]
	var n := Node3D.new()
	if L.fl >= 0:
		var f := Monster.figure(L.fl)
		n.add_child(f)
		_crown(f, L.id)
	elif L.id == "horde":
		_gorgrak(n)
	elif L.id == "hydre":
		_hydre(n, 5)
	else:
		_oeil(n)
	n.scale = Vector3.ONE * float(L.s)
	return n

## Parure posée sur le monstre agrandi (repères : ceux des modèles de `monster.gd`, avant mise à l'échelle).
static func _crown(f: Node3D, bid: String) -> void:
	var gold := 0xf2c23a
	var no := {"outline": false}
	var P := Gfx.part
	match bid:
		"rat":
			# couronne à fleurons et rubis, cape d'hermine, sceptre, médaillon, moustaches, anneau à la queue
			P.call(f, Gfx.cyl(0.17, 0.17, 0.08, 12), gold, 0, 0.9, 0.36)
			for a in 6:
				var ca := cos(a * TAU / 6) * 0.15
				var sa := sin(a * TAU / 6) * 0.15
				P.call(f, Gfx.cone(0.045, 0.16, 5), gold, ca, 1.0, 0.36 + sa)
				P.call(f, Gfx.sph(0.03, 6), 0xd81e3a, ca, 1.09, 0.36 + sa, {"em": 0xd81e3a, "emi": 0.8, "outline": false})
			P.call(f, Gfx.sph(0.08, 8), 0x8a1e2a, 0, 0.96, 0.36, no)
			# manteau drapé sur le dos, col d'hermine moucheté
			P.call(f, Gfx.hemi(0.46, 14), 0xa01e2a, 0, 0.44, -0.16).scale = Vector3(1.04, 1.0, 1.34)
			P.call(f, Gfx.cyl(0.36, 0.42, 0.1, 14), 0xf6f0e0, 0, 0.5, 0.2).rotation.x = 1.0
			P.call(f, Gfx.cyl(0.5, 0.52, 0.07, 14), 0xf6f0e0, 0, 0.44, -0.16).scale = Vector3(1.0, 1.0, 1.3)
			for k in 7:
				var ha := -1.2 + k * 0.4
				P.call(f, Gfx.sph(0.025, 5), 0x141014, sin(ha) * 0.38, 0.52 + cos(ha) * 0.2, 0.2 + cos(ha) * 0.12, no)
			P.call(f, Gfx.sph(0.07, 8), gold, 0, 0.5, 0.62)
			P.call(f, Gfx.sph(0.035, 6), 0x3ad8f0, 0, 0.5, 0.69, {"em": 0x3ad8f0, "emi": 1.0, "outline": false})
			P.call(f, Gfx.cyl(0.025, 0.025, 0.75, 6), gold, 0.5, 0.5, 0.3).rotation.z = -0.25
			P.call(f, Gfx.sph(0.09, 8), 0xd81e3a, 0.6, 0.9, 0.3, {"em": 0xd81e3a, "emi": 0.8})
			for sx in [-1.0, 1.0]:
				for k in 3:
					P.call(f, Gfx.box(0.3, 0.012, 0.012), 0xf6f0e0, sx * 0.24, 0.58 + k * 0.035, 0.74, no).rotation = Vector3(0, sx * 0.3, sx * (k - 1) * 0.25)
			P.call(f, Gfx.cyl(0.07, 0.07, 0.05, 8), gold, 0, 0.42, -1.2).rotation.x = -1.3
		"ogre":
			# marmite en casque, bavoir, fourchette géante, chapelet de saucisses, collier de dents, boucles d'oreille, jambon
			P.call(f, Gfx.cyl(0.36, 0.3, 0.24, 12), 0x3a3a42, 0, 1.82, 0)
			P.call(f, Gfx.cyl(0.4, 0.4, 0.04, 12), 0x4a4a52, 0, 1.7, 0)
			for sx in [-1.0, 1.0]:
				P.call(f, Gfx.box(0.12, 0.05, 0.05), 0x4a4a52, sx * 0.42, 1.82, 0)
				P.call(f, Gfx.cyl(0.07, 0.07, 0.03, 8), gold, sx * 0.4, 1.36, 0.02).rotation.z = PI / 2
			P.call(f, Gfx.box(0.56, 0.5, 0.04), 0xf6f0e0, 0, 0.98, 0.5).rotation.x = -0.25
			P.call(f, Gfx.sph(0.06, 6), 0xc83a2a, 0.1, 0.95, 0.56, no)
			P.call(f, Gfx.sph(0.04, 6), 0xc83a2a, -0.12, 0.85, 0.58, no)
			for k in 7:
				P.call(f, Gfx.cone(0.03, 0.1, 4), 0xfff3d6, (k - 3) * 0.09, 1.2 - absf(k - 3) * 0.02, 0.36 + (3 - absf(k - 3)) * 0.03, no).rotation.x = PI
			for k in 6:
				var a := -0.9 + k * 0.36
				P.call(f, Gfx.sph(0.08, 6), 0xa83a2a, sin(a) * 0.62, 0.52 + k * 0.03, cos(a) * 0.62).scale = Vector3(1.5, 0.8, 0.8)
			MageLook.S(f, Vector3(-0.78, 0.3, 0.25), Vector3(-0.78, 1.55, 0.25), 0.04, 0.04, 0x8a8a92)
			for k in 3:
				P.call(f, Gfx.box(0.03, 0.3, 0.03), 0xc8ccd6, -0.78 + (k - 1) * 0.08, 1.7, 0.25)
			P.call(f, Gfx.box(0.22, 0.04, 0.04), 0xc8ccd6, -0.78, 1.56, 0.25)
			P.call(f, Gfx.sph(0.2, 8), 0xd87a6a, 0.3, 1.0, -0.5).scale = Vector3(1, 1.3, 0.8)
			P.call(f, Gfx.cyl(0.04, 0.04, 0.3, 6), 0xf6f0e0, 0.3, 1.34, -0.5)
		"vase":
			# roseaux et massettes, nénuphar en fleur, champignons, mousse, épée et bouclier mal digérés, crâne, coulures
			for a in 9:
				var ra := a * 0.7
				var r := P.call(f, Gfx.cone(0.035, 0.55, 5), 0x4a7a2a, cos(ra) * 0.34, 0.92, sin(ra) * 0.3 - 0.1)
				r.rotation = Vector3(sin(ra) * 0.35, 0, -cos(ra) * 0.35)
			for a in 3:
				var ra := a * 2.1 + 0.4
				MageLook.S(f, Vector3(cos(ra) * 0.3, 0.8, sin(ra) * 0.3 - 0.15), Vector3(cos(ra) * 0.5, 1.5, sin(ra) * 0.45 - 0.15), 0.015, 0.015, 0x5a7a2a)
				P.call(f, Gfx.cyl(0.045, 0.045, 0.2, 6), 0x5a3a1e, cos(ra) * 0.5, 1.5, sin(ra) * 0.45 - 0.15)
			P.call(f, Gfx.cyl(0.24, 0.24, 0.025, 10), 0x2a8a3a, -0.22, 0.97, 0.12).rotation.z = 0.3
			P.call(f, Gfx.sph(0.07, 6), 0xf6a0c8, -0.22, 1.03, 0.12)
			for q in [[0.42, 0.62, -0.2, 0.09], [0.5, 0.48, 0.02, 0.06], [-0.48, 0.5, -0.22, 0.07]]:
				P.call(f, Gfx.cyl(0.025, 0.03, 0.14, 6), 0xf6f0e0, q[0], q[1], q[2])
				P.call(f, Gfx.hemi(q[3], 8), 0xb83a2a, q[0], q[1] + 0.07, q[2])
			for q in [[-0.4, 0.3, 0.3], [0.44, 0.24, 0.2], [0.0, 0.2, -0.56], [-0.3, 0.7, -0.3], [0.3, 0.3, -0.42]]:
				P.call(f, Gfx.sph(0.14, 6), 0x2a6a1a, q[0], q[1], q[2], no).scale = Vector3(1, 0.4, 1)
			P.call(f, Gfx.box(0.07, 0.6, 0.02), 0xc8ccd6, 0.4, 0.9, -0.34).rotation = Vector3(0.3, 0, -0.6)
			P.call(f, Gfx.box(0.2, 0.04, 0.04), 0x8a5a2a, 0.3, 0.72, -0.28).rotation.z = -0.6
			P.call(f, Gfx.cyl(0.2, 0.2, 0.04, 10), 0x8a5a2a, -0.52, 0.42, 0.22, {"tex": "wood"}).rotation = Vector3(1.2, 0, 0.9)
			P.call(f, Gfx.sph(0.05, 6), 0x8a8a92, -0.58, 0.44, 0.27)
			P.call(f, Gfx.sph(0.1, 8), 0xf0e8d4, 0.26, 0.34, 0.5, no)
			for sx in [-0.03, 0.03]:
				P.call(f, Gfx.sph(0.025, 5), 0x141014, 0.26 + sx, 0.35, 0.59, no)
			for q in [[-0.2, 0.2, 0.58], [0.1, 0.16, 0.6], [0.48, 0.14, -0.3]]:
				P.call(f, Gfx.cone(0.045, 0.2, 5), 0x4fae34, q[0], q[1], q[2], no).rotation.x = PI
		"comtesse":
			# diadème à rubis, grand col, cape doublée de rouge, pendentif, rouge à lèvres, boucles d'oreille, coupe
			P.call(f, Gfx.box(0.44, 0.05, 0.05), gold, 0, 1.36, 0.22)
			for k in 3:
				P.call(f, Gfx.cone(0.035, 0.14 - absf(k - 1) * 0.04, 4), gold, (k - 1) * 0.12, 1.44, 0.22)
			P.call(f, Gfx.sph(0.045, 6), 0xd81e3a, 0, 1.38, 0.26, {"em": 0xd81e3a, "emi": 1.2, "outline": false})
			for sx in [-1.0, 1.0]:
				P.call(f, Gfx.box(0.34, 0.6, 0.03), 0x1a0a14, sx * 0.24, 1.3, -0.3).rotation = Vector3(0.25, -sx * 0.5, sx * 0.25)
				P.call(f, Gfx.box(0.3, 0.54, 0.03), 0xa01e2a, sx * 0.23, 1.29, -0.27, no).rotation = Vector3(0.25, -sx * 0.5, sx * 0.25)
				P.call(f, Gfx.sph(0.035, 6), 0xd81e3a, sx * 0.3, 1.02, 0.12, {"em": 0xd81e3a, "emi": 0.8, "outline": false})
				P.call(f, Gfx.cone(0.015, 0.05, 4), 0x141014, sx * 0.19, 1.26, 0.3, no).rotation.z = sx * 0.9
			P.call(f, Gfx.box(0.62, 0.85, 0.03), 0x1a0a14, 0, 0.72, -0.34).rotation.x = 0.2
			P.call(f, Gfx.box(0.52, 0.75, 0.03), 0x7a0a1e, 0, 0.72, -0.31, no).rotation.x = 0.2
			P.call(f, Gfx.cyl(0.012, 0.012, 0.3, 4), gold, 0, 0.76, 0.34).rotation.z = PI / 2
			P.call(f, Gfx.sph(0.05, 6), 0xd81e3a, 0, 0.7, 0.36, {"em": 0xd81e3a, "emi": 1.2})
			P.call(f, Gfx.sph(0.045, 6), 0xc81e3a, 0, 1.0, 0.36, no).scale = Vector3(1.6, 0.5, 0.5)
			P.call(f, Gfx.cyl(0.07, 0.03, 0.1, 8), gold, 0.3, 0.72, 0.2)
			P.call(f, Gfx.cyl(0.015, 0.015, 0.1, 5), gold, 0.3, 0.63, 0.2)
			P.call(f, Gfx.cyl(0.06, 0.06, 0.02, 8), 0x8a0a1e, 0.3, 0.77, 0.2, no)
		"geant":
			# massue à rocher, mousse, arbuste sur l'épaule, nid et œufs sur la tête, chaînes brisées, fissures, ceinture à moutons
			P.call(f, Gfx.cyl(0.14, 0.07, 1.3, 8), 0x6b4424, 0.85, 0.9, 0.35, {"tex": "wood"}).rotation.x = 0.6
			P.call(f, Gfx.sph(0.3, 8), 0x8a8a92, 0.85, 1.4, 0.72, {"tex": "stone"})
			for k in 5:
				P.call(f, Gfx.cone(0.05, 0.14, 4), 0xc8ccd6, 0.85 + cos(k * 1.26) * 0.28, 1.4 + sin(k * 1.26) * 0.28, 0.72, no).rotation.z = k * 1.26 - PI / 2
			for q in [[-0.42, 1.14, 0.0, 0.22], [0.3, 1.14, -0.1, 0.18], [-0.56, 1.1, 0.1, 0.16], [0.0, 1.56, -0.05, 0.2], [0.56, 0.4, 0.1, 0.12]]:
				P.call(f, Gfx.sph(q[3], 6), 0x4a7a2a, q[0], q[1], q[2], no).scale = Vector3(1, 0.35, 1)
			MageLook.S(f, Vector3(-0.44, 1.14, -0.12), Vector3(-0.5, 1.52, -0.16), 0.035, 0.025, 0x5a3a1e)
			P.call(f, Gfx.sph(0.17, 8), 0x3a8a2a, -0.5, 1.64, -0.16)
			P.call(f, Gfx.sph(0.11, 6), 0x4fa03a, -0.4, 1.74, -0.1)
			P.call(f, Gfx.cyl(0.15, 0.11, 0.07, 8), 0x8a6a3a, 0.08, 1.6, 0.02)
			for k in 3:
				P.call(f, Gfx.sph(0.04, 6), 0xd8f0f6, 0.08 + cos(k * 2.1) * 0.05, 1.64, 0.02 + sin(k * 2.1) * 0.05, no)
			for sx in [-1.0, 1.0]:
				P.call(f, Gfx.cyl(0.19, 0.19, 0.08, 8), 0x3a3a42, sx * 0.6, 0.48, 0.05)
				for k in 3:
					P.call(f, Gfx.cyl(0.05, 0.05, 0.03, 6), 0x3a3a42, sx * 0.6, 0.38 - k * 0.07, 0.2 + k * 0.02).rotation.x = PI / 2 * (k % 2)
			for q in [[0.2, 1.0, 0.28, 0.5], [-0.26, 0.6, 0.28, -0.6], [0.1, 1.42, 0.24, 1.0]]:
				P.call(f, Gfx.box(0.22, 0.025, 0.02), 0, q[0], q[1], q[2], {"mat": Gfx.glow(Color(0.4, 2.0, 3.0)), "cast": false, "outline": false}).rotation.z = q[3]
			P.call(f, Gfx.box(0.86, 0.07, 0.6), 0x6b4424, 0, 0.42, 0)
			P.call(f, Gfx.sph(0.11, 8), 0xf6f0e0, -0.3, 0.3, 0.32).scale = Vector3(1.3, 1, 1)
			P.call(f, Gfx.sph(0.05, 6), 0x2a2a2a, -0.44, 0.32, 0.34)
		"liche":
			# robe en lambeaux, haut col, couronne de glace, phylactère au cou, bâton à crâne, livres qui flottent, parchemins
			P.call(f, Gfx.cone(0.44, 0.7, 10), 0x3a2a5a, 0, 0.36, -0.02)
			for k in 7:
				P.call(f, Gfx.cone(0.07, 0.2, 4), 0x3a2a5a, cos(k * 0.9) * 0.36, 0.08, sin(k * 0.9) * 0.36, no).rotation.x = PI
			P.call(f, Gfx.box(0.6, 0.1, 0.34), 0x2a1a4a, 0, 1.08, -0.02)
			for sx in [-1.0, 1.0]:
				P.call(f, Gfx.sph(0.13, 8), 0x2a1a4a, sx * 0.32, 1.06, 0)
				P.call(f, Gfx.cone(0.04, 0.16, 4), 0xc8a0f0, sx * 0.38, 1.18, 0).rotation.z = -sx * 0.5
				P.call(f, Gfx.box(0.22, 0.4, 0.03), 0x2a1a4a, sx * 0.2, 1.4, -0.26).rotation = Vector3(0.2, -sx * 0.5, sx * 0.2)
			for a in 6:
				P.call(f, Gfx.cone(0.035, 0.24 if a % 2 == 0 else 0.16, 4), 0x8ad8ff, cos(a * TAU / 6) * 0.2, 1.84, sin(a * TAU / 6) * 0.2 - 0.02, {"em": 0x8ad8ff, "emi": 1.4})
			P.call(f, Gfx.cyl(0.22, 0.22, 0.05, 10), 0x5a8ab0, 0, 1.74, -0.02)
			P.call(f, Gfx.cyl(0.01, 0.01, 0.34, 4), gold, 0, 0.98, 0.18).rotation.z = PI / 2
			P.call(f, Gfx.box(0.1, 0.14, 0.06), gold, 0, 0.86, 0.2)
			P.call(f, Gfx.sph(0.045, 6), 0, 0, 0.86, 0.24, {"mat": Gfx.glow(Color(0.5, 3.0, 1.2)), "cast": false, "outline": false})
			MageLook.S(f, Vector3(0.52, 0.0, 0.3), Vector3(0.52, 1.7, 0.3), 0.03, 0.03, 0x4a3a2a)
			P.call(f, Gfx.sph(0.11, 8), 0xf0e8d4, 0.52, 1.8, 0.3)
			for sx in [-0.04, 0.04]:
				P.call(f, Gfx.sph(0.028, 5), 0, 0.52 + sx, 1.82, 0.39, {"mat": Gfx.glow(Color(0.4, 2.2, 3.0)), "cast": false, "outline": false})
			P.call(f, Gfx.cone(0.06, 0.22, 4), 0x8ad8ff, 0.52, 2.0, 0.3, {"em": 0x8ad8ff, "emi": 1.6})
			for q in [[-0.62, 1.3, 0.2, 0x6a2a4a, 0.5], [-0.5, 1.75, -0.2, 0x2a5a4a, -0.4], [0.3, 2.05, -0.3, 0x8a5a1e, 0.9]]:
				var bk := Node3D.new()
				bk.position = Vector3(q[0], q[1], q[2])
				bk.rotation = Vector3(0.3, q[4], 0.2)
				f.add_child(bk)
				P.call(bk, Gfx.box(0.26, 0.05, 0.34), q[3], 0, 0, 0)
				P.call(bk, Gfx.box(0.22, 0.06, 0.3), 0xf6ebcd, 0.01, 0.01, 0, no)
			for k in 2:
				P.call(f, Gfx.cyl(0.035, 0.035, 0.2, 6), 0xf6ebcd, -0.2 + k * 0.12, 0.62, 0.22).rotation.z = PI / 2 + k * 0.3
		"dragon":
			# grandes cornes, collerette, crête dorsale jusqu'à la queue, grandes ailes à doigts, plastron, crocs, griffes, naseaux fumants
			for sx in [-1.0, 1.0]:
				P.call(f, Gfx.cone(0.07, 0.42, 6), 0xfff3d6, sx * 0.2, 1.5, 0.1).rotation = Vector3(-0.7, 0, -sx * 0.3)
				P.call(f, Gfx.cone(0.05, 0.22, 5), 0xa8301e, sx * 0.3, 1.2, 0.12).rotation = Vector3(-0.9, 0, -sx * 1.0)
				P.call(f, Gfx.cone(0.04, 0.18, 5), 0xa8301e, sx * 0.28, 1.06, 0.14).rotation = Vector3(-0.9, 0, -sx * 1.3)
				var w := Node3D.new()
				w.position = Vector3(sx * 0.3, 1.02, -0.2)
				w.rotation = Vector3(0, sx * 0.35, sx * 0.55)
				f.add_child(w)
				for k in 3:
					MageLook.S(w, Vector3.ZERO, Vector3(sx * (1.3 - k * 0.1), 0, -k * 0.5), 0.045, 0.02, 0xa8301e)
				P.call(w, Gfx.box(1.2, 0.02, 0.5), 0xe0603a, sx * 0.62, -0.005, -0.25, no).rotation.y = sx * 0.2
				P.call(w, Gfx.box(1.0, 0.02, 0.5), 0xf07a3a, sx * 0.5, -0.01, -0.68, no).rotation.y = sx * 0.55
				P.call(f, Gfx.sph(0.03, 5), 0, sx * 0.07, 1.12, 0.74, {"mat": Gfx.glow(Color(3.0, 1.2, 0.2)), "cast": false, "outline": false})
				for k in 3:
					P.call(f, Gfx.cone(0.025, 0.09, 4), 0xfff3d6, sx * 0.13, 0.95, 0.5 + k * 0.08, no).rotation.x = PI
					P.call(f, Gfx.cone(0.03, 0.12, 4), 0xfff3d6, sx * (0.16 + k * 0.06), 0.05, 0.22, no).rotation.x = PI / 2
			for k in 9:
				var z := 0.3 - k * 0.2
				var y := 1.08 - absf(k - 2.0) * 0.09 if k < 5 else 0.84 - (k - 4) * 0.13
				P.call(f, Gfx.cone(0.05, 0.2 - k * 0.012, 4), 0xa8301e, 0, y, z).rotation.x = -0.4
			P.call(f, Gfx.cone(0.1, 0.24, 4), 0xa8301e, 0, 0.12, -1.12).rotation.x = -1.9
			for k in 4:
				P.call(f, Gfx.box(0.36 - k * 0.04, 0.035, 0.05), 0xf6d880, 0, 0.72 - k * 0.1, 0.38 - k * 0.02, no)
			P.call(f, Gfx.sph(0.1, 8), 0xd8d0c8, 0, 1.2, 0.86, {"op": 0.45, "outline": false, "cast": false})

static func _gorgrak(n: Node3D) -> void:
	var c := Chars.make_char(0x5a1e1e, 0x7a9a3a, 1.0)
	n.add_child(c.g)
	var b: Node3D = c.b
	var no := {"outline": false}
	Gfx.part(b, Gfx.hemi(0.3, 10), 0x5a5a62, 0, 1.28, 0)
	Gfx.part(b, Gfx.box(0.06, 0.3, 0.05), 0x5a5a62, 0, 1.2, 0.3)
	Gfx.part(b, Gfx.cyl(0.31, 0.31, 0.05, 10), 0xf2c23a, 0, 1.3, 0)
	for sx in [-1.0, 1.0]:
		Gfx.part(b, Gfx.cone(0.07, 0.42, 6), 0xf3ead6, sx * 0.3, 1.5, 0).rotation.z = -sx * 0.7
		Gfx.part(b, Gfx.cone(0.1, 0.46, 6), 0x7a9a3a, sx * 0.44, 1.16, -0.02).rotation.z = -sx * 1.35
		Gfx.part(b, Gfx.cyl(0.04, 0.04, 0.02, 8), 0xf2c23a, sx * 0.52, 1.1, -0.02).rotation.z = PI / 2
		Gfx.part(b, Gfx.sph(0.2, 10), 0x5a5a62, sx * 0.36, 0.86, 0)
		for k in 3:
			Gfx.part(b, Gfx.cone(0.05, 0.22, 6), 0xc8ccd6, sx * (0.36 + (k - 1) * 0.1), 1.04, (k - 1) * 0.08).rotation.z = -sx * (0.2 + k * 0.3)
		Gfx.part(b, Gfx.cone(0.04, 0.14, 5), 0xfff3d6, sx * 0.1, 1.0, 0.31, no)
		Gfx.part(b, Gfx.sph(0.06, 8), 0, sx * 0.12, 1.16, 0.31, {"mat": Gfx.glow(Color(3, 0.5, 0.2)), "cast": false})
		Gfx.part(b, Gfx.box(0.12, 0.03, 0.02), 0xc83a2a, sx * 0.14, 1.07, 0.32, no).rotation.z = sx * 0.5
		Gfx.part(b, Gfx.sph(0.07, 8), 0xf0e8d4, sx * 0.24, 0.42, 0.26)
		Gfx.part(b, Gfx.sph(0.02, 5), 0x141014, sx * 0.24, 0.43, 0.32, no)
	# cape de fourrure, ceinture à trophées, collier de crocs
	Gfx.part(b, Gfx.box(0.72, 0.9, 0.06), 0x4a3424, 0, 0.6, -0.26).rotation.x = 0.15
	Gfx.part(b, Gfx.sph(0.3, 8), 0x6a4a34, 0, 1.0, -0.2).scale = Vector3(1.4, 0.6, 0.8)
	Gfx.part(b, Gfx.cyl(0.36, 0.36, 0.08, 10), 0x2a1a10, 0, 0.46, 0)
	Gfx.part(b, Gfx.box(0.14, 0.14, 0.04), 0xf2c23a, 0, 0.46, 0.36)
	for k in 5:
		Gfx.part(b, Gfx.cone(0.025, 0.09, 4), 0xfff3d6, (k - 2) * 0.08, 0.9 - absf(k - 2) * 0.02, 0.3, no).rotation.x = PI
	# étendard à crâne, en lambeaux, et grande hache
	Gfx.part(b, Gfx.cyl(0.04, 0.04, 1.9, 8), 0x6b4424, 0.56, 1.0, 0.1)
	Gfx.part(b, Gfx.box(0.56, 0.5, 0.04), 0xa01e2a, 0.56, 1.62, 0.1)
	for k in 3:
		Gfx.part(b, Gfx.cone(0.09, 0.2, 3), 0xa01e2a, 0.38 + k * 0.18, 1.3, 0.1, no).rotation.x = PI
	Gfx.part(b, Gfx.sph(0.11, 8), 0xf3ead6, 0.56, 1.64, 0.14, no)
	for sx in [-0.04, 0.04]:
		Gfx.part(b, Gfx.sph(0.03, 5), 0x141014, 0.56 + sx, 1.66, 0.23, no)
	Gfx.part(b, Gfx.cone(0.06, 0.16, 5), 0xc8ccd6, 0.56, 2.02, 0.1)
	Gfx.part(b, Gfx.cyl(0.035, 0.035, 1.1, 8), 0x4a3424, -0.52, 0.8, 0.2).rotation.x = 0.3
	Gfx.part(b, Gfx.box(0.04, 0.36, 0.3), 0xc8ccd6, -0.52, 1.28, 0.5).rotation.x = 0.3
	Gfx.part(b, Gfx.box(0.05, 0.2, 0.14), 0x8a8a92, -0.52, 1.3, 0.28).rotation.x = 0.3

static func _hydre(n: Node3D, k: int) -> void:
	var skin := 0x2e7a6a
	var dark := 0x1e5a4e
	var belly := 0xc8d8a0
	var no := {"outline": false}
	Gfx.part(n, Gfx.cyl(2.3, 2.5, 0.04, 18), 0x4a9ad0, 0, 0.03, 0, {"op": 0.5, "outline": false, "cast": false})
	Gfx.part(n, Gfx.sph(1.5, 14), skin, 0, 0.7, -0.3).scale = Vector3(1.25, 0.7, 1.4)
	Gfx.part(n, Gfx.sph(1.2, 12), belly, 0, 0.5, 0.5, no).scale = Vector3(1.1, 0.6, 1.0)
	MageLook.S(n, Vector3(0, 0.6, -1.6), Vector3(0.9, 0.25, -3.4), 0.6, 0.12, skin)
	Gfx.part(n, Gfx.box(0.04, 0.5, 0.7), 0x4ac0a0, 1.0, 0.3, -3.6).rotation.y = -0.45
	# crête dorsale, taches, nageoires, algues
	for q in 7:
		Gfx.part(n, Gfx.cone(0.14, 0.5 - absf(q - 2) * 0.05, 4), dark, 0.03 * q * q * 0.5, 1.6 - q * 0.16, 0.2 - q * 0.6).rotation.x = -0.4
	for q in [[-1.0, 1.2, -0.4], [0.9, 1.25, -0.8], [0.4, 1.5, 0.1], [-0.5, 1.45, -1.0], [1.3, 0.9, 0.0], [-1.4, 0.85, -0.2]]:
		Gfx.part(n, Gfx.sph(0.2, 6), dark, q[0], q[1], q[2], no).scale = Vector3(1, 0.3, 1)
	for sx in [-1.0, 1.0]:
		Gfx.part(n, Gfx.box(0.9, 0.05, 0.7), 0x4ac0a0, sx * 1.9, 0.4, -0.3).rotation = Vector3(0, sx * 0.3, -sx * 0.4)
		MageLook.S(n, Vector3(sx * 1.0, 1.3, -0.6), Vector3(sx * 1.5, 0.5, -0.9), 0.04, 0.03, 0x3a8a2a)
	for h in k:
		var a := (h - (k - 1) / 2.0) * (2.2 / maxf(k, 1))
		var p0 := Vector3(sin(a) * 0.8, 1.2, 0.6 + cos(a) * 0.4)
		var p1 := Vector3(sin(a) * 1.5, 2.6 + (h % 2) * 0.6, 1.2 + cos(a) * 0.5)
		var p2 := Vector3(sin(a) * 2.1, 3.3 + (h % 2) * 0.7, 2.3 + cos(a) * 0.9)
		MageLook.S(n, p0, p1, 0.36, 0.28, skin)
		MageLook.S(n, p1, p2, 0.28, 0.24, skin)
		Gfx.part(n, Gfx.sph(0.3, 8), skin, p1.x, p1.y, p1.z)
		for q in 4:
			var sp := p0.lerp(p1, 0.2 + q * 0.25)
			Gfx.part(n, Gfx.cone(0.07, 0.24, 4), dark, sp.x, sp.y + 0.2, sp.z - 0.24).rotation.x = -0.9
		var hd := Node3D.new()
		hd.position = p2
		hd.rotation.y = a
		n.add_child(hd)
		Gfx.part(hd, Gfx.sph(0.36, 10), skin, 0, 0, 0.1).scale = Vector3(0.9, 0.8, 1.4)
		Gfx.part(hd, Gfx.box(0.44, 0.1, 0.55), dark, 0, -0.26, 0.3).rotation.x = 0.35
		Gfx.part(hd, Gfx.box(0.03, 0.02, 0.4), 0xd83a5a, 0, -0.18, 0.66, no).rotation.x = 0.3
		Gfx.part(hd, Gfx.cone(0.1, 0.3, 4), 0x4ac0a0, 0, 0.34, -0.2).rotation.x = -0.9
		for sx in [-1.0, 1.0]:
			Gfx.part(hd, Gfx.sph(0.07, 6), 0, sx * 0.2, 0.14, 0.42, {"mat": Gfx.glow(Color(3.0, 2.2, 0.3)), "cast": false, "outline": false})
			Gfx.part(hd, Gfx.cone(0.05, 0.22, 5), 0xf3ead6, sx * 0.18, 0.3, -0.1).rotation.x = -0.6
			Gfx.part(hd, Gfx.box(0.03, 0.3, 0.26), 0x4ac0a0, sx * 0.34, 0.0, -0.1).rotation.y = sx * 0.5
			Gfx.part(hd, Gfx.sph(0.025, 5), 0x141014, sx * 0.08, 0.06, 0.6, no)
			for q in 3:
				Gfx.part(hd, Gfx.cone(0.035, 0.14, 4), 0xfff3d6, sx * 0.14, -0.14, 0.32 + q * 0.1, no).rotation.x = PI

static func _oeil(n: Node3D) -> void:
	var o := Node3D.new()
	o.position.y = 3.0
	n.add_child(o)
	n.set_meta("float", o)
	var skin := 0x8a4a7a
	var dark := 0x5a2a4e
	var no := {"outline": false}
	Gfx.part(n, Gfx.cyl(1.3, 1.5, 0.03, 16), 0xc86af0, 0, 0.03, 0, {"op": 0.3, "em": 0xc86af0, "emi": 1.0, "outline": false, "cast": false})
	Gfx.part(o, Gfx.sph(1.5, 18), skin, 0, 0, 0)
	Gfx.part(o, Gfx.sph(1.0, 16), 0xf6f0e0, 0, 0.1, 0.72)
	Gfx.part(o, Gfx.sph(0.55, 14), 0, 0, 0.12, 1.36, {"mat": Gfx.glow(Color(2.6, 0.6, 0.2)), "cast": false, "outline": false})
	Gfx.part(o, Gfx.sph(0.26, 10), 0x1a0a14, 0, 0.12, 1.78, no).scale = Vector3(0.5, 1.3, 1)
	# paupières, veines, plaques cornues, cicatrice, mâchoire à crocs, tentacules
	Gfx.part(o, Gfx.sph(1.06, 14), dark, 0, 0.5, 0.74).scale = Vector3(1.02, 0.5, 0.95)
	for k in 6:
		var a := k * 1.05 + 0.3
		MageLook.S(o, Vector3(cos(a) * 0.5, 0.12 + sin(a) * 0.5, 1.55), Vector3(cos(a) * 0.9, 0.12 + sin(a) * 0.8, 1.2), 0.025, 0.012, 0xd83a3a, no)
	for k in 5:
		Gfx.part(o, Gfx.cone(0.24, 0.5, 4), dark, (k - 2) * 0.5, 1.4 - absf(k - 2) * 0.2, -0.2).rotation = Vector3(-0.3, 0, -(k - 2) * 0.35)
	Gfx.part(o, Gfx.box(0.05, 0.7, 0.05), 0xe8a0b0, -1.0, 0.1, 0.95, no).rotation = Vector3(0.6, 0, 0.3)
	Gfx.part(o, Gfx.box(1.6, 0.14, 0.6), dark, 0, -0.9, 1.0).rotation.x = 0.5
	Gfx.part(o, Gfx.box(1.3, 0.1, 0.4), 0x3a1430, 0, -1.2, 0.75).rotation.x = 0.3
	for k in 7:
		Gfx.part(o, Gfx.cone(0.08, 0.3, 4), 0xfff3d6, (k - 3) * 0.2, -0.95, 1.25, no).rotation.x = PI
	for k in 5:
		Gfx.part(o, Gfx.cone(0.07, 0.22, 4), 0xfff3d6, (k - 2) * 0.24, -1.1, 0.95, no)
	for k in 5:
		var a := k * TAU / 5
		var p0 := Vector3(cos(a) * 0.7, -1.2, sin(a) * 0.7 - 0.2)
		var p1 := Vector3(cos(a) * 0.9, -2.0, sin(a) * 0.9 - 0.4)
		MageLook.S(o, p0, p1, 0.14, 0.08, skin)
		MageLook.S(o, p1, p1 + Vector3(cos(a) * 0.3, -0.6, -0.3), 0.08, 0.02, skin)
	var cols := [Color(0.5, 2.6, 1.2), Color(2.8, 0.5, 0.4), Color(0.4, 1.4, 3.0), Color(2.8, 2.2, 0.3), Color(2.2, 0.5, 2.8), Color(0.4, 2.6, 2.6), Color(2.8, 1.2, 0.2), Color(1.2, 2.8, 0.4)]
	for k in 8:
		var a := k * TAU / 8 + 0.3
		var p0 := Vector3(cos(a) * 1.0, 1.0, sin(a) * 0.9 - 0.2)
		var pm := Vector3(cos(a) * 1.5, 1.7 + (k % 2) * 0.3, sin(a) * 1.3 - 0.2)
		var p1 := Vector3(cos(a) * 1.8, 2.3 + (k % 2) * 0.5, sin(a) * 1.4 + 0.1)
		MageLook.S(o, p0, pm, 0.17, 0.12, skin)
		MageLook.S(o, pm, p1, 0.12, 0.1, skin)
		Gfx.part(o, Gfx.sph(0.13, 6), skin, pm.x, pm.y, pm.z)
		Gfx.part(o, Gfx.sph(0.26, 8), 0xf6f0e0, p1.x, p1.y + 0.1, p1.z)
		Gfx.part(o, Gfx.sph(0.27, 8), dark, p1.x, p1.y + 0.14, p1.z - 0.06).scale = Vector3(1, 0.8, 0.9)
		Gfx.part(o, Gfx.sph(0.12, 6), 0, p1.x, p1.y + 0.12, p1.z + 0.2, {"mat": Gfx.glow(cols[k]), "cast": false, "outline": false})

## Planche des boss devant la caméra : `tous`, ou un numéro de 1 à 10.
static func planche(spec: String) -> void:
	var at := MageLook.AT
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	Lbl.layer.visible = false
	var right := Vector3(1, 0, -1).normalized()
	var near := Vector3(1, 0, 1).normalized()
	Gfx.part(G.world, Gfx.box(260, 0.1, 260), Color("#5f8a34"), at.x, -0.05, at.z, {"tex": "grass"})
	var list: Array = range(LIST.size()) if not spec.is_valid_int() else [int(spec) - 1]
	for n in list.size():
		var k: int = list[n]
		var row: int = n / 5
		var col: int = n % 5
		var cols: int = mini(list.size(), 5)
		var p: Vector3 = at + right * (col - (cols - 1) / 2.0) * 13.5 - near * (row - (0.5 if list.size() > 5 else 0.0)) * 15.0
		var b := Boss.new(k, p, true)
		G.world.add_child(b.g)
		b.g.rotation.y = PI / 4
		if b.id == "dragon":
			b.v.position.y = 2.0
		VLook._hero(["ranger", "guerrier", "magicien", "guerrier", "clerc", "arbaletrier", "lamesort", "traqueur", "necro", "paladin"][k], p + near * (b.body + 2.4) + right * 1.5, PI / 4 + PI)

## ----------------------------------------------------------------- combat
func counter(by) -> bool:
	if by == null:
		return false
	var C: Array = LIST[i].counter
	if by is Adventurer:
		return C.has(by.cls) or (id == "dragon" and by.renown)
	return by is Villager and C.has("garde")

func hit(d: float, by = null) -> void:
	if hp <= 0:
		return
	if counter(by):
		d *= 2.0
		burn = 5.0
	if landed:
		d *= 1.25
	hp -= d
	bar.set_hp(maxf(hp, 0.0) / max_hp)
	match id:
		"rat":
			if hp > 0 and hp <= step_hp:
				step_hp -= max_hp * 0.15
				for n in 3:
					_minion(1)
				G.food = maxi(0, G.food - 15)
				Lbl.float_text(g.position + Vector3(0, 4, 0), "Les rats pillent le garde-manger !", "r")
		"hydre":
			if hp > 0 and hp <= step_hp:
				if burn > 0 or regrow >= 4:
					step_hp -= max_hp * 0.2
					_heads(heads - 1)
					Lbl.float_text(g.position + Vector3(0, 6, 0), "Une tête de moins !", "g")
				else:
					regrow += 1
					hp = minf(max_hp, hp + max_hp * 0.1)
					dmg *= 1.12
					_heads(heads + 1)
					Lbl.float_text(g.position + Vector3(0, 6, 0), "Deux têtes repoussent !", "r")
		"liche":
			if hp <= 0 and phyl > 0:
				phyl -= 2
				hp = max_hp * 0.5
				bar.set_hp(0.5)
				Fx.puff(g.position + Vector3(0, 3, 0), "Mon phylactère tient encore !", 0x8ad8ff, 12)
	if hp <= 0:
		_win()

## Entrave d'un coup de héros (Attaque._hurt) : un boss s'en défait deux fois plus vite ; le dragon en vol n'y est pas pris.
func snare(sec: float) -> void:
	if id == "dragon" and not landed:
		return
	snare_t = maxf(snare_t, sec * 0.5)

## Coup d'un héros (Attaque._hurt) : on sait qui frappe, donc si sa classe contre le boss.
func hit_by(d: float, a, _m: Dictionary) -> void:
	hit(d, a)

func _heads(k: int) -> void:
	heads = clampi(k, 1, 9)
	var p := v.get_parent()
	v.queue_free()
	v = Node3D.new()
	_hydre(v, heads)
	v.scale = Vector3.ONE * s0
	p.add_child(v)

func _minion(lv: int) -> void:
	var a := U.rnd(0, TAU)
	var e := Enemy.new(g.position + Vector3(cos(a), 0, sin(a)) * (body + 1.0), lv)
	minions.append(e)
	G.enemies.append(e)

## But de la marche : toujours la taverne la plus proche (à défaut, le bâtiment le plus proche).
func _goal():
	var best = null
	for b in G.buildings:
		if b.id == "taverne" and (best == null or U.fdist(b.pos, g.position) < U.fdist(best.pos, g.position)):
			best = b
	return best if best != null else G.nearest_building(g.position)

func update(dt: float) -> void:
	if hp <= 0:
		return
	t += dt
	life += dt
	burn = maxf(0.0, burn - dt)
	snare_t = maxf(0.0, snare_t - dt)
	if life > RAGE:
		_lose("lassitude")
		return
	_special(dt)
	if hp <= 0 or G.boss != self:
		return
	var tg = _goal()
	if tg == null:
		_lose("ville rasée")
		return
	var reach: float = tg.half + body + 0.6
	var tp: Vector3 = tg.pos
	var moving := false
	var hit_t = null
	if U.fdist(tp, g.position) > reach:
		if id == "dragon":
			# en vol : tout droit, par-dessus les toits
			var q := g.position.move_toward(Vector3(tp.x, g.position.y, tp.z), speed * dt)
			g.position = Vector3(q.x, U.height_at(q.x, q.z), q.z)
			U.face(g, tp)
			moving = true
		else:
			var r = Nav.nav_step(g, tp, speed * (0.5 if snare_t > 0 else 1.0), dt, true)
			if r is Building:
				hit_t = r
			elif r is bool and not r:
				moving = true
			else:
				hit_t = tg
	else:
		hit_t = tg
	if hit_t != null:
		U.face(g, hit_t.pos)
	# les défenseurs à portée prennent le coup au passage : ils ne le détournent pas de la taverne
	cd -= dt
	if cd <= 0 and (hit_t != null or G.nearest_defender(g.position, body + REACH) != null):
		cd = 1.6
		_smash(hit_t)
	_anim(moving)

func _anim(moving: bool) -> void:
	if not G.seen(g.position, body * 3.0):
		return
	var up := 0.0
	if id == "dragon" and not landed:
		up = 5.0 + sin(t * 2.0) * 0.6
	elif id == "oeil":
		up = sin(t * 1.6) * 0.4
	elif moving:
		up = absf(sin(t * 5.0)) * 0.25
	v.position.y = lerpf(v.position.y, up, 0.15)
	v.rotation.z = sin(t * 2.5) * 0.04 if moving else 0.0

## Coup de balayage : tous les défenseurs à portée, et le bâtiment visé.
func _smash(hit_t) -> void:
	var k := 1.5 if id == "comtesse" and Meteo.is_wx("sang") else 1.0
	var n := 0
	for x in G.defenders():
		if U.fdist(x.g.position, g.position) < body + REACH:
			var was: bool = x is Adventurer and x.injured
			x.hit(dmg * k)
			n += 1
			if id == "horde" and x is Adventurer and x.injured and not was and minions.size() < 30:
				_minion(G.wave + 2)
	if id == "comtesse" and n > 0:
		hp = minf(max_hp, hp + max_hp * 0.006 * n)
		bar.set_hp(hp / max_hp)
	if hit_t is Building:
		_wreck(hit_t, dmg * WRECK)
	Fx.sfx("crash" if hit_t is Building else "swing", g.position)
	var vv := v
	vv.rotation.x = 0.35
	G.anim(0.3, func(q: float): vv.rotation.x = 0.35 * (1 - q), Callable(), vv)

## Dégâts à un bâtiment ; la dernière taverne n'est jamais rasée : à bout, le boss a gagné et repart.
func _wreck(b, d: float) -> void:
	if b.hp <= 0:
		return
	# la tour du mage tient bon (sinon météo et vagues s'éteindraient en plein combat final)
	if b.id == "magetour":
		d = minf(d, b.hp - b.max_hp * 0.1)
		if d <= 0:
			return
	if b.id == "taverne" and b.hp - d <= b.max_hp * 0.25 and G.buildings.filter(func(o): return o.id == "taverne").size() <= 1:
		b.hit(maxf(0.0, b.hp - b.max_hp * 0.25))
		_lose("taverne")
		return
	if id == "ogre" and (b.id == "ferme" or b.id == "taverne") and bites < 12:
		bites += 1
		if b.id == "ferme":
			G.food = maxi(0, G.food - 20)
		else:
			G.take_beer(6, b)
		max_hp *= 1.03
		hp = minf(max_hp, hp + max_hp * 0.03)
		dmg *= 1.03
		v.scale = Vector3.ONE * s0 * (1.0 + 0.03 * bites)
		Lbl.float_text(g.position + Vector3(0, 5, 0), "Miam !", "r")
	b.hit(d)

## Mécanique propre à chaque boss.
func _special(dt: float) -> void:
	sp -= dt
	match id:
		"vase":
			if burn <= 0 and not Meteo.is_wx("canicule") and hp < max_hp:
				hp = minf(max_hp, hp + max_hp * 0.012 * dt)
				bar.set_hp(hp / max_hp)
				if sp <= 0:
					sp = 3.0
					Lbl.float_text(g.position + Vector3(0, 5, 0), "Elle se régénère : brûlez-la !", "r")
		"comtesse":
			if sp <= 0:
				sp = 25.0
				for n in 2:
					_minion(G.wave + 3)
				Fx.puff(g.position + Vector3(0, 3, 0), "Levez-vous, mes chéris !", 0xa01e2a, 8)
		"geant":
			if sp <= 0:
				sp = 7.0
				var best = null
				for b in G.buildings:
					var d := U.fdist(b.pos, g.position)
					if d < 18.0 and d > body + 3.0 and (best == null or d < U.fdist(best.pos, g.position)):
						best = b
				if best != null:
					Fx.shot(g.position + Vector3(0, 5, 0), best.pos + Vector3(0, 2, 0), 0x8a8a92)
					Fx.puff(best.pos + Vector3(0, 2, 0), "BOUM !", 0xb8a890, 8)
					_wreck(best, dmg * ROCK)
		"oeil":
			if sp <= 0:
				sp = 6.0
				var n := 0
				for a in G.advs:
					if n < 3 and a.g.visible and not a.injured and a.stun <= 0 and U.fdist(a.g.position, g.position) < 13.0:
						n += 1
						Fx.shot(g.position + Vector3(0, 3.2, 0), a.g.position + Vector3(0, 1, 0), 0x7af0b0)
						a.petrify(12.0)
		"dragon":
			if not landed and hp < max_hp * 0.35:
				landed = true
				speed *= 0.6
				G.message("Le dragon se pose et marche sur la taverne : c'est le duel final !", 6)
			if sp <= 0:
				sp = 6.0
				_breath()

## Souffle du dragon : les défenseurs et les bâtiments devant lui.
func _breath() -> void:
	var fwd := Vector3(sin(g.rotation.y), 0, cos(g.rotation.y))
	var c := g.position + fwd * 6.0
	Fx.puff(c + Vector3(0, 1, 0), "FWOOOSH !", 0xff7a2a, 22)
	Fx.burst(c + Vector3(0, 1.5, 0), 0xff7a2a, 2.2)
	for x in G.defenders():
		if U.fdist(x.g.position, c) < 7.0:
			x.hit(dmg * 1.5)
	var n := 0
	for b in G.buildings.duplicate():
		if n < 3 and U.fdist(b.pos, c) < 6.0 + b.half and b.id != "magetour":
			n += 1
			_wreck(b, dmg * FIRE)
			if G.boss != self:
				return

## Victoire au donjon pendant le combat : le phylactère de la liche se fêle.
static func on_dungeon_win() -> void:
	var b = G.boss
	if b != null and b.id == "liche" and b.phyl > 0:
		b.phyl -= 1
		G.message("Le phylactère de la liche se fêle (%d)." % maxi(b.phyl, 0) if b.phyl > 0 else "Le phylactère de la liche est brisé : elle ne reviendra plus !", 4)

## ----------------------------------------------------------------- issue
func _clear() -> void:
	for m in minions:
		if G.enemies.has(m):
			m.hp = 0  # ceux qui le visaient lâchent prise avant que son corps disparaisse
			G.enemies.erase(m)
			Fx.puff(m.g.position, "", 0xd8c8e8, 4, true)
			m.g.queue_free()
	minions.clear()
	G.enemies.erase(self)
	if G.boss == self:
		G.boss = null
	G.boss_cd = CD
	G.calm = maxf(G.calm, 120.0)
	if G.hud: G.hud.banner("")
	var gg := g
	G.anim(0.8, func(k: float): gg.scale = Vector3.ONE * maxf(0.01, 1.0 - k), gg.queue_free, gg)
	Ruine.ask()

func _win() -> void:
	hp = 0
	var L: Dictionary = LIST[i]
	var p := g.position
	Fx.puff(p + Vector3(0, 3, 0), "GRAAAH…", 0xd8c8e8, 24)
	Fx.sfx("enemy_ko", p)
	var first: bool = G.boss_lv <= i
	if id == "dragon":
		G.dragon_wins += 1
	G.boss_lv = maxi(G.boss_lv, i + 1)
	var tales: int = 5 * (i + 1)
	var rare: int = i + 1
	var epic: int = 5 if id == "dragon" else (i + 2) / 2
	G.tales += tales
	G.tales_total += tales
	G.rare += rare
	G.rare_total += rare
	G.epic += epic
	G.epic_total += epic
	var mats: Array = D.MATERIALS.keys() if id == "dragon" else ([U.pick(D.MATERIALS.keys())] if i >= 2 else [])
	for m in mats:
		G.add_mat(m, p)
	var n := 0
	for a in G.advs:
		if a.g.visible and not a.injured and U.fdist(a.g.position, p) < D.SIEGE_R:
			a.mood(8, "boss")
			n += 1
	if G.hud:
		G.hud.bump_tales()
		var lines := [["Récits", "+%d, +%d peu communs, +%d épiques" % [tales, rare, epic]]]
		if mats.size():
			lines.append(["Butin", ", ".join(mats.map(func(m): return D.MATERIALS[m].n.to_lower()))])
		lines.append(["Héros en liesse", "%d (+8 de satisfaction)" % n])
		if id == "dragon":
			lines.append(["Et après ?", "le dragon reviendra, plus fort (%d victoire%s)" % [G.dragon_wins, "s" if G.dragon_wins > 1 else ""]])
		else:
			lines.append(["Boss suivant", "%s, %s" % [LIST[i + 1].n, LIST[i + 1].sub]])
		G.hud.reward("%s terrassé%s !" % [L.n, "e" if L.n.begins_with("La ") or L.n.begins_with("Mère") or L.n.begins_with("L'Hydre") else ""] if first or id == "dragon" else "%s, encore battu" % L.n, lines, 10.0)
	_clear()

func _lose(how: String) -> void:
	var L: Dictionary = LIST[i]
	var loss: int = mini(int(G.gold * LOSS_K), LOSS_MAX * (i + 1))
	G.gold -= loss
	G.outgo["mage"] = G.outgo.get("mage", 0) + loss
	Mage.add_folie(30.0)
	if G.hud: G.hud.bump_gold()
	Fx.puff(g.position + Vector3(0, 3, 0), "Ha ha ha !", 0xd8c8e8, 16)
	G.message("%s %s et repart avec %d or. Le mage jure qu'il fera mieux la prochaine fois." % [L.n, {"taverne": "a mis la taverne à sac", "lassitude": "s'est lassé de la ville", "ville rasée": "n'a plus rien à casser"}[how], loss], 8)
	hp = 0
	_clear()
