class_name Mage
## Pouvoirs de la Tour du mage fou (état dans G : `folie`, `spell_t`, `spell_cd`, `wx_orders`, donc sauvegardé) :
## commandes de météo (`order_weather`, `longer`), sorts payants ouverts par les étages de la tour (`SPELLS`, `cast`),
## jauge de folie qui monte à chaque ordre et se calme à l'or ou à la bière (`add_folie`, `calm_gold`, `calm_beer`),
## expérience ratée à 100 % (`misfire`), lunette (`forecast`, `wave_eta`). Appelé par `G.update` (`step`).
## Effets lus ailleurs : `prod_k` (Building.pace), `on("torpeur")` (Meteo.calm), `loot_k` (Meteo.loot_k), `power_k` (Cave.power).

const SPELLS := {
	"fete": {"n": "Fête", "lv": 2, "cost": 60, "dur": 0.0, "cd": 120.0, "desc": "Confettis sur la ville : +10 de satisfaction pour chaque héros présent."},
	"hate": {"n": "Hâte", "lv": 3, "cost": 80, "dur": 60.0, "cd": 180.0, "desc": "Production ×2 dans toute la ville pendant 60 s."},
	"torpeur": {"n": "Torpeur", "lv": 4, "cost": 60, "dur": 120.0, "cd": 180.0, "desc": "Plus personne ne s'agace dans les files pendant 2 min."},
	"reveil": {"n": "Réveil du donjon", "lv": 5, "cost": 120, "dur": 120.0, "cd": 240.0, "desc": "Monstres 25 % plus forts, butin et XP ×2 pendant 2 min."},
}
## part de la caisse ajoutée à chaque prix : plus on est riche, plus le mage est gourmand
const GOLD_K := 0.03
## commande de météo : prix de base, +WX_MORE par commande récente (une commande s'oublie en WX_FORGET s)
const WX_COST := 50
const WX_MORE := 0.25
const WX_FORGET := 300.0
const LONGER := 60.0
## folie : gain par ordre, baisse par seconde, seuil et retombée de l'expérience ratée
const FOLIE := {"meteo": 12.0, "sort": 18.0, "siege": 25.0}
const FOLIE_DECAY := 0.1
const FOLIE_AFTER := 30.0
const CALM_GOLD := 40
const CALM_GOLD_BY := 40.0
const CALM_BEER := 20
const CALM_BEER_BY := 25.0
const MISFIRES := ["vague", "temps", "grenouilles", "chopes", "caisse"]

static func tower():
	return G.mage()

static func price(base: int) -> int:
	return base + int(G.gold * GOLD_K)

static func on(id: String) -> bool:
	return G.spell_t.get(id, 0.0) > 0.0

static func prod_k() -> float:
	return 2.0 if on("hate") else 1.0

static func loot_k() -> float:
	return 2.0 if on("reveil") else 1.0

static func power_k() -> float:
	return 1.25 if on("reveil") else 1.0

static func step(dt: float) -> void:
	for k in G.spell_t.keys():
		G.spell_t[k] -= dt
		if G.spell_t[k] <= 0:
			G.spell_t.erase(k)
			G.message("Le sort « %s » se dissipe." % SPELLS[k].n, 3)
	for k in G.spell_cd.keys():
		G.spell_cd[k] -= dt
		if G.spell_cd[k] <= 0:
			G.spell_cd.erase(k)
	G.wx_orders = maxf(0.0, G.wx_orders - dt / WX_FORGET)
	if tower() == null:
		return
	G.folie = maxf(0.0, G.folie - FOLIE_DECAY * dt)
	if G.folie >= 100.0:
		misfire()

## ----------------------------------------------------------------- folie
static func add_folie(n: float) -> void:
	G.folie = minf(100.0, G.folie + n)

static func folie_text() -> String:
	var f: float = G.folie
	return "%d %% · %s" % [roundi(f), "serein" if f < 25 else ("agité" if f < 50 else ("exalté" if f < 75 else "au bord de l'expérience ratée"))]

