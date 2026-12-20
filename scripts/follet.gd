class_name Follet
## Feux follets : les habitants de la ville (employés et transporteurs). Une flamme flottante à la couleur
## de sa filière, une coiffe par métier, un tablier ; le moral se lit à la hauteur et à l'éclat de la flamme.
## make() rend le même dictionnaire que Chars.make_char (g, b) avec les bras déjà articulés (la, ra) :
## les mains sont à la hauteur de celles d'un personnage, les gestes de Work tombent donc juste.

## Filière → teinte. La couleur relie les bâtiments d'une même chaîne.
const TINT := {"guerrier": 0xf0602a, "ranger": 0x5cc05a, "magicien": 0xa66cf0, "pretre": 0xf2ead2, "table": 0xf2c23a,
	"ville": 0xf078b0, "pierre": 0x5a78f0, "donjon": 0x2ec8b4, "transport": 0x3fa8e8,
	"arbaletrier": 0x9ab03a, "paladin": 0xf2c640, "lamesort": 0x5a8af0, "druide": 0x7ac03a, "traqueur": 0xc05a4a, "necro": 0x7ae0a0}
## métier (bâtiment) → [filière, coiffe]
const JOBS := {
	"magetour": ["magicien", "pointu"],
	"mine": ["guerrier", "bougie"], "fonderie": ["guerrier", "lunettes"], "forgeron": ["guerrier", "foulard"],
	"bucheron": ["ranger", "bonnet"], "scierie": ["ranger", "beret"], "archerie": ["ranger", "plume"],
	"mandragore": ["magicien", "oreilles"], "alambic": ["magicien", "lunettes"], "echoppe": ["magicien", "pointu"],
	"arbaleterie": ["arbaletrier", "lunettes"], "forge_benie": ["paladin", "aureole"], "fourbisseur": ["lamesort", "lunettes"], "serre": ["druide", "couronne"], "tonnelier": ["traqueur", "gibus"], "funebre": ["necro", "voile"],
	"lg_lame": ["lamesort", "aureole"], "lg_arba": ["arbaletrier", "aureole"], "lg_druide": ["druide", "aureole"], "lg_traqueur": ["traqueur", "aureole"], "lg_paladin": ["paladin", "aureole"], "lg_necro": ["necro", "aureole"],
	"rucher": ["pretre", "voile"], "ciergerie": ["pretre", "couronne"], "temple": ["pretre", "aureole"],
	"ferme": ["table", "paille"], "champ": ["table", "paille"], "brasserie": ["table", "beret"], "auberge": ["table", "toque"],
	"fripier": ["ville", "melon"], "boutique": ["ville", "beret"], "ecurie": ["ville", "bombe"], "bains": ["ville", "melon"], "guilde": ["ville", "gibus"], "camp": ["ville", "casque"],
	"carriere": ["pierre", "foulard"], "tour": ["pierre", "casque"], "poste": ["pierre", "morion"], "prison": ["pierre", "trousseau"],
	"": ["transport", "casquette"]}
## souvenir gardé par un héros reconverti : la coiffe de son ancienne classe
const SOUVENIR := {"apprenti": "seau", "guerrier": "cornes", "ranger": "plume", "magicien": "pointu", "clerc": "calotte", "arbaletrier": "plume", "paladin": "aureole", "lamesort": "pointu", "druide": "couronne", "traqueur": "gibus", "necro": "voile"}
## flamme : pleine, pâlie (au ralenti), presque éteinte (service exécrable)
const PALE := [0.0, 0.45, 0.8]

static var _discs := {}

static func tint(job: String) -> int:
	return TINT[JOBS.get(job, ["donjon"])[0]]

## Pièce à la matière unie : sans elle la teinte choisirait brique, bois ou feuillage.
static func soft(p: Node3D, mesh: Mesh, color, x: float, y: float, z: float, o: Dictionary = {}) -> MeshInstance3D:
	o["tex"] = "paint"
	return Gfx.part(p, mesh, color, x, y, z, o)

