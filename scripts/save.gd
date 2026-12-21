class_name Save
## Sauvegarde et chargement : des fichiers texte dans `user://sauvegardes/` (format `var_to_str`, sans objet),
## un par sauvegarde (`<date>.txt`), avec sa fiche (`.info` : jour, ville, caisse…) et sa capture d'écran (`.png`) ;
## seules les `KEEP` dernières sont gardées. Menu Échap (`hud.pause_menu`) : sauvegarder, charger (`list`).
## Gardé : la carte (graine), l'état de G et de City (tout ce qui est de la pure donnée), la ville (bâtiments,
## routes, rus, ponts), le donjon (monstres, rang), les héros (identité, tenue, équipement, bourse, humeur,
## compagnies), les habitants (poste, maison, moral, vie passée de héros), la météo, la caméra.
## Pas gardé : ce qui est en plein geste (saynète, combat, file d'attente, livraison en main) : chacun reprend
## sa route là où il était, sans geste en cours.
## Chargement : on mémorise les données (`pending`), on relance la scène, `main._ready` appelle `apply`.

const DIR := "user://sauvegardes"
## modes de test : dossier à part, pour ne jamais chasser les vraies sauvegardes
const DIR_TEST := "user://sauvegardes_test"
## ancien emplacement unique, encore proposé au chargement s'il existe
const OLD := "user://sauvegarde.txt"
const KEEP := 3
## largeur de la capture gardée avec la sauvegarde
const SHOT_W := 480
const VERSION := 1

static var pending := {}
## test (`--savetest`) : état attendu après rechargement
static var expect := {}
static var reloaded := false

## Variables de G qui ne se sauvent pas (recalculées, ou liées à la scène en cours).
const G_SKIP := ["ROADS", "NET", "SROADS", "SNET", "BRIDGES", "RAMPS", "CANALS", "RU_LINKS", "RU_SPAN", "ru_from", "PROF", "prof_on", "tick", "anim_dt", "move_dt",
	"statues", "far_view", "lod_left", "cam_moved", "guard_gap", "build_mode", "ghost_rot", "ghost_ok", "ghost_pos", "painting",
	"auto_entry", "_linking", "hold_jobs", "road_last", "adv_set", "beer", "overview", "started", "_fr_frame", "_lap_t", "_gt_f", "food_warn",
	"force_mount", "force_race", "force_renown", "over", "wall_warn", "anims", "timers", "scenes", "brawls", "parties", "enemies", "boss", "boss_warn", "boss_i",
	"advs", "vills", "buildings", "selected", "speed"]
const CITY_SKIP := ["dirt", "filth", "decors", "_tick", "_sample_t"]
## Variables du Building qui se reprennent (le reste vient de la pose).
const B_KEEP := ["hp", "prod", "res_out", "res_in", "acc_t", "food_t", "formed", "hire_t", "haul_t", "cd", "t", "race", "statue_of", "sent"]
## Traits d'un héros qui se reprennent tels quels.
const A_KEEP := ["xp", "sat", "thirst", "fatigue", "injured", "naked", "aff", "exped", "wins", "losses", "speed", "trained", "tipsy",
	"exploit", "hungry", "guild_tried", "left_why", "comp", "no_iron", "entered", "dirt_cd", "amb_cd", "feel_t", "litter_t", "bump_t", "line_cd"]

static func exists() -> bool:
	return not list().is_empty()

## Sauvegardes présentes, la plus récente d'abord : [{path, info, shot}] (info : fiche, shot : chemin du PNG ou "").
static func list() -> Array:
	var out := []
	var da := DirAccess.open(_dir())
	if da != null:
		for f in da.get_files():
			if f.ends_with(".txt"):
				var path := _dir() + "/" + f
				out.append(_entry(path))
	if FileAccess.file_exists(OLD) and _dir() == DIR:
		out.append(_entry(OLD))
	out.sort_custom(func(a, b): return a.info.get("unix", 0) > b.info.get("unix", 0))
	return out

