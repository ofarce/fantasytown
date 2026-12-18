class_name Nav
## Grille 176×176 (cases de 2 unités, de -176 à 176) avec A* natif (AStarGrid2D).
## STATIC : étang, grotte, collines, gisements. OCC : bâtiments. RG : routes.
## Quatre grilles : « marche » (héros, gardes : routes et chemins uniquement, jamais l'herbe),
## « personnel » (feux follets : comme la marche, plus les routes des employés SG et les entrées des employés ENT),
## « libre » (monstres : partout sauf bâtiments), « brèche » (ennemis : bâtiments franchissables mais chers).

const GN := 176
const GH := 176

static var STATIC := PackedByteArray()
static var RG := PackedByteArray()
## chemins de terre hors de la ville (arrivée des héros, abords de la grotte)
static var PW := PackedByteArray()
## routes des employés (réservées aux feux follets)
static var SG := PackedByteArray()
## entrées des employés : case → bâtiment
static var ENT := {}
static var OCC := {}
static var NAVVER := 0
static var dirty := false
static var g_norm: AStarGrid2D
static var g_free: AStarGrid2D
static var g_br: AStarGrid2D
static var g_staff: AStarGrid2D

static func ci(v: float) -> int:
	return clampi(floori((v + GH) / 2.0), 0, GN - 1)

static func ccen(i: int) -> float:
	return 2.0 * i - GH + 1

static func idx_of(p: Vector3) -> int:
	return ci(p.z) * GN + ci(p.x)

static func cell_pos(k: int) -> Vector3:
	return Vector3(ccen(k % GN), 0, ccen(k / GN))

static func _grid() -> AStarGrid2D:
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, GN, GN)
	a.cell_size = Vector2(1, 1)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	a.update()
	return a

static func init_nav() -> void:
	STATIC.resize(GN * GN)
	STATIC.fill(0)
	RG.resize(GN * GN)
	RG.fill(0)
	PW.resize(GN * GN)
	PW.fill(0)
	SG.resize(GN * GN)
	SG.fill(0)
	ENT.clear()
	OCC.clear()
	for j in GN:
		for i in GN:
			var p := Vector3(ccen(i), 0, ccen(j))
			if U.lake_sd(p.x, p.z) < 0.4 or U.hill_h(p.x, p.z) > 0.6 or U.deposit_d(p.x, p.z) < -0.3 or U.fdist(p, U.CAVE_POS) < 6.3:
				STATIC[j * GN + i] = 1
			var outside := absf(p.x) > U.TOWN_R - 1 or absf(p.z) > U.TOWN_R - 1 or U.fdist(p, U.CAVE_POS) < 12
			if outside and U.on_path(p.x, p.z) < 2.3:
				PW[j * GN + i] = 1
	g_norm = _grid()
	g_free = _grid()
	g_br = _grid()
	g_staff = _grid()
	for k in GN * GN:
		_refresh(k)

## Met à jour les trois grilles pour une case.
static func _refresh(k: int) -> void:
	var c := Vector2i(k % GN, k / GN)
	var st := STATIC[k] == 1
	var b = OCC.get(k)
	var solid_n: bool = st or (b != null and not PASSABLE.has(b.id))
	g_norm.set_point_solid(c, solid_n or not walkable(k))
	g_staff.set_point_solid(c, solid_n or not staff_walkable(k))
	g_free.set_point_solid(c, solid_n)
	g_br.set_point_solid(c, st)
	g_br.set_point_weight_scale(c, 14.0 if b != null else 1.0)

static func set_occ(k: int, b) -> void:
	if b == null:
		OCC.erase(k)
	else:
		OCC[k] = b
	_refresh(k)
	NAVVER += 1

static func set_road(k: int, on: bool) -> void:
	RG[k] = 1 if on else 0
	_refresh(k)
	NAVVER += 1

static func set_staff(k: int, on: bool) -> void:
	SG[k] = 1 if on else 0
	_refresh(k)
	NAVVER += 1

## Entrée des employés du bâtiment b sur la case k (b nul : on la retire).
static func set_ent(k: int, b) -> void:
	if k < 0:
		return
	if b == null:
		ENT.erase(k)
	else:
		ENT[k] = b
	_refresh(k)
	NAVVER += 1

