class_name Fertile
## Terres fertiles (U.FERTILE) : seul sol où se bâtissent fermes et champs d'orge (D.FERTILE).
## `style` choisit leur apparence (planche rendus-da/fertile/, option --fertile=1 à 6) ; dessin au sol dans Style.GROUND_PAINT.
## Dessine aussi les deux gisements végétaux : pré fleuri (ruchers) et rond de sorcière (mandragores).

const STYLES := ["", "grasse", "noire", "sillons", "bles", "enchantee", "bornee"]
static var style := 4

static var mask: ImageTexture = null
const M := 176  # la carte du sol fertile couvre ±M, un texel par unité
## brins d'herbe ordinaires : couleur dans la zone selon le style (noir : pas de brin)
const BLADE := {1: 0x2f7a24, 2: 0x000000, 3: 0x000000, 4: 0x000000, 5: 0x2f9a86, 6: 0x5f9a34}

## Distance signée codée sur un octet (0,5 au bord, plus à l'intérieur), lue par le sol.
static func build_mask(mat: ShaderMaterial) -> void:
	var img := Image.create(2 * M, 2 * M, false, Image.FORMAT_R8)
	for l in U.FERTILE:
		var bb: Rect2 = l.bb
		for z in range(floori(bb.position.y), ceili(bb.end.y)):
			for x in range(floori(bb.position.x), ceili(bb.end.x)):
				if absi(x) < M - 1 and absi(z) < M - 1:
					img.set_pixel(x + M, z + M, Color(clampf(0.5 - U.fert_sd(x + 0.5, z + 0.5) / 16.0, 0, 1), 0, 0))
	mask = ImageTexture.create_from_image(img)
	mat.set_shader_parameter("fert", mask)
	mat.set_shader_parameter("fert_style", style)

## Pendant la pose d'une ferme ou d'un champ : les terres fertiles s'éclairent.
static func highlight(on: bool) -> void:
	if G.world != null and G.world.ground_mat != null:
		G.world.ground_mat.set_shader_parameter("fert_hi", 1.0 if on else 0.0)

## Couleur d'un brin d'herbe ordinaire en ce point (null : pas de brin ici).
static func blade(x: float, z: float, c: Color):
	if not Style.painted() or U.fert_sd(x, z) > 0.0:
		return c
	var h: int = BLADE[style]
	return null if h == 0 else _vary(U.col(h))

static func _vary(c: Color, k: float = 0.14) -> Color:
	return Color.from_hsv(fposmod(c.h + U.rnd(-0.015, 0.015), 1.0), c.s * U.rnd(0.9, 1.05), minf(1.0, c.v * U.rnd(1.0 - k, 1.0 + k)))

static func _at(x: float, z: float, y: float = 0.0) -> Vector3:
	return Vector3(x, U.height_at(x, z) + y, z)

## Points au hasard dans une terre fertile, n par unité carrée, à `m` du bord au moins.
static func _scatter(l: Dictionary, n: float, m: float = 0.2) -> Array:
	var out := []
	var bb: Rect2 = l.bb
	for i in int(bb.get_area() * n):
		var x := U.rnd(bb.position.x, bb.end.x)
		var z := U.rnd(bb.position.y, bb.end.y)
		if U.fert_sd(x, z) < -m and not U.blocked(x, z):
			out.append(Vector2(x, z))
	return out

static func _it(p: Vector3, s: Vector3, c: Color, r: Vector3 = Vector3.ZERO, a = null) -> Dictionary:
	var d := {"p": p, "s": s, "c": c, "r": r}
	if a != null:
		d.a = a
	return d

static func _blade_at(q: Vector2, w: float, h: float, c: Color) -> Dictionary:
	return _it(_at(q.x, q.y, -0.04), Vector3(w, h, w), c, Vector3(U.rnd(-0.2, 0.2), U.rnd(0, TAU), U.rnd(-0.1, 0.1)))

