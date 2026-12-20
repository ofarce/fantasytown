class_name HAnim
extends RefCounted
## Gestes des héros : une pose par action (marche, file d'attente, terrasse, camp, bagarre, défense,
## flânerie, saynètes, honte, ivresse, assommé…), lissée d'une image à l'autre, plus des gestes
## brefs déclenchés de l'extérieur (`strike` pour un coup, `flinch` quand on encaisse, `gesture`
## pour les effets des saynètes, réactions aux répliques « win » / « sad » via `on_say`).
## Bras articulés à l'épaule (Chars.rig_arms) ; l'arme et la fourche sont tenues par la main droite
## (poignet `hr`), le bouclier au bras gauche (`hl`), la chope de la terrasse dans la main gauche.
## Repères de la pose : rx/lx bras droit/gauche (négatif = levé vers l'avant), rz/lz écart
## (positif = vers l'extérieur pour chaque bras), wr poignet droit (+PI/2 : arme pointée devant),
## up = 1 : l'arme reste droite quel que soit le bras (on la porte), 0 : elle suit bras et poignet
## (on la manie), lean penché (positif = en avant), sit assis (1 : tabouret, 1,6 : par terre),
## yaw regard (rotation du corps), hop petit saut.
## Planche de contrôle : `--shot=img.png --nohud --gestes` (une pose par héros, voir `NAMES`).

const K := ["rx", "rz", "lx", "lz", "wr", "up", "lean", "sit", "yaw", "hop"]
## main dans le repère du corps (bout du bras au repos)
const HAND_R := Vector3(0.38, 0.52, 0.06)
const HAND_L := Vector3(-0.38, 0.52, 0.06)
## poses de la planche : [nom, classe, arme]
const NAMES := [["marche", "guerrier", "epee"], ["file", "apprenti", ""], ["agace", "ranger", "arc"], ["barde", "apprenti", ""],
	["terrasse", "magicien", "baton"], ["gorgee", "apprenti", ""], ["trinque", "clerc", "noueux"], ["parle", "apprenti", ""],
	["hesite", "apprenti", ""], ["attend", "guerrier", "hache"], ["joie", "guerrier", "epee"], ["triste", "apprenti", ""],
	["garde", "guerrier", "epee"], ["coup", "guerrier", "masse"], ["tir", "ranger", "arc"], ["sort", "magicien", "baton"],
	["frappe", "clerc", "noueux"], ["boxe", "apprenti", ""], ["poing", "apprenti", ""], ["assomme", "apprenti", ""],
	["honte", "apprenti", ""], ["ivre", "apprenti", ""], ["blesse", "ranger", "arc"], ["cheval", "guerrier", "lance"],
	["lac", "apprenti", ""], ["pre", "apprenti", ""], ["sieste", "apprenti", ""], ["ricochet", "apprenti", ""],
	["montre", "ranger", "arc"], ["papillon", "apprenti", ""], ["garde", "paladin", "benie"], ["coup", "paladin", "benie"],
	["garde", "arbaletrier", "arbalete"], ["tir", "arbaletrier", "arbalete"], ["marche", "paladin", "benie"], ["marche", "arbaletrier", "arbalete"],
	["garde", "lamesort", "runique"], ["garde", "druide", "ronces"], ["garde", "traqueur", "pieux"], ["garde", "necro", "lanterne"],
	["coup", "lamesort", "runique"], ["sort", "druide", "ronces"], ["coup", "traqueur", "pieux"], ["sort", "necro", "lanterne"],
	["garde", "lamesort", "w_mithril"], ["garde", "arbaletrier", "w_repet"], ["garde", "druide", "w_corail"], ["garde", "traqueur", "w_spectre"],
	["garde", "paladin", "w_jugement"], ["garde", "necro", "w_astral"],
	# coups des schémas d'attaque (Attaque.COUPS), pages 6 à 8
	["estoc", "guerrier", "lance"], ["revers", "guerrier", "epee"], ["fendre", "guerrier", "hache"], ["pique", "apprenti", ""],
	["volee", "ranger", "arc"], ["carreau", "arbaletrier", "arbalete"],
	["recharge", "arbaletrier", "arbalete"], ["boule", "magicien", "baton"], ["chatiment", "clerc", "noueux"], ["benir", "clerc", "noueux"],
	["jugement", "paladin", "benie"], ["croissant", "lamesort", "runique"], ["ronces", "druide", "ronces"], ["pieu", "traqueur", "pieux"],
	["ame", "necro", "lanterne"], ["drain", "necro", "lanterne"]]