const PASSABLE := ["porte", "arene"]
const WALK := 0
const FREE := 1
const BREACH := 2
const STAFF := 3

## case praticable à pied (route, place des bagarres, chemin hors de la ville)
static func walkable(k: int) -> bool:
	if RG[k] or PW[k]:
		return true
	var b = OCC.get(k)
	return b != null and b.id == "arene"

## case praticable par un feu follet : celles de la marche, plus routes et entrées des employés
static func staff_walkable(k: int) -> bool:
	return walkable(k) or SG[k] == 1 or ENT.has(k)

## coût d'une case : -1 = infranchissable
static func ncost(k: int, mode: int) -> float:
	if STATIC[k]:
		return -1
	var b = OCC.get(k)
	if mode == WALK and not walkable(k):
		return -1
	if mode == STAFF and not staff_walkable(k):
		return -1
	if b == null:
		return 1
	if mode == BREACH:
		return 14
	return 1 if PASSABLE.has(b.id) else -1

static func nearest_free(k: int, mode: int) -> int:
	var x0 := k % GN
	var z0 := k / GN
	for r in range(1, 14):
		var best := -1
		var bd := 1e9
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := x0 + dx
				var z := z0 + dz
				if x < 0 or z < 0 or x >= GN or z >= GN:
					continue
				var kk := z * GN + x
				if ncost(kk, mode) == 1:
					var d := dx * dx + dz * dz
					if d < bd:
						bd = d
						best = kk
		if best >= 0:
			return best
	return k

static func clear_line(a: Vector3, b: Vector3, mode: int) -> bool:
	var L := U.fdist(a, b)
	var n := ceili(L / 0.4)
	for i in range(1, n):
		var t := float(i) / n
		var k := idx_of(Vector3(a.x + (b.x - a.x) * t, 0, a.z + (b.z - a.z) * t))
		if ncost(k, mode) != 1:
			return false
	return true

static func find_path(from: Vector3, to: Vector3, mode: int) -> Dictionary:
	# hors des routes (après un combat, par exemple) : on rejoint d'abord la route la plus proche
	if (mode == WALK and not walkable(idx_of(from))) or (mode == STAFF and not staff_walkable(idx_of(from))):
		var ns := nearest_free(idx_of(from), mode)
		if ns != idx_of(from):
			var a := find_path(from, cell_pos(ns), FREE)
			var b := find_path(cell_pos(ns), to, mode)
			# feu follet isolé (route coupée sous lui) : la route voisine ne mène nulle part, il vole jusqu'au but
			if mode == STAFF and not b.exact and U.fdist(b.pts[b.pts.size() - 1], to) > 3:
				return find_path(from, to, FREE)
			return {"pts": a.pts + b.pts, "exact": b.exact}
	var s := idx_of(from)
	var g := idx_of(to)
	var exact := ncost(g, mode) == 1 or (mode == BREACH and ncost(g, mode) > 0)
	if ncost(g, mode) < 0:
		g = nearest_free(g, mode)
	if s == g:
		return {"pts": [to if exact else cell_pos(g)], "exact": exact}
	var grid: AStarGrid2D = [g_norm, g_free, g_br, g_staff][mode]
	var sc := Vector2i(s % GN, s / GN)
	# la case de départ peut être pleine (personnage coincé contre un mur) : on la libère le temps du calcul
	var was_solid := grid.is_point_solid(sc)
	if was_solid:
		grid.set_point_solid(sc, false)
	var ids := grid.get_id_path(sc, Vector2i(g % GN, g / GN))
	if was_solid:
		grid.set_point_solid(sc, true)
	if ids.size() < 2:
		# aucun chemin : à pied, on ne coupe pas à travers l'herbe
		if mode == WALK or mode == STAFF:
			return {"pts": [from], "exact": false}
		return {"pts": [to], "exact": true}
	var raw := []
	for i in range(1, ids.size()):
		raw.append(cell_pos(ids[i].y * GN + ids[i].x))
	if exact:
		raw[raw.size() - 1] = to
	var out := []
	var cur := from
	var i := 0
	while i < raw.size():
		# raccourci cherché à 10 cases au plus : au-delà, chaque essai manqué coûtait une longue ligne à sonder
		var j := mini(raw.size() - 1, i + 10)
		while j > i and not clear_line(cur, raw[j], mode):
			j -= 1
		out.append(raw[j])
		cur = raw[j]
		i = j + 1
	return {"pts": out, "exact": exact}

