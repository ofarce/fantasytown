class_name Attaque
extends RefCounted
## Schémas d'attaque des héros : chaque classe a sa portée, sa cadence et un enchaînement de coups
## (`PROFILS`), chaque coup son geste (`HAnim.play`), son projectile ou son effet, ses dégâts et son
## élément (`COUPS`). Les tireurs et les lanceurs de sorts restent à distance et reculent si on les serre.
##
## Mode d'emploi (vagues, boss) :
##   - `Attaque.step(heros, cible, dt)` mène le combat pour cette image (approche, recul, cadence, coup) ;
##     rend vrai si le héros se déplace. C'est ce que fait l'état « fight » d'un héros.
##   - une cible est n'importe quel objet avec `g` (Node3D), `hp` et `hit(dégâts)`. Facultatif :
##     `hit_by(dégâts, heros, coup)` remplace `hit` (le dictionnaire du coup donne `id`, `elem`, `zone`…,
##     pour les faiblesses : feu contre le troll, sacré contre la vampire…), `snare(secondes)` (entrave),
##     `aim` (hauteur visée, 1 par défaut : un boss géant en donne une plus haute).
##   - les coups de zone touchent tout ce qui est dans `G.enemies` et dans `Attaque.extra`
##     (y ranger un boss ou ses sbires s'ils ne sont pas dans `G.enemies`).
##   - `Attaque.drill(heros, point)` : le même enchaînement, à blanc (camp d'entraînement).
## Planche animée : `--shot=img.png --nohud --seed=0 --attaques --cam=60,60,13 --shotat=24 --fixed-fps 30`
## (un héros de chaque classe devant un mannequin ; `--attaques=necro --cam=60,60,6` : une seule classe, de près).

## portée (`reach`), distance sous laquelle on recule (`near`, 0 : jamais), cadence en secondes (`cd`),
## enchaînement (`seq`, repris en boucle)
const PROFILS := {
	"apprenti": {"reach": 1.3, "near": 0.0, "cd": 1.1, "seq": ["pique"]},
	"guerrier": {"reach": 1.3, "near": 0.0, "cd": 1.0, "seq": ["taille", "revers", "fendre"]},
	"ranger": {"reach": 7.0, "near": 2.6, "cd": 1.1, "seq": ["fleche", "fleche", "fleche", "volee"]},
	"arbaletrier": {"reach": 9.0, "near": 2.6, "cd": 2.0, "seq": ["carreau"]},
	"magicien": {"reach": 6.0, "near": 2.6, "cd": 1.3, "seq": ["trait", "trait", "boule"]},
	"clerc": {"reach": 4.0, "near": 0.0, "cd": 1.3, "seq": ["chatiment", "chatiment", "benir"]},
	"paladin": {"reach": 1.4, "near": 0.0, "cd": 1.1, "seq": ["marteau", "marteau", "jugement"]},
	"lamesort": {"reach": 1.4, "near": 0.0, "cd": 0.95, "seq": ["taille", "revers", "croissant"]},
	"druide": {"reach": 5.5, "near": 2.2, "cd": 1.4, "seq": ["ronces", "ronces", "racines"]},
	"traqueur": {"reach": 5.0, "near": 1.8, "cd": 1.2, "seq": ["pieu", "pieu", "clou"]},
	"necro": {"reach": 6.0, "near": 2.6, "cd": 1.5, "seq": ["ame", "ame", "drain"]},
}