## Végétation des terres fertiles et des gisements végétaux ; bm : maillage du brin d'herbe de World.
static func flora(w: World, bm: Mesh) -> void:
	var blades := []
	var dots := []    # petites boules : fleurs, épis, galets
	var stones := []
	var leaves := []
	var wood := []
	var boxes := []
	var caps := []
	var spikes := []
	if Style.painted():
		for l in U.FERTILE:
			match style:
				1:
					for q in _scatter(l, 7.0):
						blades.append(_blade_at(q, U.rnd(1.0, 1.5), U.rnd(1.2, 2.0), _vary(U.col(0x2c7d22))))
					for q in _scatter(l, 0.5):
						dots.append(_it(_at(q.x, q.y, U.rnd(0.4, 0.6)), Vector3.ONE * U.rnd(0.7, 1.0), U.col(U.pick([0xffffff, 0xf4f0e0, 0xf2b8d8]))))
				2:
					for q in _scatter(l, 0.35, 0.8):
						# pousses par deux, vert tendre
						for s in [-1, 1]:
							var b := _blade_at(q + Vector2(s * 0.07, 0), 1.3, U.rnd(0.7, 1.0), U.col(0x8fd24a))
							b.r = Vector3(0, U.rnd(0, 1), s * -0.45)
							blades.append(b)
					for q in _scatter(l, 0.18):
						stones.append(_it(_at(q.x, q.y, 0.02), Vector3(1.2, 0.7, 1.0) * U.rnd(0.12, 0.26), U.hsl(0.08, 0.12, U.rnd(0.5, 0.66)), Vector3(0, U.rnd(0, 6), 0)))
				3:
					# une pousse tous les 0,9 sur la crête de chaque sillon (pas de 1,5, comme dans le sol)
					var bb: Rect2 = l.bb
					var z := floorf(bb.position.y / 1.5) * 1.5 + 0.375
					while z < bb.end.y:
						var x := bb.position.x
						while x < bb.end.x:
							var q := Vector2(x + U.rnd(-0.12, 0.12), z)
							if U.fert_sd(q.x, q.y) < -0.5 and not U.blocked(q.x, q.y) and randf() < 0.85:
								var s := U.rnd(0.13, 0.2)
								leaves.append(_it(_at(q.x, q.y, s * 0.6), Vector3(s, s * 0.8, s), _vary(U.col(0x74b83a)), Vector3(0, U.rnd(0, 6), 0)))
							x += 0.9
						z += 1.5
				4:
					for q in _scatter(l, 6.0):
						var h := U.rnd(1.3, 2.0)
						var c := _vary(U.col(0xd9a83a))
						blades.append(_blade_at(q, U.rnd(0.7, 1.0), h, c))
						if randf() < 0.45:
							dots.append(_it(_at(q.x, q.y, h * 0.5), Vector3(0.55, 1.5, 0.55), _vary(U.col(0xf0c654)), Vector3(U.rnd(-0.25, 0.25), 0, U.rnd(-0.25, 0.25))))
					for q in _scatter(l, 0.12):
						dots.append(_it(_at(q.x, q.y, 0.75), Vector3(1.3, 0.8, 1.3), U.col(0xe0402c)))
				5:
					for q in _scatter(l, 6.0):
						blades.append(_blade_at(q, U.rnd(1.0, 1.4), U.rnd(1.1, 1.9), _vary(U.col(U.pick([0x2aa08a, 0x2f9a6a, 0x3ab8a8])))))
					for q in _scatter(l, 0.22):
						dots.append(_it(_at(q.x, q.y, U.rnd(0.5, 0.75)), Vector3.ONE * U.rnd(0.9, 1.2), U.col(U.pick([0xd8fff4, 0xbfa8ff, 0x9ff0ff]))))
					_motes(w, l.c, l.r * 0.8, int(l.r), Color(0.9, 2.6, 2.2))
				6:
					for q in _scatter(l, 2.0):
						blades.append(_blade_at(q, 1.2, U.rnd(0.8, 1.2), _vary(U.col(0x5f9a34))))
					_border(l, stones, wood, boxes)
					_scarecrow(l, wood, boxes, dots)
	for d in U.DEPOSITS:
		if d.k == "fleurs":
			_meadow(d, blades, dots, spikes)
		elif d.k == "sorciere":
			_witch_ring(w, d, blades, dots, wood, caps, leaves)
	if Style.grass():
		w.instanced(bm, w.grass_mat, blades, false, false)
	w.instanced(Gfx.sph(0.11, 6), w.vcol_mat(), dots, false, false)
	w.instanced(Gfx.sph(1.0, 8), w.vcol_mat("rock"), stones)
	w.instanced(Gfx.sph(1.0, 8), w.vcol_mat("leaf"), leaves, false)
	w.instanced(Gfx.cyl(1.0, 1.0, 1.0, 8), w.vcol_mat("wood"), wood)
	w.instanced(Gfx.box(1, 1, 1), w.vcol_mat(), boxes)
	w.instanced(Gfx.cone(0.5, 1.0, 12), w.vcol_mat(), caps)
	w.instanced(Gfx.cone(0.09, 0.6, 6), w.vcol_mat(), spikes, false, false)