var a
var c: Dictionary
var b: Node3D
## poignets : ce qu'on tient
var hr: Node3D
var hl: Node3D
## contenants (arme, bouclier) : masqués avec l'équipement
var gear_r: Node3D
var gear_l: Node3D
var mug: Node3D
var stars: Node3D = null
var cur := {}
var ph := 0.0
var foot_y := 0.0
## geste bref : nom, durée totale, temps écoulé
var g_name := ""
var g_dur := 0.0
var g_t := 0.0
var punch_left := false
## humeur passagère après une réplique : "win" (joie), "sad" (abattu)
var feel := ""
var feel_t := 0.0
## planche : pose imposée (nom de NAMES)
var force := ""
## hauteur et roulis du corps calculés par Chars.walk_anim pour cette image (`pre`), posés par _apply
var by := 0.0
var bz := 0.0
var pre := false
var b0 := Vector3.ZERO

func _init(adv) -> void:
	a = adv
	c = adv.c
	b = c.b
	b0 = b.position
	ph = randf() * TAU
	foot_y = (c.lf as Node3D).position.y
	Chars.rig_arms(c)
	hr = _wrist(c.ra, HAND_R)
	hl = _wrist(c.la, HAND_L)
	gear_r = Node3D.new()
	hr.add_child(gear_r)
	gear_l = Node3D.new()
	hl.add_child(gear_l)
	for k in K:
		cur[k] = 0.0
	cur.up = 1.0

## Poignet posé à la main, sous le pivot d'épaule : ses enfants se placent en coordonnées du corps
## décalées de la main (hold) et suivent bras et poignet.
func _wrist(arm: Node3D, hand: Vector3) -> Node3D:
	var w := Node3D.new()
	w.position = hand - arm.position
	arm.add_child(w)
	return w

## Pose un objet (position donnée en coordonnées du corps) dans une main.
func hold(n: Node3D, left: bool, body_pos: Vector3) -> void:
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.position = body_pos - (HAND_L if left else HAND_R)
	(gear_l if left else gear_r).add_child(n)

## La fourche du débutant passe dans la main droite (sa visibilité reste gérée par l'aventurier).
func hold_fork(n: Node3D) -> void:
	var p := n.position
	n.get_parent().remove_child(n)
	n.position = p - HAND_R
	hr.add_child(n)

## ------------------------------------------------------------------ gestes brefs
func strike() -> void:
	if a.state == "brawl" or (a.wep == null and a.cls != "apprenti"):
		_start("punch", 0.32)
		punch_left = not punch_left
		return
	match _style():
		"wand": _start("cast", 0.45)
		"bow": _start("shoot", 0.5)
		"staff": _start("slam", 0.45)
		_: _start("slash", 0.38)

## Geste d'un coup des schémas d'attaque (Attaque.COUPS) : slash, back, heavy, thrust, shoot, volley,
## bolt, crank, cast, nova, smite, bless, judge, wave, roots, hurl, soul, drain.
func play(n: String, d: float) -> void:
	if n == "slash" and _style() == "staff":
		n = "slam"
	_start(n, d)

func flinch() -> void:
	if g_name == "" or g_name == "flinch":
		_start("flinch", 0.3)

func gesture(tag: String) -> void:
	match tag:
		"ricochet": _start("throw", 0.7)
		"poisson", "canard", "lapin": _start("point", 1.6)
		"papillon": _start("reach", 1.8)
		"zzz": _start("nap", 9.0)

func on_say(kind: String, dur: float) -> void:
	if kind == "win" or kind == "sad":
		feel = kind
		feel_t = minf(dur, 2.5)

func _start(n: String, d: float) -> void:
	g_name = n
	g_dur = d
	g_t = 0.0

func _style() -> String:
	if a.wep == null:
		return "fork"
	var wid: String = Chars.LEGEND_BASE.get(a.wep.id, a.wep.id)
	match wid:
		"baton": return "wand"
		"arc", "arbalete": return "bow"
		"noueux", "ronces", "lanterne": return "staff"
	return "blade"