## n : nom ; geste, dur : geste de HAnim et sa durée ; at : part du geste avant le départ du coup ;
## k : dégâts × ceux du héros ; kind : melee, proj (projectile), ligne (traverse), ciel, sol, soi, soin, drain ;
## elem : fer, perce, feu, arcane, sacre, nature, ombre ; zone : rayon des dégâts autour de l'impact (× `ZONE_K`) ;
## snare : entrave en secondes ; lock : temps sans bouger (recharge) ; cri : annoncé au-dessus du héros
const COUPS := {
	"pique": {"n": "Coup de fourche", "geste": "thrust", "dur": 0.45, "k": 1.0, "kind": "melee", "elem": "fer"},
	"taille": {"n": "Taille", "geste": "slash", "dur": 0.38, "k": 1.0, "kind": "melee", "elem": "fer"},
	"revers": {"n": "Revers", "geste": "back", "dur": 0.38, "k": 1.0, "kind": "melee", "elem": "fer"},
	"fendre": {"n": "Coup fendant", "geste": "heavy", "dur": 0.65, "k": 1.7, "kind": "melee", "elem": "fer", "lourd": true, "cri": true},
	"fleche": {"n": "Flèche", "geste": "shoot", "dur": 0.5, "at": 0.7, "k": 1.0, "kind": "proj", "proj": "fleche", "spd": 22.0, "arc": 0.05, "elem": "perce"},
	"volee": {"n": "Volée", "geste": "volley", "dur": 0.7, "at": 0.7, "k": 0.7, "kind": "proj", "proj": "fleche", "spd": 13.0, "arc": 0.4, "elem": "perce", "multi": 3, "cri": true},
	"carreau": {"n": "Carreau perforant", "geste": "bolt", "dur": 0.4, "at": 0.25, "k": 2.2, "kind": "ligne", "proj": "carreau", "spd": 34.0, "len": 4.0, "elem": "perce", "lock": 1.5, "reload": true},
	"trait": {"n": "Trait arcanique", "geste": "cast", "dur": 0.45, "k": 1.0, "kind": "proj", "proj": "orbe", "spd": 15.0, "arc": 0.0, "elem": "arcane", "col": 0xb070ff},
	"boule": {"n": "Boule de feu", "geste": "nova", "dur": 0.75, "k": 1.4, "kind": "proj", "proj": "feu", "spd": 11.0, "arc": 0.12, "elem": "feu", "zone": 2.2, "col": 0xff8a30, "cri": true},
	"chatiment": {"n": "Châtiment", "geste": "smite", "dur": 0.55, "k": 1.0, "kind": "ciel", "elem": "sacre", "col": 0xffe890},
	"benir": {"n": "Bénédiction", "geste": "bless", "dur": 0.7, "at": 0.4, "k": 1.5, "kind": "soin", "elem": "sacre", "col": 0xffe890, "or": "chatiment", "cri": true},
	"marteau": {"n": "Coup béni", "geste": "slash", "dur": 0.42, "k": 1.1, "kind": "melee", "elem": "sacre"},
	"jugement": {"n": "Jugement", "geste": "judge", "dur": 0.7, "k": 1.2, "kind": "soi", "elem": "sacre", "zone": 2.6, "heal": 0.15, "col": 0xffd860, "cri": true},
	"croissant": {"n": "Croissant runique", "geste": "wave", "dur": 0.5, "k": 1.2, "kind": "ligne", "proj": "croissant", "spd": 16.0, "len": 5.0, "elem": "arcane", "col": 0x5a9aff, "cri": true},
	"ronces": {"n": "Ronces", "geste": "roots", "dur": 0.55, "k": 1.0, "kind": "sol", "elem": "nature", "snare": 1.5, "col": 0x5a8a2a},
	"racines": {"n": "Étreinte des racines", "geste": "roots", "dur": 0.8, "k": 0.8, "kind": "sol", "elem": "nature", "zone": 2.6, "snare": 3.0, "col": 0x5a8a2a, "cri": true},
	"pieu": {"n": "Pieu lancé", "geste": "hurl", "dur": 0.5, "k": 1.2, "kind": "proj", "proj": "pieu", "spd": 17.0, "arc": 0.1, "elem": "perce"},
	"clou": {"n": "Cloué au sol", "geste": "hurl", "dur": 0.65, "k": 1.5, "kind": "proj", "proj": "pieu", "spd": 20.0, "arc": 0.3, "elem": "sacre", "snare": 2.5, "cri": true},
	"ame": {"n": "Âme errante", "geste": "soul", "dur": 0.55, "k": 1.0, "kind": "proj", "proj": "ame", "spd": 9.0, "arc": 0.1, "elem": "ombre", "col": 0x7af0a0},
	"drain": {"n": "Drain de vie", "geste": "drain", "dur": 0.9, "at": 0.3, "k": 1.0, "kind": "drain", "elem": "ombre", "heal": 0.5, "col": 0x7af0a0, "cri": true},
}
## part des dégâts pour ce qui est pris dans une zone ou traversé, à côté de la cible
const ZONE_K := 0.6
## portée de la bénédiction
const HEAL_R := 7.0

