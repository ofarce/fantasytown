class_name Wildlife
extends Node3D
## Faune du décor : oiseaux en vol, papillons, lapins et cerfs qui fuient les passants,
## familles de canards sur les lacs, poissons qui sautent. Purement décoratif (aucune règle de jeu).

var birds: Array = []      # volées : {g, dir, sp, list: [{g, wl, wr, ph}]}
var flies: Array = []      # papillons : {g, wl, wr, home, ph, sp}
var bunnies: Array = []    # lapins : {g, p, to, hop, wait, flee, ears}
var deer: Array = []       # cerfs : {g, p, to, wait, head, legs, flee}
var ducks: Array = []      # familles : {mom, kids: [Node3D], to, trail: []}
var splashes: Array = []   # ronds dans l'eau : {g, t, m}
var fish = null            # poisson en plein saut : {g, a, b, t}
var fish_t := 3.0
var look_t := 0.0

func build() -> void:
	for i in 5:
		_flock()
	for i in 46:
		_butterfly()
	for i in 18:
		_bunny()
	for h in 6:
		_herd()
	for l in U.LAKES:
		if l.r >= 4.0:
			_duck_family(l)

## ------------------------------------------------------------------ outils
static func _cell_free(x: float, z: float) -> bool:
	if absf(x) >= Nav.GH or absf(z) >= Nav.GH or Nav.RG.is_empty():
		return true
	var k := Nav.ci(z) * Nav.GN + Nav.ci(x)
	return not (Nav.STATIC[k] or Nav.RG[k] or Nav.PW[k] or Nav.OCC.has(k))

## Point d'herbe libre (ni eau, ni colline raide, ni route, ni bâtiment) dans l'anneau [r0, r1].
static func _grass_at(r0: float, r1: float, center := Vector3.ZERO) -> Vector3:
	for t in 40:
		var a := U.rnd(0, TAU)
		var r := U.rnd(r0, r1)
		var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
		if maxf(absf(p.x), absf(p.z)) > U.WORLD_R - 30:
			continue
		if U.lake_sd(p.x, p.z) < 2.0 or not _cell_free(p.x, p.z):
			continue
		if absf(U.height_at(p.x + 1, p.z) - U.height_at(p.x - 1, p.z)) > 1.2:
			continue
		return p
	return center

static func _lake_point(l: Dictionary, margin: float) -> Vector3:
	var bb: Rect2 = l.bb
	for t in 30:
		var x := U.rnd(bb.position.x, bb.end.x)
		var z := U.rnd(bb.position.y, bb.end.y)
		if U.lake_sd(x, z) < -margin:
			return Vector3(x, -0.1, z)
	return Vector3(l.c.x, -0.1, l.c.z)

## Plus proche passant (héros, habitant, garde) à moins de r : sa position, ou null.
static func _threat(p: Vector3, r: float):
	var best = null
	var bd := r * r
	for list in [G.advs, G.vills, G.guards]:
		for e in list:
			if e == null or e.g == null or not is_instance_valid(e.g):
				continue
			var d: float = (e.g.position - p).length_squared()
			if d < bd:
				bd = d
				best = e.g.position
	return best

func _wing(parent: Node3D, side: float, w: float, d: float, c, y: float = 0.0) -> Node3D:
	var pv := Node3D.new()
	pv.position = Vector3(0, y, 0)
	parent.add_child(pv)
	Gfx.part(pv, Gfx.box(w, 0.02, d), c, side * w * 0.5, 0, 0, {"outline": false, "cast": false})
	return pv

