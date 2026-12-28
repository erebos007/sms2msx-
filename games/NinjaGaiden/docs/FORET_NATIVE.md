# Ninja Gaiden jouable sur MSX2+ : les 27 parties, avec menu

Commencé par la forêt (1-1), d'où les noms de fichiers. Le jeu compte les stages depuis 0 et démarre au stage 0, acte 2 : c'est le 1-1 du joueur.

Le code SMS tourne tel quel. L'affichage est celui du framework (`src/backend/msx2plus`), sans émulation de la VRAM SMS.

## Construire

Une partie = un stage et un acte du jeu, un dossier de même nom dans `NG_DATA` : `02`, `03`, `11`… `72`, `73`.

1. Relever, sur un émulateur SMS instrumenté, tout ce que la partie peut montrer (poses et cases) et un parcours de référence (`.dump`, `.objs`).
   Pour voir toutes les salles sans savoir jouer : écrire salle, y, x en `$DFD3-5` et faire recharger le jeu (`$C80D` ≠ 0, `$DFC8` = 0).
2. Catalogue : `tools/catalogue_foret.py ROM cat.bin POSES.bin NOMS.bin`.
3. Couleurs communes : `commun.py carte carte.json "02=02.dump;150;02/cat.bin" … --exactes 2,3,4,5,6` (les couleurs de Ryu). Image 720 pour 73.
4. Tuiles animées, lues dans la table du jeu : `foret.py animations ROM.sms STAGE_ACTE anims.txt`. Puis conversion, avec `--animations anims.txt` : `convert.py X.dump 150 ps.bin --fin 1700 --objets X.objs --carte carte.json --nom X --sources sources.bin --fixes fixes.bin --mobiles mobiles.txt --premier 0x10000 --catalogue cat.bin --index index.txt`.
5. Personnages : `commun.py poses NG_DATA/commun carte.json 02=NG_DATA/02 …`.
6. `NG_SRC=… NG_ROM=… NG_DATA=… sh build-foret.sh` donne `foret.rom` : mapper Konami SCC (« konami5 »), 512 Ko, dont 15 Ko libres.
   Il faut 64 Ko de RAM avec memory mapper.

Sources SMS, ROM et données converties sont privées : jamais dans le dépôt.

## Commandes

Flèches, Espace et N pour les deux boutons, P pour la pause. Une manette en port 1 est lue aussi (non essayée).

## Comment c'est branché

| Fichier | Rôle |
|---|---|
| `msx/foret/foret.asm` | démarrage, interruption, attente d'image, liaison avec le moteur |
| `msx/foret/menu.asm` | menu de choix du stage, sous BIOS, avant le jeu |
| `msx/foret/scenes.asm` | titre, introduction, scènes, « continuer », fin : liaison du code SMS avec `mode4_ecran.inc` |
| `msx/foret/manette.inc` | clavier et manette, au format du port SMS |
| `tools/foret.py` | remplace les accroches du code SMS, écrit les tables, assemble la cartouche |

L'objet est noté à l'appel `$1A53` ; l'image est construite à l'attente `$00BC`. La région est fixée à PAL.

| Banques de 16 Ko | Contenu |
|---|---|
| 0 | démarrage, menu |
| 1 à 16 | code et données du jeu SMS ; les zones de motifs de sprites reçoivent des données MSX |
| 17 | moteur |
| 18 à 29 | 407 poses, 3 311 plans, une seule copie |
| 30, 31 et trous | 1 487 tuiles de décor, fiches des 27 parties |

Le jeu SMS n'est pas un fichier inclus tel quel : c'est son programme réassemblé, avec affichage, son et manettes remplacés. Sur les 26 parcours, 148 Ko sur 256 sont lus, motifs compris.

Touches : flèches, Espace (bouton 1), N (bouton 2), M (les deux boutons au même instant, le pouvoir ninja), Échap (retour au menu, lu à chaque VBlank ; sans effet pendant un chargement, interruptions coupées).

Option « invincible » du menu (touche I) : elle pose `$DFC4`, un drapeau que le jeu SMS lit déjà mais n'écrit jamais. Ni coup, ni chute mortelle, pouvoir gratuit. Ajout MSX, `msx_trou` : au fond d'un trou, le héros resaute, sinon il y resterait. Sur SMS, le bas de l'écran tue, sauf là où la carte donne un écran au-dessous (`sub_1234`, table en `$C6C8` : au 4-1, seulement depuis l'écran 6). Option éteinte, la logique est celle de la SMS.