static func calm_gold_cost() -> int:
	return price(CALM_GOLD)

static func calm_gold() -> bool:
	if G.folie < 1.0:
		G.message("Le mage est déjà calme. Enfin, autant qu'il peut l'être.", 3)
		return false
	if not G.spend(calm_gold_cost(), "mage"):
		return false
	G.folie = maxf(0.0, G.folie - CALM_GOLD_BY)
	_say("Des écus ? Je me sens déjà plus raisonnable.")
	return true

static func calm_beer() -> bool:
	if G.folie < 1.0:
		G.message("Le mage est déjà calme. Enfin, autant qu'il peut l'être.", 3)
		return false
	if G.beer < CALM_BEER:
		G.message("Il faut %d chopes en cave pour calmer le mage." % CALM_BEER, 3)
		return false
	G.take_beer(CALM_BEER)
	G.folie = maxf(0.0, G.folie - CALM_BEER_BY)
	_say("Hips. La science peut attendre.")
	return true

## Expérience ratée (`kind` imposé pour les tests) : la folie retombe à FOLIE_AFTER.
static func misfire(kind := "") -> String:
	G.folie = FOLIE_AFTER
	if kind == "":
		kind = U.pick(MISFIRES)
	if kind == "vague" and (G.countdown >= 0 or G.enemies.size() or G.boss != null or G.boss_warn >= 0):
		kind = "chopes"
	var heroes: Array = G.advs.filter(func(a): return a.g.visible and a.entered)
	heroes.shuffle()
	var txt := ""
	match kind:
		"vague":
			G.announce_wave()
			txt = "le mage a ouvert un portail chez les voisins. Ils arrivent, et ils sont vexés."
		"temps":
			var w: String = U.pick(["grenouilles", "fees", "or", "etoiles", "aurore", "orage", "neige"])
			Meteo.order(w)
			txt = "le ciel n'en fait plus qu'à sa tête : %s en approche." % Meteo.WX[w].n.to_lower()
		"grenouilles":
			for a in heroes.slice(0, 12):
				Fx.puff(a.g.position, "Coâ ?", 0x7ae06a, 4, true)
				a.mood(-4, "folie")
			txt = "%d héros ont passé un mauvais quart d'heure en grenouille." % mini(heroes.size(), 12)
		"chopes":
			for a in heroes.slice(0, 20):
				G.city.add_dirt(a.g.position, "chope")
			txt = "il pleut des chopes vides sur les rues."
		_:
			var loss: int = mini(int(G.gold * 0.05), 300)
			G.gold -= loss
			G.outgo["mage"] = G.outgo.get("mage", 0) + loss
			if G.hud: G.hud.bump_gold()
			txt = "le mage a transmuté %d or en confettis." % loss
	var t = tower()
	if t != null:
		Fx.puff(t.pos + Vector3(0, 7, 0), "BOUM !", 0xc89af0, 18)
		Fx.sfx("crash", t.pos)
	G.message("Expérience ratée : " + txt, 7)
	return kind

static func _say(text: String) -> void:
	var t = tower()
	if t != null:
		Fx.puff(t.pos + Vector3(0, 7, 0), text, 0xc89af0, 6, true)

## ----------------------------------------------------------------- météo
## Temps que le mage sait commander (les temps magiques attendent leur niveau du donjon, comme dans la rotation).
static func weathers() -> Array:
	return Meteo.ODDS.keys().filter(func(w): return w != Meteo.id and (not Meteo.GATE.has(w) or Meteo._floor_open(Meteo.GATE[w])))

static func weather_cost() -> int:
	return roundi(price(WX_COST) * (1.0 + WX_MORE * G.wx_orders))