## ------------------------------------------------------------------ oiseaux
func _flock() -> void:
	var g := Node3D.new()
	add_child(g)
	var a := U.rnd(0, TAU)
	var dir := Vector3(cos(a), 0, sin(a))
	g.position = Vector3(U.rnd(-U.WORLD_R, U.WORLD_R), U.rnd(16, 26), U.rnd(-U.WORLD_R, U.WORLD_R))
	g.rotation.y = atan2(dir.x, dir.z)
	var c = U.pick([0x2b2b33, 0xf4f1ea, 0x5a4a3a])
	var list := []
	var n := U.rndi(4, 8)
	for i in n:
		var b := Node3D.new()
		var row := (i + 1) / 2
		var side := -1.0 if i % 2 else 1.0
		b.position = Vector3(side * row * 1.4, U.rnd(-0.3, 0.3), -row * 1.3)
		g.add_child(b)
		Gfx.part(b, Gfx.sph(0.18, 8), c, 0, 0, 0, {"outline": false}).scale = Vector3(0.8, 0.7, 1.8)
		Gfx.part(b, Gfx.cone(0.06, 0.16, 6), 0xffb02e, 0, 0, 0.4, {"outline": false, "cast": false}).rotation.x = PI / 2
		list.append({"g": b, "wl": _wing(b, -1, 0.7, 0.28, c), "wr": _wing(b, 1, 0.7, 0.28, c), "ph": U.rnd(0, 6)})
	birds.append({"g": g, "dir": dir, "sp": U.rnd(5, 8), "list": list})

func _step_birds(dt: float, t: float) -> void:
	for f in birds:
		var g: Node3D = f.g
		g.position += f.dir * f.sp * dt
		g.position.y += sin(t * 0.4 + f.sp) * dt * 0.6
		var lim := U.WORLD_R + 20
		if absf(g.position.x) > lim or absf(g.position.z) > lim:
			# repart de l'autre bord, dans une direction un peu différente
			var a := atan2(f.dir.z, f.dir.x) + U.rnd(-0.6, 0.6)
			f.dir = Vector3(cos(a), 0, sin(a))
			g.position = Vector3(-f.dir.x * U.WORLD_R + U.rnd(-60, 60) * f.dir.z, U.rnd(16, 26), -f.dir.z * U.WORLD_R + U.rnd(-60, 60) * f.dir.x)
			g.rotation.y = atan2(f.dir.x, f.dir.z)
		if not G.seen(g.position, 8.0):
			continue
		for b in f.list:
			# battements, puis vol plané de temps en temps
			var glide := clampf(sin(t * 0.5 + b.ph) * 3.0, 0.0, 1.0)
			var w := sin(t * 11.0 + b.ph) * 0.75 * (1.0 - glide) + 0.12 * glide
			b.wl.rotation.z = -w
			b.wr.rotation.z = w
			b.g.position.y += sin(t * 2 + b.ph) * dt * 0.15

## ------------------------------------------------------------------ papillons
func _butterfly() -> void:
	var g := Node3D.new()
	add_child(g)
	var c = U.pick([0xffd23a, 0xff7ac0, 0x7ad0ff, 0xffffff, 0xff9a3a, 0xc08aff])
	Gfx.part(g, Gfx.box(0.04, 0.04, 0.18), 0x2a2a2a, 0, 0, 0, {"outline": false, "cast": false})
	var home := _grass_at(4, U.TOWN_R + 40, U.TOWN_C)
	var b := {"g": g, "wl": _wing(g, -1, 0.2, 0.2, c), "wr": _wing(g, 1, 0.2, 0.2, c), "home": home, "ph": U.rnd(0, 50), "sp": U.rnd(0.25, 0.45), "chk": U.rnd(0, 3)}
	g.scale = Vector3.ONE * U.rnd(1.5, 2.0)
	flies.append(b)

func _step_flies(dt: float, t: float) -> void:
	for b in flies:
		var ph: float = b.ph
		var s: float = t * b.sp + ph
		var h: Vector3 = b.home
		b.chk -= dt
		if b.chk < 0:
			b.chk = 3.0
			# un chantier ou une route ont pris leur pré : ils vont butiner ailleurs
			if not _cell_free(h.x, h.z):
				b.home = _grass_at(4, U.TOWN_R + 40, U.TOWN_C)
				h = b.home
		# trajectoire fonction du temps seul : rien à calculer hors champ
		if not G.seen(h, 6.0):
			continue
		var x := h.x + sin(s) * 3.0 + sin(s * 2.3) * 1.2
		var z := h.z + cos(s * 0.8) * 3.0 + sin(s * 1.7 + 1) * 1.2
		var p := Vector3(x, U.height_at(x, z) + 0.9 + sin(t * 1.9 + ph) * 0.35 + sin(t * 5.3 + ph) * 0.08, z)
		var g: Node3D = b.g
		var v := p - g.position
		g.position = p
		if v.length_squared() > 0.000001:
			g.rotation.y = atan2(v.x, v.z)
		var w := absf(sin(t * 14.0 + ph)) * 1.25
		b.wl.rotation.z = -w
		b.wr.rotation.z = w

