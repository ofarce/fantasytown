class_name Save
## Sauvegarde et chargement : un fichier texte `user://sauvegarde.txt` (format `var_to_str`, sans objet).
## On garde la carte (graine), la caisse, les recherches, la ville (bâtiments, routes, rus, ponts) et le donjon
## (monstres, rang). Les héros en ville, leurs bourses et les combats en cours ne sont pas gardés : de nouveaux
## arrivent. Les employés et transporteurs sont réaffectés d'office (`G.assign_jobs`).
## Chargement : on mémorise les données (`pending`), on relance la scène, `main._ready` appelle `apply`.

const PATH := "user://sauvegarde.txt"
const VERSION := 1

static var pending := {}
## test (`--savetest`) : état attendu après rechargement
static var expect := {}
static var reloaded := false

## Champs simples de G recopiés tels quels.
const SCALARS := ["gold", "food", "food_t", "day", "pay_t", "entry_fee", "rep", "earned", "wave", "waves_won",
	"tales", "tales_total", "rare", "rare_total", "epic", "epic_total", "first_hero", "faction", "town_lv", "beer_start"]
const DICTS := ["research", "studies", "paused", "unlocked", "promos", "mats", "legends", "legend_seen", "crep", "harvested", "built", "income", "outgo"]

static func exists() -> bool:
	return FileAccess.file_exists(PATH)

static func _plain(v):
	# les valeurs gardées doivent être de pures données
	return v.duplicate(true) if (v is Dictionary or v is Array) else v

static func save() -> bool:
	if not G.started or G.over or G.cave == null:
		G.message("Rien à sauvegarder pour l'instant.")
		return false
	var d := {"version": VERSION, "seed": U.SEED}
	for k in SCALARS:
		d[k] = _plain(G.get(k))
	for k in DICTS:
		d[k] = _plain(G.get(k))
	d["beer"] = G.beer
	d["cam"] = [G.main.cam_target, G.main.yaw, G.main.zoom]
	var roads := []
	for k in G.ROADS:
		if not G.ROADS[k].main:
			roads.append(k)
	d["roads"] = roads
	d["sroads"] = G.SROADS.keys()
	var canals := []
	for k in G.CANALS:
		var cc: Dictionary = G.CANALS[k]
		canals.append([cc.c, cc.flow, cc.turn])
	d["canals"] = canals
	var bridges := []
	for k in G.BRIDGES:
		bridges.append([k, G.BRIDGES[k].axis])
	d["bridges"] = bridges
	var bl := []
	for b in G.buildings:
		bl.append({"id": b.id, "x": b.pos.x, "z": b.pos.z, "face": b.face_a, "lv": b.lv, "paid": b.paid,
			"inp": b.inp, "out": b.out, "tap": b.tap, "mix": b.mix.duplicate(), "orders": b.orders.duplicate(),
			"accept": b.accept.duplicate(), "etals": b.etals.duplicate(true), "store": b.store.duplicate(), "res_store": b.res_store.duplicate()})
	d["buildings"] = bl
	var fl := []
	for f in G.cave.floors:
		fl.append({"on": f.on, "tries": f.tries, "wins": f.wins, "m": f.m.map(func(m): return [m.level, m.name])})
	d["cave"] = {"xp": G.cave.xp, "lvl": G.cave.lvl, "spont": G.cave.spont, "floors": fl}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		G.message("Sauvegarde impossible (%s)." % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(var_to_str(d))
	f.close()
	G.message("Partie sauvegardée.", 2)
	return true

## Lit le fichier ; renvoie {} s'il manque ou s'il est illisible.
static func read() -> Dictionary:
	if not exists():
		return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = str_to_var(f.get_as_text())
	f.close()
	if not (d is Dictionary) or d.get("version", 0) != VERSION:
		return {}
	return d

## Demande le chargement : la scène est relancée sur la carte sauvegardée, puis `apply` rebâtit la ville.
static func load_game() -> bool:
	var d := read()
	if d.is_empty():
		G.message("Aucune sauvegarde utilisable.")
		return false
	pending = d
	U.NEXT_SEED = int(d.seed)
	# l'ancienne scène ne doit plus rien animer pendant qu'on la remplace
	G.main.set_process(false)
	G.main.get_tree().reload_current_scene()
	return true

## Appelé par `main._ready` une fois le monde, l'interface et la navigation prêts.
static func apply() -> void:
	var d := pending
	pending = {}
	if d.is_empty():
		return
	G.started = true
	G.hud.start_screen.visible = false
	Fx.set_music(not G.muted)
	# les coûts de pose passent par la caisse : on la rétablit à la fin
	for c in d.roads:
		G.add_road(G.cell_of(_cell(c)))
	for c in d.sroads:
		G.add_staff_road(G.cell_of(_cell(c)))
	for c in d.canals:
		Canal.put(c[0], Vector2i(c[1]))
	for c in d.canals:
		if c[2]:
			G.CANALS[G.rkey(c[0])].turn = true
			Canal._redraw_around(c[0])
	for br in d.bridges:
		G.add_bridge(G.cell_of(_cell(br[0])))
	G.compute_net()
	Site.instant = true
	var auto: bool = G.auto_entry
	G.auto_entry = false  # modes de test : les routes et maisons sont déjà dans la sauvegarde
	for e in d.buildings:
		var nb := Building.new(e.id, e.x, e.z)
		nb.paid = e.paid
		if not Site.FIXED.has(e.id):
			nb.set_facing(e.face)
		nb.lv = e.lv
		nb.inp = e.inp
		nb.out = e.out
		nb.tap = e.tap
		nb.mix = e.mix
		nb.orders = e.orders
		nb.accept = e.accept
		if e.etals.size():
			nb.etals = e.etals
		nb.store = e.store
		nb.res_store = e.res_store
		G.buildings.append(nb)
		if nb.lv > 1:
			Site.grow(nb, false)
		nb.draw_stock()
	Site.instant = false
	# test de sauvegarde : tout est déjà dans le fichier, on ne laisse rien se poser d'office
	G.auto_entry = auto and expect.is_empty()
	G.compute_net()
	for k in SCALARS:
		G.set(k, d[k])
	for k in DICTS:
		G.set(k, d[k])
	G.beer_start = 0
	G.gold = d.gold
	var cv: Dictionary = d.cave
	G.cave.xp = cv.xp
	G.cave.lvl = cv.lvl
	G.cave.spont = cv.spont
	for i in mini(cv.floors.size(), G.cave.floors.size()):
		var fl: Dictionary = G.cave.floors[i]
		fl.tries = cv.floors[i].tries
		fl.wins = cv.floors[i].wins
		for m in fl.m:
			if is_instance_valid(m.g):
				m.g.queue_free()
		fl.m = []
		fl.on = cv.floors[i].get("on", false)
		for mm in cv.floors[i].m:
			var m := Monster.new(i, mm[0], mm[1], G.cave.home(i, fl.m.size()))
			fl.m.append(m)
	G.cave.draw_sign()
	G.main.cam_target = d.cam[0]
	G.main.yaw = d.cam[1]
	G.main.zoom = d.cam[2]
	G.assign_jobs()
	G.hud.beer_seen = -1
	G.hud.render_build()
	G.hud.render_cave()
	G.hud.render_hud()
	G.hud.render_tree()
	G.message("Partie chargée.", 3)

## Les routes sont gardées par leur clé (`rkey`) : on la retraduit en position.
static func _cell(k) -> Vector3:
	if k is Vector3:
		return k
	var p := String(k).split(",")
	return Vector3(int(p[0]), 0, int(p[1]))