## cibles en plus de `G.enemies` pour les coups de zone (boss, sbires)
static var extra: Array = []

static func profil(a) -> Dictionary:
	return PROFILS.get(a.cls, PROFILS.apprenti)

## Portée du héros (pour qui veut le placer avant le combat).
static func reach(a) -> float:
	return profil(a).reach

static func ranged(a) -> bool:
	return profil(a).reach > 2.0

static func alive(f) -> bool:
	return f != null and f.hp > 0 and is_instance_valid(f.g)

## Distance de `p` au bord de `f` (un boss a un rayon de corps `body` : on le frappe depuis son bord).
static func gap(f, p: Vector3) -> float:
	return U.fdist(f.g.position, p) - (f.body if "body" in f else 0.0)

static func foes() -> Array:
	return G.enemies + extra if extra.size() else G.enemies

## Combat d'un héros contre `foe` pour cette image ; vrai s'il se déplace.
static func step(a, foe, dt: float) -> bool:
	var pr := profil(a)
	var me: Vector3 = a.g.position
	var fp: Vector3 = foe.g.position
	a.atk_t -= dt
	if a.atk_t > 0:
		# geste en cours (ou recharge) : on ne bouge pas, on suit la cible des yeux
		U.face(a.g, fp)
		return false
	var d := gap(foe, me)
	if d > pr.reach:
		Nav.move_to(a.g, fp, a.speed * 1.2, dt, true)
		return true
	a.cd -= dt
	if pr.near > 0 and d < pr.near and a.cd > 0.3:
		# serré de trop près : on prend du champ
		var away: Vector3 = (me - fp) * Vector3(1, 0, 1)
		if away.length() > 0.05:
			Nav.move_to(a.g, me + away.normalized() * 2.0, a.speed, dt, true)
			return true
	U.face(a.g, fp)
	if a.cd <= 0:
		_launch(a, foe, pr, false)
	return false

## Camp d'entraînement : le coup suivant de l'enchaînement, à blanc, vers `to` (point d'impact).
static func drill(a, to) -> void:
	var pr := profil(a)
	if to == null or not a.g.visible:
		a.anim.strike()
		Fx.sfx("swing", a.g.position)
		return
	_launch(a, Dummy.new(to), pr, true)

static func _launch(a, foe, pr: Dictionary, dry: bool) -> void:
	var seq: Array = pr.seq
	var id: String = seq[a.atk_i % seq.size()]
	a.atk_i += 1
	if id == "taille" and a.wep != null and a.wep.id == "lance":
		id = "pique"
	var m: Dictionary = COUPS[id]
	if m.kind == "soin" and (dry or _hurt_ally(a) == null):
		id = m["or"]
		m = COUPS[id]
	a.cd = pr.cd
	a.atk_t = m.get("lock", m.dur)
	a.anim.play(m.geste, m.dur)
	var seen: bool = a.g.visible and a.on_screen
	if m.get("reload", false) and seen:
		G.later(m.dur, func():
			if G.is_adv(a) and is_instance_valid(a.g):
				a.anim.play("crank", m.lock - m.dur))
	if m.get("cri", false) and seen and not dry:
		Lbl.float_text(a.g.position + Vector3(0, 2.3, 0), m.n + " !", "w")
	G.later(m.dur * m.get("at", 0.5), func(): _release(a, foe, id, dry))