La table `parties` dit où est la fiche de chaque partie ; `charger` la déplie quand le jeu rallume l'écran, dans un segment de RAM vu en page 0 pendant le moteur.
Exception : le 8-2 change de décor écran allumé (`combat`). Fin de partie ou fin du jeu : la machine redémarre sur le menu.

### Le jeu du début à la fin (v16)

Le code SMS des écrans fixes tourne tel quel : mêmes textes, mêmes durées, même enchaînement. Seul l'affichage change.

| Mode du jeu | Écran | Affiché par |
|---|---|---|
| 1, 2 | introduction, titre | `scenes.asm` |
| 3 | démonstration, après le titre | moteur des stages |
| 4, 5, 6 | remise à zéro, titre de chapitre, scène d'avant | `scenes.asm` |
| 7 | stage | moteur des stages |
| 8, 9, 10 | scène d'après, « continuer », fin | `scenes.asm` |

- `foret.py` garde la table des modes et leurs banques, mais fait tout passer par `msx_mode`, qui choisit l'affichage (`SCENE`).
- `Gfx_LoadStream` est remplacé par `sc_flux`, qui déplie droit dans la copie des tuiles. `VRAM_Copy` écrit une rangée de noms à la fois.
- Ne jamais changer la longueur du code de la banque 0 : le jeu y saute à des adresses fixes.
- Couper l'interruption de ligne avant tout autre registre en quittant un stage, sinon elle se répète sans fin.
- Couleurs : `scenes.inc`, à mettre dans `NG_DATA/commun`, est produit par `tools/mode4/ecrans.py` à partir de captures de chaque écran.
- Mesuré : 27 écrans, durées à 5 % près de la SMS sur MSX2, images aux couleurs exactes (v17) ; les seuls écarts relevés sont des textes ou des effets en train de changer, à une image près. Tous les enchaînements d'actes joués sur MSX2 en forçant la fin d'acte, plus mort, « continuer », démonstration et fin.
- v18, apparition des écrans depuis l'entrée dans le mode, MSX2 et MSX2+ (openMSX, à 0,01 s près entre les deux) :

| Écran | SMS | v17 | v18 |
|---|---|---|---|
| Titre | 0,90 s | 0,85 s | 0,47 s |
| Titre de chapitre | 0,88 s | 0,82 s | 0,41 s |
| « Continuer » | 0,36 s | 0,75 s | 0,43 s |
| Scènes d'avant, moyenne des 8 | 0,34 s | 1,23 s | 0,78 s |
| Scènes d'après, moyenne de 6 | 0,34 s | 1,18 s | 0,75 s |

- v18 contre v17, par `tools/mode4/banc_ecrans.sh` : 32 842 images comparées sur 20 écrans (MSX2) et 18 870 sur 18 (MSX2+), toutes identiques. Changements de palette : mêmes lignes. 26 parcours de 1 200 pas sur MSX2 et MSX2+ : mêmes écarts connus que la v17, dont `$C102` au pas 0 de la partie 32, sur MSX2.
- Images préparées d'avance (`M4EC_IMAGES`) : environ 3 Ko par écran, 89 Ko pour tous, 15 libres. Non fait.
- MSX2, corrigé en v16 : après un stage qui défile, la salle du boss gardait à l'écran la page du stage, sans bandeau.
- Menu : « DEBUT » lance l'introduction ; un stage choisi démarre aussitôt, puis le jeu suit son cours normal.

## Mesures (openMSX, C-BIOS MSX2+)

Parcours enregistrés : forêt (acte 2, 1 574 pas) et combat gagné contre le boss (acte 3, 695 pas).

- Logique : RAM du jeu identique à la SMS à chaque pas, hors tampon de sprites, zone du son, `$C6E1`, `$DFF9` (parité des images) et `$CDA6-7` (lecture par pointeur nul).
- Vitesse : 50,2 pas par seconde.
- Images, forêt : 41 par seconde en moyenne ; hors arrêts voulus par le jeu, 42 et 22 au plus bas sur une seconde. Boss : 41 en moyenne, arrêts compris.
- Pixels du boss, sans le HUD : 9 captures, 0 à 82 pixels d'écart (feuilles en retard d'une phase, sprites réduits à 8 par ligne). 0 pendant un tremblement.
- Enchaînement forêt, boss, victoire, retour au 1-1 : joué au clavier simulé, énergie du héros et du boss forcées.