## ------------------------------------------------------------------ lapins
func _bunny() -> void:
	var g := Node3D.new()
	add_child(g)
	var c = U.pick([0xb08a62, 0x9a7a5a, 0xd8cfc0, 0x7a6450])
	var body := Node3D.new()
	g.add_child(body)
	Gfx.part(body, Gfx.sph(0.24, 10), c, 0, 0.22, -0.05).scale = Vector3(0.9, 0.85, 1.2)
	Gfx.part(body, Gfx.sph(0.15, 10), c, 0, 0.38, 0.2)
	Gfx.part(body, Gfx.sph(0.08, 6), 0xffffff, 0, 0.26, -0.33, {"outline": false})
	Gfx.part(body, Gfx.sph(0.025, 4), 0x111111, 0.09, 0.42, 0.3, {"outline": false, "cast": false})
	Gfx.part(body, Gfx.sph(0.025, 4), 0x111111, -0.09, 0.42, 0.3, {"outline": false, "cast": false})
	var ears := []
	for s in [-1.0, 1.0]:
		var e := Node3D.new()
		e.position = Vector3(s * 0.06, 0.48, 0.16)
		body.add_child(e)
		Gfx.part(e, Gfx.box(0.06, 0.26, 0.03), c, 0, 0.12, 0, {"outline": false})
		e.rotation.z = s * 0.15
		ears.append(e)
	# en ville près des prés, ou dans la campagne
	var p := _grass_at(10, U.TOWN_R + 30, U.TOWN_C) if randf() < 0.55 else _grass_at(U.TOWN_R + 10, U.TOWN_R + 120)
	g.position = Vector3(p.x, U.height_at(p.x, p.z), p.z)
	g.rotation.y = U.rnd(0, TAU)
	bunnies.append({"g": g, "body": body, "to": p, "hop": 0.0, "from": p, "seg": p, "wait": U.rnd(0, 4), "flee": false, "ears": ears, "sniff": U.rnd(0, 9)})

func _step_bunnies(dt: float, t: float, look: bool) -> void:
	for b in bunnies:
		var g: Node3D = b.g
		if look and G.seen(g.position, 6.0):
			var th = _threat(g.position, 6.0)
			if th != null and not b.flee:
				b.flee = true
				var away: Vector3 = U.flat(g.position - th).normalized()
				if away == Vector3.ZERO:
					away = Vector3.FORWARD
				b.to = _free_near(g.position + away * 7.0, g.position)
				b.wait = 0.0
		if b.hop > 0.0:
			b.hop -= dt * (3.6 if b.flee else 2.6)
			var k := 1.0 - maxf(b.hop, 0.0)
			var a: Vector3 = b.from
			var e: Vector3 = b.seg
			var p := a.lerp(e, k)
			g.position = Vector3(p.x, U.height_at(p.x, p.z) + sin(k * PI) * (0.45 if b.flee else 0.3), p.z)
			b.body.rotation.x = -0.35 * cos(k * PI)
			if b.hop <= 0.0:
				b.body.rotation.x = 0.0
		elif b.wait > 0.0:
			b.wait -= dt
			if not G.seen(g.position):
				continue
			# reniflement, oreilles qui frémissent
			b.sniff += dt
			b.body.position.y = absf(sin(b.sniff * 9.0)) * 0.01
			for i in 2:
				b.ears[i].rotation.x = sin(b.sniff * (3.0 + i) + i) * 0.25
		else:
			var to: Vector3 = b.to
			var d := U.flat(to - g.position)
			if d.length() < 0.5:
				b.flee = false
				b.wait = U.rnd(1.5, 6)
				b.to = _free_near(g.position + Vector3(U.rnd(-6, 6), 0, U.rnd(-6, 6)), g.position)
				continue
			var step := minf(d.length(), 1.4 if b.flee else 0.9)
			var nxt := g.position + d.normalized() * step
			if not _cell_free(nxt.x, nxt.z) or U.lake_sd(nxt.x, nxt.z) < 1.0:
				b.to = _free_near(g.position + Vector3(U.rnd(-6, 6), 0, U.rnd(-6, 6)), g.position)
				b.wait = 0.3
				continue
			b.from = g.position
			b.seg = nxt
			b.hop = 1.0
			g.rotation.y = atan2(d.x, d.z)
		if not b.flee and b.hop <= 0.0 and not _cell_free(g.position.x, g.position.z):
			# un bâtiment vient d'être posé sur son terrier
			var p := _grass_at(10, U.TOWN_R + 30, U.TOWN_C)
			g.position = Vector3(p.x, U.height_at(p.x, p.z), p.z)
			b.to = p

