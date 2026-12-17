class_name U
## Utilitaires : hasard, bruit, distances, hauteur du terrain, constantes du monde.

## demi-côté de la zone constructible (carré centré sur l'origine)
const TOWN_R := 108.0
## demi-côté du terrain modelé (au-delà : sol plat lointain)
const WORLD_R := 280.0
## Carte : positions clés tirées par MapGen.gen() (graine 0 = carte classique).
static var SEED := 0
static var SPAWN := Vector3(-134, 0, 34)
static var CAVE_POS := Vector3(38, 0, -38)
static var TOWN_C := Vector3(0, 0, 2)
## route principale : rangée RZ, de l'entrée ouest jusqu'à la colonne RX qui file vers la grotte
static var RZ := 3
static var RX := 33
static var ROAD_W := Vector3(-109, 0, 3)
static var ROAD_E := Vector3(33, 0, 3)
static var ROAD_IN := Vector3(-107, 0, 3)
## lac du canard et des lucioles
static var POND := Vector3(-30, 0, -26)
## lacs : {c, lobes: [[Vector2 décalage, rayon]], wob, bb: Rect2} ; collines : {c, r, h, ax (Vector2), k (étirement), bb}
static var LAKES: Array = []
static var HILLS: Array = []
## gisements : {k: "pierre" | "bois" | "fer" | "fleurs" | "sorciere", c, r} ; ni bâtiment ni route dessus, D.DEPOSIT à côté
static var DEPOSITS: Array = []
## terres fertiles (fermes et champs d'orge), même format que les lacs
static var FERTILE: Array = []
## décalage du bruit des reliefs lointains
static var OFF := Vector2.ZERO
## graine demandée pour la prochaine partie (bouton « Autre carte ») ; -1 = au hasard
static var NEXT_SEED := -1

## Segments de chemin de terre (pour la hauteur et la couleur du terrain).
static var PATHS: Array = []

static func rnd(a: float, b: float) -> float:
	return randf_range(a, b)

static func rndi(a: int, b: int) -> int:
	return randi_range(a, b)

static func pick(a: Array):
	return a[randi() % a.size()]

static func fdist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

static func cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)

static func col(hex: int) -> Color:
	return Color.hex((hex << 8) | 0xff)

static func hsl(h: float, s: float, l: float) -> Color:
	# conversion HSL -> RVB (comme Color.setHSL de three.js)
	var c := (1.0 - absf(2.0 * l - 1.0)) * s
	var hp := fposmod(h, 1.0) * 6.0
	var x := c * (1.0 - absf(fmod(hp, 2.0) - 1.0))
	var rgb: Array = [[c, x, 0.0], [x, c, 0.0], [0.0, c, x], [0.0, x, c], [x, 0.0, c], [c, 0.0, x]][mini(int(hp), 5)]
	var m := l - c / 2.0
	return Color(rgb[0] + m, rgb[1] + m, rgb[2] + m)

static func hash2(x: float, z: float) -> float:
	var s := sin(x * 127.1 + z * 311.7) * 43758.5453
	return s - floor(s)

static func noise(x: float, z: float) -> float:
	var xi := floorf(x)
	var zi := floorf(z)
	var xf := x - xi
	var zf := z - zi
	var u := xf * xf * (3 - 2 * xf)
	var v := zf * zf * (3 - 2 * zf)
	var a := hash2(xi, zi)
	var b := hash2(xi + 1, zi)
	var c := hash2(xi, zi + 1)
	var d := hash2(xi + 1, zi + 1)
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

static func fbm(x: float, z: float) -> float:
	return noise(x, z) * 0.6 + noise(x * 2.1, z * 2.1) * 0.3 + noise(x * 4.3, z * 4.3) * 0.1

static func sstep(x: float, a: float, b: float) -> float:
	# smoothstep façon three.js (x, min, max)
	if x <= a: return 0.0
	if x >= b: return 1.0
	var t := (x - a) / (b - a)
	return t * t * (3 - 2 * t)

static func seg_dist(px: float, pz: float, a: Vector3, b: Vector3) -> float:
	var abx := b.x - a.x
	var abz := b.z - a.z
	var t := clampf(((px - a.x) * abx + (pz - a.z) * abz) / (abx * abx + abz * abz), 0, 1)
	return Vector2(px - a.x - abx * t, pz - a.z - abz * t).length()