## ------------------------------------------------------------------ boucle
func step(dt: float, t: float, moving: bool) -> void:
	if not a.g.visible:
		_hide_props()
		return
	feel_t -= dt
	if feel_t <= 0:
		feel = ""
	var p := _forced(t) if force != "" else _pose(t, moving)
	if g_name != "":
		g_t += dt
		if g_t >= g_dur:
			g_name = ""
		else:
			_gesture(p, g_t / g_dur, t)
	var k := 1.0 - exp(-dt * (22.0 if g_name != "" else 9.0))
	for key in K:
		cur[key] = lerpf(cur[key], p.get(key, 0.0), k)
	_apply(t, moving, p)

func _hide_props() -> void:
	if mug != null and mug.visible:
		mug.visible = false
	if stars != null and stars.visible:
		stars.visible = false

func _base() -> Dictionary:
	return {"rx": 0.0, "rz": 0.04, "lx": 0.0, "lz": 0.04, "wr": 0.0, "up": 1.0, "lean": 0.0, "sit": 0.0, "yaw": 0.0, "hop": 0.0, "dazed": false, "mug": false, "tap": false}

## Pose visée selon ce que fait le héros.
func _pose(t: float, moving: bool) -> Dictionary:
	var st: String = a.state
	var p := _base()
	match st:
		"dazed":
			_dazed(p, t)
			return p
		"brawl":
			_boxing(p, t, moving)
			return p
		"fight":
			_guard(p, t)
			return p
		"escort":
			# mené au cachot : mains devant, tête basse
			_shame(p, t)
			p.lean = 0.25
			return p
		"queue":
			var w: float = a.line_wait()
			if a.tb != null and w >= 0 and (G.city.bard_near(a.tb.door()) or Meteo.calm()):
				_sway(p, t)
			elif w > D.LINE_CALM:
				_annoyed(p, t)
			else:
				_cross(p, t)
			p.tap = true
			return p
		"inside":
			if a.outing == "pre":
				_sit_grass(p, t)
				if a.scene != null:
					_talk(p, t)
				return p
			if a.scene != null:
				_talk(p, t)
				return p
			if a.outing == "lac":
				_lake(p, t)
				return p
			if a.tb == null:
				# devant une porte pleine : bras croisés, on piétine
				_cross(p, t)
				p.tap = true
				return p
			if a.tb.id == "taverne" and a.seat >= 0:
				_terrace(p, t)
				return p
			if a.tb.id == "camp" and a.seat >= 0:
				_guard(p, t)
				return p
		"idle":
			if a.hold and a.tb != null and a.tb.id == "taverne" and a.seat >= 0:
				_terrace(p, t)
				return p
	if a.riding():
		_reins(p)
		return p
	if a.naked:
		_shame(p, t)
		return p
	if feel == "win":
		_cheer(p, t, moving)
		return p
	if moving:
		if a.drunk():
			_reel(p, t)
		elif feel == "sad" or (a.action == "leave" and a.sat < 30):
			_walk(p, t, 0.15)
			p.lean = 0.22
		elif a.injured:
			_walk(p, t, 0.2)
			_hurt(p)
		elif a.comp:
			# une gemme du donjon dans la poche : on se pavane
			_walk(p, t, 0.6)
			p.lean = -0.08
		else:
			_walk(p, t, 0.45)
		return p
	# à l'arrêt
	if feel == "sad":
		p.lean = 0.28
	elif a.drunk():
		_tipsy(p, t)
	elif a.injured:
		_hurt(p)
	elif st == "idle" and a.party == null:
		_scratch(p, t)
	elif st == "idle":
		_hips(p, t)
	return p