## Le coup part (fin de l'élan) : projectile ou effet, puis l'impact.
static func _release(a, foe, id: String, dry: bool) -> void:
	if not is_instance_valid(a.g) or a.injured or not alive(foe):
		return
	if not dry and (not G.is_adv(a) or a.state != "fight"):
		return
	var m: Dictionary = COUPS[id]
	var seen: bool = a.g.visible and a.on_screen
	var to := _aim(foe, a.g.position)
	var fwd: Vector3 = (to - a.g.position) * Vector3(1, 0, 1)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0, 0, 1)
	var from: Vector3 = a.g.position + Vector3(0, 1.2, 0) + fwd * 0.45
	match m.kind:
		"melee":
			_impact(a, foe, m, dry, seen)
		"proj":
			var ts := [foe]
			if m.has("multi") and not dry:
				for f in foes():
					if ts.size() < m.multi and f != foe and alive(f) and gap(f, foe.g.position) < 5.0:
						ts.append(f)
			if seen:
				Fx.sfx("zap" if m.has("col") else "arrow", from)
			for i in maxi(ts.size(), m.get("multi", 1)):
				var f = ts[i % ts.size()]
				var off := Vector3(U.rnd(-0.3, 0.3), 0, U.rnd(-0.3, 0.3)) if i > 0 else Vector3.ZERO
				_shoot(m, from, f, off, seen, func(): _impact(a, f, m, dry, seen))
		"ligne":
			var end: Vector3 = to + fwd * m.len
			if seen:
				Fx.sfx("arrow" if id == "carreau" else "zap", from)
				var n := _proj(m)
				G.world.add_child(n)
				n.look_at_from_position(from, end, Vector3.UP)
				G.anim(from.distance_to(end) / m.spd, func(k: float): n.position = from.lerp(end, k), n.queue_free, n)
			G.later(from.distance_to(to) / m.spd, func():
				if alive(foe):
					_impact(a, foe, m, dry, seen)
				if dry:
					return
				for f in foes():
					if f != foe and alive(f) and _seg_dist(f.g.position, a.g.position, end) < 0.9 + (f.body if "body" in f else 0.0):
						_hurt(f, a.dmg() * m.k * ZONE_K, a, m))
		"ciel":
			if seen:
				_column(to, m.col)
				Fx.sfx("holy", to)
			G.later(0.18, func():
				if alive(foe):
					_impact(a, foe, m, dry, seen))
		"sol":
			var r: float = m.get("zone", 0.7)
			if seen:
				_thorns(foe.g.position, r, m.col)
				Fx.sfx("tap", to)
			G.later(0.15, func():
				if alive(foe):
					_impact(a, foe, m, dry, seen))
		"soi":
			if seen:
				Fx.ring(Vector3(a.g.position.x, a.g.position.y + 0.08, a.g.position.z), m.col)
				_column(a.g.position + Vector3(0, 1, 0), m.col, 1.6)
				Fx.sfx("holy", a.g.position)
				Fx.sfx("hit", a.g.position)
			if dry:
				return
			for f in foes():
				if alive(f) and gap(f, a.g.position) < m.zone:
					_hurt(f, a.dmg() * m.k, a, m)
			_heal(a, a.max_hp * m.heal, seen)
		"soin":
			var al = _hurt_ally(a)
			if al == null:
				return
			if seen:
				_column(al.g.position + Vector3(0, 1, 0), m.col, 0.8)
				Fx.ring(Vector3(al.g.position.x, al.g.position.y + 0.08, al.g.position.z), m.col)
				Fx.sfx("holy", al.g.position)
			_heal(al, a.dmg() * m.k, seen)
		"drain":
			if seen:
				_beam(a, foe, m.col, 0.5)
				Fx.sfx("zap", to)
			_impact(a, foe, m, dry, seen)
			if not dry:
				_heal(a, a.dmg() * m.k * m.heal, seen)

