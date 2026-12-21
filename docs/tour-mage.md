# La Tour du mage fou

En jeu : le socle (recherche-palier, bâtiment, météo et vagues réveillées par la tour, grande attaque sur ordre),
les pouvoirs (`scripts/mage.gd` : commandes de météo, sorts par étage, folie et expériences ratées, lunette),
les dégâts et réparations (`scripts/ruine.gd`) et les dix boss (`scripts/boss.gd`).

Écarts avec la table ci-dessous, pour l'instant : pas de nouveaux matériaux (un matériau existant au hasard à
partir du troisième boss, tous pour le dragon), pas de statue du vainqueur ni de Prince des Abysses ; l'œil
pétrifie 12 s (pas 30) et n'a pas de cône sans magie ; la liche impose la neige au lieu de geler les routes ;
la comtesse n'est pas plus forte « la nuit » (seulement sous la lune de sang). Équilibrage à faire en jouant
(PV, dégâts, prix : constantes en tête de `boss.gd`).

## Dans l'arbre de recherche : un palier

La recherche de la tour doit se lire comme un palier majeur, pas comme un bâtiment de plus :
nœud plus grand que les autres (double case), cadre doré et portrait de la tour, placé seul sur sa ligne
au bas de la page Ville, avec un trait de séparation et un titre (« Fin de partie ») ; visible en silhouette
bien avant d'être accessible ; fiche de détail qui annonce tout ce qu'elle ouvre (météo, attaques, sorts,
boss) ; à la fin de la recherche, bannière mise en scène comme pour une nouvelle classe.

## Socle

- Une fois la tour posée : le cycle météo démarre (aujourd'hui il part seul après 10 min) et les vagues
  d'attaque reviennent (`D.WAVES` est faux aujourd'hui), avec leur jauge de menace.
- Fiche de la tour : « Provoquer une grande attaque » (beaucoup d'ennemis ; les héros présents en ville
  défendent avec les gardes, code neuf) et « Invoquer le boss suivant ».

## Extras retenus

- **Commandes de météo** : payer pour choisir le prochain temps ou prolonger l'actuel ; prix croissant.
- **Sorts payants, un par étage de la tour** : Fête (bière gratuite, satisfaction), Hâte (production ×2
  pendant 60 s), Torpeur (les files ne s'agacent plus), Réveil du donjon (monstres plus forts, butin ×2
  pendant 2 min). Recharge, prix qui grimpe avec la caisse.
- **Jauge de folie** : monte à chaque usage ; trop haute, expérience ratée (moutons géants, taverne qui
  lévite, héros en grenouilles, attaque imprévue). Se calme avec de l'or ou de la bière.
- **Dégâts et réparations** : les ennemis abîment les bâtiments, la réparation coûte de l'or.
  Après chaque boss (victoire ou défaite) : bouton « Tout réparer » / « Tout rebâtir » d'un clic.
- **Télescope** : la tour annonce plus tôt la météo et la vague suivantes.

Non retenus pour l'instant : la mise en or sur une attaque, la prime sur le boss, les recettes de spectacle.

## Boss : la mécanique de fin de partie

Déclenchés par le joueur depuis la tour, un par un, de plus en plus forts ; le boss N demande le niveau N
du donjon ouvert et la victoire sur le précédent. Chaque boss a une mécanique et une classe qui le contre.
Noms et archétypes à nous (inspirés du médiéval-fantastique classique, sans nom déposé).

| # | Boss | Mécanique | Contre | Butin |
|---|---|---|---|---|
| 1 | Sa Majesté Ratatouille, roi des rats | chaque coup libère des nuées qui filent vers la nourriture | rangers | engrenages |
| 2 | Gros-Bide l'Ogre | va droit à la taverne, grossit en mangeant tavernes et fermes en chemin | guerriers | nourriture, bière |
| 3 | Mère Vase, troll des marais | se régénère tant qu'on ne le brûle pas (magiciens, canicule) | magiciens | sève de troll (nouveau) |
| 4 | Gorgrak et sa Grande Horde | ses victimes rejoignent sa horde | gardes, compagnies | or |
| 5 | La Comtesse Nocturne, dame vampire | relève les tombés ; plus forte la nuit et sous la pluie de sang | prêtres, paladins | ectoplasme, sang de comtesse (nouveau) |
| 6 | Bourrin, géant des collines | arrache un bâtiment et le lance ; abat muraille et tour | arbalétriers | pierre |
| 7 | L'Hydre du Lac | sort d'un lac ; cinq têtes, une coupée repousse en deux sauf brûlée | lame-sorts | corail des abysses |
| 8 | L'Œil-qui-Juge, tyran flottant | rayons qui pétrifient 30 s ; cône sans magie | traqueurs | encre astrale |
| 9 | Le Liche-Archiviste | gèle les routes ; revient tant que son phylactère, caché au donjon, tient | nécromanciens, druides | os de liche (nouveau) |
| 10 | Le Dragon | arrive avec le temps « dragon », souffle en ligne, se pose devant la taverne pour le duel final | tous, Héros de Renom | légende, récits épiques |

Variante ou boss secret après le dragon : le Prince des Abysses (portails, bâtiments corrompus).

- Défaite : le boss atteint la taverne, rase une partie de la ville, emporte une part de la caisse ; la folie monte.
- Victoire : bannière, récit épique pour chaque héros présent, statue du vainqueur, silhouette du boss suivant.