## Planche de contrôle : la pose `force`, gestes brefs figés à mi-course.
func _forced(t: float) -> Dictionary:
	var p := _base()
	var gs := {"coup": "slash", "tir": "shoot", "sort": "cast", "frappe": "slam", "poing": "punch",
		"sieste": "nap", "ricochet": "throw", "montre": "point", "papillon": "reach",
		"estoc": "thrust", "pique": "thrust", "revers": "back", "fendre": "heavy", "volee": "volley", "carreau": "bolt",
		"recharge": "crank", "boule": "nova", "chatiment": "smite", "benir": "bless", "jugement": "judge",
		"croissant": "wave", "ronces": "roots", "pieu": "hurl", "ame": "soul", "drain": "drain"}
	if gs.has(force):
		g_name = gs[force]
		g_dur = 1.0
		g_t = 0.35 if force == "tir" else 0.5
	match force:
		"marche":
			_walk(p, t, 0.45)
		"file":
			_cross(p, t)
			p.tap = true
		"agace":
			_annoyed(p, t)
			p.tap = true
		"barde":
			_sway(p, t)
		"terrasse":
			_terrace(p, t, 0.4)
		"gorgee":
			_terrace(p, t, 0.09)
		"trinque":
			_terrace(p, t, 0.64)
		"parle":
			a.bt = 1.0
			_talk(p, t)
		"hesite":
			_scratch(p, t)
		"attend":
			_hips(p, t)
		"joie":
			_cheer(p, t, false)
		"triste":
			p.lean = 0.28
		"garde", "coup", "tir", "sort", "frappe", "estoc", "pique", "revers", "fendre", "volee", "carreau", "recharge", "boule", \
				"chatiment", "benir", "jugement", "croissant", "ronces", "pieu", "ame", "drain":
			_guard(p, t)
		"boxe", "poing":
			_boxing(p, t, false)
		"assomme":
			_dazed(p, t)
		"honte":
			_shame(p, t)
		"ivre":
			_reel(p, t)
		"blesse":
			_walk(p, t, 0.2)
			_hurt(p)
		"cheval":
			_reins(p)
		"lac":
			_lake(p, t)
		"pre", "sieste":
			_sit_grass(p, t)
	return p

## ------------------------------------------------------------------ poses
func _walk(p: Dictionary, t: float, amp: float) -> void:
	var sw := sin(t * 10)
	var armed: bool = a.wep != null or a.cls == "apprenti"
	p.rx = -sw * amp * (0.35 if armed else 1.0)
	p.lx = sw * amp

func _reel(p: Dictionary, t: float) -> void:
	# moulinets d'ivrogne
	p.rx = -0.6 + sin(t * 3.3) * 0.6
	p.rz = 0.55 + sin(t * 2.1) * 0.3
	p.lx = -0.4 + sin(t * 2.7 + 1) * 0.6
	p.lz = 0.55 + sin(t * 2.5 + 2) * 0.3

func _tipsy(p: Dictionary, t: float) -> void:
	p.rx = -0.3 + sin(t * 1.7) * 0.3
	p.rz = 0.3
	p.lz = 0.3 + sin(t * 2.3) * 0.2

## La main gauche sur le flanc, un peu voûté.
func _hurt(p: Dictionary) -> void:
	p.lx = -0.5
	p.lz = -0.35
	p.lean = 0.15

## On cache ce qu'on peut, dos rond, regards inquiets.
func _shame(p: Dictionary, t: float) -> void:
	p.rx = -0.55
	p.rz = -0.5
	p.lx = -0.55
	p.lz = -0.5
	p.lean = 0.22
	p.yaw = sin(t * 3.1 + ph) * 0.15

func _cheer(p: Dictionary, t: float, moving: bool) -> void:
	p.rx = -2.75 + sin(t * 9) * 0.2
	p.rz = 0.25
	p.lx = -2.75 - sin(t * 9) * 0.2
	p.lz = 0.25
	if not moving:
		p.hop = absf(sin(t * 8)) * 0.14

func _reins(p: Dictionary) -> void:
	p.rx = -0.85
	p.rz = -0.2
	p.lx = -0.85
	p.lz = -0.2

## Hésite : on se gratte la tête, on regarde autour.
func _scratch(p: Dictionary, t: float) -> void:
	p.lx = -2.55 + sin(t * 9) * 0.08
	p.lz = -0.35
	p.yaw = sin(t * 0.9 + ph) * 0.45

## Attend sa compagnie : poings sur les hanches, coups d'œil.
func _hips(p: Dictionary, t: float) -> void:
	p.rx = 0.25
	p.rz = 0.45
	p.lx = 0.25
	p.lz = 0.45
	p.yaw = sin(t * 0.7 + ph) * 0.35

func _cross(p: Dictionary, t: float) -> void:
	p.rx = -0.95
	p.rz = -0.62
	p.lx = -0.9
	p.lz = -0.62
	p.yaw = sin(t * 0.8 + ph) * 0.25

## File agacée : on brandit le poing.
func _annoyed(p: Dictionary, t: float) -> void:
	p.lx = -2.35 + sin(t * 14) * 0.3
	p.lz = 0.15
	p.rz = 0.3
	p.lean = 0.12
	p.hop = absf(sin(t * 7)) * 0.05

## File bercée par le barde : on se dandine.
func _sway(p: Dictionary, t: float) -> void:
	p.rx = -0.2 + sin(t * 4 + ph) * 0.25
	p.lx = -0.2 - sin(t * 4 + ph) * 0.25
	p.yaw = sin(t * 2 + ph) * 0.2
	p.hop = absf(sin(t * 4 + ph)) * 0.04

