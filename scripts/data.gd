class_name D
## Données du jeu : bâtiments, armes, races, classes, textes.

const B := {
	"taverne": {"name": "Taverne", "cost": 50, "hp": 650, "price": 3, "roof": "#c8442f", "desc": "Vend la bière en terrasse : 6 aventuriers attablés au plus. Si la dernière taverne tombe, partie perdue."},
	"maison": {"name": "Maison", "cost": 30, "hp": 120, "price": 0, "roof": "#d9b25a", "desc": "Loge 4 habitants. Cliquez dessus pour l'agrandir (+2 places par niveau)."},
	"auberge": {"name": "Auberge", "cost": 80, "hp": 160, "price": 6, "roof": "#3f6fb5", "desc": "Les héros y dorment (10 à la fois) et restent plus longtemps en ville."},
	"temple": {"name": "Temple", "cost": 90, "hp": 160, "price": 8, "roof": "#f2c230", "desc": "Soigne les blessés (et leur ego) et vend des bâtons noueux (1 bois). Attire les clercs."},
	"mine": {"name": "Mine de fer", "cost": 90, "hp": 180, "price": 0, "roof": "#7a6a5a", "desc": "Extrait 1 minerai de fer toutes les 7 s (stock max 10)."},
	"fonderie": {"name": "Fonderie", "cost": 110, "hp": 180, "price": 0, "roof": "#a0523a", "desc": "Fond 2 minerais en 1 lingot toutes les 6 s."},
	"ecurie": {"name": "Écurie", "cost": 110, "hp": 180, "price": 10, "roof": "#8a3a22", "desc": "Les héros arrivant à cheval (niveau 5 et plus) y laissent leur monture contre de l'or (10 + 2 par niveau). 4 places."},
	"forgeron": {"name": "Forge", "cost": 100, "hp": 160, "price": 12, "roof": "#55545e", "desc": "Fabrique épées, haches, masses, lances, bâtons et boucliers avec des lingots."},
	"bucheron": {"name": "Bûcheron", "cost": 70, "hp": 150, "price": 0, "roof": "#5f8a34", "desc": "Coupe 1 bûche toutes les 6 s (stock max 10)."},
	"carriere": {"name": "Carrière", "cost": 80, "hp": 200, "price": 0, "roof": "#8a867c", "desc": "Extrait 1 pierre toutes les 7 s (stock max 15). La pierre sert aux tours, murailles et portes."},
	"archerie": {"name": "Archerie", "cost": 90, "hp": 150, "price": 0, "roof": "#2f7a6a", "desc": "Fabrique des arcs avec du bois."},
	"echoppe": {"name": "Échoppe magique", "cost": 90, "hp": 140, "price": 10, "roof": "#6a3a9a", "desc": "Vend des composants magiques aux magiciens (+1 puissance pour leur prochaine expédition). Attire les magiciens."},
	"tour": {"name": "Tour de garde", "cost": 120, "stone": 4, "hp": 220, "price": 0, "roof": "#b83a2a", "desc": "Tire sur les ennemis."},
	"muraille": {"name": "Muraille", "cost": 4, "stone": 1, "hp": 300, "price": 0, "roof": "#a09a8e", "desc": "Un bloc de mur par case. Glissez pour tracer. Bloque tout le monde ; les ennemis doivent le casser."},
	"porte": {"name": "Porte", "cost": 15, "stone": 2, "hp": 260, "price": 0, "roof": "#a09a8e", "desc": "Porte de muraille : laisse passer habitants et héros, bloque les ennemis. Peut se poser sur une route."},
	"poste": {"name": "Poste de garde", "cost": 100, "hp": 200, "price": 0, "roof": "#3d7a46", "desc": "Permet de recruter des gardes."},
	"ferme": {"name": "Ferme", "cost": 80, "hp": 150, "price": 0, "roof": "#b8562e", "desc": "Produit 10 nourriture par cycle de 30 s. Chaque aventurier en ville mange 1 nourriture par cycle."},
	"champ": {"name": "Champ d'orge", "cost": 60, "hp": 100, "price": 0, "roof": "#e0b84a", "desc": "Récolte 1 botte d'orge toutes les 6 s (stock max 10). Les habitants la livrent à la brasserie."},
	"brasserie": {"name": "Brasserie", "cost": 120, "hp": 170, "price": 0, "roof": "#7a4a2a", "desc": "Brasse 1 orge en 6 bières locales toutes les 6 s. Les tavernes servent cette bière."},
	"guilde": {"name": "Guilde des aventuriers", "cost": 100, "hp": 180, "price": 8, "roof": "#2a5a9a", "desc": "Les aventuriers solitaires paient l'inscription (8 or) pour trouver un groupe."},
	"arene": {"name": "Place des Bagarres", "cost": 120, "hp": 400, "price": 3, "roof": "#c89a5a", "desc": "Grande place de 5×5 cases. Les groupes rivaux viennent s'y battre (3 or d'entrée chacun) au lieu de cogner dans la rue."},
}
const B_ORDER := ["taverne", "maison", "auberge", "ferme", "champ", "brasserie", "guilde", "arene", "temple", "mine", "fonderie", "ecurie", "forgeron", "bucheron", "carriere", "archerie", "echoppe", "tour", "muraille", "porte", "poste"]
## demi-taille en unités (une case = 2 unités) ; par défaut 2 (bâtiment de 2×2 cases)
const HALF := {"tour": 1, "muraille": 1, "porte": 1, "taverne": 3, "arene": 5}
## places simultanées
const ROOM := {"taverne": 6, "auberge": 10}
const HOUSE_MAX_LVL := 4
## le premier exemplaire de ces bâtiments est offert
const FIRST_FREE := ["taverne", "ferme"]
const START_BEER := 1000
const START_FOOD := 60
const FOOD_CYCLE := 30.0