## Le coup arrive : dégâts, zone, entrave, éclats.
static func _impact(a, foe, m: Dictionary, dry: bool, seen: bool) -> void:
	if not alive(foe):
		return
	var to := _aim(foe, a.g.position)
	if seen:
		_hit_fx(m, to)
	if dry:
		return
	var d: float = a.dmg() * m.k
	var z: float = m.get("zone", 0.0)
	if z > 0:
		for f in foes():
			if f != foe and alive(f) and gap(f, foe.g.position) < z:
				_hurt(f, d * ZONE_K, a, m)
	_hurt(foe, d, a, m)

static func _hurt(f, d: float, a, m: Dictionary) -> void:
	if m.has("snare") and f.has_method("snare"):
		f.snare(m.snare)
	if f.has_method("hit_by"):
		f.hit_by(d, a, m)
	else:
		f.hit(d)

static func _heal(h, n: float, seen: bool) -> void:
	if h.hp >= h.max_hp:
		return
	var got: float = minf(n, h.max_hp - h.hp)
	h.hp += got
	if seen and got >= 1:
		Lbl.float_text(h.g.position + Vector3(0, 2.1, 0), "+%d" % roundi(got), "g")

## Héros blessé le plus mal en point à portée de bénédiction (le prêtre compris).
static func _hurt_ally(a):
	var best = null
	var bk := 0.85
	for h in G.advs:
		if h.injured or not h.g.visible or h.max_hp <= 0:
			continue
		var k: float = h.hp / h.max_hp
		if k < bk and U.fdist(h.g.position, a.g.position) < HEAL_R:
			bk = k
			best = h
	return best

## Point visé sur `f` ; vu de `from`, un gros corps (`body`) est touché sur son bord, pas en son centre.
static func _aim(f, from = null) -> Vector3:
	var p: Vector3 = f.g.position + Vector3(0, f.aim if "aim" in f else 1.0, 0)
	var r: float = f.body if "body" in f else 0.0
	if r > 0 and from != null:
		var v: Vector3 = (from - p) * Vector3(1, 0, 1)
		if v.length() > r:
			p += v.normalized() * r * 0.8
	return p

static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := (b - a) * Vector3(1, 0, 1)
	var ap := (p - a) * Vector3(1, 0, 1)
	var l := ab.length_squared()
	var k := clampf(ap.dot(ab) / l, 0.0, 1.0) if l > 0.001 else 0.0
	return (ap - ab * k).length()

## ------------------------------------------------------------------ projectiles et effets
static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	parent.add_child(m)
	return m

static func _glow(col: int, k := 2.2) -> StandardMaterial3D:
	var c := U.col(col)
	return Gfx.glow(Color(c.r * k, c.g * k, c.b * k))