## Arme en garde (défense de la ville, camp d'entraînement).
func _guard(p: Dictionary, t: float) -> void:
	p.lean = 0.1
	p.up = 0.0
	match _style():
		"wand":
			p.rx = -1.3
			p.wr = 1.3
			p.lx = -0.6
		"bow":
			p.rx = -1.5
			p.rz = -0.15
			p.lx = -1.35
			p.lz = -0.35
		"staff":
			p.rx = -0.9
			p.wr = 0.3
			p.lx = -0.9
			p.lz = -0.4
		_:
			p.rx = -0.85
			p.wr = 1.25
			p.lx = -0.7 if a.shield != null else -0.3
			p.lz = -0.15
	p.hop = absf(sin(t * 5 + ph)) * 0.03

## Garde de boxeur, on sautille.
func _boxing(p: Dictionary, t: float, moving: bool) -> void:
	p.rx = -1.15
	p.rz = -0.3
	p.lx = -1.25
	p.lz = -0.3
	p.lean = 0.12
	p.hop = absf(sin(t * 7 + ph)) * 0.06
	if moving:
		p.rx += sin(t * 10) * 0.2
		p.lx -= sin(t * 10) * 0.2

## Étendu sur le dos, bras en croix, étoiles au-dessus de la tête.
func _dazed(p: Dictionary, t: float) -> void:
	p.dazed = true
	p.lean = -1.35
	p.rz = 1.1 + sin(t * 3) * 0.1
	p.lz = 1.1 - sin(t * 3) * 0.1

## Mains dans le dos, on contemple l'eau.
func _lake(p: Dictionary, t: float) -> void:
	p.rx = 0.45
	p.rz = -0.25
	p.lx = 0.45
	p.lz = -0.25
	p.yaw = sin(t * 0.6 + ph) * 0.3

## Assis dans l'herbe, adossé sur les bras.
func _sit_grass(p: Dictionary, t: float) -> void:
	p.sit = 1.6
	p.lean = -0.25
	p.rx = 0.7
	p.rz = 0.2
	p.lx = 0.7
	p.lz = 0.2
	p.yaw = sin(t * 0.5 + ph) * 0.2

## Saynète : on gesticule en parlant, on hoche la tête en écoutant.
func _talk(p: Dictionary, t: float) -> void:
	if a.bt > 0:
		p.rx = -1.1 + sin(t * 5 + ph) * 0.45
		p.rz = 0.35 + sin(t * 3.3) * 0.15
		p.lx = -0.5 + sin(t * 4.1 + 1) * 0.3
		p.lz = 0.25
		p.lean = maxf(p.lean, 0.05)
	else:
		p.lean += 0.06 + maxf(0, sin(t * 3 + ph)) * 0.1

## Terrasse de la taverne : assis, chope en main gauche, petites gorgées, on trinque.
## cyc : moment du cycle imposé (planche), -1 : selon l'horloge.
func _terrace(p: Dictionary, t: float, cyc: float = -1.0) -> void:
	var ss: Array = a.tb.g.get_meta("seats", []) if a.tb != null else []
	p.sit = 1.0 if force != "" or a.seat < ss.size() else 0.0
	p.mug = true
	p.rx = -1.05
	p.rz = -0.15
	p.lx = -1.1
	p.lz = -0.1
	if a.scene != null:
		_talk(p, t)
		p.lx = -1.1
		p.lz = -0.1
		return
	if cyc < 0:
		cyc = fmod(t * 0.28 + ph, 1.0)
	if cyc < 0.18:
		# gorgée : chope à la bouche, tête en arrière
		var k := sin(cyc / 0.18 * PI)
		p.lx = lerpf(-1.1, -2.45, k)
		p.lz = lerpf(-0.1, -0.55, k)
		p.lean = -0.18 * k
	elif cyc > 0.6 and cyc < 0.68:
		# santé !
		var k2 := sin((cyc - 0.6) / 0.08 * PI)
		p.lx = lerpf(-1.1, -2.0, k2)
		p.lz = lerpf(-0.1, -0.35, k2)

