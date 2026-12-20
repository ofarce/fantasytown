class_name MapGen
## Carte de départ tirée d'une graine : position de la route et de la grotte, collines et lacs.
## Graine 0 : la carte classique (route en z = 3, grotte au nord-est, un étang), utilisée par les tests.

static var rng := RandomNumberGenerator.new()

static func gen(seed_v: int) -> void:
	U.SEED = seed_v
	U.HGRID = PackedFloat32Array()
	U.LAKES = []
	U.HILLS = []
	U.DEPOSITS = []
	U.FERTILE = []
	U.OFF = Vector2.ZERO
	if seed_v == 0:
		_layout(3, Vector3(38, 0, -38), 34)
		U.POND = Vector3(-30, 0, -26)
		_add_lake(U.POND, [[Vector2.ZERO, 5.3]], 0.0)
		# reliefs fixes, hors de la ville d'origine (les positions des tests restent libres)
		rng.seed = 7
		var fixed := [[U.POND, 6.8]]
		# gisements fixes, juste derrière les emplacements des tests (mine, bûcheron, carrière)
		for g in [["fer", Vector3(16, 0, 12.5), 2.5], ["bois", Vector3(-20, 0, -7.5), 3.5], ["pierre", Vector3(-8, 0, -7.5), 3.0],
				["sorciere", Vector3(43, 0, -4), 2.6], ["fleurs", Vector3(43.5, 0, -16), 3.0]]:
			_add_deposit(g[0], g[1], g[2], fixed)
		# terres fertiles : sous la ferme et le champ des tests, et une libre plus au sud
		_add_fertile(Vector3(-31, 0, -9), [[Vector2.ZERO, 11.0], [Vector2(4.2, 7.8), 7.2], [Vector2(-3.6, 7.8), 7.8]], fixed)
		_add_fertile(Vector3(-6, 0, 27), [[Vector2.ZERO, 10.2], [Vector2(9.6, 2.4), 7.8]], fixed)
		for i in 7:
			_try_hill(fixed, true)
		for i in 2:
			_try_lake(fixed, true, true)
		for i in 4:
			_try_lake(fixed, false)
		for k in ["pierre", "bois", "bois", "fer", "fleurs", "sorciere"]:
			_try_deposit(k, fixed, false)
		for i in 2:
			_try_fertile(fixed, false)
		return
	rng.seed = seed_v
	U.OFF = Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))
	# route principale : une rangée impaire, la grotte au nord ou au sud, assez loin de la route
	var rz := rng.randi_range(-5, 6) * 2 + 1
	var side := -1 if rng.randf() < 0.5 else 1
	var cz := rz + side * rng.randf_range(34, 42)
	if absf(cz) > 44:
		side = -side
		cz = rz + side * rng.randf_range(34, 42)
	var cave := Vector3(rng.randf_range(28, 42), 0, clampf(cz, -44, 44))
	_layout(rz, cave, rng.randf_range(26, 38) * (1 if rng.randf() < 0.75 else -1))
	# lacs et collines dans la ville, puis lacs au-delà
	var spots := []
	for i in rng.randi_range(3, 5):
		_try_lake(spots, true)
	# terres fertiles et gisements : le premier de chaque sorte près de la route principale
	_try_fertile(spots, true)
	for k in ["fer", "bois", "pierre", "sorciere", "fleurs"]:
		_try_deposit(k, spots, true)
	for i in 3:
		_try_fertile(spots, false)
	for k in ["pierre", "bois", "bois", "fer", "fleurs", "sorciere"]:
		_try_deposit(k, spots, false)
	for i in rng.randi_range(8, 12):
		_try_hill(spots)
	for i in rng.randi_range(4, 7):
		_try_lake(spots, false)
	U.POND = U.LAKES[0].c if U.LAKES.size() else Vector3(-30, 0, -26)

