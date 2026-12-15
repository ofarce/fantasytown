class_name Tex
## Textures « peintes à la main » générées par code (aucun asset) : pierre appareillée,
## planches, chaume, crépi, feuillage, roche, touche de pinceau. Raccordables, en niveaux
## de gris proches du blanc : elles multiplient la couleur du matériau (projection triplanaire).

static var cache := {}

## Taille en unités de monde d'une répétition de la texture.
const WORLD := {"brick": 1.5, "wood": 1.3, "thatch": 1.3, "plaster": 2.6, "leaf": 1.7, "rock": 2.2, "paint": 2.2, "tile": 1.2}

## Cellules jetées sur une grille n×n : (distance² au centre le plus proche, hasard de la cellule).
static func _cells(u: float, v: float, n: int, s: int) -> Vector2:
	var best := 9.0
	var hh := 0.0
	var gx := int(floorf(u * n))
	var gy := int(floorf(v * n))
	for j in range(-1, 2):
		for i in range(-1, 2):
			var cx := gx + i
			var cy := gy + j
			var mx := posmod(cx, n)
			var my := posmod(cy, n)
			var dx := u - (cx + 0.2 + 0.6 * _h(mx, my, s)) / n
			var dy := v - (cy + 0.2 + 0.6 * _h(mx, my, s + 2)) / n
			var dd := dx * dx + dy * dy
			if dd < best:
				best = dd
				hh = _h(mx, my, s + 5)
	return Vector2(best, hh)

static func _h(x: int, y: int, s: int) -> float:
	var n := (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

## Bruit de valeur raccordable (période `per` cellules).
static func _vn(x: float, y: float, per: int, s: int) -> float:
	var xi := int(floorf(x))
	var yi := int(floorf(y))
	var fx := x - xi
	var fy := y - yi
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var x0 := posmod(xi, per)
	var x1 := posmod(xi + 1, per)
	var y0 := posmod(yi, per)
	var y1 := posmod(yi + 1, per)
	return lerpf(lerpf(_h(x0, y0, s), _h(x1, y0, s), fx), lerpf(_h(x0, y1, s), _h(x1, y1, s), fx), fy)

static func _fbm(u: float, v: float, per: int, s: int) -> float:
	return _vn(u * per, v * per, per, s) * 0.5 + _vn(u * per * 2, v * per * 2, per * 2, s + 1) * 0.3 + _vn(u * per * 4, v * per * 4, per * 4, s + 2) * 0.2

## Valeur autour de 1.0 (ombre < 1 < lumière) pour le motif `kind` en (u, v) dans [0, 1[.
static func _val(kind: String, u: float, v: float) -> float:
	match kind:
		"brick":
			var row := int(v * 4.0)
			var fv := v * 4.0 - row
			var cu := u * 2.0 + (0.5 if row % 2 == 1 else 0.0)
			var col := posmod(int(floorf(cu)), 2)
			var fu := cu - floorf(cu)
			var edge := minf(minf(fu, 1.0 - fu) * 0.5, minf(fv, 1.0 - fv) * 0.25)
			if edge < 0.014:
				return 0.5 + 0.1 * _vn(u * 16, v * 16, 16, 7)
			var b := 0.86 + 0.26 * _h(col, row, 3) + 0.14 * (_fbm(u, v, 6, 11) - 0.5)
			if fv < 0.16:
				b += 0.09
			elif fv > 0.84:
				b -= 0.1
			if fu < 0.06:
				b += 0.05
			return b
		"wood":
			var pk := int(u * 4.0)
			var fu := u * 4.0 - pk
			if fu < 0.07:
				return 0.55
			var grain := _vn(u * 48.0, v * 4.0, 4, 5 + pk) - 0.5
			return 0.9 + 0.2 * (_h(pk, 0, 9) - 0.5) + 0.22 * grain + (0.06 if fu < 0.16 else 0.0)
		"thatch":
			var fv := v * 3.0 - floorf(v * 3.0)
			var streak := _vn(u * 40.0, v * 5.0, 5, 21) - 0.5
			return 0.82 + 0.34 * fv * 0.6 + 0.3 * streak
		"plaster":
			return 0.93 + 0.16 * (_fbm(u, v, 4, 31) - 0.5) - 0.06 * smoothstep(0.75, 0.8, _vn(u * 8, v * 8, 8, 33))
		"leaf":
			var best := 9.0
			var gx := int(floorf(u * 5.0))
			var gy := int(floorf(v * 5.0))
			for j in range(-1, 2):
				for i in range(-1, 2):
					var cx := gx + i
					var cy := gy + j
					var px := (cx + 0.2 + 0.6 * _h(posmod(cx, 5), posmod(cy, 5), 41)) / 5.0
					var py := (cy + 0.2 + 0.6 * _h(posmod(cx, 5), posmod(cy, 5), 43)) / 5.0
					var dx := u - px
					var dy := (v - py) * 1.3
					best = minf(best, dx * dx + dy * dy)
			return 0.74 + 0.5 * smoothstep(0.022, 0.0, best) + 0.1 * (_fbm(u, v, 5, 45) - 0.5)
		"noise":
			return _fbm(u, v, 4, 91) / 0.9
		"grass":
			var c1 := _cells(u, v, 9, 71)
			var c2 := _cells(u, v, 4, 75)
			return 0.93 + 0.09 * (c1.y - 0.5) + 0.08 * (c2.y - 0.5) + 0.18 * (_fbm(u, v, 8, 73) - 0.5) + 0.14 * (_vn(u * 24.0, v * 48.0, 8, 77) - 0.5)
		"dirt":
			var ce := _cells(u, v, 7, 81)
			return 0.9 + 0.3 * (_fbm(u, v, 5, 83) - 0.5) + (0.16 * (ce.y - 0.4) if ce.x < 0.0012 else 0.0)
		"cobble":
			var ce := _cells(u, v, 5, 87)
			return 0.52 + smoothstep(0.02, 0.011, ce.x) * (0.42 + 0.3 * ce.y) + 0.1 * (_fbm(u, v, 6, 89) - 0.5)
		"tile":
			var fv := v * 4.0 - floorf(v * 4.0)
			var k := int(v * 4.0)
			if fv < 0.08:
				return 0.55
			return 0.8 + 0.3 * _h(k, int(u * 3.0), 95) + 0.16 * (_fbm(u, v, 5, 97) - 0.5) + 0.22 * (fv - 0.5)
		"rock":
			var cr := absf(_vn(u * 5.0, v * 5.0, 5, 51) - 0.5)
			return 0.82 + 0.3 * (_fbm(u, v, 4, 53) - 0.3) - (0.22 if cr < 0.025 else 0.0)
	return 0.94 + 0.14 * (_fbm(u, v, 3, 61) - 0.5)

## Pixels du motif, partagés par l'albedo et le relief ; les lignes sont réparties sur les cœurs.
static var _px := {}

static func _pixels(kind: String, contrast: float, res: int) -> PackedByteArray:
	var key := "%s|%s|%d" % [kind, contrast, res]
	if _px.has(key):
		return _px[key]
	var rows := []
	rows.resize(res)
	var fill := func(y: int):
		var row := PackedByteArray()
		row.resize(res * 3)
		for x in res:
			var val := 1.0 + (_val(kind, (x + 0.5) / res, (y + 0.5) / res) - 1.0) * contrast
			var t := int(clampf(val * 0.9, 0.0, 1.0) * 255.0)
			row[x * 3] = t
			row[x * 3 + 1] = t
			row[x * 3 + 2] = t
		rows[y] = row
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(fill, res, -1, true))
	var out := PackedByteArray()
	for row in rows:
		out.append_array(row)
	_px[key] = out
	return out