static func on_path(x: float, z: float) -> float:
	var d := 99.0
	for s in PATHS:
		d = minf(d, seg_dist(x, z, s[0], s[1]))
	return d

## Distance signée au bord du lac le plus proche (négative dans l'eau, 99 au loin).
static func lake_sd(x: float, z: float) -> float:
	return _blob_sd(LAKES, x, z)

## Idem pour les terres fertiles (négative dedans).
static func fert_sd(x: float, z: float) -> float:
	return _blob_sd(FERTILE, x, z)

## Le carré centré en p de demi-côté h tient-il tout entier sur une terre fertile ?
static func fertile_ok(p: Vector3, h: float) -> bool:
	var n := ceili(h)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			if fert_sd(p.x + h * i / n, p.z + h * j / n) > 0.3:
				return false
	return true

static func _blob_sd(list: Array, x: float, z: float) -> float:
	var d := 99.0
	for l in list:
		if not l.bb.has_point(Vector2(x, z)):
			continue
		for lb in l.lobes:
			d = minf(d, Vector2(x - l.c.x - lb[0].x, z - l.c.z - lb[0].y).length() - lb[1])
		if l.wob > 0.0 and d < 4.0:
			d += (noise(x * 0.32, z * 0.32) - 0.5) * l.wob
	return d

## Hauteur ajoutée par les collines de la ville.
static func hill_h(x: float, z: float) -> float:
	var h := 0.0
	for c in HILLS:
		if not c.bb.has_point(Vector2(x, z)):
			continue
		var v := Vector2(x - c.c.x, z - c.c.z)
		var a: Vector2 = c.ax
		var t: float = Vector2(v.dot(a), v.dot(a.orthogonal()) * c.k).length() / c.r
		if t < 1.0:
			var b: float = 1.0 - t * t
			h += c.h * b * b * (0.8 + 0.4 * fbm(x * 0.18 + 7, z * 0.18))
	return h

## Creux des lacs : le terrain passe sous l'eau (-0,12) un peu au-delà du bord nominal.
static func lake_dip(x: float, z: float) -> float:
	var sd := lake_sd(x, z)
	if sd > 1.3:
		return 0.0
	return 1.3 * (1.0 - sstep(sd, -3.0, 1.3))

## Relief lointain : collines ondulées puis crêtes montagneuses (r = distance au carré de la ville).
static func mountain(x: float, z: float, r: float) -> float:
	var h := fbm(x * 0.05 + OFF.x, z * 0.05 + OFF.y) * 16 - 1.5
	# crêtes : bruit « plissé » qui ne monte qu'au-delà de la première ceinture de collines
	var rg := 1.0 - absf(2.0 * fbm(x * 0.022 + OFF.y + 40, z * 0.022 + OFF.x) - 1.0)
	h += rg * rg * rg * 30.0 * sstep(r, TOWN_R + 26, TOWN_R + 95)
	# le relief retombe au bord du terrain modelé
	return h * (1.0 - sstep(r, WORLD_R - 45, WORLD_R - 4))

## Hauteurs des sommets du maillage du terrain (World.build_terrain), HN + 1 par côté ;
## height_at interpole sur les mêmes triangles que ceux du rendu, au lieu de recalculer le bruit.
static var HGRID := PackedFloat32Array()
const HN := 300

static func height_at(x: float, z: float) -> float:
	if HGRID.is_empty():
		return height_raw(x, z)
	var gx := (x + WORLD_R) * HN / (WORLD_R * 2)
	var gz := (z + WORLD_R) * HN / (WORLD_R * 2)
	if gx < 0.0 or gz < 0.0 or gx >= HN or gz >= HN:
		return height_raw(x, z)
	var i := int(gx)
	var j := int(gz)
	var fx := gx - i
	var fz := gz - j
	var a := j * (HN + 1) + i
	var hb := HGRID[a + 1]
	var hc := HGRID[a + HN + 1]
	# mêmes triangles que le maillage : (a, b, c) puis (b, d, c)
	if fx + fz <= 1.0:
		var ha := HGRID[a]
		return ha + (hb - ha) * fx + (hc - ha) * fz
	var hd := HGRID[a + HN + 2]
	return hd + (hc - hd) * (1.0 - fx) + (hb - hd) * (1.0 - fz)