- Passages d'un écran à l'autre (`sub_14E2`, position 1280 vers 1536 et retour) : décor redessiné en 5 images environ.
- Parcours au hasard : 8 de 5 490 pas, avec allers-retours et passages, plus 2 avec bonus ramassé. RAM identique à la SMS, captures à moins de 500 pixels d'écart, sauf pendant l'éclair du pouvoir ninja dont les couleurs sont approchées.

### Les 27 parties

- 26 parcours au hasard de 1 600 pas, un par partie sauf le 8-2 : RAM identique à la SMS, hors écarts connus ci-dessus.
- 8 captures par parcours : quelques centaines de pixels d'écart au plus, sauf éclair du pouvoir ninja, et décors animés : leur dessin n'est pas toujours au même point que sur SMS (voir Limites).
- Vitesse 47 à 50 pas par seconde, 29 (3-1) à 47 images par seconde en moyenne, chargements compris. Aucune pose manquante.
- 3-1, le plus chargé : 29 en moyenne, mais 11 à 17 pendant un peu plus du quart du parcours, quand 6 à 9 objets sont à l'écran. Un pas de jeu y prend environ 14 ms sur 20, et une image environ 30.

### Musique et boucles du jeu (v10)

- `msx/son.asm`, `msx/son_maj.asm` : chemin court du pilote d'origine pour le cas courant (note qui dure, vibrato, enveloppe). Les cas rares restent au code d'origine. Mesuré en jeu sur quatre parties : 1,7 à 1,9 ms par image, contre 2,1 à 2,5.
- `tests/compare_son.c` fait tourner les deux pilotes côte à côte : toutes les musiques, tous les bruitages, puis des demandes et des pauses au hasard. 2,2 millions d'images : même RAM, même état de la puce, mêmes registres de l'AY.
- `msx/boucles.asm` : balayage des objets, défilement, apparitions et collisions, déroulés dans les zéros de la fin de la banque 1. RAM et liste d'objets affichés identiques sur les 26 parcours.
- Son : registres de l'AY comparés à chaque image au calcul octet par octet, 4 parties, 6 042 images : identiques.
- Enchaînement forcé des 27 parties, puis retour au menu : joué. Partie perdue, retour au menu : joué. 8-2 (v20) : 2 600 pas comparés, passage du 8-1 compris, RAM identique à la SMS sur les deux machines, hors `$DFF9` et `$C101` ; décor et barres conformes sur 5 captures.

### Boucles du jeu, suite (v15)

- `msx/boucles_0.asm`, `msx/boucles_1.asm` : cases sous le héros (relues seulement si le héros a changé de case ou si le décor a changé), ennemis, armes et tirs actifs, boîtes de collision, compteurs, type d'une case du décor lu sans passer par le VDP. Placés dans la place libérée de la banque 0.
- Toute nouvelle écriture dans la table des noms (`NOMS`) doit poser `NOMS_NEUF` ; `sub_14E2` passe par `ECRAN_NEUF`.
- Mesuré sur MSX2, par pas de jeu : 3-1 de 6,7 à 5,9 ms ; 6-2 de 6,7 à 5,5 ms.
- RAM identique à la SMS sur les 26 parcours de 1 200 pas, MSX2 et MSX2+. Tables de sprites identiques avant et après réécriture de la pose, sur 2 669 images communes de six parties (MSX2+).

### Salles de boss : boss, tirs et flammes en bitmap

`mode4_mob.inc`, voir `docs/FRAMEWORK_MODE4_BG.md`. Même parcours de 1 600 pas, avant et après, sur MSX :

| Partie | En bitmap | Images par seconde |
|---|---|---|
| 2 BOSS | boss | 37 -> 38 |
| 3 BOSS | boss | 40 -> 35 |
| 4 BOSS | tirs seulement : avec le boss, 21 images par seconde | 36 -> 31 |
| 5 BOSS | boss | 41 -> 43 |
| 6 BOSS | grosses pièces hors de la lave | 37 -> 36 |
| 7 BOSS | boss | 37 -> 37 |
| 8-1 | boss et flammes | 36 -> 31 |