## Lucioles de couleur, animées avec celles du lac (World.step).
static func _motes(w: World, c: Vector3, r: float, n: int, col: Color) -> void:
	var m := Gfx.glow(col)
	for i in n:
		var f := MeshInstance3D.new()
		f.mesh = Gfx.sph(0.06, 6)
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := U.rnd(0, TAU)
		var q := r * sqrt(randf())
		f.set_meta("c", Vector3(c.x + cos(a) * q, U.rnd(0.7, 1.9), c.z + sin(a) * q))
		f.set_meta("ph", U.rnd(0, 9))
		w.add_child(f)
		w.fireflies.append(f)

## Points du contour, espacés d'environ `step`.
static func _contour(l: Dictionary, step: float) -> Array:
	var out := []
	for lb in l.lobes:
		var n := int(TAU * lb[1] / step)
		for i in n:
			var dir := Vector2.from_angle(TAU * i / n)
			var o: Vector2 = Vector2(l.c.x, l.c.z) + lb[0]
			var r: float = lb[1]
			for k in 3:
				var q := o + dir * r
				r -= U.fert_sd(q.x, q.y)
			var q := o + dir * r
			if absf(r - lb[1]) < 1.2 and absf(U.fert_sd(q.x, q.y)) < 0.2 and not U.blocked(q.x, q.y, 0.3):
				out.append(q)
	return out

## Muret de pierres sèches ébréché, et de loin en loin une borne de bois à ruban.
static func _border(l: Dictionary, stones: Array, wood: Array, boxes: Array) -> void:
	var pts := _contour(l, 0.62)
	for i in pts.size():
		var q: Vector2 = pts[i]
		if i % 11 == 0:
			wood.append(_it(_at(q.x, q.y, 0.65), Vector3(0.1, 1.3, 0.1), U.col(0x8a5a32)))
			boxes.append(_it(_at(q.x, q.y, 1.12), Vector3(0.28, 0.16, 0.28), U.col(0xd8402c), Vector3.ZERO, q))
		elif U.noise(q.x * 0.35, q.y * 0.35) < 0.72:
			var s := U.rnd(0.26, 0.4)
			stones.append(_it(_at(q.x, q.y, s * 0.45), Vector3(s * 1.25, s * 0.85, s), U.hsl(U.rnd(0.08, 0.12), 0.1, U.rnd(0.6, 0.74)), Vector3(0, U.rnd(0, 6), 0)))
			if randf() < 0.45:
				stones.append(_it(_at(q.x, q.y, s * 1.35), Vector3(s, s * 0.6, s * 0.8), U.hsl(0.1, 0.09, U.rnd(0.64, 0.78)), Vector3(0, U.rnd(0, 6), 0), q))

static func _scarecrow(l: Dictionary, wood: Array, boxes: Array, dots: Array) -> void:
	var q := Vector2(l.c.x, l.c.z)
	wood.append(_it(_at(q.x, q.y, 1.0), Vector3(0.08, 2.0, 0.08), U.col(0x7a5030), Vector3.ZERO, q))
	wood.append(_it(_at(q.x, q.y, 1.45), Vector3(0.06, 1.7, 0.06), U.col(0x7a5030), Vector3(0, 0.7, PI / 2), q))
	boxes.append(_it(_at(q.x, q.y, 1.25), Vector3(0.6, 0.75, 0.3), U.col(0xb8402a), Vector3(0, 0.7, 0), q))
	dots.append(_it(_at(q.x, q.y, 2.05), Vector3.ONE * 2.6, U.col(0xe8c878), Vector3.ZERO, q))
	wood.append(_it(_at(q.x, q.y, 2.26), Vector3(0.5, 0.05, 0.5), U.col(0xd0a850), Vector3.ZERO, q))
	wood.append(_it(_at(q.x, q.y, 2.4), Vector3(0.24, 0.26, 0.24), U.col(0xd0a850), Vector3.ZERO, q))