## Modèle d'un projectile, pointe vers -z.
static func _proj(m: Dictionary) -> Node3D:
	var n := Node3D.new()
	match m.proj:
		"fleche":
			_mi(n, Gfx.box(0.05, 0.05, 0.7), Gfx.mat(0x8a5a2a, {"outline": false}))
			_mi(n, Gfx.box(0.07, 0.07, 0.1), Gfx.mat(0xc8c8d0, {"outline": false}), Vector3(0, 0, -0.32))
			_mi(n, Gfx.box(0.12, 0.02, 0.12), Gfx.mat(0xe8e0d0, {"outline": false}), Vector3(0, 0, 0.26))
		"carreau":
			_mi(n, Gfx.box(0.07, 0.07, 0.45), Gfx.mat(0x4a3a2a, {"outline": false}))
			_mi(n, Gfx.box(0.11, 0.11, 0.14), Gfx.mat(0xd8dce6, {"outline": false}), Vector3(0, 0, -0.26))
			_mi(n, Gfx.box(0.03, 0.03, 1.1), Gfx.flat_mat(Color(1, 1, 1), 0.35), Vector3(0, 0, 0.7))
		"pieu":
			var s := _mi(n, Gfx.cone(0.09, 0.9, 6), Gfx.mat(0x9a6a3a, {"outline": false}))
			s.rotation.x = -PI / 2
		"orbe":
			_mi(n, Gfx.sph(0.13, 8), _glow(m.col))
			_mi(n, Gfx.box(0.05, 0.05, 0.6), _glow(m.col, 1.4), Vector3(0, 0, 0.35))
		"feu":
			_mi(n, Gfx.sph(0.3, 10), _glow(m.col))
			_mi(n, Gfx.sph(0.2, 8), _glow(0xfff0a0, 2.6))
		"ame":
			_mi(n, Gfx.sph(0.18, 8), _glow(m.col, 1.8))
			_mi(n, Gfx.cone(0.14, 0.5, 6), _glow(m.col, 1.2), Vector3(0, 0, 0.3)).rotation.x = -PI / 2
		"croissant":
			for i in 5:
				var u := (i - 2) / 2.0
				_mi(n, Gfx.box(0.42, 0.07, 0.16), _glow(m.col), Vector3(u * 0.75, 0, u * u * 0.45)).rotation.y = -u * 0.55
	return n

## Projectile qui suit sa cible (il ne la manque pas), en cloche (`arc` × distance) ; `done` à l'arrivée.
static func _shoot(m: Dictionary, from: Vector3, foe, off: Vector3, seen: bool, done: Callable) -> void:
	var to0 := _aim(foe, from) + off
	var dur := maxf(0.08, from.distance_to(to0) / m.spd)
	if not seen:
		G.later(dur, done)
		return
	var n := _proj(m)
	G.world.add_child(n)
	n.position = from
	var st := {"to": to0, "p": from, "smoke": 0.0}
	var h: float = m.arc * from.distance_to(to0)
	var wob: float = 0.5 if m.proj == "ame" else 0.0
	G.anim(dur, func(k: float):
		if alive(foe):
			st.to = _aim(foe, from) + off
		var p: Vector3 = from.lerp(st.to, k) + Vector3(0, sin(k * PI) * h, 0)
		if wob > 0:
			p += Vector3(sin(k * 9.0), cos(k * 7.0) * 0.5, cos(k * 9.0)) * wob * sin(k * PI)
		if p.distance_to(st.p) > 0.001:
			n.look_at_from_position(st.p, p, Vector3.UP if absf((p - st.p).normalized().y) < 0.99 else Vector3.RIGHT)
		n.position = p
		st.p = p
		if m.proj == "feu" and k - st.smoke > 0.12:
			st.smoke = k
			Fx.smoke(p, 0x6a5a50, 0.35), func():
			n.queue_free()
			done.call(), n)