## ------------------------------------------------------------------ gestes brefs (k : 0 → 1)
func _gesture(p: Dictionary, k: float, t: float) -> void:
	if g_name != "flinch":
		p.up = 0.0
	match g_name:
		"slash":
			# armer au-dessus de l'épaule, puis abattre
			var e := _hit_curve(k)
			p.rx = lerpf(-2.7, -0.45, e)
			p.rz = 0.1
			p.wr = 1.6
			p.lean = lerpf(-0.12, 0.35, e)
		"slam":
			var e := _hit_curve(k)
			p.rx = lerpf(-2.9, -1.0, e)
			p.lx = lerpf(-2.9, -1.0, e)
			p.rz = -0.2
			p.lz = -0.2
			p.wr = 0.2
			p.lean = lerpf(-0.15, 0.3, e)
		"cast":
			# baguette brandie, l'autre main en avant
			var e := _hit_curve(k)
			p.rx = lerpf(-2.4, -1.5, e)
			p.wr = 1.4
			p.lx = lerpf(-0.3, -1.6, e)
			p.lz = 0.2
			p.lean = 0.15 * e
		"shoot":
			# arc tendu devant, la main gauche tire la corde puis lâche
			p.rx = -1.55
			p.rz = -0.12
			p.wr = 0.0
			p.lx = -1.45
			p.lz = lerpf(-0.45, 0.05, minf(1.0, k * 1.6)) if k < 0.7 else 0.4
			p.lean = 0.05
		"thrust":
			# estoc : épaule effacée, puis le bras part droit devant
			var e := _hit_curve(k)
			p.rx = lerpf(-0.7, -1.5, e)
			p.rz = 0.05
			p.wr = 1.55
			p.lx = -0.5
			p.yaw = lerpf(0.4, -0.15, e)
			p.lean = lerpf(-0.1, 0.4, e)
		"back":
			# revers : l'arme part de l'épaule opposée et balaie à l'horizontale
			var e := _hit_curve(k)
			p.rx = -1.4
			p.rz = lerpf(-0.9, 0.9, e)
			p.wr = 1.5
			p.lx = -0.4
			p.yaw = lerpf(0.6, -0.5, e)
			p.lean = 0.15
		"heavy":
			# coup fendant : à deux mains au-dessus de la tête, petit saut, on abat tout
			var e := _hit_curve(k)
			p.rx = lerpf(-3.0, -0.7, e)
			p.lx = lerpf(-3.0, -0.7, e)
			p.rz = -0.25
			p.lz = -0.25
			p.wr = lerpf(0.5, 1.5, e)
			p.lean = lerpf(-0.25, 0.5, e)
			p.hop = sin(minf(1.0, k / 0.55) * PI) * 0.28
		"wave":
			# croissant : grand moulinet, tout le corps tourne
			var e := _hit_curve(k)
			p.rx = -1.5
			p.rz = lerpf(-1.0, 1.1, e)
			p.wr = 1.55
			p.lx = lerpf(-0.3, -1.0, e)
			p.lz = lerpf(0.1, 0.8, e)
			p.yaw = lerpf(1.2, -1.0, e)
			p.lean = 0.2
			p.hop = sin(k * PI) * 0.08
		"volley":
			# volée : arc pointé vers le ciel
			p.rx = -2.3
			p.rz = -0.12
			p.wr = 0.0
			p.lx = -2.15
			p.lz = lerpf(-0.45, 0.05, minf(1.0, k * 1.6)) if k < 0.7 else 0.4
			p.lean = -0.28
		"bolt":
			# arbalète épaulée, recul au départ du carreau
			var rc := sin(clampf((k - 0.25) / 0.75, 0.0, 1.0) * PI)
			p.rx = -1.5 - rc * 0.3
			p.rz = -0.2
			p.wr = 0.0
			p.lx = -1.4 - rc * 0.2
			p.lz = -0.35
			p.lean = 0.08 - rc * 0.25
		"crank":
			# recharge : arbalète baissée, la main gauche mouline
			p.rx = -0.75
			p.rz = -0.1
			p.wr = 0.55
			p.lx = -0.95 + sin(t * 18) * 0.28
			p.lz = -0.3 + cos(t * 18) * 0.16
			p.lean = 0.32
		"nova":
			# gros sort : les deux bras amassent au-dessus de la tête, puis lancent
			var e := _hit_curve(k)
			p.rx = lerpf(-2.9, -1.5, e)
			p.lx = lerpf(-2.9, -1.5, e)
			p.rz = lerpf(0.5, 0.0, e)
			p.lz = lerpf(0.5, 0.0, e)
			p.wr = 1.4
			p.lean = lerpf(-0.22, 0.32, e)
			p.hop = sin(minf(1.0, k / 0.5) * PI) * 0.12
		"smite":
			# châtiment : bâton dressé vers le ciel, l'autre main désigne le coupable
			var u := minf(1.0, k / 0.4)
			p.rx = lerpf(-1.2, -2.9, u)
			p.rz = 0.1
			p.wr = 0.0
			p.lx = lerpf(-0.4, -1.55, _hit_curve(k))
			p.lean = -0.1
		"bless":
			# bénédiction : bras grands ouverts, bâton droit
			var e := sin(k * PI)
			p.up = 1.0
			p.rx = -1.0
			p.rz = 0.2 + 0.75 * e
			p.lx = -1.0
			p.lz = 0.2 + 0.75 * e
			p.lean = -0.18 * e
			p.hop = e * 0.08
		"judge":
			# jugement : l'arme levée à deux mains s'abat au sol, genou fléchi
			var e := _hit_curve(k)
			p.rx = lerpf(-2.9, -0.9, e)
			p.lx = lerpf(-2.9, -0.9, e)
			p.rz = -0.22
			p.lz = -0.22
			p.wr = lerpf(0.0, 0.9, e)
			p.lean = lerpf(-0.2, 0.4, e)
			p.sit = 0.5 * e
			p.hop = sin(minf(1.0, k / 0.5) * PI) * 0.2
		"roots":
			# ronces : le bâton frappe la terre, on s'accroupit
			var e := _hit_curve(k)
			p.rx = lerpf(-2.2, -0.8, e)
			p.lx = lerpf(-2.2, -0.8, e)
			p.rz = -0.2
			p.lz = -0.2
			p.wr = 0.1
			p.lean = 0.32 * e
			p.sit = 0.55 * e
		"hurl":
			# pieu : armé derrière l'épaule, lancé par-dessus
			var e := _hit_curve(k)
			p.rx = lerpf(-3.0, -1.3, e)
			p.rz = 0.15
			p.wr = lerpf(2.3, 1.2, e)
			p.lx = lerpf(-1.4, -0.4, e)
			p.yaw = lerpf(0.5, -0.3, e)
			p.lean = lerpf(-0.25, 0.38, e)
		"soul":
			# âme : lanterne tendue haut qui se balance, l'autre main pousse l'âme
			var e := _hit_curve(k)
			p.up = 1.0
			p.rx = -2.0 + sin(t * 8) * 0.12
			p.rz = 0.1
			p.lx = lerpf(-0.3, -1.6, e)
			p.lz = 0.25
			p.lean = 0.1 * e
		"drain":
			# drain : bras tendus vers la cible, on tire la vie à soi
			p.up = 1.0
			p.rx = lerpf(-1.65, -1.1, k)
			p.lx = lerpf(-1.65, -1.1, k)
			p.rz = 0.15 + sin(t * 14) * 0.05
			p.lz = 0.15 - sin(t * 14) * 0.05
			p.lean = lerpf(0.28, -0.22, k)
		"punch":
			var e := sin(k * PI)
			if punch_left:
				p.lx = lerpf(-1.25, -1.6, e)
				p.lz = lerpf(-0.3, -0.05, e)
			else:
				p.rx = lerpf(-1.15, -1.6, e)
				p.rz = lerpf(-0.3, -0.05, e)
			p.lean = 0.12 + 0.2 * e
			p.yaw = (0.35 if punch_left else -0.35) * e
		"flinch":
			p.lean = p.lean - 0.4 * sin(k * PI)
		"throw":
			# ricochet : lancer de côté, bas et vif
			var e := _hit_curve(k)
			p.rx = lerpf(0.6, -1.5, e)
			p.rz = lerpf(0.7, 0.1, e)
			p.wr = 0.0
			p.yaw = lerpf(-0.6, 0.4, e)
			p.lean = 0.2
			p.sit = 0.3
		"point":
			p.rx = -1.65
			p.rz = 0.05
			p.wr = 0.0
			p.lean = 0.1
		"reach":
			p.rx = -2.6 + sin(t * 6) * 0.15
			p.rz = 0.1
			p.wr = 0.0
			p.hop = absf(sin(t * 5)) * 0.08
		"nap":
			if force == "" and a.scene == null and k > 0.2:
				g_name = ""
				return
			p.sit = 1.6
			p.lean = -1.4
			p.rx = -2.9
			p.rz = -0.3
			p.lx = -2.9
			p.lz = -0.3