static func _free_near(p: Vector3, fallback: Vector3) -> Vector3:
	for i in 8:
		var q := p + Vector3(U.rnd(-2, 2), 0, U.rnd(-2, 2)) * float(i)
		if _cell_free(q.x, q.z) and U.lake_sd(q.x, q.z) > 1.5 and maxf(absf(q.x), absf(q.z)) < U.WORLD_R - 30:
			return q
	return fallback

## ------------------------------------------------------------------ cerfs
func _make_deer(stag: bool, fawn: bool) -> Dictionary:
	var g := Node3D.new()
	add_child(g)
	var c := 0xa0683a
	var body := Node3D.new()
	g.add_child(body)
	Gfx.part(body, Gfx.box(0.5, 0.5, 1.1), c, 0, 1.0, 0)
	Gfx.part(body, Gfx.sph(0.12, 6), 0xf4eee0, 0, 1.15, -0.58, {"outline": false})
	var legs := []
	for lx in [-0.17, 0.17]:
		for lz in [-0.4, 0.4]:
			var l := Node3D.new()
			l.position = Vector3(lx, 0.78, lz)
			body.add_child(l)
			Gfx.part(l, Gfx.box(0.1, 0.8, 0.1), 0x7a4a26, 0, -0.4, 0)
			legs.append(l)
	var head := Node3D.new()
	head.position = Vector3(0, 1.2, 0.45)
	body.add_child(head)
	Gfx.part(head, Gfx.box(0.18, 0.55, 0.2), c, 0, 0.25, 0.08).rotation.x = 0.35
	Gfx.part(head, Gfx.box(0.22, 0.22, 0.42), c, 0, 0.55, 0.3)
	Gfx.part(head, Gfx.sph(0.05, 6), 0x1a1a1a, 0, 0.55, 0.52, {"outline": false, "cast": false})
	for s in [-1.0, 1.0]:
		Gfx.part(head, Gfx.box(0.06, 0.18, 0.04), c, s * 0.15, 0.72, 0.2, {"outline": false}).rotation.z = s * 0.6
		if stag:
			var an := Gfx.part(head, Gfx.box(0.05, 0.5, 0.05), 0xe8dcc0, s * 0.12, 0.9, 0.2)
			an.rotation.z = s * 0.35
			Gfx.part(head, Gfx.box(0.04, 0.22, 0.04), 0xe8dcc0, s * 0.2, 0.95, 0.32).rotation.x = 0.7
	if fawn:
		g.scale = Vector3.ONE * 0.6
	return {"g": g, "body": body, "head": head, "legs": legs, "wait": U.rnd(0, 5), "graze": U.rnd(0, 9), "flee": false, "gait": 0.0}

func _herd() -> void:
	var c := _grass_at(U.TOWN_R + 15, U.WORLD_R - 70)
	var n := U.rndi(2, 4)
	for i in n:
		var d := _make_deer(i == 0, i == n - 1 and n > 2)
		var p := c + Vector3(U.rnd(-4, 4), 0, U.rnd(-4, 4))
		d.p = p
		d.home = c
		d.to = p
		d.g.position = Vector3(p.x, U.height_at(p.x, p.z), p.z)
		d.g.rotation.y = U.rnd(0, TAU)
		deer.append(d)