static func _pivot(p: Node3D, x: float, y: float, z: float, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation = rot
	p.add_child(n)
	return n

static func _flame(col: Color, dim: int) -> Array:
	var c := col.lerp(Color(0.62, 0.66, 0.72), PALE[dim])
	var em := c.to_rgba32() >> 8
	return [Gfx.mat(c, {"em": em, "emi": 0.55 - 0.18 * dim}), Gfx.mat(c.lightened(0.65), {"em": em, "emi": 0.35 - 0.12 * dim, "outline": false})]

static func make(job: String, s: float = 1.0) -> Dictionary:
	var g := Node3D.new()
	var raise := _pivot(g, 0, Chars.leg_raise(), 0)
	var b := _pivot(raise, 0, 0, 0)
	var c := {"g": g, "b": b, "fire": [], "core": [], "tongues": [], "embers": [], "dim": 0, "fk": 0.8, "lean": 0.0,
		"ph": randf() * 10.0, "blink": 0.0}
	c["disc"] = Gfx.part(g, Gfx.cyl(0.2, 0.2, 0.02, 16), 0, 0, 0.04, 0, {"mat": _disc(0xffffff), "cast": false})
	var f := _pivot(b, 0, 0.62, 0)
	c["f"] = f
	c.fire.append(Gfx.part(f, Gfx.sph(0.36, 20), 0, 0, 0, 0))
	# queue, puis trois langues rejetées en arrière, chacune sur son pivot pour danser
	var tail := _pivot(f, 0, -0.18, -0.02, Vector3(PI + 0.2, 0, 0))
	c["tail"] = tail
	c.fire.append(Gfx.part(tail, Gfx.cone(0.27, 0.52, 14), 0, 0, 0.24, 0))
	for e in [[0.0, 0.06, -0.08, 0.3, 0.95, 0.0], [-0.17, 0.04, -0.08, 0.18, 0.66, 0.5], [0.17, 0.04, -0.08, 0.18, 0.66, -0.5]]:
		var tg := _pivot(f, e[0], e[1], e[2], Vector3(-0.4, 0, e[5]))
		c.fire.append(Gfx.part(tg, Gfx.cone(e[3], e[4], 12), 0, 0, e[4] / 2, 0))
		c.tongues.append(tg)
	c.core.append(Gfx.part(f, Gfx.sph(0.26, 18), 0, 0, -0.06, 0.15, {"cast": false}))
	(c.core[0] as Node3D).scale = Vector3(1.05, 0.9, 1)
	# tablier noué à la taille
	soft(f, Gfx.cyl(0.345, 0.25, 0.17, 16), 0xf3ead6, 0, -0.265, 0.0)
	var eyes := _pivot(f, 0, 0.03, 0.39)
	c["eyes"] = eyes
	for sx in [-1.0, 1.0]:
		Gfx.part(eyes, Gfx.sph(0.06, 10), 0x161010, sx * 0.1, 0, 0, {"outline": false, "cast": false})
		Gfx.part(eyes, Gfx.sph(0.021, 6), 0xffffff, sx * 0.1 + 0.02, 0.027, 0.048, {"outline": false, "cast": false})
		# main détachée, sous un pivot d'épaule aux repères de Chars.rig_arms
		var pv := _pivot(b, sx * 0.42, 0.74, 0.02)
		c.fire.append(Gfx.part(pv, Gfx.sph(0.1, 10), 0, sx * 0.08, -0.22, 0.06))
		c["ra" if sx > 0 else "la"] = pv
	for i in 2:
		c.embers.append(Gfx.part(f, Gfx.sph(0.04, 6), 0, 0, 0, 0, {"cast": false}))
	c.core.append_array(c.embers)
	Fuse.fuse(eyes)
	c["hat"] = _pivot(f, 0, 0.26, 0, Vector3(-0.12, 0, 0))
	dress(c, job)
	g.scale = Vector3.ONE * s * (1.1 if Style.painted() else 1.0)
	return c

static func _disc(col: int) -> Material:
	if not _discs.has(col):
		_discs[col] = Gfx.flat_mat(U.col(col), 0.22)
	return _discs[col]

## Couleur de la filière et coiffe du métier ("" : transporteur). `keep` : coiffe imposée (souvenir de héros).
static func dress(c: Dictionary, job: String, keep: String = "") -> void:
	c["col"] = tint(job)
	(c.disc as MeshInstance3D).material_override = _disc(c.col)
	_paint(c)
	Gfx.clear_children(c.hat)
	hat(c.hat, keep if keep != "" else JOBS.get(job, ["", "lampe"])[1], 0.26)
	Fuse.fuse(c.hat)
	for n in c.get("gear", []):
		(n as Node).queue_free()
	c["gear"] = []
	if job == "poste":
		_guard_gear(c)

## Tenue de garde : tabard bleu à bande d'or par-dessus le tablier, lance en main droite, écu au bras gauche.
static func _guard_gear(c: Dictionary) -> void:
	var f: Node3D = c.f
	c.gear.append(soft(f, Gfx.cyl(0.355, 0.265, 0.2), 0x2c4a9a, 0, -0.26, 0.0))
	c.gear.append(soft(f, Gfx.box(0.09, 0.19, 0.04), 0xe8c040, 0, -0.26, 0.34, {"outline": false}))
	var sp := _pivot(c.ra, 0.08, -0.22, 0.08)
	c.gear.append(sp)
	Gfx.part(sp, Gfx.cyl(0.025, 0.025, 1.75), 0x7a5030, 0, 0.42, 0)
	Gfx.part(sp, Gfx.cone(0.06, 0.24, 6), 0xdfe6f0, 0, 1.4, 0, {"em": 0x8aa0ff, "emi": 0.25})
	Gfx.part(sp, Gfx.box(0.02, 0.14, 0.2), 0xd4432c, 0, 1.17, 0.1, {"outline": false})
	var sh := _pivot(c.la, -0.13, -0.2, 0.1, Vector3(0, 0, PI / 2))
	c.gear.append(sh)
	soft(sh, Gfx.cyl(0.21, 0.21, 0.05, 16), 0x2c4a9a, 0, 0, 0)
	soft(sh, Gfx.cyl(0.225, 0.225, 0.03, 16), 0xd9a632, 0, -0.012, 0, {"outline": false})
	Gfx.part(sh, Gfx.sph(0.06, 8), 0xe8c040, 0, 0.03, 0, {"outline": false})

static func _paint(c: Dictionary) -> void:
	var m := _flame(U.col(c.col), c.dim)
	for n in c.fire:
		(n as MeshInstance3D).material_override = m[0]
	for n in c.core:
		(n as MeshInstance3D).material_override = m[1]

## Vie de la flamme, à chaque image. Le buste (b.rotation.x) reste à Work pendant les gestes de travail.
static func anim(c: Dictionary, t: float, dt: float, moving: bool, morale: float, busy: bool, loaded: bool) -> void:
	if not (c.g as Node3D).visible:
		return
	var b: Node3D = c.b
	var tt: float = t + c.ph
	var dim := 0 if morale >= D.MORALE_SLOW else (1 if morale >= D.MORALE_RUDE else 2)
	if dim != c.dim:
		c.dim = dim
		_paint(c)
	var k := 1.0 - exp(-dt * 6.0)
	c.lean = lerpf(c.lean, 1.0 if moving else 0.0, k)
	c.fk = lerpf(c.fk, lerpf(0.35, 1.08, morale / 100.0), k)
	# au poste il flotte à peine : les outils doivent toucher leur cible
	b.position.y = sin(tt * 2.2) * 0.015 if busy else 0.05 + sin(tt * 2.2) * 0.04 + c.lean * absf(sin(tt * 5.0)) * 0.06
	b.rotation.z = sin(tt * 5.0) * 0.07 * c.lean
	if not busy:
		b.rotation.x = 0.2 * c.lean
		var arm: float = -1.0 if loaded else 0.5 * c.lean
		for a in [c.la, c.ra]:
			(a as Node3D).rotation.x = lerpf((a as Node3D).rotation.x, arm + sin(tt * 2.6) * 0.06, k)
	for i in 3:
		var tg: Node3D = c.tongues[i]
		var fl: float = 1.0 + 0.11 * sin(tt * 8.0 + i * 2.1) + 0.06 * sin(tt * 15.0 + i * 1.3)
		tg.scale = Vector3(1.0, c.fk * fl, 1.0)
		tg.rotation.x = -0.4 - 0.45 * c.lean + 0.08 * sin(tt * 6.0 + i)
	(c.tail as Node3D).rotation.x = PI + 0.2 + 0.45 * c.lean + 0.1 * sin(tt * 4.0)
	for i in 2:
		var u := fmod(tt * 0.55 + i * 0.5, 1.0)
		var em: Node3D = c.embers[i]
		em.position = Vector3((0.28 if i else -0.3) + sin(tt * 3.0 + i) * 0.05, 0.35 + u * 0.75 * c.fk, -0.2 - 0.4 * c.lean * u)
		em.scale = Vector3.ONE * maxf(0.05, 1.0 - u) * c.fk
	# clignement, paupières lourdes quand le moral est bas
	var bl := fmod(tt, 3.7) < 0.12
	(c.eyes as Node3D).scale.y = 0.12 if bl else [1.0, 0.75, 0.5][dim]

## Coiffe posée sur une tête de rayon r, à l'origine de h.
static func hat(h: Node3D, id: String, r: float) -> void:
	match id:
		"bougie", "lampe":
			var col := 0xe0a52a if id == "bougie" else 0x5a6270
			soft(h, Gfx.hemi(r * 1.08, 16), col, 0, 0, 0)
			soft(h, Gfx.cyl(r * 1.28, r * 1.28, 0.05, 16), U.col(col).darkened(0.15), 0, 0.0, 0.03)
			if id == "bougie":
				soft(h, Gfx.cyl(0.045, 0.05, 0.16, 8), 0xf6ecd0, 0, r * 1.08 + 0.06, 0, {"outline": false})
				Gfx.part(h, Gfx.sph(0.065, 8), 0, 0, r * 1.08 + 0.2, 0, {"mat": Gfx.glow(Color(3, 1.8, 0.5)), "cast": false}).scale.y = 1.6
			else:
				soft(h, Gfx.cyl(0.09, 0.09, 0.08, 12), 0xd9a632, 0, r * 0.6, r * 0.9).rotation.x = PI / 2 - 0.4
				Gfx.part(h, Gfx.sph(0.07, 8), 0, 0, r * 0.62, r * 0.98, {"mat": Gfx.glow(Color(2.6, 2.2, 1.0)), "cast": false})
		"foulard":
			soft(h, Gfx.hemi(r * 1.06, 16), 0xb8321f, 0, 0, 0)
			soft(h, Gfx.cyl(r * 1.1, r * 1.1, 0.09, 16), 0x8a2216, 0, 0.02, 0)
			for sx in [-1.0, 1.0]:
				soft(h, Gfx.cone(0.08, 0.28, 6), 0xb8321f, sx * 0.09, -0.03, -r * 1.2).rotation = Vector3(-0.9, 0, sx * 0.6)
		"toque":
			soft(h, Gfx.cyl(r * 0.85, r * 0.8, 0.22, 16), 0xfffaf0, 0, 0.1, 0)
			for i in 5:
				var a := i * TAU / 5
				soft(h, Gfx.sph(r * 0.58, 12), 0xfffaf0, cos(a) * r * 0.55, 0.3, sin(a) * r * 0.55)
			soft(h, Gfx.sph(r * 0.6, 12), 0xfffaf0, 0, 0.4, 0)
		"casquette", "bombe":
			var col := 0x3f7a46 if id == "casquette" else 0x2c2c34
			soft(h, Gfx.hemi(r * 1.08, 16), col, 0, 0, 0).scale.y = 0.75 if id == "casquette" else 1.0
			soft(h, Gfx.cyl(r * 0.8, r * 0.8, 0.05, 16), U.col(col).darkened(0.25), 0, 0.0, r * 0.75)
			soft(h, Gfx.sph(0.05, 6), 0xe8c040, 0, r * (0.8 if id == "casquette" else 1.08), 0, {"outline": false})
		"lunettes":
			# calotte de cuir, lunettes de protection relevées sur le front
			soft(h, Gfx.hemi(r * 1.06, 16), 0x6a4426, 0, 0, 0)
			soft(h, Gfx.cyl(r * 1.1, r * 1.1, 0.06, 16), 0x3a2414, 0, 0.06, 0)
			for sx in [-1.0, 1.0]:
				soft(h, Gfx.cyl(0.1, 0.1, 0.08, 12), 0xd9a632, sx * 0.11, 0.1, r * 1.02).rotation.x = PI / 2 - 0.3
				soft(h, Gfx.cyl(0.07, 0.07, 0.09, 12), 0x9fe0f0, sx * 0.11, 0.1, r * 1.04, {"outline": false}).rotation.x = PI / 2 - 0.3
		"bonnet":
			soft(h, Gfx.hemi(r * 1.08, 16), 0xb83a2a, 0, 0.03, 0).scale.y = 1.15
			soft(h, Gfx.cyl(r * 1.14, r * 1.14, 0.11, 16), 0xf3ead6, 0, 0.03, 0)
			soft(h, Gfx.sph(0.09, 10), 0xf3ead6, 0, r * 1.3, 0)
		"beret":
			soft(h, Gfx.sph(r * 1.2, 16), 0x7a4a26, 0.05, 0.06, 0).scale.y = 0.38
			soft(h, Gfx.cyl(0.02, 0.02, 0.08, 6), 0x4a2a14, 0.05, 0.18, 0)
		"plume":
			soft(h, Gfx.cone(r * 1.05, 0.42, 14), 0x2f6a3a, 0, 0.2, -0.03).rotation.x = -0.2
			soft(h, Gfx.cyl(r * 1.35, r * 1.2, 0.05, 16), 0x24552e, 0, 0, 0.02)
			soft(h, Gfx.box(0.03, 0.42, 0.12), 0xd4432c, r * 0.8, 0.25, -0.1).rotation = Vector3(-0.5, 0, -0.35)
		"oreilles":
			# cache-oreilles contre les cris des mandragores, petite pousse au sommet
			var arc := Gfx.part(h, Gfx.arc_mesh(r * 1.25, 0.035, PI), 0x8a5a2a, 0, -0.18, 0)
			arc.scale.y = 1.35
			for sx in [-1.0, 1.0]:
				soft(h, Gfx.sph(0.13, 12), 0xf0a0b8, sx * r * 1.32, -0.18, 0.04)
				soft(h, Gfx.cone(0.07, 0.26, 6), 0x4f9a3a, sx * 0.06, r + 0.12, 0).rotation.z = -sx * 0.5
		"pointu":
			soft(h, Gfx.cyl(r * 1.45, r * 1.45, 0.05, 16), 0x4a2a8a, 0, 0, 0.02)
			soft(h, Gfx.cone(r * 0.98, 0.62, 14), 0x4a2a8a, 0, 0.32, -0.04).rotation.x = -0.18
			Gfx.part(h, Gfx.sph(0.05, 6), 0, 0.04, 0.22, r * 0.72, {"mat": Gfx.glow(Color(2.6, 2.2, 0.5)), "cast": false})
		"voile":
			soft(h, Gfx.cyl(r * 1.55, r * 1.55, 0.05, 18), 0xe8dcc0, 0, 0.02, 0)
			soft(h, Gfx.hemi(r * 0.9, 16), 0xe8dcc0, 0, 0.03, 0)
			Gfx.part(h, Gfx.cyl(r * 1.45, r * 1.55, 0.46, 18), 0xffffff, 0, -0.22, 0, {"op": 0.4, "cast": false})
		"couronne":
			soft(h, Gfx.cyl(r * 1.0, r * 0.95, 0.09, 16), 0xd9a632, 0, 0.06, 0)
			for i in 5:
				var a := i * TAU / 5 + PI / 2
				soft(h, Gfx.cyl(0.04, 0.045, 0.2, 8), 0xf6ecd0, cos(a) * r * 0.8, 0.18, sin(a) * r * 0.8)
				Gfx.part(h, Gfx.sph(0.045, 6), 0, cos(a) * r * 0.8, 0.33, sin(a) * r * 0.8, {"mat": Gfx.glow(Color(3, 1.8, 0.5)), "cast": false}).scale.y = 1.6
		"aureole", "calotte":
			soft(h, Gfx.hemi(r * 1.04, 16), 0xe8dfc8, 0, 0, 0)
			soft(h, Gfx.cyl(r * 1.08, r * 1.08, 0.06, 16), 0xd9a632, 0, 0.02, 0, {"outline": false})
			if id == "aureole":
				for s in [0.0, PI]:
					Gfx.part(h, Gfx.arc_mesh(r * 0.95, 0.03, PI), 0, 0, 0.46, 0, {"mat": Gfx.glow(Color(2.4, 1.9, 0.6)), "cast": false}).rotation = Vector3(PI / 2, s, 0)
		"paille":
			Gfx.part(h, Gfx.cyl(r * 1.75, r * 1.75, 0.05, 16), 0xe0c070, 0, 0.02, 0)
			Gfx.part(h, Gfx.cyl(r * 0.85, r * 1.05, 0.22, 14), 0xe0c070, 0, 0.14, 0)
			soft(h, Gfx.cyl(r * 1.07, r * 1.07, 0.06, 14), 0xc84a3a, 0, 0.07, 0, {"outline": false})
		"melon", "gibus":
			var col := 0x5a2a4a if id == "melon" else 0x26242e
			soft(h, Gfx.cyl(r * 1.4, r * 1.4, 0.05, 16), col, 0, 0.01, 0)
			if id == "melon":
				soft(h, Gfx.hemi(r, 16), col, 0, 0.03, 0)
				soft(h, Gfx.cyl(0.015, 0.015, 0.34, 5), 0xd8dce6, r * 0.75, 0.2, 0.05).rotation.z = -0.7
			else:
				soft(h, Gfx.cyl(r * 1.02, r * 0.92, 0.42, 16), col, 0, 0.23, 0)
			soft(h, Gfx.cyl(r * 1.03, r * 1.03, 0.07, 16), 0xe8c040, 0, 0.07, 0, {"outline": false})
		"casque", "cornes":
			soft(h, Gfx.hemi(r * 1.08, 16), 0x9aa0aa, 0, 0.02, 0)
			soft(h, Gfx.cyl(r * 1.12 if id == "cornes" else r * 1.4, r * 1.16 if id == "cornes" else r * 1.5, 0.06, 16), 0x7a808c, 0, 0.02, 0)
			if id == "cornes":
				for sx in [-1.0, 1.0]:
					soft(h, Gfx.cone(0.07, 0.3, 8), 0xf3ead6, sx * r * 1.05, 0.24, 0).rotation.z = -sx * 0.5
			else:
				soft(h, Gfx.sph(0.1, 8), 0xd4432c, 0, r * 1.2, -0.04).scale = Vector3(0.6, 1, 1.8)
		"morion":
			# casque de garde : bombe d'acier, bord relevé, crête et plumet rouge
			soft(h, Gfx.hemi(r * 1.08, 16), 0xb4bac6, 0, 0.02, 0)
			soft(h, Gfx.cyl(r * 1.45, r * 1.55, 0.05, 16), 0x8a909c, 0, 0.02, 0).scale = Vector3(1, 1, 0.8)
			soft(h, Gfx.box(0.04, 0.12, r * 1.9), 0x9aa0aa, 0, r * 1.02, 0)
			soft(h, Gfx.sph(0.09, 8), 0xd4432c, 0, r * 1.25, -r * 0.55).scale = Vector3(0.7, 1.3, 1.6)
		"trousseau":
			# geôlier : calotte de cuir et gros trousseau de clés pendu sur le côté
			soft(h, Gfx.hemi(r * 1.05, 16), 0x4a3a2c, 0, 0, 0)
			soft(h, Gfx.cyl(r * 1.1, r * 1.1, 0.06, 16), 0x2c2218, 0, 0.03, 0)
			Gfx.part(h, Gfx.arc_mesh(0.08, 0.018, TAU), 0xd9a632, r * 1.15, -0.1, 0.05).rotation.y = PI / 2
			for i in 3:
				Gfx.part(h, Gfx.box(0.025, 0.14, 0.05), 0xd9a632, r * 1.18, -0.22 - i * 0.02, 0.0 + (i - 1) * 0.05, {"outline": false}).rotation.x = (i - 1) * 0.3
		"seau":
			# le seau du débutant, cabossé et posé de travers
			soft(h, Gfx.cyl(r * 1.0, r * 0.85, 0.3, 14), 0x9aa0a8, 0.03, 0.14, 0).rotation.z = -0.22
			soft(h, Gfx.cyl(r * 1.06, r * 1.06, 0.04, 14), 0x7a808c, 0.06, 0.28, 0).rotation.z = -0.22