## Positions clés à partir de la rangée de route, de la grotte et du décalage du point d'arrivée.
static func _layout(rz: int, cave: Vector3, spawn_dz: float) -> void:
	U.RZ = rz
	U.CAVE_POS = cave
	U.TOWN_C = Vector3(0, 0, rz - 1)
	# l'entrée de la grotte regarde la ville (comme dans Cave) ; la colonne de route y mène tout droit
	var ent := cave + U.flat(U.TOWN_C - cave).normalized() * 7.4
	U.RX = int(floorf(ent.x / 2.0)) * 2 + 1
	U.ROAD_W = Vector3(-U.TOWN_R - 1, 0, rz)
	U.ROAD_E = Vector3(U.RX, 0, rz)
	U.ROAD_IN = Vector3(-U.TOWN_R + 1, 0, rz)
	U.SPAWN = Vector3(-U.TOWN_R - 26, 0, rz + spawn_dz)

static func _bb(c: Vector3, r: float) -> Rect2:
	return Rect2(c.x - r - 4, c.z - r - 4, 2 * r + 8, 2 * r + 8)

static func _add_lake(c: Vector3, lobes: Array, wob: float) -> void:
	var r := 0.0
	for lb in lobes:
		r = maxf(r, lb[0].length() + lb[1])
	U.LAKES.append({"c": c, "lobes": lobes, "wob": wob, "bb": _bb(c, r + wob), "r": r})

## Un emplacement libre : loin des routes, de la grotte, du centre et des autres reliefs.
static func _clear(c: Vector3, r: float, spots: Array, town: bool) -> bool:
	var paths := [[U.ROAD_W, U.ROAD_E], [U.ROAD_E, Vector3(U.RX, 0, U.CAVE_POS.z)], [U.SPAWN, U.ROAD_W]]
	for s in paths:
		if U.seg_dist(c.x, c.z, s[0], s[1]) < r + (6.0 if town else 10.0):
			return false
	if U.fdist(c, U.CAVE_POS) < r + 15 or U.fdist(c, U.TOWN_C) < r + 15:
		return false
	for s in spots:
		if U.fdist(c, s[0]) < r + s[1] + 5:
			return false
	return true

## outer : hors du carré de la ville d'origine (carte classique)
static func _pos(town: bool, outer: bool = false) -> Vector3:
	var m := U.TOWN_R - 4
	if town:
		for t in 40:
			var p := Vector3(rng.randf_range(-m, m - 2), 0, rng.randf_range(-m, m))
			if not outer or maxf(absf(p.x), absf(p.z)) > 70:
				return p
	# au-delà de la ville, dans les vallées du relief lointain
	var far := U.TOWN_R + 110
	for t in 40:
		var p := Vector3(rng.randf_range(-far, far), 0, rng.randf_range(-far, far))
		if maxf(absf(p.x), absf(p.z)) > U.TOWN_R + 18:
			return p
	return Vector3(U.TOWN_R + 40, 0, 0)

static func _try_lake(spots: Array, town: bool, outer: bool = false) -> void:
	for t in 60:
		var c := _pos(town, outer)
		var r0 := rng.randf_range(4.5, 7.5) if town else rng.randf_range(6, 12)
		var lobes := [[Vector2.ZERO, r0]]
		var a := rng.randf_range(0, TAU)
		for i in rng.randi_range(1, 3):
			a += rng.randf_range(0.8, 2.2)
			var lr := r0 * rng.randf_range(0.5, 0.85)
			lobes.append([Vector2(cos(a), sin(a)) * (r0 * rng.randf_range(0.5, 0.9)), lr])
		var r := 0.0
		for lb in lobes:
			r = maxf(r, lb[0].length() + lb[1])
		if _clear(c, r + 1.5, spots, town):
			_add_lake(c, lobes, 1.6)
			spots.append([c, r + 1.5])
			return