const GUARD_COST := 40
const NEEDS_WORKER := ["ecurie", "auberge", "temple", "echoppe", "carriere", "mine", "fonderie", "forgeron", "bucheron", "archerie", "tour", "poste", "ferme", "champ", "brasserie", "guilde"]
const ROAD_COST := 2
const WALLISH := ["muraille", "porte"]
const PAINT := ["route", "muraille", "demolir"]
const KIND := {"ore": ["minerai", "minerais"], "ing": ["lingot", "lingots"], "wood": ["bûche", "bûches"], "orge": ["botte d'orge", "bottes d'orge"]}
const HOUSE_CAP := 4

const WEAPONS := {
	"epee": {"n": "Épée", "f": 1, "p": 12, "two": 0, "want": "une épée qui brille", "aff": "les épées", "shop": "forgeron"},
	"hache": {"n": "Hache", "f": 1, "p": 14, "two": 0, "want": "une grosse hache", "aff": "les haches", "shop": "forgeron"},
	"masse": {"n": "Masse", "f": 1, "p": 13, "two": 0, "want": "une masse qui fait bonk", "aff": "les masses", "shop": "forgeron"},
	"lance": {"n": "Lance", "f": 1, "p": 12, "two": 0, "want": "une lance bien pointue", "aff": "les lances", "shop": "forgeron"},
	"noueux": {"n": "Bâton noueux", "f": 0, "p": 10, "two": 1, "want": "un bâton noueux béni", "aff": "les bâtons noueux", "shop": "temple", "only0": 1},
	"arc": {"n": "Arc", "f": 0, "p": 16, "two": 1, "want": "un arc, comme dans les légendes", "aff": "les arcs", "shop": "archerie"},
	"baton": {"n": "Bâton magique", "f": 0, "p": 18, "two": 1, "want": "un bâton magique (je sais pas lire)", "aff": "la magie", "shop": "forgeron"},
}
const TIERS := [{"m": 1, "pow": 1}, {"m": 3, "pow": 2}]
const SHIELDS := {"bois": {"n": "bouclier en bois", "p": 8, "def": 1}, "fer": {"n": "bouclier en fer", "p": 22, "def": 2}}
const ING_W := [1, 2]
const ING_S := {"bois": 1, "fer": 2}
const STOCK := {"carriere": {"out": 15}, "mine": {"out": 10}, "fonderie": {"inp": 10, "out": 10}, "forgeron": {"inp": 12}, "bucheron": {"out": 10}, "archerie": {"inp": 12}, "temple": {"inp": 8}, "champ": {"out": 10}, "brasserie": {"inp": 10}}
const CHAINS := [["champ", "brasserie", "orge"], ["fonderie", "forgeron", "ing"], ["bucheron", "archerie", "wood"], ["bucheron", "temple", "wood"], ["mine", "fonderie", "ore"]]
const FLOOR_UNLOCK := [0, 150, 400]
const FLOOR_BASE := [1, 3, 6]
const FLOOR_LVL := [1, 3, 6]