func _step_deer(dt: float, t: float, look: bool) -> void:
	for d in deer:
		var g: Node3D = d.g
		if look and not d.flee and G.seen(g.position, 12.0):
			var th = _threat(g.position, 12.0)
			if th != null:
				d.flee = true
				var away: Vector3 = U.flat(g.position - th).normalized()
				d.to = _free_near(g.position + away * 22.0, g.position)
				d.home = d.to
		var to: Vector3 = d.to
		var v := U.flat(to - g.position)
		var dist := v.length()
		if d.wait > 0.0 and not d.flee:
			d.wait -= dt
			if not G.seen(g.position, 4.0):
				continue
			# broute : tête basse, se redresse de temps en temps pour regarder alentour
			d.graze += dt
			var down := clampf(sin(d.graze * 0.6) * 2.0 + 0.6, 0.0, 1.0)
			d.head.rotation.x = lerpf(d.head.rotation.x, down * 1.1, dt * 3.0)
			for l in d.legs:
				l.rotation.x = lerpf(l.rotation.x, 0.0, dt * 6.0)
			continue
		if dist < 0.4:
			d.flee = false
			d.wait = U.rnd(4, 12)
			d.to = _free_near(d.home + Vector3(U.rnd(-6, 6), 0, U.rnd(-6, 6)), g.position)
			continue
		var sp := 7.0 if d.flee else 1.1
		var nxt := g.position + v / dist * minf(dist, sp * dt)
		if U.lake_sd(nxt.x, nxt.z) < 1.0 or not _cell_free(nxt.x, nxt.z):
			d.to = _free_near(d.home + Vector3(U.rnd(-8, 8), 0, U.rnd(-8, 8)), g.position)
			d.wait = 0.5
			d.flee = false
			continue
		var bound := 0.0
		d.gait += dt * (9.0 if d.flee else 4.5)
		if d.flee:
			bound = absf(sin(d.gait)) * 0.35
		g.position = Vector3(nxt.x, U.height_at(nxt.x, nxt.z) + bound, nxt.z)
		var ry := atan2(v.x, v.z)
		g.rotation.y = lerp_angle(g.rotation.y, ry, minf(1.0, dt * 5.0))
		d.head.rotation.x = lerpf(d.head.rotation.x, -0.1, dt * 5.0)
		for i in 4:
			var ph := 0.0 if i == 0 or i == 3 else PI
			d.legs[i].rotation.x = sin(d.gait + ph) * (0.7 if d.flee else 0.4)

## ------------------------------------------------------------------ canards et poissons
static func make_duck(parent: Node3D, k: float, c: int = 0xffd23a, head: int = 0xffd23a) -> Node3D:
	var duck := Node3D.new()
	Gfx.part(duck, Gfx.sph(0.3, 12), c, 0, 0.12, 0, {"outline": k > 0.6}).scale = Vector3(1.2, 0.8, 1)
	Gfx.part(duck, Gfx.sph(0.18, 12), head, 0.25, 0.42, 0, {"outline": k > 0.6})
	Gfx.part(duck, Gfx.cone(0.08, 0.2, 8), 0xff8a1e, 0.45, 0.4, 0, {"outline": false}).rotation.z = -PI / 2
	Gfx.part(duck, Gfx.sph(0.035, 6), 0x111111, 0.33, 0.48, 0.1, {"outline": false, "cast": false})
	Gfx.part(duck, Gfx.sph(0.035, 6), 0x111111, 0.33, 0.48, -0.1, {"outline": false, "cast": false})
	duck.scale = Vector3.ONE * k
	parent.add_child(duck)
	return duck

