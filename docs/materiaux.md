# Matériaux spéciaux du donjon

**En jeu (lot 3) :** six matériaux servent aux objets de légende (`D.MATERIALS`, `D.LEGEND`, voir CLAUDE.md) : mithril, engrenages, corail des abysses, ectoplasme, encens funéraire, encre astrale. Leur usage n'est donc plus celui de la table ci-dessous ; les 18 autres restent à concevoir dans la ville.

Chaque accès au donjon (niveaux 3 à 10) rapporte, en plus de l'or, un matériau qui lui est propre. Les héros le ramènent de leur descente et il sert ensuite à un bâtiment de la ville. Les accès eux-mêmes sont en jeu (`scripts/entrees.gd`, `D.ACCESS`, `D.KINDS`) ; les matériaux ne le sont pas encore.

Planche de référence : `rendus-da/entrees/index.html` (tableau « Matériaux spéciaux »). Une autre session travaillait sur des matériaux de butin, mais ce travail n'a pas été retrouvé : rapprocher les deux avant de coder.

## Règles prévues

- Une victoire rapporte le matériau de l'accès emprunté avec 10 % de chances (20 % par un accès casse-cou).
- Stock global par matériau, affiché comme la bière ou la nourriture.
- Le bâtiment qui l'utilise le consomme pour un effet ponctuel (durée ou nombre d'usages) ou un objet de qualité supérieure vendu plus cher.
- Lâcher plus fréquent pendant les vagues ou pour les Héros de Renom : à décider.

## Table

| Niv. | Accès (id) | Type | Matériau | Usage en ville |
| --- | --- | --- | --- | --- |
| 3 | Clocher enterré (`clocher`) | prudent | Guano de clocher | Champ d'orge : récolte +25 % pendant 2 min |
| 3 | Monte-seau (`puits`) | express | Cuir d'aile | Archerie : arc vendu +30 % |
| 3 | Saut de l'ange (`plongeoir`) | casse-cou | Écho en bocal | Estrade du barde : portée ×1,5 |
| 4 | Mausolée (`crypte`) | prudent | Encens funéraire | Temple : soins ×2 |
| 4 | Corbillard sur rails (`corbillard`) | express | Os de premier choix | Échoppe : baguette en os |
| 4 | Tombe fraîche (`tombe`) | casse-cou | Ectoplasme | Alambic : 1 mandragore = 2 essences |
| 5 | Grand portail (`ogres`) | prudent | Restes de festin | +20 nourriture |
| 5 | Monte-plats (`monteplats`) | express | Épices d'ogre | Brasserie : chope vendue +1 or |
| 5 | La Marmite (`marmite`) | casse-cou | Bouillon millénaire | Taverne : une chope rend 10 PV |
| 6 | Escalier de basalte (`faille`) | prudent | Soufre | Fonderie : 2 lingots par minerai |
| 6 | Ascenseur infernal (`ascenseur`) | express | Braise éternelle | Forge : épée enflammée, prix ×2 |
| 6 | Toboggan de lave (`toboggan`) | casse-cou | Obsidienne | Statue : attrait ×1,5 |
| 7 | Embarcadère (`embarcadere`) | prudent | Perle noire | Comptoir : se vend 40 or |
| 7 | Cloche de plongée (`cloche`) | express | Corail des abysses | Échoppe : baguette de corail |
| 7 | Grand plongeoir (`plongeon`) | casse-cou | Écaille de kraken | Forge : bouclier d'écailles |
| 8 | Galerie étayée (`galerie`) | prudent | Mithril | Forge : épée de mithril |
| 8 | Wagonnet express (`wagonnet`) | express | Engrenages | Transporteurs : vitesse +30 % |
| 8 | Tyrolienne (`tyrolienne`) | casse-cou | Cœur de golem | Muraille et tours : PV +50 % |
| 9 | Passage secret (`bibliotheque`) | prudent | Parchemin oublié | Recherche : durée −20 % |
| 9 | Portail de runes (`portail`) | express | Encre astrale | Alambic : essence +50 % |
| 9 | Trappe du silence (`trappe`) | casse-cou | Marque-page maudit | Taverne : +1 récit toutes les 5 saynètes |
| 10 | Escalier royal (`escalier`) | prudent | Écaille de dragon | Forge : bouclier de dragon |
| 10 | Taxi-wyverne (`wyverne`) | express | Œuf de wyverne | Écurie : monture, vitesse ×2 |
| 10 | Gueule du dragon (`gueule`) | casse-cou | Or de dragon | +50 or, directement |

Le niveau 2 (Trappe de la fromagerie, `rats`) n'a pas de matériau.

## Branchement suggéré

- `D.MATERIALS` : `{id: {"n", "from": accès, "use": bâtiment, "effect": {...}}}`.
- `G.access_result` : tirage du lâcher, `G.mats[id] += 1`, texte flottant.
- Consommation dans `Building.update` (ateliers) ou dans les effets globaux (recherche, transporteurs).
- Fiche du bâtiment et barre du haut : stocks des matériaux utiles.