const MON_NAMES := ["Slime baveux", "Gobelin grincheux", "Rat-garou", "Ogre timide", "Squelette syndiqué", "Champignon vénéneux", "Diablotin farceur", "Troll des cavernes", "Chauve-souris dramatique", "Gelée existentielle"]
const FIRST := ["Gérard", "Kevin", "Brunehilde", "Jean-Michel", "Sigismond", "Ginette", "Bertrand", "Raoul", "Josiane", "Thibault", "Gertrude", "Ulrich", "Maryse", "Enguerrand", "Paulette", "Dédé"]
const TITLES := ["le Presque Brave", "Fendeur de Rats", "l'Optimiste", "Trois-Orteils", "le Moyen", "au Seau", "la Téméraire", "Sans-Peur (sauf le noir)", "le Bien Coiffé", "Mange-Tartes", "le Pas Pressé", "Brise-Cruches"]
const TUNICS := [0xd94b3d, 0x3f7fd6, 0xf2b63a, 0x55a84a, 0x9a5cc6, 0xf08a3c, 0x2fb5a8]
const FACTIONS := ["les Gobelins de la Colline Moisie", "les Rats Susceptibles", "les Orcs du Lundi Matin", "les Trolls Mal Lunés", "les Squelettes en Grève"]
const HORSE_NAMES := ["Tornade", "Biscotte", "Pégase (qui ne vole pas)", "Caramel", "Fulgur", "Patate", "Éclair", "Grisou"]
const PARTY_NAMES := ["La Compagnie du Seau", "Les Fourchettes Hardies", "Les Presque Héros", "Le Club des Caleçons", "Les Cinq Orteils", "Les Moustiques Vaillants", "La Confrérie du Mardi", "Les Bras Cassés"]
const PARTY_COLORS := [0xe8463a, 0x3a8ae8, 0xf2c230, 0x9a4ad8, 0x2fb58a, 0xff7ab0]