func _duck_family(l: Dictionary) -> void:
	var p := _lake_point(l, 2.0)
	var mom := make_duck(self, 1.0, 0x8a6a4a, 0x2f8a4a)
	mom.position = p
	var kids := []
	for i in U.rndi(2, 4):
		var kd := make_duck(self, 0.45)
		kd.position = p
		kids.append(kd)
	ducks.append({"mom": mom, "kids": kids, "lake": l, "to": _lake_point(l, 2.0), "trail": [p], "wait": 0.0})

func _step_ducks(dt: float, t: float) -> void:
	for f in ducks:
		var mom: Node3D = f.mom
		if f.wait > 0.0:
			f.wait -= dt
		else:
			var v := U.flat(f.to - mom.position)
			if v.length() < 0.4:
				f.to = _lake_point(f.lake, 2.0)
				f.wait = U.rnd(1, 5)
			else:
				var nxt := mom.position + v.normalized() * minf(v.length(), 0.9 * dt)
				if U.lake_sd(nxt.x, nxt.z) > -1.2:
					f.to = _lake_point(f.lake, 2.0)
				else:
					mom.position = nxt
					# le modèle regarde vers +x
					mom.rotation.y = lerp_angle(mom.rotation.y, atan2(-v.z, v.x), minf(1.0, dt * 3.0))
		mom.position.y = -0.1 + sin(t * 2.0) * 0.03
		var trail: Array = f.trail
		if (trail[0] - mom.position).length() > 0.25:
			trail.push_front(mom.position)
			if trail.size() > 24:
				trail.pop_back()
		for i in f.kids.size():
			var kd: Node3D = f.kids[i]
			var want: Vector3 = trail[mini(trail.size() - 1, 3 + i * 3)]
			var w := U.flat(want - kd.position)
			if w.length() > 0.05:
				kd.position += w * minf(1.0, dt * 2.5)
				kd.rotation.y = lerp_angle(kd.rotation.y, atan2(-w.z, w.x), minf(1.0, dt * 6.0))
			kd.position.y = -0.1 + sin(t * 3.0 + i) * 0.02

func _splash(p: Vector3) -> void:
	var m := Gfx.flat_mat(Color(1, 1, 1), 0.8)
	var g := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	tm.rings = 20
	tm.ring_segments = 4
	g.mesh = tm
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = Vector3(p.x, -0.08, p.z)
	g.scale = Vector3(0.2, 0.05, 0.2)
	add_child(g)
	splashes.append({"g": g, "t": 0.0, "m": m})

func _step_water(dt: float) -> void:
	for s in splashes.duplicate():
		s.t += dt
		var k: float = s.t / 1.4
		s.g.scale = Vector3(0.2 + k * 1.4, 0.05, 0.2 + k * 1.4)
		s.m.albedo_color.a = 0.8 * (1.0 - k)
		if k >= 1.0:
			s.g.queue_free()
			splashes.erase(s)
	if fish != null:
		fish.t += dt / 0.9
		var k: float = fish.t
		var p: Vector3 = fish.a.lerp(fish.b, k)
		var g: Node3D = fish.g
		g.position = Vector3(p.x, -0.1 + sin(k * PI) * 1.3, p.z)
		g.rotation.z = -cos(k * PI) * 1.1
		if k >= 1.0:
			_splash(fish.b)
			g.queue_free()
			fish = null
		return
	fish_t -= dt
	if fish_t > 0.0 or U.LAKES.is_empty():
		return
	fish_t = U.rnd(3, 8)
	var l: Dictionary = U.pick(U.LAKES)
	var a := _lake_point(l, 2.5)
	var ang := U.rnd(0, TAU)
	var b := a + Vector3(cos(ang), 0, sin(ang)) * 1.6
	if U.lake_sd(b.x, b.z) > -1.0:
		return
	_jump(a, b)

## Saut de poisson de a à b (deux points dans l'eau).
func _jump(a: Vector3, b: Vector3) -> void:
	if fish != null:
		fish.g.queue_free()
	var g := Node3D.new()
	add_child(g)
	var c = U.pick([0xff8a3a, 0x9ab4c8, 0xd8c070])
	Gfx.part(g, Gfx.sph(0.16, 8), c, 0, 0, 0, {"outline": false}).scale = Vector3(1.8, 0.8, 0.6)
	Gfx.part(g, Gfx.box(0.04, 0.2, 0.18), c, -0.32, 0, 0, {"outline": false, "cast": false})
	g.rotation.y = atan2(-(b - a).z, (b - a).x)
	g.position = a
	fish = {"g": g, "a": a, "b": b, "t": 0.0}
	_splash(a)