## Prépare toutes les matières au chargement : en créer une en pleine partie fige l'image.
static func warm(contrast: float, res: int, normal_kinds: Array) -> void:
	for kind in WORLD:
		get_tex(kind, contrast, res)
		if normal_kinds.has(kind):
			get_tex(kind, contrast, res, true)
	_px.clear()

## Texture (albedo, et relief si `normal`). `contrast` dose le motif, `res` sa définition.
static func get_tex(kind: String, contrast: float, res: int, normal: bool = false) -> Texture2D:
	var key := "%s|%s|%d|%s" % [kind, contrast, res, normal]
	if cache.has(key):
		return cache[key]
	var img := Image.create_from_data(res, res, false, Image.FORMAT_RGB8, _pixels(kind, contrast, res))
	if normal:
		img.bump_map_to_normal_map(6.0)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	cache[key] = tex
	return tex

## Devine la matière d'après la couleur d'une pièce.
static func kind_for(c: Color) -> String:
	if c.s < 0.2 and c.v > 0.3 and c.v < 0.8:
		return "brick"
	if c.s < 0.32 and c.v >= 0.8:
		return "plaster"
	if c.h > 0.03 and c.h < 0.13 and c.s > 0.3 and c.v < 0.8:
		return "wood"
	if c.h > 0.09 and c.h < 0.17 and c.s > 0.35 and c.v >= 0.7:
		return "thatch"
	if c.h > 0.2 and c.h < 0.46 and c.s > 0.3:
		return "leaf"
	return "paint"
