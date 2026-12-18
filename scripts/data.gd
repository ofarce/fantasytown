class_name D
## Données du jeu : bâtiments, armes, races, classes, textes.

const B := {
	"taverne": {"name": "Taverne", "cost": 50, "hp": 650, "price": 3, "roof": "#c8442f", "desc": "Vend la bière en terrasse : 20 aventuriers attablés au plus. Si la dernière taverne tombe, partie perdue."},
	"auberge": {"name": "Auberge", "cost": 120, "hp": 160, "price": 6, "roof": "#3f6fb5", "desc": "Les héros y dorment (10 à la fois) et restent plus longtemps en ville."},
	"temple": {"name": "Temple", "cost": 115, "hp": 160, "price": 8, "roof": "#f2c230", "desc": "Soigne les blessés (et leur ego) et fabrique des bâtons étranges avec des cierges, livrés à la Boutique. Le premier en rayon attire les prêtres."},
	"boutique": {"name": "Boutique", "cost": 50, "hp": 160, "price": 10, "roof": "#b8452f", "desc": "Halle du marché : vend aux héros les armes que les ateliers lui livrent (porteurs ou rus enchantés). Un étal par arme, 4 étals (+1 par niveau). Trois étals d'une même classe : enseigne spécialisée. Vend aussi des composants aux magiciens."},
	"mine": {"name": "Mine de fer", "cost": 90, "hp": 180, "price": 0, "roof": "#7a6a5a", "desc": "Extrait 1 minerai de fer toutes les 7 s (stock max 10). Se bâtit à côté d'un affleurement de fer."},
	"fonderie": {"name": "Fonderie", "cost": 110, "hp": 180, "price": 0, "roof": "#a0523a", "desc": "Fond 2 minerais en 1 lingot toutes les 6 s."},
	"ecurie": {"name": "Écurie", "cost": 165, "hp": 180, "price": 10, "roof": "#8a3a22", "desc": "Les héros arrivant à cheval (niveau 5 et plus) y laissent leur monture contre de l'or (10 + 2 par niveau). Garées côte à côte comme des vélos : 20 places sur 3×3 cases."},
	"forgeron": {"name": "Forge", "cost": 100, "hp": 160, "price": 0, "roof": "#55545e", "desc": "Forge des armes en métal avec des lingots (1 toutes les 8 s), livrées à la Boutique. La première en rayon attire les guerriers."},
	"bucheron": {"name": "Bûcheron", "cost": 70, "hp": 150, "price": 0, "roof": "#5f8a34", "desc": "Coupe 1 bûche toutes les 6 s (stock max 10). Se bâtit à côté d'un bosquet."},
	"scierie": {"name": "Scierie", "cost": 90, "hp": 160, "price": 0, "roof": "#b07a3a", "desc": "Scie 1 bûche en 1 planche toutes les 5 s, pour l'archerie."},
	"mandragore": {"name": "Jardin de mandragores", "cost": 90, "hp": 110, "price": 0, "roof": "#7a4a8a", "desc": "Récolte 1 mandragore toutes les 6 s (stock max 10). Elles crient. Le jardinier est sourd, c'était dans l'annonce."},
	"alambic": {"name": "Alambic arcanique", "cost": 130, "hp": 150, "price": 0, "roof": "#3a6a9a", "desc": "Distille 2 mandragores en 1 fiole d'essence magique toutes les 6 s. Ne pas boire (affiche ignorée)."},
	"rucher": {"name": "Rucher béni", "cost": 90, "hp": 110, "price": 0, "roof": "#e8b030", "desc": "Récolte 1 pain de cire toutes les 6 s (stock max 10). Les abeilles piquent, mais sans méchanceté."},
	"ciergerie": {"name": "Ciergerie", "cost": 115, "hp": 150, "price": 0, "roof": "#c8a04a", "desc": "Fond 2 pains de cire en 1 cierge sacré toutes les 6 s, pour le temple."},
	"carriere": {"name": "Carrière", "cost": 120, "hp": 200, "price": 0, "roof": "#8a867c", "desc": "Extrait 1 pierre toutes les 7 s (stock max 15). La pierre sert aux tours, murailles et portes. Se bâtit à côté d'un gisement de pierre."},
	"archerie": {"name": "Archerie", "cost": 90, "hp": 150, "price": 0, "roof": "#2f7a6a", "desc": "Fabrique des arcs avec des planches (1 toutes les 8 s), livrés à la Boutique. Le premier en rayon attire les rangers."},
	"echoppe": {"name": "Atelier d'enchanteur", "cost": 115, "hp": 140, "price": 0, "roof": "#6a3a9a", "desc": "Fabrique des baguettes magiques avec des fioles d'essence, livrées à la Boutique. La première en rayon attire les magiciens."},
	"comptoir": {"name": "Comptoir commercial", "cost": 45, "hp": 140, "price": 0, "roof": "#2f8a6a", "desc": "Des marchands de passage rachètent la bière et les vivres de la ville contre de l'or. Pas besoin d'employé, mais il faut une route."},
	"bains": {"name": "Bains", "cost": 110, "hp": 150, "price": 5, "roof": "#3a9aa8", "desc": "Au bord de l'eau. Les héros fourbus s'y délassent (5 or, 6 à la fois) : la fatigue fond, le moral remonte. Le personnel à bout vient aussi y tremper les pieds."},
	"fripier": {"name": "Fripier", "cost": 105, "hp": 140, "price": 4, "roof": "#c0608a", "desc": "Revend des pantalons d'occasion (4 or) aux héros détroussés par les monstres : ils retrouvent leur dignité avant d'aller boire."},
	"tour": {"name": "Tour de garde", "cost": 180, "stone": 4, "hp": 220, "price": 0, "roof": "#b83a2a", "desc": "Tire sur les ennemis."},
	"muraille": {"name": "Muraille", "cost": 4, "stone": 1, "hp": 300, "price": 0, "roof": "#a09a8e", "desc": "Un bloc de mur par case. Glissez pour tracer. Bloque tout le monde ; les ennemis doivent le casser."},
	"porte": {"name": "Porte", "cost": 15, "stone": 2, "hp": 260, "price": 0, "roof": "#a09a8e", "desc": "Porte de muraille : laisse passer habitants et héros, bloque les ennemis. Peut se poser sur une route."},
	"poste": {"name": "Poste de garde", "cost": 150, "hp": 200, "price": 0, "roof": "#3d7a46", "desc": "Permet de recruter des gardes."},
	"ferme": {"name": "Ferme", "cost": 30, "hp": 150, "price": 0, "roof": "#b8562e", "desc": "Produit 50 nourriture par cycle de 30 s, +50 par niveau (agrandissable). Chaque aventurier en ville mange 1 nourriture par cycle."},
	"champ": {"name": "Champ d'orge", "cost": 60, "hp": 100, "price": 0, "roof": "#e0b84a", "desc": "Récolte 1 botte d'orge toutes les 6 s (stock max 10). Le fermier la porte lui-même à la brasserie (ou les transporteurs, après la recherche)."},
	"brasserie": {"name": "Brasserie", "cost": 120, "hp": 170, "price": 0, "roof": "#7a4a2a", "desc": "Brasse 1 orge en 6 bières locales toutes les 6 s. Les tavernes servent cette bière."},
	"guilde": {"name": "Guilde des aventuriers", "cost": 150, "hp": 180, "price": 8, "roof": "#2a5a9a", "desc": "Les aventuriers solitaires paient l'inscription (8 or) pour trouver un groupe."},
	"rats": {"name": "Trappe de la fromagerie", "cost": 90, "hp": 160, "price": 0, "roof": "#e0a030", "desc": "Accès au niveau 2, le Royaume des rats. Une échoppe de fromager fermée, et sa trappe de cave. L'odeur attire un rat gratuit toutes les 5 min. À bâtir loin des tavernes."},
	"clocher": {"name": "Clocher enterré", "cost": 120, "hp": 170, "price": 0, "roof": "#6a4a8a", "desc": "Accès au niveau 3, le Repaire des chauves-souris. Seul le beffroi dépasse : on descend le colimaçon. La cloche sonne à chaque victoire (+1 de satisfaction alentour). Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"puits": {"name": "Monte-seau", "cost": 150, "hp": 170, "price": 0, "roof": "#6a4a8a", "desc": "Accès au niveau 3, le Repaire des chauves-souris. Le vieux puits et son seau géant. Les duos passent devant dans la file. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"plongeoir": {"name": "Saut de l'ange", "cost": 75, "hp": 150, "price": 0, "roof": "#6a4a8a", "desc": "Accès au niveau 3, le Repaire des chauves-souris. Une planche au-dessus du gouffre. Les chauves-souris amortissent : malus de réussite divisé par deux. Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"crypte": {"name": "Mausolée", "cost": 210, "hp": 240, "price": 0, "roof": "#4a5a6a", "desc": "Accès au niveau 4, la Nécropole. Un grand escalier de marbre. Les prêtres y gagnent encore +5 %. Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"corbillard": {"name": "Corbillard sur rails", "cost": 255, "hp": 240, "price": 0, "roof": "#4a5a6a", "desc": "Accès au niveau 4, la Nécropole. Un cercueil-wagonnet file dans la tombe. Les vaincus remontent droit au temple. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"tombe": {"name": "Tombe fraîche", "cost": 120, "hp": 200, "price": 0, "roof": "#4a5a6a", "desc": "Accès au niveau 4, la Nécropole. On saute dans la fosse. Le fantôme compte : tous les 20 sauts, +1 récit. Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"ogres": {"name": "Grand portail", "cost": 330, "hp": 260, "price": 0, "roof": "#b86a2a", "desc": "Accès au niveau 5, le Réfectoire des ogres. La porte d'ogre et un petit escalier pour les gens normaux. Les goliaths y gagnent +10 %. Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"monteplats": {"name": "Monte-plats", "cost": 390, "hp": 260, "price": 0, "roof": "#b86a2a", "desc": "Accès au niveau 5, le Réfectoire des ogres. On descend sous la cloche de service. Remonte la vaisselle : pas de saleté alentour. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"marmite": {"name": "La Marmite", "cost": 195, "hp": 240, "price": 0, "roof": "#b86a2a", "desc": "Accès au niveau 5, le Réfectoire des ogres. On plonge dans la soupe, qui soigne : pas de malus de réussite, mais ça colle (−2 de satisfaction). Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"faille": {"name": "Escalier de basalte", "cost": 525, "hp": 300, "price": 0, "roof": "#c83a1a", "desc": "Accès au niveau 6, la Fournaise des démons. Des marches taillées dans la faille et un garde-fou de chaînes : personne n'y perd son pantalon. Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"ascenseur": {"name": "Ascenseur infernal", "cost": 630, "hp": 300, "price": 0, "roof": "#c83a1a", "desc": "Accès au niveau 6, la Fournaise des démons. Le liftier est un diablotin : pas d'employé ni d'entretien, mais 1 or par passager. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"toboggan": {"name": "Toboggan de lave", "cost": 315, "hp": 280, "price": 0, "roof": "#c83a1a", "desc": "Accès au niveau 6, la Fournaise des démons. On arrive bien chaud : malus de réussite réduit de moitié. Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"embarcadere": {"name": "Embarcadère", "cost": 750, "hp": 320, "price": 0, "roof": "#2a5a8a", "desc": "Accès au niveau 7, le Lac noir. Une barque passe sous l'arche. Les compagnies passent devant dans la file. Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"cloche": {"name": "Cloche de plongée", "cost": 900, "hp": 320, "price": 0, "roof": "#2a5a8a", "desc": "Accès au niveau 7, le Lac noir. Une cloche de bronze sous sa grue ; l'employé est un pompiste. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"plongeon": {"name": "Grand plongeoir", "cost": 450, "hp": 300, "price": 0, "roof": "#2a5a8a", "desc": "Accès au niveau 7, le Lac noir. Un plongeon spectaculaire : +1 de satisfaction aux héros qui passent à côté. Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"galerie": {"name": "Galerie étayée", "cost": 975, "hp": 340, "price": 0, "roof": "#7a6a5a", "desc": "Accès au niveau 8, la Forge des golems. Une galerie de mine à étais. Les nains connaissent le chemin : +10 %. Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"wagonnet": {"name": "Wagonnet express", "cost": 1170, "hp": 340, "price": 0, "roof": "#7a6a5a", "desc": "Accès au niveau 8, la Forge des golems. Des rails en montagnes russes. Remonte chargé : +2 minerais à la fonderie la plus proche. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"tyrolienne": {"name": "Tyrolienne", "cost": 585, "hp": 320, "price": 0, "roof": "#7a6a5a", "desc": "Accès au niveau 8, la Forge des golems. Un câble, un trou au loin. Les rangers adorent : +5 %. Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"bibliotheque": {"name": "Passage secret", "cost": 1200, "hp": 360, "price": 0, "roof": "#3a2a5a", "desc": "Accès au niveau 9, la Bibliothèque interdite. Un rayonnage pivote sur l'escalier. Les magiciens y gagnent 1 XP en passant. Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"portail": {"name": "Portail de runes", "cost": 1440, "hp": 360, "price": 0, "roof": "#3a2a5a", "desc": "Accès au niveau 9, la Bibliothèque interdite. Trois fois plus de places, presque pas de file, mais 3 or de mana par passage. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"trappe": {"name": "Trappe du silence", "cost": 720, "hp": 340, "price": 0, "roof": "#3a2a5a", "desc": "Accès au niveau 9, la Bibliothèque interdite. « NE PAS TIRER ». Un héros sur quatre lit le panneau et renonce. Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"escalier": {"name": "Escalier royal", "cost": 1500, "hp": 400, "price": 0, "roof": "#8a3a2a", "desc": "Accès au niveau 10, l'Antre du dragon. Entre deux dragons de pierre. Tenue correcte exigée : les héros sans pantalon ne passent pas. Prudent (escalier) : +8 % de réussite, une défaite sur deux finit en retraite, mais visites plus longues et butin −10 %. À bâtir loin des tavernes."},
	"wyverne": {"name": "Taxi-wyverne", "cost": 1800, "hp": 400, "price": 0, "roof": "#8a3a2a", "desc": "Accès au niveau 10, l'Antre du dragon. Une wyverne sellée, aller simple. Elle ramène les vaincus droit à la taverne. Express (machine) : +50 % de places, visites plus courtes ; un employé et 2 or d'entretien par descente. À bâtir loin des tavernes."},
	"gueule": {"name": "Gueule du dragon", "cost": 900, "hp": 380, "price": 0, "roof": "#8a3a2a", "desc": "Accès au niveau 10, l'Antre du dragon. Un crâne de dragon géant : on saute dans la gueule. Pas de remboursement. Casse-cou (saut) : 40 % moins cher, plus d'XP, +2 de satisfaction ; −8 % de réussite, interdit aux héros plus faibles que les monstres. À bâtir loin des tavernes."},
	"arene": {"name": "Place des Bagarres", "cost": 180, "hp": 400, "price": 3, "roof": "#c89a5a", "desc": "Grande place de 5×5 cases. Les groupes rivaux viennent s'y battre (3 or d'entrée chacun) au lieu de cogner dans la rue."},
	"camp": {"name": "Camp d'entraînement", "cost": 210, "hp": 260, "price": 6, "roof": "#a8452a", "desc": "Grand terrain de 5×5 cases. Un maître d'armes y fait taper les héros sur des mannequins (6 à la fois, 6 or la séance) : +1 expérience par séance, jusqu'au niveau 5. Au-delà, seul le donjon enseigne."},
	"maison": {"name": "Maison des follets", "cost": 40, "hp": 140, "price": 0, "roof": "#4a7ab0", "desc": "Chaque feu follet a besoin d'un toit : 5 par maison, +5 par niveau (5 niveaux). Un employé n'accepte qu'un poste à 10 cases au plus de sa maison (zone dorée). Reliée par une route ou une route des employés."},
	"entrepot": {"name": "Entrepôt", "cost": 70, "hp": 200, "price": 0, "roof": "#8a6a3a", "desc": "Un grand hangar pour feux follets, relié uniquement par une route des employés. Les producteurs qui n'ont plus de client libre y déposent leur surplus (60 au plus), et il sert de relais : un atelier dans sa zone de chalandise peut se poser loin de son fournisseur, pourvu que ce fournisseur soit aussi dans la zone. Il viendra chercher sa matière ici."},
	"buvette": {"name": "Buvette du personnel", "cost": 105, "hp": 140, "price": 0, "roof": "#5a7a3a", "desc": "Interdit aux aventuriers. Les employés à bout y soufflent (4 à la fois) : une chope de bière locale et ils repartent requinqués. Leur poste ferme le temps de la pause."},
	"balayeur": {"name": "Cabane du balayeur", "cost": 90, "hp": 120, "price": 0, "roof": "#6a8a4a", "desc": "Un balai enchanté, grand comme un héros, en sort tout seul et balaie chopes, os de poulet et crottin, à 20 cases au plus de sa cabane. Les héros détestent marcher dedans."},
	"fleurs": {"name": "Parterre de fleurs", "cost": 10, "hp": 40, "price": 0, "roof": "#e0608a", "amb": 0.4, "r": 7.0, "desc": "Quelques fleurs, arrosées à la bière éventée. Les héros qui passent à côté retrouvent le sourire."},
	"lampion": {"name": "Réverbère", "cost": 15, "hp": 50, "price": 0, "roof": "#f2c230", "amb": 0.5, "r": 8.0, "desc": "Un réverbère à lucioles. Personne n'a demandé leur avis aux lucioles."},
	"fontaine": {"name": "Fontaine", "cost": 90, "hp": 160, "price": 0, "roof": "#5aa8d8", "amb": 1.2, "r": 10.0, "desc": "De l'eau fraîche que personne ne boit. Embellit tout le quartier."},
	"statue": {"name": "Statue", "cost": 135, "hp": 140, "price": 0, "roof": "#b4b0a4", "amb": 1.2, "r": 10.0, "desc": "À la gloire du dernier Héros de Renom passé en ville. Les héros de la même race en sont très fiers."},
	"kiosque": {"name": "Estrade du barde", "cost": 110, "hp": 120, "price": 0, "roof": "#9a4ad8", "amb": 0.8, "r": 12.0, "desc": "Un barde y joue son unique chanson. Dans les files d'attente voisines, on patiente sans râler."},
}
## décor : ni route ni employé ; « amb » : satisfaction apportée, « r » : rayon (unités)
const DECOR := ["fleurs", "lampion", "fontaine", "statue", "kiosque"]
## doléances : [un héros…, des héros…, conseil]
const GRIPES := {
	"file": ["s'est lassé de faire la queue", "se sont lassés de faire la queue", "Doublez ce bâtiment, ou installez une estrade de barde à côté."],
	"taverne_pleine": ["n'a trouvé aucune table libre", "n'ont trouvé aucune table libre", "Bâtissez une autre taverne."],
	"auberge_pleine": ["a trouvé l'auberge complète", "ont trouvé l'auberge complète", "Bâtissez une autre auberge."],
	"pas_auberge": ["a dormi dans la paille", "ont dormi dans la paille", "Bâtissez une auberge."],
	"rayon_vide": ["a trouvé un rayon vide", "ont trouvé un rayon vide", "Vérifiez la chaîne qui fournit cet atelier."],
	"cher": ["n'avait pas de quoi payer", "n'avaient pas de quoi payer", "Un donjon mieux noté attire des héros plus riches."],
	"entree": ["a trouvé l'entrée du donjon trop chère", "ont trouvé l'entrée du donjon trop chère", "Baissez le droit d'entrée (colonne du donjon) : les débutants comptent leurs sous, les vétérans beaucoup moins."],
	"ferme": ["a trouvé porte close", "ont trouvé porte close", "Il manque un employé ou une route."],
	"biere": ["a dû boire de l'eau", "ont dû boire de l'eau", "Il faut des champs d'orge, une brasserie, et une route des employés jusqu'à l'entrée derrière la taverne."],
	"faim": ["a le ventre vide", "ont le ventre vide", "Bâtissez une ferme."],
	"soins": ["est reparti blessé", "sont repartis blessés", "Il leur faut un temple, ou une taverne avec de la place."],
	"pas_temple": ["s'est soigné à la bière", "se sont soignés à la bière", "Bâtissez un temple."],
	"cheval": ["a attaché son cheval dehors", "ont attaché leur cheval dehors", "Une écurie offre 20 places."],
	"guilde": ["n'a pas trouvé de compagnons", "n'ont pas trouvé de compagnons", "Il faut davantage de solitaires en même temps."],
	"grotte": ["a trouvé le donjon vide", "ont trouvé le donjon vide", "Recrutez des monstres."],
	"sale": ["a marché dans la saleté", "ont marché dans la saleté", "Bâtissez une cabane de balayeur (branche Ville de l'arbre)."],
	"morne": ["trouve la ville triste", "trouvent la ville triste", "Posez du décor le long des rues."],
	"service": ["a été mal servi", "ont été mal servis", "Le personnel est à bout : une buvette du personnel lui remonte le moral."],
	"bouscule": ["s'est fait bousculer par un ivrogne", "se sont fait bousculer par des ivrognes", "Les héros éméchés bousculent le personnel : une buvette du personnel le remet d'aplomb."],
	"ardoise": ["a vu un client filer sans payer", "ont vu des clients filer sans payer", "Les héros ivres ou mécontents partent sans payer : soignez leur satisfaction."],
	"querelle": ["s'est fait engueuler au comptoir", "se sont fait engueuler au comptoir", "Agrandissez ce bâtiment, doublez-le, ou installez une estrade de barde à côté."],
	"arrest": ["s'est fait ramasser par la garde", "se sont fait ramasser par la garde", "Le couvre-feu calme les ivrognes… mais ils détestent ça."],
	"demission": ["a rendu son tablier", "ont rendu leur tablier", "Moral à zéro : bâtissez une buvette du personnel, du décor près des ateliers."],
}
## doléances du personnel (le registre dit « employé » au lieu de « héros »)
const STAFF_GRIPES := ["bouscule", "ardoise", "querelle", "demission"]
## Causes de satisfaction (journal de City.mood) : libellé, conseil (pertes) ; les doléances de même nom donnent aussi leur conseil.
const MOODS := {
	"cheval": ["Cheval attaché dehors", "Une écurie offre 20 places."],
	"ecurie": ["Cheval à l'écurie", ""],
	"cher": ["Pas de quoi payer", "Un donjon mieux noté attire des héros plus riches ; baissez les envies de dépense."],
	"entree": ["Entrée du donjon chère", "Baissez le droit d'entrée (colonne du donjon)."],
	"guilde": ["Pas de compagnons à la guilde", "Il faut davantage de solitaires en même temps."],
	"ferme": ["Porte close", "Il manque un employé ou une route à un bâtiment."],
	"biere": ["Plus de bière", "Il faut des champs d'orge, une brasserie et une route des employés jusqu'à l'entrée derrière la taverne."],
	"chope": ["Une bonne chope", ""],
	"meteo": ["Météo", "Pluie en terrasse, grenouilles, dragon… ou écus tombés du ciel."],
	"pas_temple": ["Soigné à la bière", "Bâtissez un temple."],
	"fripier": ["Pantalon retrouvé", ""],
	"temple": ["Soigné au temple", ""],
	"achat": ["Équipement acheté", ""],
	"entrainement": ["Séance d'entraînement", ""],
	"auberge": ["Nuit à l'auberge", ""],
	"bains": ["Bain délassant", ""],
	"rayon_vide": ["Rayon vide", "Vérifiez la chaîne qui fournit l'atelier de sa classe."],
	"auberge_pleine": ["Auberge complète", "Bâtissez une autre auberge."],
	"pas_auberge": ["Nuit dans la paille", "Bâtissez une auberge."],
	"grotte": ["Donjon vide", "Recrutez des monstres."],
	"butin": ["Expédition réussie", ""],
	"defaite": ["Vaincu au donjon", "Des donjons moins durs pour leur niveau, de meilleures armes, un temple."],
	"blesse": ["Blessé en ville", "Des gardes et une muraille contre les attaques."],
	"sale": ["Saleté dans la rue", "Bâtissez une cabane de balayeur (branche Ville)."],
	"decor": ["Joli décor", ""],
	"balade": ["Balade au grand air", "Laissez des prés et des rives libres près des routes."],
	"frisson": ["Le frisson du saut", ""],
	"spectacle": ["Spectacle au donjon", ""],
	"soupe": ["Collant de soupe", "La Marmite colle : d'autres entrées mènent au niveau 5."],
	"vague": ["Vague repoussée", ""],
	"bagarre_gagnee": ["Bagarre gagnée", ""],
	"bagarre": ["Bagarre perdue ou nulle", "Les bagarres déçoivent les perdants : c'est le prix du spectacle."],
	"faim": ["Ventre vide", "Bâtissez une ferme."],
	"file": ["Attente trop longue", "Doublez le bâtiment, ou installez une estrade de barde à côté."],
	"service": ["Mal servi", "Le personnel est à bout : bâtissez une buvette du personnel."],
	"accueil": ["Accueil chaleureux (remise)", ""],
	"surtaxe": ["Surtaxé par un employé à bout", "Le personnel se venge sur les prix : remontez-lui le moral."],
	"arrest": ["Ramassé par la garde", "Le couvre-feu calme les ivrognes, mais ils n'aiment pas ça."],
	"sec": ["Bière réservée au personnel", "Une revendication de la Fronde des Tabliers : ça passera."],
}
## Raisons de départ des héros (City.left)
const LEAVES := {
	"comble": "repartis comblés",
	"mecontent": "partis mécontents",
	"soins": "rentrés blessés, sans soins",
	"taverne": "partis faute de taverne",
	"entree": "partis devant le prix d'entrée",
	"reconverti": "installés en ville",
}
const B_ORDER := ["taverne", "rats", "clocher", "puits", "plongeoir", "crypte", "corbillard", "tombe", "ogres", "monteplats", "marmite", "faille", "ascenseur", "toboggan", "embarcadere", "cloche", "plongeon", "galerie", "wagonnet", "tyrolienne", "bibliotheque", "portail", "trappe", "escalier", "wyverne", "gueule", "auberge", "bains", "ferme", "champ", "brasserie", "guilde", "arene", "camp", "temple", "mine", "fonderie", "ecurie", "forgeron", "bucheron", "scierie", "carriere", "archerie", "mandragore", "alambic", "echoppe", "rucher", "ciergerie", "fripier", "comptoir", "boutique", "tour", "muraille", "porte", "poste", "maison", "entrepot", "buvette", "balayeur", "fleurs", "lampion", "fontaine", "statue", "kiosque"]
## demi-taille en unités (une case = 2 unités) ; par défaut 2 (bâtiment de 2×2 cases)
## Places de chevaux par écurie.
const STABLE_SLOTS := 20
## bâtiments à poser à côté d'un gisement (U.DEPOSITS) : sorte et nom
const DEPOSIT := {"carriere": "pierre", "bucheron": "bois", "mine": "fer", "rucher": "fleurs", "mandragore": "sorciere"}
const DEPOSIT_N := {"pierre": "un gisement de pierre", "bois": "un bosquet", "fer": "un affleurement de fer", "fleurs": "un pré fleuri", "sorciere": "un rond de sorcière"}
## bâtiments à poser sur une terre fertile (U.FERTILE)
const FERTILE := ["ferme", "champ"]
## zone de chalandise (voir Chaland) : rayon où un producteur livre, et rayon autour d'un gisement récolté à la main
const REACH := 22.5
const REACH_HAND := 15.0
## entrepôt : rayon de sa zone de chalandise, contenance (toutes matières confondues), relié seulement par une route des employés
const DEPOT_R := 22.5
const DEPOT_CAP := 60
const STAFF_ONLY := ["entrepot"]
## un atelier va chercher sa matière à l'entrepôt quand sa réserve (et ce qui arrive) tombe sous ce seuil
const DEPOT_FETCH := 3
const HALF := {"boutique": 3, "tour": 1, "muraille": 1, "porte": 1, "taverne": 3, "clocher": 3, "plongeoir": 3, "crypte": 3, "corbillard": 3, "tombe": 3, "ogres": 3, "monteplats": 3, "marmite": 3, "faille": 3, "ascenseur": 3, "toboggan": 3, "embarcadere": 3, "cloche": 3, "plongeon": 3, "galerie": 3, "wagonnet": 3, "tyrolienne": 3, "bibliotheque": 3, "portail": 3, "trappe": 3, "escalier": 3, "wyverne": 3, "gueule": 3, "arene": 5, "ecurie": 3, "bains": 3, "entrepot": 3, "camp": 5, "fleurs": 1, "lampion": 1, "statue": 1}
## places simultanées
const ROOM := {"taverne": 20, "auberge": 10, "camp": 6, "bains": 6,
	"rats": 5, "clocher": 5, "puits": 5, "plongeoir": 5, "crypte": 8, "corbillard": 8, "tombe": 8, "ogres": 8, "monteplats": 8, "marmite": 8, "faille": 10, "ascenseur": 10, "toboggan": 10, "embarcadere": 10, "cloche": 10, "plongeon": 10, "galerie": 12, "wagonnet": 12, "tyrolienne": 12, "bibliotheque": 12, "portail": 12, "trappe": 12, "escalier": 14, "wyverne": 14, "gueule": 14}
## clients servis en même temps au comptoir ; les suivants font la queue dans la rue
const COUNTER := {"temple": 2, "fripier": 2, "boutique": 2}
## Bâtiments recevant du public (hors donjon) : chaque niveau acheté ajoute +50 % de la capacité de base
## (places, comptoirs, stalles) et un étage (`Site.grow`). Prix : coût du bâtiment × niveau actuel.
const PUBLIC := ["taverne", "auberge", "camp", "bains", "temple", "fripier", "boutique", "ecurie"]
const PUBLIC_MAX_LV := 5
const PUBLIC_LV_CAP := 0.5
## Cabane du balayeur : 5 niveaux, un balai enchanté de plus par niveau (prix : coût × niveau actuel).
const BROOM_MAX_LV := 5
## zone nettoyée : rayon autour de la cabane (20 cases de 2)
const BROOM_R := 21.0
## Bains : à bâtir à moins de BATH_WATER unités d'un lac (bord de l'emprise) ; un héros y va au-delà de BATH_TIRED de fatigue
## et en ressort allégé de BATH_REST ; un habitant à bout y regagne BATH_GAIN de moral (places du personnel : BREAK_ROOM)
const BATH_WATER := 5.0
const BATH_TIRED := 45.0
const BATH_REST := 60.0
const BATH_GAIN := 30.0
## Transporteurs rapides : +10 % de vitesse par rang, 10 rangs
const HAUL_FAST := 0.1
## Pont : prix (or)
const BRIDGE_COST := 25
## rus enchantés (Canal) : prix d'une case de canal et d'un tourniquet (rendus à la démolition),
## vitesse des chargements (cases par seconde), délai entre deux versements d'un producteur
const CANAL_COST := 2
const TOURNIQUET_COST := 20
const CANAL_SPD := 0.8
const CANAL_FEED := 1.0
## zone de chalandise de l'auberge : 15 cases (30 unités)
const INN_R := 30.0
## file d'attente : longueur maximale, seuil d'agacement et patience (secondes)
const LINE_MAX := 10
const LINE_CALM := 8.0
const LINE_PATIENCE := 30.0
## camp d'entraînement : niveau maximal enseigné, séances par héros
const CAMP_MAX_LV := 5
const CAMP_SESSIONS := 2
## le premier exemplaire de ces bâtiments est offert
const FIRST_FREE := ["taverne", "ferme"]
const START_BEER := 5
const START_FOOD := 60
const FOOD_CYCLE := 30.0
## ferme : nourriture par cycle au niveau 1, gain par niveau, niveau maximal, prix d'un agrandissement (× niveau actuel)
const FARM_FOOD := 50
const FARM_LV_FOOD := 50
const FARM_MAX_LV := 5
const FARM_LV_COST := 40

const GUARD_COST := 40
## Paie, versée toutes les PAY_CYCLE s dès le premier héros entré en ville : or par employé, garde et transporteur ;
## un monstre touche « monstre » × son niveau. Caisse insuffisante : grève (G.strike) jusqu'à ce que la paie passe.
const PAY_CYCLE := 30.0
const PAY := {"employe": 3, "garde": 4, "transporteur": 2, "monstre": 1}
## « l'administration » : +1 or au salaire de chaque employé par tranche de PAY_ADMIN employés en ville
const PAY_ADMIN := 8
## Impôt du Baron, prélevé après chaque paie : TAX_RATE de l'or au-delà de TAX_FREE (freine la thésaurisation, pas la dépense)
const TAX_FREE := 1000
const TAX_RATE := 0.03
## Droit d'entrée au donjon (G.entry_fee), payé par chaque héros qui descend, quel que soit l'accès ; réglé par le joueur, ENTRY_FEE_MIN au moins.
## Prix jugé correct par un héros : ENTRY_FAIR + ENTRY_FAIR_LV × niveau (double pour un Héros de Renom). Au-delà il râle,
## et refuse d'autant plus souvent (toujours au double) : il quitte alors la ville. Au-dessus de la moitié de ce prix, il paie en grimaçant.
const ENTRY_FEE := 1
const ENTRY_FEE_MIN := 1
const ENTRY_FAIR := 4.0
const ENTRY_FAIR_LV := 3.0
## ----------------------------------------------------------- moral du personnel
## Employés et transporteurs (pas le balai enchanté) : moral de 0 à 100, variations par Villager.mood(delta, cause).
## Sous SLOW, ils travaillent moins vite (jusqu'à SLOW_K à 0) ; sous RUDE, ils servent mal ; à 0, ils démissionnent.
const MORALE_START := 75.0
const MORALE_SLOW := 50.0
const MORALE_SLOW_K := 0.55
const MORALE_RUDE := 25.0
## usure au travail (par seconde) ; regain quand la paie passe ; perte quand elle ne passe pas ; décor près du poste (par seconde et par point d'ambiance)
const MORALE_WEAR := 0.12
const MORALE_PAY := 3.0
const MORALE_STRIKE := -10.0
const MORALE_DECOR := 0.05
## délai avant qu'un remplaçant reprenne un poste quitté
const REHIRE := 20.0
## buvette du personnel : pause sous ce moral, durée, places, délai entre deux pauses, regain
const BREAK_BELOW := 60.0
const BREAK_DUR := 8.0
const BREAK_ROOM := 4
const BREAK_CD := 60.0
const BREAK_GAIN := 35.0
## ivresse : verres d'avance pour être éméché ; dégrisement (verres par seconde)
const TIPSY := 3.0
const SOBER_RATE := 1.0 / 150.0
## héros éméché : chance de bousculer un habitant à portée (par seconde), répit de l'habitant bousculé
const BUMP_RATE := 0.6
const BUMP_CD := 20.0
## ardoise : un héros éméché ou mécontent (satisfaction sous TAB_SAT) part parfois sans payer
const TAB_CHANCE := 0.25
const TAB_SAT := 35.0
## prix « tête de client » : moral haut, remise ; moral bas, surtaxe (or en plus, satisfaction en moins)
const PRICE_KIND := 80.0
const PRICE_KIND_K := 0.85
const PRICE_SOUR := 35.0
const PRICE_SOUR_K := 1.25
## prime de pénibilité (recherche « prime ») : or de plus par employé et transporteur à chaque paie, moral en plus
const PRIME_PAY := 1
const PRIME_GAIN := 4.0
## couvre-feu et délation : les gardes ramassent les ivrognes (seuls, pas les compagnies), cellule, amende
const CELL := 20.0
const FINE := 5
const PATROL_R := 22.0
## Fronde des Tabliers : moral moyen sous BELOW pendant HOLD s (au moins MIN habitants), puis répit de CD s.
## Payer : PAY or par frondeur, +GAIN de moral ; céder : +CEDE et une revendication ; gardes : moral à CRUSH ;
## sans réponse au bout de TIMEOUT s, ils rentrent bredouilles (−10).
const FRONDE_BELOW := 35.0
const FRONDE_HOLD := 45.0
const FRONDE_CD := 300.0
const FRONDE_MIN := 4
const FRONDE_PAY := 15
const FRONDE_GAIN := 40.0
const FRONDE_CEDE := 25.0
const FRONDE_CRUSH := 15.0
const FRONDE_TIMEOUT := 90.0
## revendications : [clé, texte] ; « sec » : la taverne ne sert plus de bière aux héros pendant DRY s
const FRONDE_ASKS := [["sec", "Pas de bière pour les héros pendant 2 minutes"], ["bagarres", "La place des bagarres ferme 3 minutes"], ["prime", "Une prime tout de suite : 5 or chacun"]]
const FRONDE_DRY := 120.0
const FRONDE_ARENA := 180.0
## causes du moral du personnel (journal City.staff)
const STAFF_MOODS := {
	"bouscule": "Bousculé par un ivrogne",
	"ardoise": "Client parti sans payer",
	"querelle": "Engueulé au comptoir",
	"sale": "Saleté dans la rue",
	"usure": "Usure du travail",
	"greve": "Paie impayée",
	"paie": "Paie versée",
	"pause": "Pause à la buvette",
	"bains": "Pieds dans l'eau aux bains",
	"decor": "Joli quartier",
	"fronde": "Fronde des Tabliers",
	"prime": "Prime de pénibilité",
}

## Prime d'une vague repoussée (80 + 50 par vague) plafonnée ; l'excédent devient des récits, 1 par tranche de 100 or
const WAVE_GOLD_MAX := 300
## Comptoir commercial : lots vendus aux marchands [marchandise, quantité, or reçu]
const SELL_LOTS := [["beer", 10, 3], ["beer", 100, 30], ["food", 10, 5], ["food", 50, 25]]
const GOODS := {"beer": ["bière", "bières"], "food": ["vivre", "vivres"]}
const NEEDS_WORKER := ["boutique", "ecurie", "auberge", "temple", "echoppe", "fripier", "carriere", "mine", "fonderie", "forgeron", "bucheron", "scierie", "archerie", "mandragore", "alambic", "rucher", "ciergerie", "tour", "poste", "ferme", "champ", "brasserie", "guilde", "balayeur", "camp", "bains",
	"puits", "corbillard", "monteplats", "cloche", "wagonnet", "wyverne", "portail"]
const WALLISH := ["muraille", "porte"]
const PAINT := ["route", "route_emp", "pont", "canal", "tourniquet", "muraille", "demolir"]
## bâtiments à entrée des employés (une case derrière, flèche au sol) : la matière première n'entre que par là,
## les héros achètent par la façade
const STAFF_IN := ["boutique", "taverne", "brasserie", "fonderie", "forgeron", "scierie", "archerie", "alambic", "echoppe", "ciergerie", "temple"]
const KIND := {"ore": ["minerai", "minerais"], "ing": ["lingot", "lingots"], "wood": ["bûche", "bûches"], "orge": ["botte d'orge", "bottes d'orge"],
	"plank": ["planche", "planches"], "mandra": ["mandragore", "mandragores"], "ess": ["fiole", "fioles"], "wax": ["pain de cire", "pains de cire"], "candle": ["cierge", "cierges"],
	"beer": ["tonneau de bière", "tonneaux de bière"], "arme": ["arme", "armes"], "arcs": ["arc", "arcs"], "bagu": ["baguette", "baguettes"], "noue": ["bâton étrange", "bâtons étranges"]}

const WEAPONS := {
	"epee": {"n": "Épée", "f": 1, "p": 12, "two": 0, "want": "une épée qui brille", "aff": "les épées", "shop": "forgeron"},
	"hache": {"n": "Hache", "f": 1, "p": 14, "two": 0, "want": "une grosse hache", "aff": "les haches", "shop": "forgeron"},
	"masse": {"n": "Masse", "f": 1, "p": 13, "two": 0, "want": "une masse qui fait bonk", "aff": "les masses", "shop": "forgeron"},
	"lance": {"n": "Lance", "f": 1, "p": 12, "two": 0, "want": "une lance bien pointue", "aff": "les lances", "shop": "forgeron"},
	"noueux": {"n": "Bâton étrange", "f": 0, "p": 10, "two": 1, "want": "un bâton étrange (il fait de la lumière)", "aff": "les bâtons étranges", "shop": "temple", "only0": 1},
	"arc": {"n": "Arc", "f": 0, "p": 16, "two": 1, "want": "un arc, comme dans les légendes", "aff": "les arcs", "shop": "archerie"},
	"baton": {"n": "Baguette magique", "f": 1, "p": 18, "two": 1, "want": "une baguette magique (pas trop cuite)", "aff": "les baguettes magiques", "shop": "echoppe"},
}
const TIERS := [{"m": 1, "pow": 1}, {"m": 3, "pow": 2}]
const SHIELDS := {"bois": {"n": "bouclier en bois", "p": 8, "def": 1}, "fer": {"n": "bouclier en fer", "p": 22, "def": 2}}
const ING_W := [1, 2]
const ING_S := {"bois": 1, "fer": 2}
const STOCK := {"carriere": {"out": 15}, "mine": {"out": 10}, "fonderie": {"inp": 10, "out": 10}, "forgeron": {"inp": 12, "out": 6}, "bucheron": {"out": 10}, "scierie": {"inp": 10, "out": 10}, "archerie": {"inp": 12, "out": 6}, "mandragore": {"out": 10}, "alambic": {"inp": 10, "out": 10}, "echoppe": {"inp": 8, "out": 6}, "rucher": {"out": 10}, "ciergerie": {"inp": 10, "out": 10}, "temple": {"inp": 8, "out": 6}, "champ": {"out": 10}, "brasserie": {"inp": 10, "out": 10}, "taverne": {"inp": 2000}}
## chopes par tonneau : la brasserie remplit un tonneau par botte d'orge, livré à la cave d'une taverne
const KEG := 6
## niveaux de ville : [nom, héros en ville pour l'atteindre] ; un niveau atteint est acquis
const TOWN := [["Rien", 0], ["Hameau", 5], ["Village", 50], ["Petit bourg", 250]]
## niveau de ville qui ouvre les classes de héros (Village), puis les vagues et les bagarres de rue (Petit bourg)
const TOWN_CLASS := 2
const TOWN_WAVES := 3
## vagues d'attaque (désactivées : la menace reste à zéro ; F2 en lance encore une pour les tests)
const WAVES := false
## maisons des feux follets : habitants par maison, et portée (10 cases) entre la maison et le poste
## vitesse de production des ressources (récolte, transformation, brasserie ; pas les objets des ateliers ni la ferme)
const RES_SPEED := 4.0
const HOUSE_CAP := 5
## maison : 5 niveaux, +HOUSE_CAP lits par niveau (prix : coût × niveau actuel)
const HOUSE_MAX_LV := 5
## paliers de la recherche « Transporteurs » (prix doublé à chaque palier) et bâtiments producteurs qui reçoivent les leurs
const HAUL_IDS := ["transport", "transport_2", "transport_3", "transport_4", "transport_5"]
const PRODUCERS := ["champ", "mine", "bucheron", "mandragore", "rucher", "fonderie", "scierie", "alambic", "ciergerie", "brasserie", "forgeron", "archerie", "echoppe", "temple"]
const HOUSE_R := 20.0
## bâtiments sans clients (rien qu'un héros achète) qu'une route des employés suffit à relier (une route des héros aussi) ;
## ce qui vend aux héros, accueille les héros ou les gardes demande une route des héros
const STAFF_LINK := ["maison", "ferme", "champ", "brasserie", "mine", "bucheron", "carriere", "mandragore", "rucher",
	"fonderie", "scierie", "alambic", "ciergerie", "balayeur", "buvette", "forgeron", "archerie", "echoppe", "temple"]
const CHAINS := [["champ", "brasserie", "orge"], ["fonderie", "forgeron", "ing"], ["scierie", "archerie", "plank"], ["alambic", "echoppe", "ess"], ["ciergerie", "temple", "candle"],
	["mine", "fonderie", "ore"], ["bucheron", "scierie", "wood"], ["mandragore", "alambic", "mandra"], ["rucher", "ciergerie", "wax"],
	["brasserie", "taverne", "beer"], ["forgeron", "boutique", "arme"], ["archerie", "boutique", "arcs"], ["echoppe", "boutique", "bagu"], ["temple", "boutique", "noue"]]
## matières brutes : livrées après les produits finis quand il faut choisir
const RAW := ["ore", "wood", "mandra", "wax"]
## récolte : [secondes, texte flottant, étincelles, dispersion, décalage z]
const GATHER := {"mine": [7, "+1 minerai", 6, 0.4, 1], "carriere": [7, "+1 pierre", 5, 0.5, 0.6], "bucheron": [6, "+1 bûche", 0, 0, 0], "champ": [6, "+1 orge", 0, 0, 0],
	"mandragore": [6, "+1 mandragore", 0, 0, 0], "rucher": [6, "+1 cire", 0, 0, 0]}
## transformation : [consommé, produit, secondes, texte flottant]
const TRANSFORM := {"fonderie": [2, 1, 6, "+1 lingot"], "scierie": [1, 1, 5, "+1 planche"], "alambic": [2, 1, 6, "+1 fiole"], "ciergerie": [2, 1, 6, "+1 cierge"],
	"forgeron": [1, 1, 8, "+1 arme"], "archerie": [1, 1, 8, "+1 arc"], "echoppe": [1, 1, 8, "+1 baguette"], "temple": [1, 1, 8, "+1 bâton étrange"]}
## ateliers qui vendent un objet fabriqué ; le tout premier objet attire la classe correspondante
const SHOPS := {"forgeron": "guerrier", "archerie": "ranger", "echoppe": "magicien", "temple": "clerc"}
## ce que chaque atelier livre à la Boutique (sorte de D.KIND)
const SHOP_KIND := {"forgeron": "arme", "archerie": "arcs", "echoppe": "bagu", "temple": "noue"}
## Boutique : étals (un par arme, « bouclier » pour les boucliers), +1 par niveau, pièces par étal
const ETAL_N := 4
const ETAL_MAX := 8
const ETAL_CAP := 6
## enseigne : trois étals d'une même classe (ou davantage) ; mélangée : Bazar
const ENSEIGNE_N := 3
const ENSEIGNE := {"guerrier": "Armurerie", "ranger": "Comptoir du chasseur", "magicien": "Officine", "clerc": "Bondieuserie"}
## héros de la classe de l'enseigne : satisfaction en plus, prix majorés
const ENSEIGNE_SAT := 3
const ENSEIGNE_K := 1.1
## Bazar : chaque membre d'une compagnie qui y achète
const BAZAR_SAT := 2

## ----------------------------------------------------------- arbre de recherche
## Tout se paie en récits : ordinaires (racontés en terrasse par n'importe quel héros) et peu communs
## (exploits rapportés du donjon par les héros de classe 1, guerriers et rangers, racontés à la taverne).
## L'or sert aux bâtiments et à l'entretien. Deux recherches à la fois : une de héros, une de ville ou de donjon.
const BRANCHES := {
	"heros": {"n": "Héros", "cur": "récits"},
	"ville": {"n": "Ville", "cur": "récits"},
	"donjon": {"n": "Donjon", "cur": "récits"},
}
## de quoi bâtir toute la première chaîne : ferme (recherche), champ, brasserie (la taverne est offerte)
const START_GOLD := 500
const START_TALES := 3
## acquises dès le départ : la première tournée et ses bâtiments
const START_RESEARCH := {"base": true, "taverne": true, "champ": true, "brasserie": true, "maison": true, "ferme": true}
const FIRST_RESEARCH := "base"
## durée d'une recherche : secondes par récit ordinaire et par récit peu commun dépensés, et durée minimale
const RESEARCH_SEC := 3.0
const RESEARCH_RARE_SEC := 3.0
const RESEARCH_MIN := 3.0
## chaînes de classes : ouvertes par le premier débutant entré en ville
const HERO_CHAINS := ["guerrier", "ranger", "magicien", "clerc"]
## récit rapporté du donjon par une classe après une victoire ("rare" : peu commun ; les classes de niveau 2 viendront plus tard)
const CLASS_TALE := {"guerrier": "rare", "ranger": "rare"}
## récolte à la main (clic gauche maintenu sur un gisement) : secondes par unité, bâtiment qui la reçoit, texte
const HARVEST := {"fer": {"sec": 1.0, "to": "fonderie", "txt": "+1 minerai", "sfx": "hit"}, "bois": {"sec": 1.0, "to": "scierie", "txt": "+1 bûche", "sfx": "tap"}}
## réputation par classe (0 à 100) : objet fabriqué, client servi, rayon vide ; poids d'arrivée = réputation / CREP_W
const CREP_START := 30.0
const CREP_CRAFT := 2.0
const CREP_EMPTY := -4.0
const CREP_W := 20.0
const RESEARCH := {
	"base": {"branch": "heros", "n": "Première tournée", "cost": 1, "ids": [], "chain": ["taverne", "champ", "brasserie", "maison"], "req": [], "desc": "Attire les héros débutants (niveau 0) et ouvre les premières recherches de la ville."},
	"guerrier": {"branch": "heros", "n": "Guerrier", "cost": 10, "ids": [], "chain": ["fonderie", "forgeron", "mine"], "req": ["base"], "wep": "epee", "item": "Épée en métal", "harvest": "fer", "desc": "Une épée, un casque, aucune stratégie. Ouvre la recherche de la fonderie, puis de la forge. Le minerai se ramasse à la main sur un affleurement de fer, en attendant la mine."},
	"ranger": {"branch": "heros", "n": "Ranger", "cost": 10, "ids": [], "chain": ["scierie", "archerie", "bucheron"], "req": ["base"], "wep": "arc", "item": "Arc", "harvest": "bois", "desc": "Frappe de loin. Ouvre la recherche de la scierie, puis de l'archerie. Les bûches se ramassent à la main dans un bosquet, en attendant le bûcheron."},
	"magicien": {"branch": "heros", "n": "Magicien", "cost": 10, "rare": 5, "ids": [], "chain": ["mandragore", "alambic", "echoppe"], "req": ["guerrier", "ranger"], "wep": "baton", "item": "Baguette magique", "desc": "Maîtrise le feu. Les rideaux, moins."},
	"clerc": {"branch": "heros", "n": "Prêtre", "cost": 10, "rare": 5, "ids": [], "chain": ["rucher", "ciergerie", "temple"], "req": ["guerrier", "ranger"], "wep": "noueux", "item": "Bâton étrange", "desc": "Le temple soigne aussi les blessés, contre une offrande."},
	"taverne": {"branch": "ville", "n": "Taverne", "cost": 1, "ids": ["taverne"], "req": ["base"], "pos": [0, 1], "desc": "Le cœur de la ville : de la bière, des tables, des histoires."},
	"champ": {"branch": "ville", "n": "Champ d'orge", "cost": 1, "ids": ["champ"], "req": ["base"], "pos": [0, 3], "desc": "De l'orge pour la brasserie."},
	"maison": {"branch": "ville", "n": "Maison des follets", "cost": 1, "ids": ["maison"], "req": ["base"], "pos": [0, 5], "desc": "Un toit pour les feux follets : sans lit à portée, pas d'employé."},
	"brasserie": {"branch": "ville", "n": "Brasserie", "cost": 1, "ids": ["brasserie"], "req": ["champ"], "pos": [1, 3], "desc": "L'orge devient bière, livrée aux tavernes."},
	"ferme": {"branch": "ville", "n": "Ferme", "cost": 3, "ids": ["ferme"], "req": ["taverne"], "pos": [1, 1], "desc": "De quoi nourrir les héros avant qu'ils ne mangent le tavernier."},
	"boutique": {"branch": "ville", "n": "Boutique", "cost": 3, "ids": ["boutique"], "req": ["taverne"], "pos": [1, 0], "desc": "Halle du marché où les héros achètent les armes des ateliers. Indispensable aux classes de héros."},
	"comptoir": {"branch": "ville", "n": "Comptoir commercial", "cost": 5, "ids": ["comptoir"], "req": ["ferme"], "pos": [2, 0], "desc": "Vendre le surplus de bière et de vivres."},
	"fripier": {"branch": "ville", "n": "Fripier", "cost": 8, "ids": ["fripier"], "req": ["comptoir"], "pos": [3, 0], "desc": "Un pantalon pour chaque héros vaincu."},
	"ecurie": {"branch": "ville", "n": "Écurie", "cost": 12, "rare": 1, "ids": ["ecurie"], "req": ["fripier"], "pos": [4, 0], "desc": "Un parking payant, mais pour chevaux."},
	"bains": {"branch": "ville", "n": "Bains", "cost": 10, "rare": 1, "ids": ["bains"], "req": ["ecurie"], "pos": [5, 0], "desc": "Des bains au bord de l'eau : les héros fourbus s'y délassent, le personnel à bout y trempe les pieds."},
	"auberge": {"branch": "ville", "n": "Auberge", "cost": 6, "ids": ["auberge"], "req": ["ferme"], "pos": [2, 1], "desc": "Les héros dorment en ville et repartent à l'aventure plus souvent."},
	"guilde": {"branch": "ville", "n": "Guilde des aventuriers", "cost": 10, "ids": ["guilde"], "req": ["auberge"], "pos": [3, 1], "desc": "Former des groupes avec les solitaires."},
	"arene": {"branch": "ville", "n": "Place des Bagarres", "cost": 12, "rare": 1, "ids": ["arene"], "req": ["guilde"], "pos": [4, 1], "desc": "Les groupes rivaux se tapent dessus, avec un billet d'entrée."},
	"camp": {"branch": "ville", "n": "Camp d'entraînement", "cost": 15, "rare": 2, "ids": ["camp"], "req": ["arene"], "pos": [5, 1], "desc": "Des mannequins de paille, un maître d'armes qui crie : les débutants y gagnent des niveaux avant de descendre."},
	"poste": {"branch": "ville", "n": "Poste de garde", "cost": 5, "ids": ["poste", "garde"], "req": ["ferme"], "pos": [2, 2], "desc": "Recruter des gardes contre les jaloux."},
	"carriere": {"branch": "ville", "n": "Carrière", "cost": 6, "ids": ["carriere"], "req": ["poste"], "pos": [3, 2], "desc": "La pierre nécessaire aux fortifications."},
	"tour": {"branch": "ville", "n": "Tour de garde", "cost": 10, "rare": 1, "ids": ["tour"], "req": ["carriere"], "pos": [4, 2], "desc": "Une tour qui tire toute seule."},
	"muraille": {"branch": "ville", "n": "Muraille", "cost": 10, "rare": 1, "ids": ["muraille"], "req": ["tour"], "pos": [5, 2], "desc": "Des murs, bloc par bloc."},
	"porte": {"branch": "ville", "n": "Porte", "cost": 5, "rare": 1, "ids": ["porte"], "req": ["muraille"], "pos": [6, 2], "desc": "Une porte dans la muraille : héros et habitants passent, les ennemis non."},
	"couvre": {"branch": "ville", "n": "Couvre-feu", "cost": 8, "rare": 1, "ids": [], "icons": ["poste", "taverne"], "req": ["tour"], "pos": [5, 3], "desc": "Les gardes ramassent les ivrognes (20 s au poste, 5 or d'amende) et la taverne ne ressert plus les héros éméchés. Le personnel respire ; la caisse un peu moins."},
	"pause": {"branch": "ville", "n": "Buvette du personnel", "cost": 4, "ids": ["buvette"], "req": ["ferme"], "pos": [2, 3], "desc": "Les héros boivent, bousculent et partent sans payer : le personnel craque. Une buvette rien qu'à lui, pour souffler et repartir requinqué."},
	"entrepot": {"branch": "ville", "n": "Entrepôt", "cost": 8, "ids": ["entrepot"], "req": ["ferme"], "pos": [2, 4], "desc": "Un hangar relié par les routes des employés : le surplus des producteurs y attend preneur, et un atelier peut se bâtir loin de son fournisseur si l'entrepôt les couvre tous les deux."},
	"proprete": {"branch": "ville", "n": "Cabane du balayeur", "cost": 4, "ids": ["balayeur"], "req": ["ferme"], "pos": [2, 5], "desc": "Pas de balayeur : un balai enchanté qui balaie tout seul. Et beaucoup de crottin."},
	"fleurs": {"branch": "ville", "n": "Parterre de fleurs", "cost": 2, "ids": ["fleurs"], "req": ["proprete"], "pos": [3, 5], "desc": "Des fleurs : les héros qui passent sont un peu plus contents."},
	"lampion": {"branch": "ville", "n": "Réverbère", "cost": 2, "ids": ["lampion"], "req": ["fleurs"], "pos": [4, 5], "desc": "Un réverbère : la rue est plus accueillante, même la nuit."},
	"fontaine": {"branch": "ville", "n": "Fontaine", "cost": 3, "ids": ["fontaine"], "req": ["lampion"], "pos": [5, 5], "desc": "Une fontaine sur la place : de l'eau, des pièces, des sourires."},
	"kiosque": {"branch": "ville", "n": "Estrade du barde", "cost": 4, "ids": ["kiosque"], "req": ["fontaine"], "pos": [6, 5], "desc": "Un barde sur son estrade : les files d'attente ne s'agacent plus."},
	"statue": {"branch": "ville", "n": "Statue", "cost": 4, "ids": ["statue"], "req": ["kiosque"], "pos": [7, 5], "desc": "La statue du dernier Héros de Renom : sa race l'adore."},
	"transport": {"branch": "ville", "n": "Transporteurs", "cost": 6, "ids": [], "icons": ["champ", "brasserie"], "req": ["ferme"], "pos": [2, 6], "desc": "Un feu follet transporteur pour chaque bâtiment producteur (champ, mine, fonderie, brasserie…), déjà posé ou à venir : il livre sa production, l'employé reste à son poste. Logé à 10 cases au plus du bâtiment."},
	"transport_2": {"branch": "ville", "n": "Transporteurs II", "cost": 12, "ids": [], "icons": ["champ", "brasserie"], "req": ["transport"], "pos": [3, 6], "desc": "Un deuxième transporteur pour chaque bâtiment producteur."},
	"transport_3": {"branch": "ville", "n": "Transporteurs III", "cost": 24, "ids": [], "icons": ["champ", "brasserie"], "req": ["transport_2"], "pos": [4, 6], "desc": "Un troisième transporteur pour chaque bâtiment producteur."},
	"transport_4": {"branch": "ville", "n": "Transporteurs IV", "cost": 48, "ids": [], "icons": ["champ", "brasserie"], "req": ["transport_3"], "pos": [5, 6], "desc": "Un quatrième transporteur pour chaque bâtiment producteur."},
	"transport_5": {"branch": "ville", "n": "Transporteurs V", "cost": 96, "ids": [], "icons": ["champ", "brasserie"], "req": ["transport_4"], "pos": [6, 6], "desc": "Un cinquième transporteur pour chaque bâtiment producteur."},
	"etages": {"branch": "ville", "n": "Étages", "cost": 4, "ids": [], "icons": ["taverne", "maison", "ferme"], "repeat": true, "max": 4, "step": true, "req": ["maison"], "pos": [1, 5], "desc": "Permet d'agrandir les bâtiments d'un niveau de plus (bouton « Agrandir » de leur fiche) : rang 1, niveau 2 ; … rang 4, niveau 5. Le prix augmente à chaque rang."},
	"vitesse": {"branch": "ville", "n": "Transporteurs rapides", "cost": 4, "ids": [], "icons": ["champ", "fonderie"], "repeat": true, "max": 10, "step": true, "req": ["transport"], "pos": [3, 3], "desc": "+10 % de vitesse pour les transporteurs, à chaque rang. 10 rangs : le prix augmente à chaque rang."},
	"prime": {"branch": "ville", "n": "Prime de pénibilité", "cost": 10, "rare": 1, "ids": [], "icons": ["buvette", "ferme"], "req": ["transport"], "pos": [3, 4], "desc": "+1 or par employé et transporteur à chaque paie. Ils râlent toujours, mais ils restent : le moral remonte bien plus à chaque paie."},
	"canaux": {"branch": "ville", "n": "Rus enchantés", "cost": 8, "ids": [], "icons": ["fonderie", "forgeron"], "req": ["transport"], "pos": [4, 3], "desc": "Des canaux de grès creusés dans le sol : le courant emporte la production sur des feuilles de nénuphar jusqu'à la porte de service du client, aussi loin qu'il le faut. Outils Canal (le sens du tracé donne celui du courant) et Tourniquet (partage les chargements entre ses sorties). Une route tracée par-dessus couvre le canal."},
	"ponts": {"branch": "ville", "n": "Ponts", "cost": 8, "ids": [], "icons": ["route", "route_emp"], "req": ["transport"], "pos": [4, 4], "desc": "Un pont fait passer une route au-dessus d'une autre, sans carrefour : les follets passent dessous sans croiser les héros (et leurs ivrognes). Outil Pont, à poser sur une route droite."},
	"fonderie": {"branch": "ville", "n": "Fonderie", "cost": 10, "ids": ["fonderie"], "req": ["guerrier"], "pos": [0, 7], "desc": "Fond le minerai de fer en lingots."},
	"forgeron": {"branch": "ville", "n": "Forge", "cost": 10, "ids": ["forgeron"], "req": ["fonderie"], "pos": [1, 7], "desc": "Forge des épées avec les lingots, livrées à la Boutique. La première en rayon attire les guerriers."},
	"mine": {"branch": "ville", "n": "Mine de fer", "cost": 15, "rare": 2, "ids": ["mine"], "req": ["forgeron"], "pos": [2, 7], "desc": "Fini de miner à la main : la mine extrait le minerai toute seule."},
	"arsenal": {"branch": "ville", "n": "Arsenal varié", "cost": 10, "rare": 2, "ids": [], "icons": ["forgeron"], "req": ["forgeron"], "pos": [2, 8], "desc": "La forge vend aussi haches, masses, lances et boucliers."},
	"scierie": {"branch": "ville", "n": "Scierie", "cost": 10, "ids": ["scierie"], "req": ["ranger"], "pos": [0, 9], "desc": "Débite les bûches en planches."},
	"archerie": {"branch": "ville", "n": "Archerie", "cost": 10, "ids": ["archerie"], "req": ["scierie"], "pos": [1, 9], "desc": "Fabrique des arcs avec les planches, livrés à la Boutique. Le premier en rayon attire les rangers."},
	"bucheron": {"branch": "ville", "n": "Bûcheron", "cost": 15, "rare": 2, "ids": ["bucheron"], "req": ["archerie"], "pos": [2, 9], "desc": "Fini de couper à la main : le bûcheron abat les arbres tout seul."},
	"mandragore": {"branch": "ville", "n": "Jardin de mandragores", "cost": 10, "ids": ["mandragore"], "req": ["magicien"], "pos": [0, 10], "desc": "Des mandragores qui hurlent quand on les cueille."},
	"alambic": {"branch": "ville", "n": "Alambic arcanique", "cost": 10, "ids": ["alambic"], "req": ["mandragore"], "pos": [1, 10], "desc": "Distille les mandragores en essence magique."},
	"echoppe": {"branch": "ville", "n": "Atelier d'enchanteur", "cost": 10, "ids": ["echoppe"], "req": ["alambic"], "pos": [2, 10], "desc": "Fabrique des baguettes magiques, livrées à la Boutique. La première en rayon attire les magiciens."},
	"rucher": {"branch": "ville", "n": "Rucher béni", "cost": 10, "ids": ["rucher"], "req": ["clerc"], "pos": [0, 11], "desc": "Des abeilles bénies, et leur cire."},
	"ciergerie": {"branch": "ville", "n": "Ciergerie", "cost": 10, "ids": ["ciergerie"], "req": ["rucher"], "pos": [1, 11], "desc": "Coule la cire en cierges."},
	"temple": {"branch": "ville", "n": "Temple", "cost": 10, "ids": ["temple"], "req": ["ciergerie"], "pos": [2, 11], "desc": "Soigne les blessés et fabrique des bâtons étranges, livrés à la Boutique. Le premier en rayon attire les prêtres."},
	"rats": {"branch": "donjon", "n": "Trappe de la fromagerie", "cost": 0, "rare": 10, "ids": ["rats"], "req": ["base"], "pos": [0, 5], "desc": "Une trappe chez le fromager, et une odeur de fromage."},
	"agrandir": {"branch": "donjon", "n": "Agrandir les niveaux", "cost": 10, "rare": 3, "ids": [], "icons": ["rats", "puits", "crypte"], "repeat": true, "req": ["rats"], "pos": [1, 8], "desc": "Double les places de héros de chaque accès au donjon (niveaux 2 à 10). Recherchable à l'infini : le prix double à chaque rang."},
	"clocher": {"branch": "donjon", "n": "Clocher enterré", "cost": 10, "rare": 5, "ids": ["clocher"], "req": ["rats"], "pos": [1, 5], "desc": "Trois façons de descendre : l'escalier (prudent), la machine (express) ou le saut (casse-cou)."},
	"puits": {"branch": "donjon", "n": "Monte-seau", "cost": 5, "rare": 3, "ids": ["puits"], "req": ["clocher"], "pos": [2, 4]},
	"plongeoir": {"branch": "donjon", "n": "Saut de l'ange", "cost": 5, "rare": 3, "ids": ["plongeoir"], "req": ["clocher"], "pos": [2, 6]},
	"crypte": {"branch": "donjon", "n": "Mausolée", "cost": 15, "rare": 8, "ids": ["crypte"], "req": ["clocher"], "pos": [2, 5], "desc": "Des morts motivés. Les prêtres sont aux anges."},
	"corbillard": {"branch": "donjon", "n": "Corbillard sur rails", "cost": 8, "rare": 4, "ids": ["corbillard"], "req": ["crypte"], "pos": [3, 4]},
	"tombe": {"branch": "donjon", "n": "Tombe fraîche", "cost": 8, "rare": 4, "ids": ["tombe"], "req": ["crypte"], "pos": [3, 6]},
	"ogres": {"branch": "donjon", "n": "Grand portail", "cost": 20, "rare": 12, "ids": ["ogres"], "req": ["crypte"], "pos": [3, 5], "desc": "Une porte très haute. Ce n'est pas bon signe."},
	"monteplats": {"branch": "donjon", "n": "Monte-plats", "cost": 10, "rare": 6, "ids": ["monteplats"], "req": ["ogres"], "pos": [4, 4]},
	"marmite": {"branch": "donjon", "n": "La Marmite", "cost": 10, "rare": 6, "ids": ["marmite"], "req": ["ogres"], "pos": [4, 6]},
	"faille": {"branch": "donjon", "n": "Escalier de basalte", "cost": 25, "rare": 14, "ids": ["faille"], "req": ["ogres"], "pos": [4, 5], "desc": "Le chauffage central de la ville, en quelque sorte."},
	"ascenseur": {"branch": "donjon", "n": "Ascenseur infernal", "cost": 13, "rare": 7, "ids": ["ascenseur"], "req": ["faille"], "pos": [5, 4]},
	"toboggan": {"branch": "donjon", "n": "Toboggan de lave", "cost": 13, "rare": 7, "ids": ["toboggan"], "req": ["faille"], "pos": [5, 6]},
	"embarcadere": {"branch": "donjon", "n": "Embarcadère", "cost": 30, "rare": 18, "ids": ["embarcadere"], "req": ["faille"], "pos": [5, 5], "desc": "Un lac sous la ville. Les rangers savent nager, paraît-il."},
	"cloche": {"branch": "donjon", "n": "Cloche de plongée", "cost": 15, "rare": 9, "ids": ["cloche"], "req": ["embarcadere"], "pos": [6, 4]},
	"plongeon": {"branch": "donjon", "n": "Grand plongeoir", "cost": 15, "rare": 9, "ids": ["plongeon"], "req": ["embarcadere"], "pos": [6, 6]},
	"galerie": {"branch": "donjon", "n": "Galerie étayée", "cost": 35, "rare": 22, "ids": ["galerie"], "req": ["embarcadere"], "pos": [6, 5], "desc": "Des golems qui forgent d'autres golems. Les magiciens les démontent."},
	"wagonnet": {"branch": "donjon", "n": "Wagonnet express", "cost": 18, "rare": 11, "ids": ["wagonnet"], "req": ["galerie"], "pos": [7, 4]},
	"tyrolienne": {"branch": "donjon", "n": "Tyrolienne", "cost": 18, "rare": 11, "ids": ["tyrolienne"], "req": ["galerie"], "pos": [7, 6]},
	"bibliotheque": {"branch": "donjon", "n": "Passage secret", "cost": 40, "rare": 26, "ids": ["bibliotheque"], "req": ["galerie"], "pos": [7, 5], "desc": "Une bibliothèque où les livres lisent les lecteurs."},
	"portail": {"branch": "donjon", "n": "Portail de runes", "cost": 20, "rare": 13, "ids": ["portail"], "req": ["bibliotheque"], "pos": [8, 4]},
	"trappe": {"branch": "donjon", "n": "Trappe du silence", "cost": 20, "rare": 13, "ids": ["trappe"], "req": ["bibliotheque"], "pos": [8, 6]},
	"escalier": {"branch": "donjon", "n": "Escalier royal", "cost": 50, "rare": 32, "ids": ["escalier"], "req": ["bibliotheque"], "pos": [8, 5], "desc": "Tout au fond, le trésor. Et ce qui dort dessus."},
	"wyverne": {"branch": "donjon", "n": "Taxi-wyverne", "cost": 25, "rare": 16, "ids": ["wyverne"], "req": ["escalier"], "pos": [9, 4]},
	"gueule": {"branch": "donjon", "n": "Gueule du dragon", "cost": 25, "rare": 16, "ids": ["gueule"], "req": ["escalier"], "pos": [9, 6]},
}
## bâtiment -> recherche qui le débloque
static var _unlock_by := {}
static func research_of(bid: String) -> String:
	if _unlock_by.is_empty():
		for r in RESEARCH:
			for b in RESEARCH[r].ids:
				_unlock_by[b] = r
	return _unlock_by.get(bid, "")

## ----------------------------------------------------------- donjon
## Un seul donjon, sous la ville. Chaque niveau a son accès : la grotte pour le premier, un bâtiment (b) pour les autres.
## base : niveau des monstres à leur arrivée ; mon : modèle ; cost : prix d'une recrue ; loot : or par niveau de monstre ;
## stay : durée d'une visite (s) ; cls / cls_pow : classe avantagée et multiplicateur de puissance.
const FLOORS := [
	{"n": "Le Marais des slimes", "b": "", "base": 1, "mon": "slime", "cost": 40, "loot": 6.0, "stay": [5, 8], "mons": ["Slime baveux", "Gelée existentielle", "Slime poli", "Flaque ambitieuse"]},
	{"n": "Le Royaume des rats", "b": "rats", "acc": ["rats"], "base": 2, "mon": "rat", "cost": 60, "loot": 6.0, "stay": [4, 6], "mons": ["Rat musclé", "Rat comptable", "Rat-garou", "Surmulot vexé", "Rat des villes", "Rat des champs"]},
	{"n": "Le Repaire des chauves-souris", "b": "clocher", "acc": ["clocher", "puits", "plongeoir"], "base": 3, "mon": "chauve", "cost": 90, "loot": 6.5, "stay": [5, 7], "mons": ["Chauve-souris dramatique", "Roussette rousse", "Vampire stagiaire", "Pipistrelle insomniaque"]},
	{"n": "La Nécropole", "b": "crypte", "acc": ["crypte", "corbillard", "tombe"], "base": 5, "mon": "squelette", "cost": 140, "loot": 7.0, "stay": [6, 9], "cls": "clerc", "cls_pow": 1.4, "mons": ["Squelette syndiqué", "Fantôme enrhumé", "Momie mal emballée", "Zombie végétarien", "Crâne bavard"]},
	{"n": "Le Réfectoire des ogres", "b": "ogres", "acc": ["ogres", "monteplats", "marmite"], "base": 7, "mon": "ogre", "cost": 200, "loot": 7.5, "stay": [7, 10], "mons": ["Ogre timide", "Troll des cavernes", "Ogre au régime", "Cantinière ogresse"]},
	{"n": "La Fournaise des démons", "b": "faille", "acc": ["faille", "ascenseur", "toboggan"], "base": 10, "mon": "demon", "cost": 300, "loot": 8.0, "stay": [8, 11], "mons": ["Diablotin farceur", "Démon en préretraite", "Succube administrative", "Balrog de poche"]},
	{"n": "Le Lac noir", "b": "embarcadere", "acc": ["embarcadere", "cloche", "plongeon"], "base": 13, "mon": "poisson", "cost": 400, "loot": 8.5, "stay": [8, 12], "cls": "ranger", "cls_pow": 1.3, "mons": ["Homme-poisson", "Anguille électrique", "Kraken d'eau douce", "Grenouille philosophe"]},
	{"n": "La Forge des golems", "b": "galerie", "acc": ["galerie", "wagonnet", "tyrolienne"], "base": 16, "mon": "golem", "cost": 500, "loot": 9.0, "stay": [9, 12], "cls": "magicien", "cls_pow": 1.3, "mons": ["Golem d'argile", "Golem de fer", "Enclume animée", "Forgeron sans visage"]},
	{"n": "La Bibliothèque interdite", "b": "bibliotheque", "acc": ["bibliotheque", "portail", "trappe"], "base": 20, "mon": "grimoire", "cost": 650, "loot": 9.5, "stay": [9, 13], "cls": "magicien", "cls_pow": 1.4, "mons": ["Grimoire mordeur", "Liche bibliothécaire", "Marque-page vampire", "Archiviste momifié"]},
	{"n": "L'Antre du dragon", "b": "escalier", "acc": ["escalier", "wyverne", "gueule"], "base": 25, "mon": "dragonnet", "cost": 800, "loot": 10.0, "stay": [10, 14], "mons": ["Dragonnet", "Kobold trésorier", "Wyverne grincheuse", "Dragon d'apparat"]},
]
## niveau du donjon desservi par un bâtiment (-1 : aucun)
static func floor_of(id: String) -> int:
	for i in FLOORS.size():
		if i > 0 and FLOORS[i].acc.has(id):
			return i
	return -1

## ----------------------------------------------------------- types d'accès
## Dès le niveau 3, chaque niveau a trois entrées : prudent (escalier), express (machine), casse-cou (saut).
## pts : réussite (+/-) ; stay : durée des visites ; loot : butin ; retreat : part des défaites qui finissent en retraite ;
## room : places ; fee : or d'entretien payé par la ville à chaque descente ; xp : chance d'1 XP en plus ;
## mood : satisfaction à l'entrée ; min_lv : les héros plus faibles que les monstres refusent.
const KINDS := {
	"pru": {"n": "Prudent", "pts": 0.08, "stay": 1.4, "loot": 0.9, "retreat": 0.5},
	"exp": {"n": "Express", "room": 1.5, "stay": 0.6, "fee": 2},
	"cas": {"n": "Casse-cou", "pts": -0.08, "xp": 0.25, "mood": 2, "min_lv": true},
}
## Effet propre de chaque entrée (une clé déjà présente dans le type la remplace, voir G.access_* et scripts/entrees.gd pour les modèles).
## pts : réussite ; cls/race + bonus : réussite pour une classe ou une race ; prio : taille de groupe servie en premier
## dans la file (4 : toute compagnie) ; rat : un rat gratuit toutes les n s ; bell / cheer : satisfaction alentour (victoire / descente) ;
## lost_to : les vaincus remontent à ce bâtiment ; tales : +1 récit tous les n sauts ; clean : pas de saleté dans ce rayon ;
## safe : jamais détroussé ; toll : or payé par chaque héros ; fee : remplace l'entretien du type ; room : remplace les places du type ;
## ore : minerais livrés à la fonderie ; xp_cls : 1 XP à l'entrée pour cette classe ; shy : part des héros qui renoncent ; dress : tenue exigée.
const ACCESS := {
	"rats": {"kind": "", "rat": 300},
	"clocher": {"kind": "pru", "bell": 1},
	"puits": {"kind": "exp", "prio": 2},
	"plongeoir": {"kind": "cas", "pts": -0.04},
	"crypte": {"kind": "pru", "cls": "clerc", "cls_pts": 0.05},
	"corbillard": {"kind": "exp", "lost_to": "temple"},
	"tombe": {"kind": "cas", "tales": 20},
	"ogres": {"kind": "pru", "race": "goliath", "race_pts": 0.1},
	"monteplats": {"kind": "exp", "clean": 10.0},
	"marmite": {"kind": "cas", "pts": 0.0, "mood": -2},
	"faille": {"kind": "pru", "safe": true},
	"ascenseur": {"kind": "exp", "fee": 0, "toll": 1},
	"toboggan": {"kind": "cas", "pts": -0.04},
	"embarcadere": {"kind": "pru", "prio": 4},
	"cloche": {"kind": "exp"},
	"plongeon": {"kind": "cas", "cheer": 1},
	"galerie": {"kind": "pru", "race": "nain", "race_pts": 0.1},
	"wagonnet": {"kind": "exp", "ore": 2},
	"tyrolienne": {"kind": "cas", "cls": "ranger", "cls_pts": 0.05},
	"bibliotheque": {"kind": "pru", "xp_cls": "magicien"},
	"portail": {"kind": "exp", "room": 3.0, "fee": 3},
	"trappe": {"kind": "cas", "shy": 0.25},
	"escalier": {"kind": "pru", "dress": true},
	"wyverne": {"kind": "exp", "lost_to": "taverne"},
	"gueule": {"kind": "cas"},
}
## Valeur d'une règle pour une entrée : son effet propre d'abord, puis son type.
static func acc(id: String, k: String, def = null):
	var A: Dictionary = ACCESS.get(id, {})
	if A.has(k):
		return A[k]
	return KINDS.get(A.get("kind", ""), {}).get(k, def)
## distance minimale entre un accès au donjon et une taverne : les clients n'aiment pas boire avec les rats
const ACCESS_GAP := 14.0

const FIRST := ["Gérard", "Kevin", "Brunehilde", "Jean-Michel", "Sigismond", "Ginette", "Bertrand", "Raoul", "Josiane", "Thibault", "Gertrude", "Ulrich", "Maryse", "Enguerrand", "Paulette", "Dédé"]
const TITLES := ["le Presque Brave", "Fendeur de Rats", "l'Optimiste", "Trois-Orteils", "le Moyen", "au Seau", "la Téméraire", "Sans-Peur (sauf le noir)", "le Bien Coiffé", "Mange-Tartes", "le Pas Pressé", "Brise-Cruches"]
const TUNICS := [0xd94b3d, 0x3f7fd6, 0xf2b63a, 0x55a84a, 0x9a5cc6, 0xf08a3c, 0x2fb5a8]
const FACTIONS := ["les Gobelins de la Colline Moisie", "les Rats Susceptibles", "les Orcs du Lundi Matin", "les Trolls Mal Lunés", "les Squelettes en Grève"]
const HORSE_NAMES := ["Tornade", "Biscotte", "Pégase (qui ne vole pas)", "Caramel", "Fulgur", "Patate", "Éclair", "Grisou"]
const PARTY_NAMES := ["La Compagnie du Seau", "Les Fourchettes Hardies", "Les Presque Héros", "Le Club des Caleçons", "Les Cinq Orteils", "Les Moustiques Vaillants", "La Confrérie du Mardi", "Les Bras Cassés"]
const PARTY_COLORS := [0xe8463a, 0x3a8ae8, 0xf2c230, 0x9a4ad8, 0x2fb58a, 0xff7ab0]

const RACES := {
	"humain": {"n": "Humain", "w": 40.0, "sc": 1.0, "skin": [0xffcfa8, 0xe8b48a, 0xc98e62], "pow": 0.5, "hp": 5, "spd": 1.0, "atout": "polyvalent : un peu de tout"},
	"elfe": {"n": "Haut Elfe", "w": 60.0 / 9, "sc": 1.0, "skin": [0xffe6d0, 0xf2d6b8], "pow": 0.5, "hp": -5, "spd": 1.2, "atout": "agile et précis : +1 avec arc ou baguette, esquive"},
	"elfe_bois": {"n": "Elfe des bois", "w": 60.0 / 9, "sc": 1.0, "skin": [0xe8c09a, 0xd8a878, 0xc8b08a], "pow": 0.5, "hp": 0, "spd": 1.3, "atout": "chasseur : +2 avec un arc, très rapide"},
	"elfe_noir": {"n": "Elfe noir", "w": 60.0 / 9, "sc": 1.0, "skin": [0x6a6a8a, 0x5a5a7a, 0x7a6a8a], "pow": 1.0, "hp": -5, "spd": 1.15, "atout": "rusé : +1 avec la magie, esquive souvent (30 %)"},
	"gnome": {"n": "Gnome", "w": 60.0 / 9, "sc": 0.74, "skin": [0xffd0b8, 0xf0c0a0], "pow": 0.5, "hp": -10, "spd": 0.9, "atout": "inventif : +2 avec une baguette magique, tout petit"},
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
	"ranger": {"n": "Ranger", "why": ["Premier arc", "fabriqué à l'archerie"], "bonus": "+1 puissance", "aff": "les arcs", "msg": "des rangers en capuche"},
	"guerrier": {"n": "Guerrier", "why": ["Première épée", "forgée à la forge"], "bonus": "+1 puissance, +15 PV", "aff": "armes de mêlée", "msg": "des guerriers casqués"},
	"magicien": {"n": "Magicien", "why": ["Première baguette", "fabriquée à l'échoppe"], "bonus": "+1 puissance, +1 avec composants", "aff": "les baguettes magiques", "msg": "des magiciens à chapeau pointu"},
	"clerc": {"n": "Prêtre", "why": ["Premier bâton étrange", "fabriqué au temple"], "bonus": "+1 puissance", "aff": "les bâtons étranges", "msg": "des prêtres en robe blanche"},
}

## Taille des héros (et de leur monture) par rapport aux habitants.
const HERO_SCALE := 0.85

const SCENES := {
	"gen": [
		[[0, "T'as vu ma fourche ?"], [1, "C'est une fourche."], [0, "C'est MA fourche."], [1, "… Elle est très belle."]],
		[[0, "Il paraît qu'il y a un ogre timide au cinquième niveau."], [1, "Timide comment ?"], [0, "Il rougit avant de t'assommer."]],
		[[0, "Tu crois que les monstres ont une mutuelle ?"], [1, "Ils réapparaissent, eux."], [0, "C'est pas juste."]],
		[[0, "Mon maître disait : frappe toujours en premier."], [1, "Et ensuite ?"], [0, "Il n'a jamais dit la suite."]],
		[[0, "Je vais devenir une légende."], [1, "T'es niveau 1."], [0, "Une légende de niveau 1, alors."]],
		[[0, "Pourquoi un seau sur la tête ?"], [1, "Le casque coûtait 3 or."], [0, "… Malin."]],
		[[0, "La bière ici est meilleure qu'à Trifouillis."], [1, "À Trifouillis, ils servent de l'eau tiède."], [0, "C'est pour ça que j'en suis parti."]],
		[[0, "Tu sais ce qui rapporte vraiment, ici ?"], [1, "Les trésors ?"], [0, "Non. La taverne."], [1, "… Bien vu."]],
		[[0, "Un slime m'a volé une botte."], [1, "Pourquoi il ferait ça ?"], [0, "Les slimes n'ont pas de pieds. Ils rêvent."]],
		[[0, "Le forgeron dit que mon épée est « presque » tranchante."], [1, "Presque comment ?"], [0, "Elle coupe le beurre. Mou."]],
		[[0, "J'ai payé 12 or pour cette épée."], [1, "Et tu as gagné combien au donjon ?"], [0, "8."], [1, "Tu es presque rentable."]],
		[[0, "Le patron de la ville, tu l'as déjà vu ?"], [1, "Jamais."], [0, "Pourtant tout est construit…"], [1, "Ne pose pas de questions. Bois."]],
		[[0, "Pourquoi la grotte est juste à côté de la taverne ?"], [1, "Hasard."], [0, "Et le fripier à côté de la grotte ?"], [1, "… Hasard aussi."]],
		[[0, "J'ai marché dans un truc."], [1, "Une chope ?"], [0, "J'espère que c'était une chope."]],
	],
	"shame": [
		[[0, "Pourquoi t'es en caleçon ?"], [1, "On ne parle pas de ça."], [0, "Mais…"], [1, "ON NE PARLE PAS DE ÇA."]],
		[[0, "Joli caleçon. Les cœurs, c'est osé."], [1, "C'est un cadeau de ma mère."], [0, "Ta mère a du goût."]],
		[[0, "Ça s'est mal passé ?"], [1, "Le slime était… très motivé."], [0, "Un slime ?!"], [1, "Un GROS slime."]],
		[[0, "Tu as perdu ton pantalon ?"], [1, "Je l'ai PLACÉ. Stratégiquement. Au niveau 2."]],
	],
	"party": [
		[[0, "Formation !"], [1, "Laquelle ?"], [0, "N'importe, mais avec conviction !"]],
		[[0, "Qui a trouvé le nom du groupe ?"], [1, "Toi."], [0, "Ah. Il est très bien."]],
		[[0, "On partage le butin à parts égales ?"], [1, "Oui."], [0, "Sauf moi, j'ai fait le plus gros."], [1, "T'étais caché derrière un rocher."]],
		[[0, "On a besoin d'un nom plus effrayant."], [1, "« Les Terribles » ?"], [0, "C'est pris. Par des boulangers."]],
	],
	## prêtre (0) et un autre héros
	"soin": [
		[[1, "Tu peux me soigner ?"], [0, "Ça fera 4 or."], [1, "Tu n'es pas censé faire ça par bonté ?"], [0, "La bonté, c'est 6 or."]],
		[[1, "Tu pries qui, au juste ?"], [0, "Le dieu des bonnes affaires."], [1, "Il exauce ?"], [0, "Contre une petite offrande."]],
	],
	## magicien (0) et un autre héros
	"mage": [
		[[0, "Ma baguette fait des étincelles vertes."], [1, "C'est bien ?"], [0, "Elle devrait faire des étincelles bleues."]],
		[[1, "Tu peux me changer en dragon ?"], [0, "En crapaud, je sais faire."], [1, "… Je vais rester comme ça."]],
	],
	## au bord d'un lac (3e élément : effet ou condition, voir G.scene_fx et G._scene_ok)
	"lac": [
		[[0, "Regarde : sept ricochets.", "ricochet"], [1, "Il en a fait un."], [0, "Six sont sous l'eau. Ils comptent."]],
		[[0, "Il m'a regardé de haut, ce poisson.", "poisson"], [1, "Il était en l'air."], [0, "Justement."]],
		[[0, "Ils me suivent depuis tout à l'heure.", "canard"], [1, "Tu as du pain ?"], [0, "J'ai une épée."], [1, "Ils veulent le pain."]],
		[[0, "Tu sais nager, le nain ?", "nain"], [1, "Les nains coulent avec dignité."]],
		[[0, "Tu vas te baigner ?", "lezard"], [1, "Je vais me RÉCHAUFFER au soleil. Sur un rocher. Pendant trois heures."]],
		[[0, "Tu laves quoi ?", "lessive"], [1, "Ma dignité."], [0, "Elle rétrécit au lavage ?"], [1, "Elle a déjà rétréci."]],
		[[0, "Il paraît qu'une dame sort du lac pour donner des épées."], [1, "Gratuitement ?"], [0, "Non, c'est la forge qui a monté la rumeur."]],
		[[0, "On pourrait pêcher.", "poisson"], [1, "Avec quoi ?"], [0, "Ton épée. Tu tapes très vite."], [1, "J'ai raté."]],
	],
	## dans l'herbe, loin des bâtiments
	"pre": [
		[[0, "Tu regardes quoi ?", "zzz"], [1, "Ce nuage ressemble à un dragon."], [0, "Il ressemble à une chope."], [1, "Tu es resté trop longtemps à la taverne."]],
		[[0, "Pas un bruit. Je le traque.", "lapin"], [1, "Il est parti."], [0, "Il s'est RETIRÉ. Stratégiquement."]],
		[[0, "Un cerf ! On le chasse ?", "cerf"], [1, "Il a l'air plus fort que nous."], [0, "… On le regarde, alors."]],
		[[0, "Ne bouge pas, il y a un papillon sur ton casque.", "papillon"], [1, "C'est un signe ?"], [0, "Que ton casque sent le miel."]],
		[[0, "J'ai pris du pain et une chope."], [1, "Pourquoi tu manges dehors ?"], [0, "La taverne fait payer les tables, maintenant."]],
		[[0, "Il n'y a rien ici."], [1, "Le patron va sûrement construire une taverne."], [0, "Encore une ?"]],
		[[0, "On a le droit de marcher dans l'herbe ?"], [1, "Je crois que c'est la première fois."], [0, "C'est grisant."]],
	],
	## un héros seul au bord du lac
	"solo_lac": [
		[[0, "Beau héros.", "reflet"], [0, "Niveau 1, mais beau."]],
		[[0, "Un caillou plat… parfait.", "ricochet"], [0, "Hop ! … Plouf."]],
	],
	## un héros seul dans l'herbe
	"solo_pre": [
		[[0, "Un petit somme avant le donjon…", "zzz"], [0, "Zzz… cinq minutes… Zzz…"]],
		[[0, "Coucou, petit papillon.", "papillon"], [0, "Tu veux être mon compagnon d'armes ?"]],
	],
	"vill": [
		[[0, "Tu cherches pas du boulot ?"], [1, "Moi ? Je suis un héros."], [0, "Moi aussi, avant."]],
		[[1, "C'est vrai que vous étiez aventurier ?"], [0, "Trois jours. Le slime a gagné."], [1, "… Je vais m'entraîner encore un peu."]],
		[[0, "Fais attention au troisième niveau."], [1, "Pourquoi ?"], [0, "J'y suis jamais allé. Mais fais attention quand même."]],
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
	if t > 0:
		return "%s de qualité" % WEAPONS[id]["n"]
	if WEAPONS[id]["shop"] == "forgeron":
		return "%s en métal" % WEAPONS[id]["n"]
	return "Arc simple" if id == "arc" else WEAPONS[id]["n"]

const ELVES := ["elfe", "elfe_bois", "elfe_noir"]
## esquive selon la race
const DODGE := {"elfe": 0.25, "elfe_noir": 0.3, "halfelin": 0.2}

static func needs_worker(id: String) -> bool:
	return NEEDS_WORKER.has(id)