## ------------------------------------------------------------------ saynètes des héros (G.scene_fx)
## Point d'eau devant p, vers dir, à au moins `depth` du bord ; p si rien.
static func water_ahead(p: Vector3, dir: Vector3, depth: float = 1.0) -> Vector3:
	dir = U.flat(dir).normalized()
	for i in range(2, 40):
		var q := p + dir * (i * 0.5)
		if U.lake_sd(q.x, q.z) < -depth:
			return Vector3(q.x, -0.1, q.z)
	return p

## Un poisson saute devant un héros qui regarde le lac.
func jump_near(p: Vector3, dir: Vector3) -> void:
	var a := water_ahead(p, dir, 1.5)
	if a == p:
		return
	var ang := U.rnd(0, TAU)
	var b := a + Vector3(cos(ang), 0, sin(ang)) * 1.6
	if U.lake_sd(b.x, b.z) > -0.6:
		b = a + U.flat(dir).normalized() * 1.6
	_jump(a, b)
	fish_t = 6.0

## Ricochets : `n` ronds dans l'eau, de plus en plus loin.
func skip_stone(p: Vector3, dir: Vector3, n: int) -> void:
	var a := water_ahead(p, dir, 0.3)
	if a == p:
		return
	dir = U.flat(dir).normalized()
	for i in n:
		var q := a + dir * (i * 1.4 + i * i * 0.15)
		if U.lake_sd(q.x, q.z) > -0.3:
			break
		G.later(0.25 + i * 0.22, func(): _splash(q))

## La famille de canards la plus proche (à moins de r) vient vers la rive où se tient p.
func lure_ducks(p: Vector3, r: float = 30.0) -> bool:
	var best = null
	var bd := r
	for f in ducks:
		var d := U.fdist(f.mom.position, p)
		if d < bd:
			bd = d
			best = f
	if best == null:
		return false
	var to := water_ahead(p, best.mom.position - p, 1.3)
	if to != p:
		best.to = to
		best.wait = 0.0
	return true

func ducks_near(p: Vector3, r: float = 30.0) -> bool:
	return ducks.any(func(f): return U.fdist(f.mom.position, p) < r)

func bunny_near(p: Vector3, r: float = 16.0):
	var best = null
	var bd := r
	for b in bunnies:
		var d := U.fdist(b.g.position, p)
		if d < bd:
			bd = d
			best = b
	return best

## Le lapin le plus proche détale loin de p.
func scare_bunny(p: Vector3) -> void:
	var b = bunny_near(p)
	if b == null:
		return
	var away: Vector3 = U.flat(b.g.position - p).normalized()
	if away == Vector3.ZERO:
		away = Vector3.FORWARD
	b.flee = true
	b.to = _free_near(b.g.position + away * 9.0, b.g.position)
	b.wait = 0.0

func deer_near(p: Vector3, r: float = 40.0) -> bool:
	return deer.any(func(d): return U.fdist(d.g.position, p) < r)

## Le papillon le plus proche vient voleter autour de p.
func call_butterfly(p: Vector3) -> void:
	var best = null
	var bd := 1e9
	for b in flies:
		var d := U.fdist(b.home, p)
		if d < bd:
			bd = d
			best = b
	if best != null:
		best.home = p
		best.chk = 20.0

## ------------------------------------------------------------------ boucle
func step(dt: float, t: float) -> void:
	dt = minf(dt, 0.1)
	look_t -= dt
	var look := look_t <= 0.0
	if look:
		look_t = 0.3
	_step_birds(dt, t)
	_step_flies(dt, t)
	_step_bunnies(dt, t, look)
	_step_deer(dt, t, look)
	_step_ducks(dt, t)
	_step_water(dt)