## Éclats à l'impact, selon l'élément du coup.
static func _hit_fx(m: Dictionary, to: Vector3) -> void:
	match m.elem:
		"fer":
			Fx.slash(to)
			for i in 3:
				Fx.spark(to + Vector3(U.rnd(-0.15, 0.15), U.rnd(-0.1, 0.2), U.rnd(-0.15, 0.15)))
			Fx.sfx("swing", to)
			Fx.sfx("hit", to)
			if m.get("lourd", false):
				Fx.ring(Vector3(to.x, to.y - 0.9, to.z), 0xe8d8b8)
				Fx.chips(to - Vector3(0, 0.8, 0), 0x8a7a5a, 6)
		"perce":
			Fx.smoke(to, 0xcbb89a, 0.4)
			Fx.chips(to, 0xc8a878, 3)
			Fx.sfx("hit", to)
		"feu":
			Fx.burst(to, 0xff8a30, 2.2)
			Fx.ring(Vector3(to.x, to.y - 0.9, to.z), 0xffb040)
			for i in 6:
				Fx.spark(to + Vector3(U.rnd(-0.6, 0.6), U.rnd(-0.2, 0.4), U.rnd(-0.6, 0.6)))
			Fx.smoke(to, 0x4a4040, 1.0)
			Fx.sfx("crash", to)
		"arcane":
			Fx.burst(to, m.get("col", 0xb070ff))
			for i in 4:
				Fx.spark(to + Vector3(U.rnd(-0.2, 0.2), U.rnd(-0.1, 0.2), U.rnd(-0.2, 0.2)), true)
		"sacre":
			Fx.burst(to, 0xfff0a0, 0.7)
			for i in 3:
				Fx.spark(to + Vector3(U.rnd(-0.2, 0.2), U.rnd(0.2, 0.6), U.rnd(-0.2, 0.2)))
			if m.kind == "melee" or m.kind == "proj":
				Fx.slash(to)
				Fx.sfx("hit", to)
		"nature":
			Fx.chips(to - Vector3(0, 0.5, 0), 0x5a8a2a, 5)
			Fx.smoke(to - Vector3(0, 0.7, 0), 0xa89a78, 0.5)
		"ombre":
			Fx.burst(to, 0x7af0a0, 0.8)
			Fx.smoke(to, 0x2a4a3a, 0.5)

## Colonne de lumière qui tombe du ciel sur `at`.
static func _column(at: Vector3, col: int, w := 1.0) -> void:
	var c := U.col(col)
	var mt := Gfx.flat_mat(Color(c.r * 1.6, c.g * 1.6, c.b * 1.6), 0.75)
	var n := _mi(G.world, Gfx.cyl(0.12, 0.3, 4.0, 10), mt, at + Vector3(0, 1.1, 0))
	G.anim(0.5, func(k: float):
		var s := w * (minf(1.0, k * 6.0) * (1.0 - k * 0.7))
		n.scale = Vector3(s, 1, s)
		mt.albedo_color.a = 0.75 * (1.0 - k * k), n.queue_free, n)

## Ronces qui jaillissent du sol sur un rayon `r`, puis rentrent.
static func _thorns(at: Vector3, r: float, col: int) -> void:
	var root := Node3D.new()
	root.position = Vector3(at.x, at.y, at.z)
	G.world.add_child(root)
	var n := 5 if r < 1.0 else 12
	var mat := Gfx.mat(col, {"outline": false})
	var tip := Gfx.mat(0x8a5a3a, {"outline": false})
	for i in n:
		var ang := i * TAU / n + U.rnd(-0.2, 0.2)
		var d := r * (0.55 if i % 2 == 0 else 1.0) * U.rnd(0.7, 1.0)
		var s := _mi(root, Gfx.cone(0.16, 1.5, 5), mat if i % 3 else tip, Vector3(cos(ang) * d, 0.3, sin(ang) * d))
		s.rotation = Vector3(sin(ang) * -0.4, 0, cos(ang) * 0.4)
	var life := 0.9 if r < 1.0 else 1.5
	G.anim(life, func(k: float):
		var up := minf(1.0, k * life / 0.12) * minf(1.0, (1.0 - k) * life / 0.3)
		root.scale = Vector3(1, maxf(0.01, up), 1), root.queue_free, root)

## Fil de lumière de la cible vers le héros (drain), qui s'amincit.
static func _beam(a, foe, col: int, dur: float) -> void:
	var mt := _glow(col, 1.8)
	var n := _mi(G.world, Gfx.box(0.09, 0.09, 1.0), mt)
	var orb := _mi(G.world, Gfx.sph(0.12, 8), mt)
	G.anim(dur, func(k: float):
		if not alive(foe) or not is_instance_valid(a.g):
			n.visible = false
			orb.visible = false
			return
		var p0 := _aim(foe, a.g.position)
		var p1: Vector3 = a.g.position + Vector3(0, 1.2, 0)
		if p0.distance_to(p1) < 0.05:
			return
		n.look_at_from_position((p0 + p1) * 0.5, p1, Vector3.UP)
		n.scale = Vector3(1.0 - k * 0.6, 1.0 - k * 0.6, p0.distance_to(p1))
		orb.position = p0.lerp(p1, k), func():
			n.queue_free()
			orb.queue_free(), n)