## Point au hasard dans un disque.
static func _disc(d: Dictionary, k: float = 1.0) -> Vector2:
	return Vector2(d.c.x, d.c.z) + Vector2.from_angle(U.rnd(0, TAU)) * sqrt(randf()) * d.r * k

## Pré fleuri : lavandes au centre, coquelicots, marguerites et boutons d'or autour.
static func _meadow(d: Dictionary, blades: Array, dots: Array, spikes: Array) -> void:
	var area: float = PI * d.r * d.r
	for i in int(area * 7):
		blades.append(_blade_at(_disc(d, 1.05), 1.0, U.rnd(0.9, 1.4), _vary(U.col(0x4f9432))))
	for i in int(area * 5):
		var q := _disc(d, 0.62)
		spikes.append(_it(_at(q.x, q.y, U.rnd(0.5, 0.7)), Vector3(1.1, U.rnd(0.8, 1.2), 1.1), _vary(U.col(U.pick([0x8a5ad8, 0x9a6ae0, 0xb48cff]))), Vector3(U.rnd(-0.15, 0.15), 0, U.rnd(-0.15, 0.15))))
	for i in int(area * 7):
		var q := _disc(d, 1.1)
		if Vector2(q.x - d.c.x, q.y - d.c.z).length() < d.r * 0.5 and randf() < 0.8:
			continue
		dots.append(_it(_at(q.x, q.y, U.rnd(0.4, 0.65)), Vector3(1.4, 0.9, 1.4) * U.rnd(0.85, 1.25), U.col(U.pick([0xff5a4a, 0xffffff, 0xffd447, 0xff8ac8, 0xffffff]))))

## Rond de sorcière : couronne de gros champignons à pois, touffes de mandragores au milieu, lueurs violettes.
static func _witch_ring(w: World, d: Dictionary, blades: Array, dots: Array, wood: Array, caps: Array, leaves: Array) -> void:
	for i in int(PI * d.r * d.r * 7):
		blades.append(_blade_at(_disc(d, 0.95), 1.1, U.rnd(0.7, 1.1), _vary(U.col(0x3c5a3a))))
	var n := int(d.r * 5)
	for i in n:
		var a := TAU * i / n + U.rnd(-0.1, 0.1)
		var q: Vector2 = Vector2(d.c.x, d.c.z) + Vector2.from_angle(a) * d.r * U.rnd(0.86, 0.98)
		var s := U.rnd(0.55, 1.15)
		wood.append(_it(_at(q.x, q.y, 0.35 * s), Vector3(0.14 * s, 0.75 * s, 0.14 * s), U.col(0xf0e6d0)))
		caps.append(_it(_at(q.x, q.y, 0.92 * s), Vector3(1.05 * s, 0.62 * s, 1.05 * s), _vary(U.col(U.pick([0x8a3ac0, 0xc83a5a, 0x8a3ac0])), 0.08), Vector3.ZERO, q))
		for k in 5:
			var b := TAU * k / 5.0 + a
			dots.append(_it(_at(q.x + cos(b) * 0.29 * s, q.y + sin(b) * 0.29 * s, 0.9 * s), Vector3(0.8, 0.6, 0.8) * s, U.col(0xfff6e8), Vector3.ZERO, q))
	d["spots"] = []
	for i in int(d.r * 2):
		var q := _disc(d, 0.6)
		d.spots.append([Vector3(q.x, 0, q.y), 0.3])
		for k in 5:
			var b := TAU * k / 5.0
			leaves.append(_it(_at(q.x + cos(b) * 0.2, q.y + sin(b) * 0.2, 0.16), Vector3(0.22, 0.07, 0.11), _vary(U.col(0x4f9a3a)), Vector3(0, -b, 0.5), q))
		dots.append(_it(_at(q.x, q.y, 0.28), Vector3.ONE * 0.9, U.col(0xb48cff), Vector3.ZERO, q))
	_motes(w, d.c, d.r * 0.9, 7, Color(1.9, 0.8, 2.6))
