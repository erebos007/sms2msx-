# Ninja Gaiden MSX2 - origine des copies sans effet (22/12/2026)

Suite de `CADENCE_COMMANDES_20261222.md`. ROM v19 `e7b20bc13da0935c7116088be422503de8f7d124a60d5f01c84b05f701ea63b1`, ligne 13 (3-1), images 800 a 1200, 22 presentations, sonde `probe_engine.tcl` (commit 3853a20). Detail : `ci-logs/v19/ligne-13.txt`.

## Etat 1 : copies de cellules vers la page du terrain

- 1 071 copies sur 580 cellules distinctes ; 498 sont sans effet (la destination valait deja la source).
- Toutes les copies sans effet viennent des 20 cellules animees : rangee 0 colonnes 0 a 7, rangee 10 colonnes 22 a 31, rangee 11 colonnes 0 et 1. Ces 20 cellules totalisent environ 506 copies (23 a 30 chacune sur 22 presentations), dont 498 sans effet (98 %). Les 560 autres cellules ne sont copiees qu'une fois et chaque copie est utile.
- Pour les cellules copiees plusieurs fois, la source (sx, sy dans le cache de tuiles) est la meme que la copie precedente dans 487 cas sur 491 : le nom de tuile ne change pas ; seul le contenu du cache pourrait changer, et la copie le trouve deja identique.
- Sources les plus copiees (sx,sy = copies/sans effet) : 64,840 = 170/139 ; 72,840 = 163/131 ; 232,992 = 78/67 ; 224,992 = 57/46.

## Etat 5 : tuiles de sprites vers la zone de travail

235 copies sur 428 sont sans effet (55 %). Les sources de la rangee y=896 (sx de 8 a 56) sont copiees 22 fois dont 19 sans effet : ce sont des tuiles de sprite qui ne changent pas d'une presentation a l'autre.

## Interpretation (non prouvee)

Les cellules animees sont marquees sales a chaque conversion de leur tuile, mais l'image presente au moment de la presentation est identique a celle deja dessinee. Deux causes compatibles avec les mesures : des conversions A -> B -> A entre deux presentations, et un repliement entre la cadence d'animation et l'intervalle de presentation (15 a 17 images). La mesure n'a pas compare les images successives du cache.

## Gain possible

Eviter les 498 copies de l'etat 1 : environ 16 % du CPU du moteur au 3-1 (estimation a 0,7 ms par cellule, detection non comptee). Eviter les copies sans effet de l'etat 5 : environ 4 %. Le total reste insuffisant pour l'objectif : l'intervalle median de 15 images passerait a environ 12 images, alors que 25 presentations par seconde demandent environ 2 images.

## Pistes

1. Filtrer au moment de `ptb` les tuiles dont l'image est la meme que lors de la derniere consommation (petite table pour les emplacements animes).
2. Memoriser par emplacement de sprite la source copiee en etat 5 et la sauter quand le cache n'a pas change.
3. Revoir l'architecture de presentation (environ 108 commandes par presentation) : le plancher du VDP seul est d'environ 28 ms par presentation au 3-1.