Morceaux de sprites absents : 8-1, 287 images avant, 0 après ; au plus 8 images dans les autres salles du tableau. 1 BOSS et 8-2 : en secours depuis la v20, un personnage n'est dessiné en bitmap que dans les images où il ne tient pas en sprites. 1 BOSS, 1 200 pas : de 88 images avec un morceau absent à 0 sur MSX2, de 90 à 3 sur MSX2+ ; de 38,6 à 37,0 images par seconde. 8-2, 2 600 pas : de 31 à 0.

## MSX2 (V9938), même ROM

Mesuré sous openMSX, C-BIOS MSX2, 26 parties de 1 200 pas : logique identique à la SMS, hors `$DFF9` (région) et `$C101`, déjà admis sur MSX2+. Images par seconde en moyenne : 1-1 : 31 ; 2-1 : 35 ; 3-1 : 22 ; 3-2 : 36 ; 4-1 : 32 ; 6-2 : 30 ; les autres parties, de 33 à 47. Vitesse du jeu : 49 à 50 pas par seconde, sauf 3-3 et 6-1 (46 à 47), où le MSX2+ ralentit aux mêmes endroits. En 3-1, le Z80 reste saturé : un pas y prend 5,9 ms de jeu, 3,8 ms de VBlank et musique, 2 ms d'interruptions de ligne ; le reste seul sert à construire les images. Le VDP, lui, a de la marge. Feuilles de la forêt fixes ; eau, lave et pics animés par page neuve, donc un peu en retard.

## Limites

- Eau (4-1 à 4-3) et lave (6-1, 6-3, boss 6) : coulent à la moitié de la vitesse de la SMS (0,16 s par dessin, table `rythmes`), pour ralentir moins quand l'écran est chargé : 0,24 s alors, parfois plus. Aucun dessin n'est sauté. Le changement balaie l'écran colonne par colonne.
- Boss 6 : son apparition par morceaux n'est pas rendue, il se montre entier. 8-2 : sur SMS, le samouraï se dissout puis le décor change ligne par ligne, en 5 secondes environ ; ici l'image reste fixe pendant ce temps, puis change d'un coup.
- Un dessin vu sous plusieurs contenus de tuiles ne garde que le plus fréquent.
- Écrans fixes : 18 écrans sur 26 changent de palette en cours d'image (v17). Fin du changement mesurée sous openMSX 7 lignes après la coupure, 8 au pire, pour 8 réservées ; à confirmer sur une vraie machine.
- La démonstration dure plus ou moins longtemps qu'à l'origine : le hasard du jeu dépend du processeur.
- Son : conversion approchée vers le PSG du MSX, le bruit partage la voie 3. Jamais comparé à l'oreille.
- Rien n'est essayé sur une vraie machine.

### Son SCC (v11)

- Au démarrage, `scc_cherche.inc` cherche une cartouche SCC ou SCC+ dans notre propre cartouche, puis dans les autres slots, sous-slots compris. Si elle existe, le menu affiche « S : SON SCC » et la touche S permet de revenir au PSG. Sans cartouche, rien ne change.
- Sur SCC : les trois notes ont les hauteurs exactes de la SMS et le bruit blanc a la voie C du PSG pour lui seul. Sur PSG, la troisième note et le bruit se partagent cette voie.
- v12 : la ROM passe d'ASCII16 à Konami SCC, car la SCC intégrée d'une cartouche fait partie de ce mapper. Les numéros de banque du code restent de 16 Ko ; seules `m4_bank` et `page1_a` connaissent les registres. Coût : une image par seconde au plus.
- Pas trouvée si elle est dans un autre sous-slot du slot primaire du jeu.
- Mesuré sous openMSX : registres SCC et PSG comparés au calcul à chaque image, aucun écart ; bruit périodique compris, avec des valeurs au hasard, car le jeu ne s'en sert pas. Niveau des notes : 0,3 dB d'écart avec le PSG. Envoi : 0,55 ms par image, 0,48 sur PSG. Images par seconde inchangées.
- `son_du` : une interruption d'écran en retard pouvait relancer la musique avant la fin du tour en cours, environ une fois par partie. Avec la SCC en page 2, c'était un plantage. Le tour dû est maintenant joué à la suite.