## Armer (40 % du geste), frapper vite, revenir.
func _hit_curve(k: float) -> float:
	if k < 0.4:
		return 0.0
	if k < 0.6:
		return (k - 0.4) / 0.2
	return 1.0 - (k - 0.6) / 0.4 * 0.4

## ------------------------------------------------------------------ application
func _apply(t: float, moving: bool, p: Dictionary) -> void:
	var ra: Node3D = c.ra
	var la: Node3D = c.la
	ra.rotation = Vector3(cur.rx, 0, cur.rz)
	la.rotation = Vector3(cur.lx, 0, -cur.lz)
	hr.rotation = Vector3(cur.wr - cur.rx * cur.up, 0, -cur.rz * cur.up)
	_mug(p.mug)
	_stars(p.dazed, t)
	var lf: Node3D = c.lf
	var rf: Node3D = c.rf
	# hauteur et roulis du corps : ceux de la marche (Chars.walk_anim), confiés ou lus sur le corps
	var py: float
	var rz: float
	if pre:
		py = by
		rz = bz
		pre = false
	else:
		py = b.position.y
		rz = b.rotation.z
	if p.dazed:
		_body(0.3, Vector3(cur.lean, 0, sin(t * 2.5) * 0.06))
		lf.position = Vector3(lf.position.x, foot_y, 0.04)
		rf.position = Vector3(rf.position.x, foot_y, 0.04)
		return
	if a.riding():
		_body(py, Vector3(cur.lean, cur.yaw, rz))
		return
	py += cur.hop
	var sit: float = cur.sit
	if sit > 0.01:
		# assis : le corps descend, les pieds restent au sol et passent devant
		var drop := 0.05 * minf(sit, 1.0) + 0.8 * maxf(0, sit - 1.0)
		py -= drop
		var fz := 0.04 + 0.18 * minf(sit, 1.0) + 0.5 * maxf(0, sit - 1.0)
		lf.position = Vector3(lf.position.x, foot_y + drop, fz)
		rf.position = Vector3(rf.position.x, foot_y + drop, fz)
		if cur.lean < -0.8:
			# allongé dans l'herbe
			py = 0.3
	else:
		var ty := foot_y
		if p.tap and not moving:
			# pied qui tape d'impatience
			ty = foot_y + maxf(0, sin(t * 9 + ph)) * 0.06
		if lf.position.y != foot_y:
			lf.position.y = foot_y
		if rf.position.y != ty:
			rf.position.y = ty
	_body(py, Vector3(cur.lean, cur.yaw, rz))