## Avance vers la cible en suivant le chemin. Renvoie true à l'arrivée, false en route,
## ou (mode brèche) le bâtiment qui bloque le passage.
## lane : décalage vers la droite du sens de marche (héros sur les routes : deux files, on se croise épaule gauche contre épaule gauche).
static func nav_step(obj: Node3D, target: Vector3, speed: float, dt: float, br: bool, free: bool = false, staff: bool = false, lane: float = 0.0):
	var mode := BREACH if br else (FREE if free else (STAFF if staff else WALK))
	# appelé pour chaque marcheur à chaque image : la position n'est lue qu'une fois, les distances sont calculées sur place
	var op := obj.position
	var tx := target.x - op.x
	var tz := target.z - op.z
	if tx * tx + tz * tz < 0.0144:
		return true
	var nav: Dictionary
	if obj.has_meta("nav"):
		nav = obj.get_meta("nav")
	else:
		nav = {}
		obj.set_meta("nav", nav)
	if not nav.has("pts") or nav.mode != mode or nav.ver != NAVVER or U.fdist(nav.goal, target) > 1.5:
		var r := find_path(op, target, mode)
		nav.mode = mode
		nav.pts = r.pts
		nav.exact = r.exact
		nav.i = 0
		nav.goal = target
		nav.ver = NAVVER
		nav.from = op
	var pts: Array = nav.pts
	var ni: int = nav.i
	var last := ni >= pts.size() - 1
	var wp: Vector3 = target if (last and nav.exact) else pts[ni]
	if lane != 0.0 and mode == WALK and not (last and nav.exact):
		# file de droite : point de passage décalé à droite du tronçon (dernier tronçon vers une cible exacte : au centre)
		var prev: Vector3 = pts[ni - 1] if ni > 0 else nav.get("from", op)
		var sx := wp.x - prev.x
		var sz := wp.z - prev.z
		if sx * sx + sz * sz < 0.25 and ni + 1 < pts.size():
			var nx: Vector3 = pts[ni + 1]
			sx = nx.x - wp.x
			sz = nx.z - wp.z
		var sl := sqrt(sx * sx + sz * sz)
		if sl > 0.01:
			wp = Vector3(wp.x - sz / sl * lane, wp.y, wp.z + sx / sl * lane)
	if br:
		var occ = OCC.get(idx_of(wp))
		if occ != null and occ.hp > 0 and U.fdist(op, wp) < 2.4:
			return occ
	var dx := wp.x - op.x
	var dz := wp.z - op.z
	var L := sqrt(dx * dx + dz * dz)
	if L < 0.12:
		if not last:
			nav.i = ni + 1
			return false
		return true
	var k := minf(speed * dt, L) / L
	dx *= k
	dz *= k
	# une seule écriture de la position et, si besoin, de l'orientation : chacune se propage à toutes les pièces
	var np := Vector3(op.x + dx, 0.0, op.z + dz)
	np.y = U.height_at(np.x, np.z)
	if not G.BRIDGES.is_empty():
		np.y += G.bridge_lift(np, Vector3(dx, 0, dz))
	obj.position = np
	var ry := obj.rotation.y
	var dy := wrapf(atan2(dx, dz) - ry, -PI, PI)
	if absf(dy) > 0.002:
		obj.rotation.y = ry + dy * minf(1, dt * 12)
	return false

## free : monstres seulement. Tous les autres restent sur les routes ; staff : feux follets (routes des employés en plus).
static func move_to(obj: Node3D, target: Vector3, speed: float, dt: float, free: bool = false, staff: bool = false, lane: float = 0.0) -> bool:
	var r = nav_step(obj, target, speed, dt, false, free, staff, lane)
	return r is bool and r