static func order_weather(w: String) -> bool:
	if tower() == null or not Meteo.ODDS.has(w):
		return false
	if not G.spend(weather_cost(), "mage"):
		return false
	G.wx_orders += 1.0
	add_folie(FOLIE.meteo)
	var now: bool = Meteo.order(w)
	G.message("Le mage détraque le ciel : %s %s." % [Meteo.WX[w].n.to_lower(), "dans un instant" if now else "juste après le temps en cours"], 5)
	_say("Abracadabroum !")
	return true

static func longer_why() -> String:
	return "" if Meteo.id != "clair" and Meteo.fade_dir >= 0 else "Rien à prolonger : il fait beau."

static func longer() -> bool:
	if longer_why() != "":
		G.message(longer_why(), 3)
		return false
	if not G.spend(weather_cost() / 2, "mage"):
		return false
	G.wx_orders += 0.5
	add_folie(FOLIE.meteo / 2)
	Meteo.wait += LONGER
	if Meteo.next == "clair":
		Meteo.next = ""
	G.message("%s prolongé de %d s." % [Meteo.WX[Meteo.id].n, int(LONGER)], 4)
	return true

## Lunette : le temps en cours et le suivant, connu dès qu'il est tiré.
static func forecast() -> String:
	var s: int = ceili(maxf(Meteo.wait, 0.0))
	if Meteo.id != "clair":
		return "%s, encore %d s" % [Meteo.WX[Meteo.id].n.to_lower(), s]
	if Meteo.next != "" and Meteo.next != "clair":
		return "%s dans %d s" % [Meteo.WX[Meteo.next].n.to_lower(), s]
	return "grand beau"

## Lunette : secondes avant la prochaine vague, au rythme actuel de la menace (-1 : aucune en vue).
static func wave_eta() -> String:
	if G.countdown >= 0:
		return "attaque dans %d s" % ceili(G.countdown)
	if G.enemies.size():
		return "%d ennemis en ville" % G.enemies.size()
	if G.calm > 0:
		return "accalmie, encore %d s" % ceili(G.calm)
	var rate: float = G.gold * 0.0001
	if rate <= 0.0001:
		return "aucune en vue (caisse vide, personne n'est jaloux)"
	var s: float = (100.0 - G.threat) / rate
	return "vague dans %d min environ" % ceili(s / 60.0) if s > 90 else "vague dans %d s environ" % ceili(s)

## ----------------------------------------------------------------- sorts
static func spell_cost(id: String) -> int:
	return price(SPELLS[id].cost)

static func spell_why(id: String) -> String:
	var t = tower()
	var S: Dictionary = SPELLS[id]
	if t == null:
		return "Le mage n'est pas à son poste."
	if t.lv < S.lv:
		return "Il faut une tour de niveau %d." % S.lv
	if on(id):
		return "Déjà en cours : encore %d s." % ceili(G.spell_t[id])
	if G.spell_cd.get(id, 0.0) > 0:
		return "Le mage recharge : encore %d s." % ceili(G.spell_cd[id])
	return ""

static func cast(id: String) -> bool:
	var why := spell_why(id)
	if why != "":
		G.message(why, 3)
		return false
	if not G.spend(spell_cost(id), "mage"):
		return false
	var S: Dictionary = SPELLS[id]
	G.spell_cd[id] = S.cd
	if S.dur > 0:
		G.spell_t[id] = S.dur
	add_folie(FOLIE.sort)
	if id == "fete":
		for a in G.advs:
			if a.g.visible and a.entered:
				a.mood(10, "fete")
				if randf() < 0.3:
					Fx.puff(a.g.position + Vector3(0, 1.5, 0), U.pick(["Youpi !", "C'est la fête !", "Encore !"]), U.pick([0xf07ac0, 0x7ae06a, 0xf2c23a, 0x8ad8ff]), 5, true)
	_say(U.pick(["Abracadabroum !", "Ça devrait marcher. Probablement.", "Reculez, je ne l'ai jamais essayé !"]))
	Fx.sfx("research", tower().pos)
	G.message("Sort lancé : %s. %s" % [S.n, S.desc], 5)
	return true