const RACES := {
	"humain": {"n": "Humain", "w": 40.0, "sc": 1.0, "skin": [0xffcfa8, 0xe8b48a, 0xc98e62], "pow": 0.5, "hp": 5, "spd": 1.0, "atout": "polyvalent : un peu de tout"},
	"elfe": {"n": "Haut Elfe", "w": 60.0 / 9, "sc": 1.0, "skin": [0xffe6d0, 0xf2d6b8], "pow": 0.5, "hp": -5, "spd": 1.2, "atout": "agile et précis : +1 avec arc ou bâton, esquive"},
	"elfe_bois": {"n": "Elfe des bois", "w": 60.0 / 9, "sc": 1.0, "skin": [0xe8c09a, 0xd8a878, 0xc8b08a], "pow": 0.5, "hp": 0, "spd": 1.3, "atout": "chasseur : +2 avec un arc, très rapide"},
	"elfe_noir": {"n": "Elfe noir", "w": 60.0 / 9, "sc": 1.0, "skin": [0x6a6a8a, 0x5a5a7a, 0x7a6a8a], "pow": 1.0, "hp": -5, "spd": 1.15, "atout": "rusé : +1 avec la magie, esquive souvent (30 %)"},
	"gnome": {"n": "Gnome", "w": 60.0 / 9, "sc": 0.74, "skin": [0xffd0b8, 0xf0c0a0], "pow": 0.5, "hp": -10, "spd": 0.9, "atout": "inventif : +2 avec un bâton magique, tout petit"},
	"halfelin": {"n": "Halfelin", "w": 60.0 / 9, "sc": 0.78, "skin": [0xffd8b0, 0xf0c090], "pow": 0.0, "hp": 0, "spd": 0.95, "atout": "chanceux : +25 % de butin, esquive (20 %)"},
	"goliath": {"n": "Goliath", "w": 60.0 / 9, "sc": 1.32, "skin": [0x9aa0b0, 0xa8a8b8, 0x8a96a8], "pow": 2.0, "hp": 30, "spd": 0.9, "atout": "colosse : +2 puissance, +30 PV"},
	"nain": {"n": "Nain", "w": 60.0 / 9, "sc": 1.0, "skin": [0xf0b890, 0xe0a070], "pow": 0.0, "hp": 25, "spd": 0.85, "atout": "résistant : +25 PV, encaisse souvent les défaites"},
	"lezard": {"n": "Homme-lézard", "w": 60.0 / 9, "sc": 1.0, "skin": [0x5ab08a, 0x7ac06a, 0x4a9aa0], "pow": 0.5, "hp": 10, "spd": 1.15, "atout": "rapide, ses blessures guérissent seules"},
	"orc": {"n": "Orc", "w": 60.0 / 9, "sc": 1.12, "skin": [0x8aae4a, 0x6a9a5a, 0x9aa040], "pow": 1.5, "hp": 10, "spd": 1.0, "atout": "fort : +1,5 puissance, cogne plus dur"},
}
const RNAMES := {
	"elfe": ["Elrandir", "Galawen", "Thalion", "Lúthiel", "Aerendil", "Sylvanor"],
	"nain": ["Grimli", "Thorgrim", "Balinda", "Durgo", "Brokka", "Hildrun"],
	"orc": ["Grosnak", "Urzula", "Mog", "Krâne", "Gorbag", "Shagra"],
	"lezard": ["Ssslim", "Kssira", "Zaxx", "Tsilith", "Ssargo", "Hiss"],
	"elfe_bois": ["Faelwen", "Tharindel", "Mirëa", "Lothrandir", "Sylwë", "Aranwë"],
	"elfe_noir": ["Drizzlune", "Viconia", "Zaknar", "Ilythra", "Malvek", "Shyrra"],
	"gnome": ["Bibelot", "Fizzwick", "Tournevis", "Pimprenelle", "Gribouille", "Zigomar"],
	"halfelin": ["Pippo", "Rosie Pieds-Velus", "Bilbon", "Mirabelle", "Fredegar", "Paquerette"],
	"goliath": ["Kavak", "Thalgar", "Ouranos", "Maganok", "Vorga", "Brontës"],
}
const CLASSES := {
	"apprenti": {"n": "Apprenti héros"},
	"ranger": {"n": "Ranger", "why": ["Premier arc fabriqué", "à l'archerie"], "bonus": "+1 puissance", "aff": "les arcs", "msg": "des rangers en capuche"},
	"guerrier": {"n": "Guerrier", "why": ["Première arme forgée", "à la forge"], "bonus": "+1 puissance, +15 PV", "aff": "armes de mêlée", "msg": "des guerriers casqués"},
	"magicien": {"n": "Magicien", "why": ["Échoppe magique", "ouverte"], "bonus": "+1 puissance, +1 avec composants", "aff": "les bâtons magiques", "msg": "des magiciens à chapeau pointu"},
	"clerc": {"n": "Clerc", "why": ["Temple", "construit"], "bonus": "+1 puissance", "aff": "les bâtons noueux", "msg": "des clercs en robe blanche"},
}