## Hauteur exacte (bruit), pour construire le maillage du terrain.
static func height_raw(x: float, z: float) -> float:
	var r := maxf(absf(x), absf(z))
	var k := sstep(r, TOWN_R + 6, TOWN_R + 58)
	var h := (fbm(x * 0.2, z * 0.2) - 0.5) * 0.12
	if k > 0.0:
		var pk := sstep(on_path(x, z), 2.5, 9) if PATHS.size() else 1.0
		# le relief lointain s'aplanit autour des lacs pour qu'ils restent en eau
		var lk := sstep(lake_sd(x, z), 1.0, 16.0) if LAKES.size() else 1.0
		h = maxf(lk * pk * k * mountain(x, z, r) + (1 - k) * h, -0.05)
	if HILLS.size():
		h += hill_h(x, z)
	if LAKES.size():
		h -= lake_dip(x, z)
	return h

## Eau ou colline en ce point (marge m autour de l'eau).
static func rough(x: float, z: float, m: float = 1.0) -> bool:
	return lake_sd(x, z) < m or hill_h(x, z) > 0.12

## Terrain constructible sur le carré centré en p de demi-côté h (ni eau ni colline).
static func land_ok(p: Vector3, h: float) -> bool:
	if on_deposit(p, h):
		return false
	var area := Rect2(p.x - h - 1.5, p.z - h - 1.5, 2 * h + 3, 2 * h + 3)
	var near := false
	for f in LAKES + HILLS:
		if f.bb.intersects(area):
			near = true
			break
	if not near:
		return true
	var n := maxi(1, ceili(h))
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			if rough(p.x + h * i / n, p.z + h * j / n):
				return false
	return true

## Distance au bord du gisement le plus proche (d'une sorte donnée si k n'est pas vide).
static func deposit_d(x: float, z: float, k: String = "") -> float:
	var d := 99.0
	for g in DEPOSITS:
		if k == "" or g.k == k:
			d = minf(d, Vector2(x - g.c.x, z - g.c.z).length() - g.r)
	return d

## Le carré centré en p de demi-côté h empiète-t-il sur un gisement ?
static func on_deposit(p: Vector3, h: float) -> bool:
	for g in DEPOSITS:
		var q := Vector2(clampf(g.c.x, p.x - h, p.x + h), clampf(g.c.z, p.z - h, p.z + h))
		if q.distance_to(Vector2(g.c.x, g.c.z)) < g.r:
			return true
	return false

## Un gisement de la sorte k touche-t-il presque le carré centré en p (écart au plus reach) ?
## Un lac à moins de `reach` du bord du carré centré en p de demi-côté h ? (bains)
static func near_water(p: Vector3, h: float, reach: float) -> bool:
	var n := ceili(h)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			if absi(i) != n and absi(j) != n:
				continue
			if lake_sd(p.x + i * h / n, p.z + j * h / n) < reach:
				return true
	return false

static func near_deposit(p: Vector3, h: float, k: String, reach: float = 4.0) -> bool:
	for g in DEPOSITS:
		if g.k != k:
			continue
		var q := Vector2(clampf(g.c.x, p.x - h, p.x + h), clampf(g.c.z, p.z - h, p.z + h))
		if q.distance_to(Vector2(g.c.x, g.c.z)) < g.r + reach:
			return true
	return false

static func blocked(x: float, z: float, r: float = 0.0) -> bool:
	return deposit_d(x, z) < r or on_path(x, z) < 2.4 + r or lake_sd(x, z) < 0.6 + r or Vector2(x - CAVE_POS.x, z - CAVE_POS.z).length() < 9 + r

static func ease_back(k: float) -> float:
	var c := 1.9
	return 1 + (c + 1) * pow(k - 1, 3) + c * pow(k - 1, 2)

static func face(obj: Node3D, p: Vector3) -> void:
	obj.rotation.y = atan2(p.x - obj.position.x, p.z - obj.position.z)