## Colline de la ville : butte ronde, crête allongée ou grand massif rocheux.
static func _try_hill(spots: Array, outer: bool = false) -> void:
	for t in 60:
		var c := _pos(true, outer)
		var roll := rng.randf()
		var r := rng.randf_range(6, 10)
		var h := rng.randf_range(4.0, 7.5)
		var k := rng.randf_range(1.0, 1.7)
		if roll < 0.3:
			# crête : longue et étroite
			r = rng.randf_range(11, 16)
			k = rng.randf_range(2.2, 3.2)
			h = rng.randf_range(5.0, 8.0)
		elif roll < 0.5:
			# massif : large et haut
			r = rng.randf_range(11, 15)
			h = rng.randf_range(8.0, 12.0)
			k = rng.randf_range(1.0, 1.4)
		if not _clear(c, r, spots, true):
			continue
		var a := rng.randf_range(0, TAU)
		U.HILLS.append({"c": c, "r": r, "h": h, "ax": Vector2(cos(a), sin(a)), "k": k, "bb": _bb(c, r)})
		spots.append([c, r])
		return

const DEPOSIT_R := {"pierre": [2.8, 3.6], "bois": [3.2, 4.4], "fer": [2.3, 2.9], "fleurs": [2.8, 3.6], "sorciere": [2.4, 3.0]}

static func _add_fertile(c: Vector3, lobes: Array, spots: Array) -> void:
	var r := 0.0
	for lb in lobes:
		r = maxf(r, lb[0].length() + lb[1])
	U.FERTILE.append({"c": c, "lobes": lobes, "wob": 1.2, "bb": _bb(c, r + 1.2), "r": r})
	spots.append([c, r])

## Terre fertile : deux ou trois lobes, de quoi poser quatre à huit fermes ou champs ; near : au bord de la route principale.
static func _try_fertile(spots: Array, near: bool) -> void:
	for t in 240:
		var c := _pos(true)
		var r0 := rng.randf_range(9.5, 12.5)
		var a := rng.randf_range(0, TAU)
		var lobes := [[Vector2.ZERO, r0]]
		for i in rng.randi_range(1, 2):
			a += rng.randf_range(1.2, 2.6)
			lobes.append([Vector2.from_angle(a) * r0 * rng.randf_range(0.6, 0.9), r0 * rng.randf_range(0.6, 0.8)])
		var r := 0.0
		for lb in lobes:
			r = maxf(r, lb[0].length() + lb[1])
		if near:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			c = Vector3(rng.randf_range(U.ROAD_W.x + 22, U.ROAD_E.x - 26), 0, U.RZ + side * (r0 + rng.randf_range(0.0, 2.0)))
		var m := U.TOWN_R - r - 1
		if maxf(absf(c.x), absf(c.z)) > m or U.fdist(c, U.CAVE_POS) < r + 13 or (not near and not _clear(c, r - 3.0, spots, true)):
			continue
		if spots.any(func(s): return U.fdist(c, s[0]) < r + s[1] + 1.5):
			continue
		_add_fertile(c, lobes, spots)
		return

static func _add_deposit(k: String, c: Vector3, r: float, spots: Array) -> void:
	U.DEPOSITS.append({"k": k, "c": c, "r": r})
	spots.append([c, r + 3.0])

## Gisement de la ville sur terrain plat ; near : tout près de la route principale (sinon n'importe où en ville).
static func _try_deposit(k: String, spots: Array, near: bool) -> void:
	for t in 160:
		var c := _pos(true)
		var r := rng.randf_range(DEPOSIT_R[k][0], DEPOSIT_R[k][1])
		if near and t < 120:
			# récoltés à la main : assez près pour que la fonderie ou la scierie tienne au bord de la route (D.REACH_HAND)
			# de part et d'autre de la route principale, à quelques pas
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			c = Vector3(rng.randf_range(U.ROAD_W.x + 12, U.ROAD_E.x - 4), 0, U.RZ + side * (r + rng.randf_range(9.5, 12.0 if D.HARVEST.has(k) else 18.0)))
		if not _clear(c, r + 3.0, spots, true) or U.rough(c.x, c.z, r + 4.0) or U.hill_h(c.x, c.z) > 0:
			continue
		_add_deposit(k, c, r, spots)
		return