const SCENES := {
	"gen": [
		[[0, "T'as vu ma fourche ?"], [1, "C'est une fourche."], [0, "C'est MA fourche."], [1, "… Elle est très belle."]],
		[[0, "Il paraît qu'il y a un ogre timide au deuxième étage."], [1, "Timide comment ?"], [0, "Il rougit avant de t'assommer."]],
		[[0, "Tu crois que les monstres ont une mutuelle ?"], [1, "Ils réapparaissent, eux."], [0, "C'est pas juste."]],
		[[0, "Mon maître disait : frappe toujours en premier."], [1, "Et ensuite ?"], [0, "Il n'a jamais dit la suite."]],
		[[0, "Je vais devenir une légende."], [1, "T'es niveau 1."], [0, "Une légende de niveau 1, alors."]],
		[[0, "Pourquoi un seau sur la tête ?"], [1, "Le casque coûtait 3 or."], [0, "… Malin."]],
		[[0, "La bière ici est meilleure qu'à Trifouillis."], [1, "À Trifouillis, ils servent de l'eau tiède."], [0, "C'est pour ça que j'en suis parti."]],
		[[0, "Tu sais ce qui rapporte vraiment, ici ?"], [1, "Les trésors ?"], [0, "Non. La taverne."], [1, "… Bien vu."]],
		[[0, "Un slime m'a volé une botte."], [1, "Pourquoi il ferait ça ?"], [0, "Les slimes n'ont pas de pieds. Ils rêvent."]],
		[[0, "Le forgeron dit que mon épée est « presque » tranchante."], [1, "Presque comment ?"], [0, "Elle coupe le beurre. Mou."]],
	],
	"shame": [
		[[0, "Pourquoi t'es en caleçon ?"], [1, "On ne parle pas de ça."], [0, "Mais…"], [1, "ON NE PARLE PAS DE ÇA."]],
		[[0, "Joli caleçon. Les cœurs, c'est osé."], [1, "C'est un cadeau de ma mère."], [0, "Ta mère a du goût."]],
		[[0, "Ça s'est mal passé ?"], [1, "Le slime était… très motivé."], [0, "Un slime ?!"], [1, "Un GROS slime."]],
	],
	"party": [
		[[0, "Formation !"], [1, "Laquelle ?"], [0, "N'importe, mais avec conviction !"]],
		[[0, "Qui a trouvé le nom du groupe ?"], [1, "Toi."], [0, "Ah. Il est très bien."]],
		[[0, "On partage le butin à parts égales ?"], [1, "Oui."], [0, "Sauf moi, j'ai fait le plus gros."], [1, "T'étais caché derrière un rocher."]],
	],
	"vill": [
		[[0, "Tu cherches pas du boulot ?"], [1, "Moi ? Je suis un héros."], [0, "Moi aussi, avant."]],
		[[1, "C'est vrai que vous étiez aventurier ?"], [0, "Trois jours. Le slime a gagné."], [1, "… Je vais m'entraîner encore un peu."]],
		[[0, "Fais attention au troisième étage."], [1, "Pourquoi ?"], [0, "J'y suis jamais allé. Mais fais attention quand même."]],
	],
	"elfnain": [
		[[0, "Vous, les nains, vous sentez la bière."], [1, "C'est un parfum, l'elfe. Ça s'appelle « réussite »."]],
		[[1, "Tu fais quelle taille, l'elfe ?"], [0, "Assez pour voir le haut de ta tête."], [1, "… Je vais me rehausser à la bière."]],
	],
	"orc": [
		[[0, "Toi, petit. Toi aussi taper monstres ?"], [1, "Euh… oui ?"], [0, "BIEN. On tape ensemble. Après, bière."]],
		[[1, "C'est vrai que les orcs mangent les cailloux ?"], [0, "Seulement les bons."]],
	],
	"lezard": [
		[[0, "Tu… tu muais, là ?"], [1, "C'est la saison. Ne regarde pas."]],
		[[0, "T'as pas froid, avec ta peau d'écailles ?"], [1, "Si. C'est pour ça que je bois."]],
	],
	"vv": [
		[[0, "Tu crois qu'il nous paie, le patron ?"], [1, "En tapes dans le dos, oui."], [0, "C'est déjà ça."]],
		[[0, "Ça te manque, l'aventure ?"], [1, "Non. Ici, au moins, on garde son pantalon."]],
	],
}

static func half_of(id: String) -> int:
	return HALF.get(id, 2)

static func w_price(id: String, t: int) -> int:
	return WEAPONS[id]["p"] * TIERS[t]["m"]

static func w_name(id: String, t: int) -> String:
	var q := "de qualité"
	if t == 0:
		if id == "arc" or id == "noueux":
			q = "simple"
		else:
			q = "rouillée" if WEAPONS[id]["f"] else "rouillé"
	return "%s %s" % [WEAPONS[id]["n"], q]

const ELVES := ["elfe", "elfe_bois", "elfe_noir"]
## esquive selon la race
const DODGE := {"elfe": 0.25, "elfe_noir": 0.3, "halfelin": 0.2}

static func needs_worker(id: String) -> bool:
	return NEEDS_WORKER.has(id)