static func _dir() -> String:
	return DIR_TEST if G.main != null and (G.main.autotest or G.main.shot_path != "") else DIR

static func _entry(path: String) -> Dictionary:
	var base := path.get_basename()
	var info := {}
	if FileAccess.file_exists(base + ".info"):
		var v = str_to_var(FileAccess.get_file_as_string(base + ".info"))
		if v is Dictionary:
			info = v
	if not info.has("unix"):
		info["unix"] = FileAccess.get_modified_time(path)
	return {"path": path, "info": info, "shot": base + ".png" if FileAccess.file_exists(base + ".png") else ""}

## Ne garde que les KEEP sauvegardes les plus récentes (fichier, fiche, capture).
static func _prune() -> void:
	var l := list().filter(func(e): return e.path != OLD)
	for i in range(KEEP, l.size()):
		var base: String = l[i].path.get_basename()
		for ext in [".txt", ".info", ".png"]:
			if FileAccess.file_exists(base + ext):
				DirAccess.remove_absolute(base + ext)

static func _plain(v):
	# les valeurs gardées doivent être de pures données
	return v.duplicate(true) if (v is Dictionary or v is Array) else v

## `shot` : capture de l'écran prise juste avant (sans le menu), gardée en miniature à côté.
static func save(shot: Image = null) -> bool:
	if not G.started or G.over or G.cave == null:
		G.message("Rien à sauvegarder pour l'instant.")
		return false
	var d := {"version": VERSION, "seed": U.SEED}
	d["g"] = _dump(G, G_SKIP)
	d["city"] = _dump(G.city, CITY_SKIP)
	d["meteo"] = {"id": Meteo.id, "played": Meteo.played, "wait": Meteo.wait, "next": Meteo.next, "last": Meteo.last}
	d["time"] = G.main.sim_t
	# sauvegarde faite depuis le menu (jeu à l'arrêt) : on garde la vitesse d'avant
	d["g"]["speed"] = G.speed if G.speed else G.main._speed_before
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
	var links := []
	for lk in G.RU_LINKS:
		var L: Dictionary = G.RU_LINKS[lk]
		links.append([L.kind, L.a, L.b])
	d["ru_links"] = links
	var bridges := []
	for k in G.BRIDGES:
		bridges.append([k, G.BRIDGES[k].axis])
	d["bridges"] = bridges
	var bl := []
	for b in G.buildings:
		bl.append({"id": b.id, "x": b.pos.x, "z": b.pos.z, "face": b.face_a, "lv": b.lv, "paid": b.paid,
			"inp": b.inp, "out": b.out, "tap": b.tap, "mix": b.mix.duplicate(), "orders": b.orders.duplicate(),
			"accept": b.accept.duplicate(), "etals": b.etals.duplicate(true), "store": b.store.duplicate(), "res_store": b.res_store.duplicate(), "keep": _dump(b, [], B_KEEP)})
	d["buildings"] = bl
	d["vills"] = G.vills.filter(func(v): return not v.gone).map(_save_villager)
	var advs := G.advs.filter(func(a): return is_instance_valid(a.g))
	d["advs"] = advs.map(_save_hero)
	d["parties"] = G.parties.filter(func(p): return p.ms.size() > 1).map(func(p): return p.ms.map(func(m): return advs.find(m)))
	var fl := []
	for f in G.cave.floors:
		fl.append({"on": f.on, "tries": f.tries, "wins": f.wins, "m": f.m.map(func(m): return [m.level, m.name])})
	d["cave"] = {"xp": G.cave.xp, "lvl": G.cave.lvl, "spont": G.cave.spont, "floors": fl}
	DirAccess.make_dir_recursive_absolute(_dir())
	var now := Time.get_datetime_dict_from_system()
	var base := _dir() + "/%04d%02d%02d-%02d%02d%02d" % [now.year, now.month, now.day, now.hour, now.minute, now.second]
	var n := 1
	while FileAccess.file_exists(base + ".txt"):
		n += 1
		base = base.get_slice("_", 0) + "_%d" % n
	var f := FileAccess.open(base + ".txt", FileAccess.WRITE)
	if f == null:
		G.message("Sauvegarde impossible (%s)." % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(var_to_str(d))
	f.close()
	var info := {"unix": int(Time.get_unix_time_from_system()), "date": "%02d/%02d/%04d à %02dh%02d" % [now.day, now.month, now.year, now.hour, now.minute],
		"day": G.day, "town": G.town_name(), "gold": G.gold, "heroes": G.advs.size(), "seed": U.SEED, "time": G.main.sim_t}
	var fi := FileAccess.open(base + ".info", FileAccess.WRITE)
	if fi != null:
		fi.store_string(var_to_str(info))
		fi.close()
	if shot != null and not shot.is_empty():
		var img := shot.duplicate() as Image
		if img.get_width() > SHOT_W:
			img.resize(SHOT_W, roundi(SHOT_W * float(img.get_height()) / img.get_width()), Image.INTERPOLATE_LANCZOS)
		img.save_png(base + ".png")
	_prune()
	G.message("Partie sauvegardée.", 2)
	return true

## Lit une sauvegarde (la plus récente par défaut) ; renvoie {} si elle manque ou est illisible.
static func read(path: String = "") -> Dictionary:
	if path == "":
		var l := list()
		if l.is_empty():
			return {}
		path = l[0].path
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = str_to_var(f.get_as_text())
	f.close()
	if not (d is Dictionary) or d.get("version", 0) != VERSION:
		return {}
	return d

## Demande le chargement : la scène est relancée sur la carte sauvegardée, puis `apply` rebâtit la ville.
static func load_game(path: String = "") -> bool:
	var d := read(path)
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
	G.hold_jobs = true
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
	for l in d.get("ru_links", []):
		Canal.add_link(l[0], l[1], l[2], false)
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
		_load(nb, e.keep, [])
		G.buildings.append(nb)
		if nb.lv > 1:
			Parure.apply(nb, false)
		nb.draw_stock()
	Site.instant = false
	# test de sauvegarde : tout est déjà dans le fichier, on ne laisse rien se poser d'office
	G.auto_entry = auto and expect.is_empty()
	G.compute_net()
	_load(G, d.g, G_SKIP)
	# anciennes sauvegardes : une seule file « or » pour la ville et le donjon
	if G.studies.has("or"):
		G.studies[G.study_slot(G.studies["or"].id)] = G.studies["or"]
		G.studies.erase("or")
	_load(G.city, d.city, CITY_SKIP)
	G.beer_start = 0
	G.gold = d.g.gold
	if G.hud != null:
		G.hud.beer_seen = -1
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
	_restore_vills(d.vills)
	G.hold_jobs = false
	var heroes := _restore_heroes(d.advs)
	for ids in d.parties:
		var ms := []
		for i in ids:
			if i >= 0 and i < heroes.size() and heroes[i] != null:
				ms.append(heroes[i])
		if ms.size() > 1:
			Party.new(ms)
	var mt: Dictionary = d.meteo
	Meteo.played = mt.played
	Meteo.wait = mt.wait
	Meteo.next = mt.next
	Meteo.last = mt.last
	if mt.id != "clair":
		Meteo.force(mt.id)
	G.main.sim_t = d.time
	G.hud.set_speed(maxi(1, int(d.g.get("speed", 1))))
	G.assign_jobs()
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

## ----------------------------------------------------------------- données pures
static func _pure(v) -> bool:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			for x in v:
				if not _pure(x):
					return false
		TYPE_DICTIONARY:
			for k in v:
				if not _pure(k) or not _pure(v[k]):
					return false
	return true

## Variables de script de obj qui sont de la pure donnée (hors `skip` ; seulement `keep` si elle est donnée).
static func _dump(obj, skip: Array, keep: Array = []) -> Dictionary:
	var out := {}
	for p in obj.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or skip.has(p.name):
			continue
		if keep.size() and not keep.has(p.name):
			continue
		var v = obj.get(p.name)
		if _pure(v):
			out[p.name] = v.duplicate(true) if (v is Dictionary or v is Array) else v
	return out

static func _load(obj, data: Dictionary, skip: Array) -> void:
	var names := {}
	for p in obj.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names[p.name] = true
	for k in data:
		if names.has(k) and not skip.has(k):
			obj.set(k, data[k])

static func _bi(b) -> int:
	return G.buildings.find(b) if b != null else -1

static func _b(i: int):
	return G.buildings[i] if i >= 0 and i < G.buildings.size() else null

## ----------------------------------------------------------------- habitants
static func _save_villager(v) -> Dictionary:
	var role := ""
	if v.job != null:
		if v.magic:
			role = "broom"
		elif v.job.worker == v:
			role = "worker"
		elif v.helper:
			role = "helper"
	elif v.post != null:
		role = "hauler"
	var pos: Vector3 = v.g.position if v.g.visible else (v.job.door() if v.job != null else U.TOWN_C)
	return {"name": v.name, "tunic": v.tunic, "pos": pos, "magic": v.magic, "prof": v.prof.duplicate(), "keep": v.keep,
		"morale": v.morale, "morale_why": v.morale_why, "role": role, "job": _bi(v.job), "home": _bi(v.home), "post": _bi(v.post),
		"hp": v.hp, "speed": v.speed}

static func _restore_vills(list: Array) -> void:
	for e in list:
		var v = G.add_villager(e.name, e.tunic, e.pos, "", null, e.magic)
		v.prof = e.prof
		v.speed = e.speed
		v.home = _b(e.home) if not e.magic else null
		v.morale = e.morale
		v.morale_why = e.morale_why
		v.hp = e.hp
		if e.keep != "" and not e.magic:
			v.keep = e.keep
			Follet.dress(v.c, "", v.keep)
		var j = _b(e.job)
		var po = _b(e.post)
		if j != null:
			v.job = j
			v.state = "toWork"
			match e.role:
				"worker":
					j.worker = v
				"helper":
					v.helper = true
					j.helpers.append(v)
				"broom":
					if j.id == "balayeur" and not G.vills.has(j.worker):
						j.worker = v
					else:
						j.brooms.append(v)
		elif po != null:
			v.post = po
			po.haulers.append(v)

## ----------------------------------------------------------------- héros
static func _save_hero(a) -> Dictionary:
	var pos: Vector3 = a.g.position if a.g.visible else (G.cave.entrance if a.exped > 0 and a.action == "cave" else U.TOWN_C)
	var d := {"cls": a.cls, "race": a.race, "name": a.name, "level": a.level, "purse": a.purse, "renown": a.renown,
		"tunic": a.tunic, "skin": a.skin, "horse": a.horse != null, "horse_name": a.horse_name, "horse_col": a.horse_col,
		"wep": a.wep, "shield": a.shield, "hp": a.hp, "pos": pos, "leaving": a.action == "leave" or a.action == "exit", "keep": _dump(a, [], A_KEEP)}
	return d

static func _restore_heroes(list: Array) -> Array:
	var out := []
	for e in list:
		G.force_race = e.race
		G.force_mount = e.horse
		Adventurer.RESTORE = {"name": e.name, "tunic": e.tunic, "skin": e.skin, "horse_name": e.horse_name, "horse_col": e.horse_col}
		var a := Adventurer.new(e.level, e.purse, e.pos, e.cls, e.renown)
		G.force_race = null
		G.force_mount = null
		Adventurer.RESTORE = {}
		_load(a, e.keep, [])
		a.wep = e.wep
		a.shield = e.shield
		a.calc_hp()
		a.hp = minf(e.hp, a.max_hp)
		a.rebuild_equip()
		a.set_shame()
		G.advs.append(a)
		G.adv_set[a] = true
		if e.leaving:
			a.depart(U.SPAWN)
		else:
			a.go(U.TOWN_C + Vector3(U.rnd(-4, 4), 0, U.rnd(-2, 4)), "arrive")
		out.append(a)
	return out