## ------------------------------------------------------------------ cibles d'exercice
## Point d'impact d'un coup à blanc (mannequin du camp).
class Dummy extends RefCounted:
	var g: Node3D
	var hp := 1.0
	var aim := 0.0
	func _init(at: Vector3) -> void:
		g = Node3D.new()
		g.position = at
		G.world.add_child(g)
		G.later(4.0, g.queue_free)
	func hit(_d: float) -> void:
		pass

## Mannequin de paille de la planche `--attaques` : encaisse sans fin, vacille, affiche les dégâts.
class Cible extends RefCounted:
	var g: Node3D
	var hp := 1e9
	var aim := 1.0
	var sway := 0.0
	func _init(at: Vector3) -> void:
		g = Node3D.new()
		g.position = at
		G.world.add_child(g)
		Gfx.part(g, Gfx.cyl(0.07, 0.09, 1.5, 8), 0x7a5a34, 0, 0.75, 0)
		Gfx.part(g, Gfx.cyl(0.3, 0.36, 0.8, 10), 0xd8b860, 0, 0.95, 0)
		Gfx.part(g, Gfx.sph(0.26, 10), 0xe0c070, 0, 1.6, 0)
		Gfx.part(g, Gfx.box(1.1, 0.1, 0.1), 0x7a5a34, 0, 1.2, 0)
		Gfx.part(g, Gfx.cyl(0.42, 0.42, 0.06, 12), 0x8a6a44, 0, 0.03, 0)
	func hit(d: float) -> void:
		_show(d, "r")
	func hit_by(d: float, _a, m: Dictionary) -> void:
		_show(d, "r" if m.elem in ["fer", "perce"] else "w")
	func snare(_s: float) -> void:
		Lbl.float_text(g.position + Vector3(0, 2.6, 0), "Entravé !", "w")
	func _show(d: float, k: String) -> void:
		Lbl.float_text(g.position + Vector3(U.rnd(-0.3, 0.3), 2.2, 0), "%d" % roundi(d), k)
		var side := 1.0 if randf() < 0.5 else -1.0
		var n := g
		G.anim(0.4, func(u: float): n.rotation.z = side * 0.3 * sin(u * PI * 2) * (1 - u), func(): n.rotation.z = 0, n)

## Planche animée : un héros de chaque classe (ou la seule `only`) face à son mannequin, à sa portée.
static func planche(at: Vector3, only := "") -> Array:
	var ids := PROFILS.keys() if only == "" else [only]
	var right := Vector3(1, 0, -1).normalized() * 2.1
	var back := Vector3(1, 0, 1).normalized()
	var hs := []
	for i in ids.size():
		var cls: String = ids[i]
		var base: Vector3 = at + right * (i - (ids.size() - 1) / 2.0)
		var cb := Cible.new(base - back * 3.0)
		var wid: String = {"guerrier": "epee", "ranger": "arc", "magicien": "baton", "clerc": "noueux"}.get(cls, D.CLASS2.get(cls, {}).get("wep", ""))
		var h := Adventurer.new(1, 8, base + back * (minf(PROFILS[cls].reach, 4.0) - 3.0 + 0.2), cls)
		h.entered = true
		if wid != "":
			h.wep = {"id": wid, "tier": 0}
		h.rebuild_equip()
		h.calc_hp()
		h.hp = h.max_hp * 0.6
		h.foe = cb
		h.state = "fight"
		h.off_ok = true
		h.cd = 0.3 + i * 0.13
		G.advs.append(h)
		hs.append(h)
	return hs