## Pose le corps en deux écritures (position, orientation) : chacune se propage à toutes ses pièces.
func _body(y: float, rot: Vector3) -> void:
	b.position = Vector3(b0.x, y, b0.z)
	b.rotation = rot

func _mug(on: bool) -> void:
	if on and mug == null:
		mug = Node3D.new()
		hl.add_child(mug)
		mug.position = Vector3(0, -0.02, 0.1)
		Gfx.part(mug, Gfx.cyl(0.1, 0.09, 0.22, 8), 0xc8903a, 0, 0, 0)
		Gfx.part(mug, Gfx.sph(0.1, 6), 0xfffbe8, 0, 0.12, 0, {"outline": false, "cast": false}).scale = Vector3(1, 0.5, 1)
		Gfx.part(mug, Gfx.box(0.04, 0.12, 0.08), 0x8a5a2a, -0.12, 0, 0, {"outline": false})
	if mug != null:
		mug.visible = on
		if on:
			# toujours droite, quelle que soit l'inclinaison du bras
			mug.rotation = Vector3(-cur.lx, 0, cur.lz)

## Étoiles qui tournent au-dessus d'un assommé.
func _stars(on: bool, t: float) -> void:
	if on and stars == null:
		stars = Node3D.new()
		a.g.add_child(stars)
		for i in 4:
			var s := Gfx.part(stars, Gfx.sph(0.09, 6), 0xffe14a, cos(i * TAU / 4) * 0.4, 0, sin(i * TAU / 4) * 0.4, {"outline": false, "cast": false, "em": 0xffc000, "emi": 1.0})
			s.scale = Vector3(1, 1, 0.5)
	if stars != null:
		stars.visible = on
		if on:
			stars.position = Vector3(0, 1.0, -1.0)
			stars.rotation.y = t * 4
