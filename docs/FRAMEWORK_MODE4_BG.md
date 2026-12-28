# Décor et personnages SMS sur MSX2+ : `mode4_bg`, `mode4_spr`, `mode4_fix`, `mode4_hud`, `mode4_anim`

Première visite : commencer par [MOTEUR_SMS_VERS_MSX.md](MOTEUR_SMS_VERS_MSX.md).

Affiche le décor et les objets d'un jeu Master System (mode 4) sur V9958, en SCREEN 5, avec défilement et sprites matériels. Rien n'y est propre à un jeu.

| Pièce | Rôle |
|---|---|
| `tools/mode4/screen_dump.c` | fait tourner une ROM SMS et relève l'écran (VRAM, palette, registres) |
| `tools/mode4/convert.py` | convertit un relevé en banque de 16 Ko : cellules, table de noms, 16 couleurs |
| `src/backend/msx2plus/mode4_bg.inc` | moteur Z80 : charge la banque, fait défiler, fixe le HUD |
| `tools/mode4/sprites.py` | convertit les poses des objets en sprites 16 × 16, choisit l'ordre de la palette |
| `src/backend/msx2plus/mode4_spr.inc` | moteur Z80 : construit les sprites de chaque image, facultatif |
| `src/backend/msx2plus/mode4_mob.inc` | moteur Z80 : dessine en bitmap les objets qui bougent (boss, tirs, flammes) dans une salle qui ne défile pas en largeur, facultatif |
| `tools/mode4/mobiles.py` | choisit ces objets, d'après le relevé |
| `src/backend/msx2plus/mode4_fix.inc` | moteur Z80 : dessine les objets immobiles (bonus) dans le décor, facultatif |
| `src/backend/msx2plus/mode4_hud.inc` | moteur Z80 : met à jour le score, le temps et les barres de vie, facultatif |
| `src/backend/msx2plus/mode4_anim.inc` | moteur Z80 : anime les tuiles du décor (feuilles, eau, torches), facultatif |
| `src/backend/msx2plus/mode4_ecran.inc` | moteur Z80 : écrans fixes (titre, scènes, textes), sans conversion à l'avance |
| `tools/mode4/ecrans.py` | choisit les 16 couleurs de chaque écran fixe |
| `tests/msx2plus/viewer.asm` | exemple complet, le plus court possible |
| `tests/msx2plus/replay.asm` | rejoue un stage entier : défilement, colonnes entrantes, personnages, frameskip adaptatif |
| `tools/mode4/pack.py` | assemble la cartouche ASCII16 |
| `tools/mode4/compare.py` | compare une capture openMSX au résultat attendu, pixel par pixel |

## Voir le décor de son jeu

Il faut gcc, Python 3 avec NumPy et Pillow, z88dk, et `z80.c`/`z80.h` de [superzazu/z80](https://github.com/superzazu/z80).

    gcc -O2 -I CHEMIN_Z80 tools/mode4/screen_dump.c -o screen_dump
    ./screen_dump jeu.sms jeu.dump 3000 50 300:10 306:00
    python3 tools/mode4/convert.py jeu.dump 900 ecran.bin --ref sms.png --prev msx.png
    z88dk-z80asm -b -m -Isrc/backend/msx2plus tests/msx2plus/viewer.asm
    python3 tools/mode4/pack.py tests/msx2plus/viewer.bin decor.rom ecran.bin

`300:10 306:00` appuie sur le bouton 1 de l'image 300 à l'image 306. Lancer `decor.rom` en ASCII16 sur un MSX2+. Flèches : défilement. Espace : écran suivant, si plusieurs banques sont données à `pack.py`.

## Rejouer le défilement d'un stage

Relever chaque image (`PAS` = 1), puis convertir tout le parcours :

    python3 tools/mode4/convert.py stage.dump 150 ecran.bin --parcours parcours.bin
    z88dk-z80asm -b -m -Isrc/backend/msx2plus tests/msx2plus/replay.asm
    python3 tools/mode4/pack.py tests/msx2plus/replay.bin stage.rom ecran.bin parcours.bin

`-DCHARGE=9` ajoute 9 ms de calcul par pas, pour voir ce qui reste au jeu.

Avec les personnages, il faut aussi la liste des objets de chaque image (format en tête de `tools/mode4/sprites.py`), relevée là où le jeu les compose :

    python3 tools/mode4/convert.py stage.dump 150 ecran.bin --parcours parcours.bin --objets stage.objs --poses poses.bin
    z88dk-z80asm -b -m -DOBJETS -Isrc/backend/msx2plus tests/msx2plus/replay.asm
    python3 tools/mode4/pack.py tests/msx2plus/replay.bin stage.rom ecran.bin parcours.bin poses.bin

Pour dessiner les objets immobiles dans le décor, ajouter `--fixes fixes.bin` à la conversion, `-DFIXES` à l'assemblage et `fixes.bin` en dernier à `pack.py`. `convert.py` reconnaît seul les poses qui ne bougent jamais par rapport au décor, et les annonce.

`-DHUD` à l'assemblage fait vivre le HUD : ses changements sont déjà dans `parcours.bin`.

`-DANIM` anime les tuiles du décor. `convert.py` reconnaît seul celles qui changent ensemble, et annonce les groupes.

Les relevés, banques, images et ROM contiennent des graphismes du jeu : ne pas les publier.

## L'utiliser dans un portage

1. Définir `M4BG_RAM` (174 octets), puis inclure `mode4_bg.inc`.
2. `m4bg_init` une fois ; placer la banque de l'écran en `$8000`, puis `m4bg_load` et `m4bg_show`.
3. À chaque pas du jeu, dans cet ordre : `m4bg_column` pour la colonne que le jeu vient d'écrire, puis `m4bg_scroll`, avec B = position de la caméra (registre 8 SMS changé de signe) et C = registre 9.
4. Dans l'attente d'image du jeu, appeler `m4bg_work` en boucle : le temps libre dessine les colonnes. Avec des tuiles animées, `m4bg_idle` à la place, là seulement : l'animation ne prend alors que du temps perdu. Exception : après `M4ANI_LATE` refus de `m4ani_ready` (1 par défaut, 255 = jamais), `m4bg_pump` l'aide pendant les calculs du jeu, au prix de quelques images.
5. `m4bg_vblank` à chaque VBlank, `m4bg_line` en tête de `H.KEYI`.

Avec des personnages, en plus :

1. Définir aussi `M4SPR_RAM` (1 392 octets, adresse multiple de 256) et `M4BG_MODE = $62`, fournir `m4_bank`, puis inclure `mode4_spr.inc`. Après `m4bg_load` : `m4spr_init`, avec A = première banque des poses.
2. À chaque image : `m4spr_begin`, un `m4spr_put` par objet (le héros en premier), `m4spr_end`, puis `m4bg_scroll`. Décor et personnages changent au même VBlank.
3. **Frameskip adaptatif.** Si `m4bg_dirty` n'est pas nul au début d'un pas, une image prête attend encore : ne pas construire la suivante, finir les colonnes avec `m4bg_work`, continuer la logique. Sans cette règle, un jeu en retard remplace sans cesse l'image prête et l'écran se fige. Modèle : `p_3` à `p_5` de `replay.asm`.

Avec des objets immobiles (bonus, coffres, portes) :

1. Définir aussi `M4FIX_RAM` (256 octets, adresse multiple de 256) et inclure `mode4_fix.inc`. Après `m4bg_load` : `m4fix_init`, avec A = banque des objets fixes.
2. À chaque image, après `m4bg_column` : `m4fix_begin`, puis `m4fix_put` pour chaque objet **avant** `m4spr_put`. Retenue levée : cet objet doit être un sprite, le donner à `m4spr_put`. Terminer par `m4fix_end`.
3. Pour effacer un bonus ramassé, ne plus le donner. Le moteur remet le décor qu'il avait sauvegardé.

Avec un HUD qui change (score, temps, barres de vie) : définir `M4HUD_RAM` (130 octets, adresse multiple de 256), inclure `mode4_hud.inc`, et appeler `m4hud_put` là où le jeu SMS écrit ses noms dans les deux rangées du haut. Banque de l'écran en `$8000`. Rien d'autre : `m4bg_load` prépare tout et `m4bg_work` dessine.

Avec des tuiles animées : définir `M4ANI_RAM` (1 136 octets, adresse multiple de 256), inclure `mode4_anim.inc`, et appeler `m4ani_set` (A = groupe, B = phase) là où le jeu SMS renvoie leurs motifs. Avant, demander `m4ani_ready` : avec la retenue, le dessin précédent n'est pas fini, et il faut attendre le changement suivant **sans avancer dans la suite des phases**. Sauter des phases donne une eau qui semble remonter. Si une grande surface ne tient pas la vitesse d'origine, un rythme plus lent mais régulier se voit moins que des à-coups (exemple : `animer` dans `foret.asm`, un rythme par stage).

**Frameskip adaptatif.** Si le jeu est en retard d'un pas, ou si une image prête attend encore son décor (`m4bg_wants`), ne pas construire l'image de ce pas, trois fois de suite au plus. Les colonnes, elles, sont toujours données. Exemple : `p_3` à `p_5` dans `replay.asm`.

`m4bg_palette` change toutes les couleurs (flash, fondu) sans toucher aux dessins.

Interruptions coupées pendant `m4bg_init`, `m4bg_load`, `m4bg_show`, `m4bg_vblank`, `m4bg_line` et les `_init`. Ne pas les couper pour les autres : cela retarde la coupure du HUD. AF, BC, DE et HL sont détruits.

## Rendre un stage jouable

Un parcours enregistré ne montre pas tout. Pour un vrai jeu :

- Sans `--parcours`, `--fin N` lit quand même les images jusqu'à N : palette, tuiles animées et objets immobiles en viennent. Avec un catalogue, seules ses poses sont gardées.
- Tuile animée : une case connue du seul catalogue est animée aussi, si son motif change pendant le relevé.
- `convert.py --catalogue CAT.bin` ajoute des tuiles et des poses jamais vues dans le parcours. Enregistrements : `1` (HUD) ou `2` (décor), nom sur 2 octets, 32 octets de tuile ; `3` (pose), clé sur 4 octets, poids sur 4 octets, nombre `n`, `n` × (dy, dx, tuile), `n` × 32 octets.
- `convert.py --animations FICHIER` donne les tuiles animées au lieu de les deviner : une ligne `groupe phase tuile contenu` par image de tuile, `contenu` étant ses 32 octets SMS en hexadécimal. À préférer quand le code du jeu en a la table : le relevé ne voit que ce qui passe à l'écran. Un groupe = des tuiles toujours changées ensemble.
- `convert.py --index INDEX.txt` donne le numéro de chaque pose (`clé numéro`) et de chaque tuile animée (`anim groupe phase tuile contenu`), pour faire le lien avec le code du jeu.
- `$9758` de la banque d'écran : couleur SMS (0 à 31) de chaque couleur MSX, pour les fondus.
- `M4BG_NAMES` peut être défini avant l'inclusion, pour lire la table de noms du jeu.
- `frameskip.inc` : `m4skip_ask` dit s'il faut construire l'image de ce pas. Le jeu garde sa vitesse, seules des images sautent.
- `m4bg_pump`, semé dans les longs calculs, lance une cellule de colonne si le VDP est libre. Le constructeur de sprites l'appelle déjà.
- `m4bg_redraw` redessine tout le décor d'après la table de noms. Obligatoire quand le jeu change d'écran d'un coup sans l'éteindre (porte, passage, salle suivante), sinon l'ancien décor reste affiché alors que les collisions suivent le nouveau. Chercher dans le jeu SMS les routines qui réécrivent toute la table de noms.
- `m4bg_flush` finit d'un trait le décor de l'image, plus vite que `m4bg_work` en boucle.
- `sn76489.inc` : retient ce que le jeu SMS écrit à sa puce sonore (`sn76489`, octet dans A).
- `sn76489_ay.inc` : l'envoie au PSG. `sn_init` au départ, puis `sn_tour` une fois par image, après la musique.
- `sn76489_scc.inc`, facultatif : l'envoie à une cartouche SCC (`sn_scc_init`, `sn_scc_tour`, `sn_scc_muet`). `scc_cherche.inc` la trouve au démarrage, BIOS présent, y compris dans la cartouche du jeu si son mapper est Konami SCC (définir alors `SN_BANQUE`). Ce code et la pile doivent être hors de la page 2, et l'interruption ne doit pas rappeler la musique pendant l'envoi.
- `manette_sms.inc` : clavier et joystick MSX, rendus comme le port $DC de la SMS. `manette` rend A.

## Commun, propre au jeu, à généraliser

| Pièce | État |
|---|---|
| Décor, sprites, objets en bitmap ou fixes, HUD, tuiles animées, frameskip, son, manette : `src/backend/msx2plus`, `tools/mode4` | commun, sans adresse de jeu |
| Adresses de la RAM du jeu, points d'accroche, menu, rythmes de l'eau : `foret.asm`, `foret.py`, `menu.asm` | propre à Ninja Gaiden |
| Accès au VDP SMS remplacés par `RST $00` et table de sauts : `acces_vdp.py`, `sms_sauts.inc`, `sms_ports.inc` | commun ; les accroches de chaque jeu restent dans son outil (`patch_sources.py`) |
| Démarrage, banques, interruption, attente d'image, palette, objets : `cartouche_msx`, `sms_*.inc`, `mode4_objets.inc` | commun ; chargement d'une partie (`charger`) encore propre au jeu |
| Rangement de la cartouche : `cartouche.py` | commun ; la lecture des données du jeu (`foret.py`, `catalogue_foret.py`) ne l'est pas |

Testé avec un seul jeu : le deuxième dira ce qui manque.

Exemple complet : `games/NinjaGaiden/msx/foret` et `games/NinjaGaiden/docs/FORET_NATIVE.md`.

## Tenir dans une cartouche de taille normale

Un jeu complet a des dizaines d'écrans. Convertis un par un, ils répètent les mêmes personnages et les mêmes tuiles : Ninja Gaiden prenait 4 Mo, il en prend 512 Ko avec ce qui suit.

1. `commun.py carte CARTE.json "NOM=RELEVES.dump;IMAGE;CATALOGUE.bin" … --exactes 2,3,4,5,6` choisit une place de palette par couleur de sprite, la même dans tous les écrans. `--exactes` : couleurs du héros, rendues sans écart partout ; c'est le décor qui s'adapte. La commande affiche l'écart de chaque écran, à côté de celui d'une palette faite pour lui seul.
2. `convert.py … --carte CARTE.json --nom NOM --sources sources.bin` pour chaque écran, sans `--poses`.
3. `commun.py poses DOSSIER CARTE.json NOM=DOSSIER_ECRAN …` range chaque pose une seule fois, et donne l'adresse de sa fiche. Le jeu la passe à `m4spr_pose`.
4. `mode4_tiles.inc` refait les cellules au chargement depuis les tuiles SMS d'origine, chacune rangée une fois. Compter environ 2 ms par cellule. `M4BG_KEPT` évite de recommencer quand le jeu éteint puis rallume le même écran.
5. `M4BG_HEAD`, `M4BG_TABLE` et `M4SPR_MAP` peuvent être placés en RAM : la banque de l'écran n'est alors plus lue en jeu.

Exemple : `charger` dans `games/NinjaGaiden/msx/foret/foret.asm`, et `tables` dans `games/NinjaGaiden/tools/foret.py`, qui loge aussi des données à la place des motifs de sprites SMS, que l'affichage ne lit plus.

## Choix techniques

- **Anneau.** La page 0 reboucle sur 256 pixels, comme la table de noms SMS. `R#26`/`R#27` la font défiler sans rien redessiner.
- **Colonnes.** 22 copies HMMM de 8 × 8. Une position de caméra n'est montrée qu'une fois ses colonnes dessinées : en cas de retard, l'image précédente reste affichée, le jeu garde sa vitesse, et le décor reste juste, sauf au bord gauche si le jeu prend plusieurs pas de retard (voir Mesures). `m4bg_late` compte ces images.
- **Couleurs.** La SMS en affiche 32, SCREEN 5 en a 16. `convert.py` garde les 16 qui minimisent l'écart visible, sprites compris. Un HUD verrouillé reçoit 4 couleurs à lui.
- **Personnages.** Un sprite V9958 n'a qu'une couleur par ligne : on en superpose 2 ou 3 dont les couleurs se combinent (OU). L'ordre de la palette est choisi pour qu'il en faille le moins possible.
- **8 sprites par ligne.** Au-delà, l'objet passe en version simplifiée (2 sprites superposés au lieu de 3), puis perd, pour cette image, les seuls blocs de 16 × 16 qui dépassent encore. Le premier objet passe avant les autres. `m4spr_cut` et `m4spr_lost` comptent ces cas. **`m4spr_again`**, facultatif, appelé avant `m4spr_end` : s'il manque un bloc, il fait recommencer l'image avec tous les objets en version simplifiée, puis garde ce choix 25 images (`M4SPR_LOW`). Évite presque tous les trous d'un gros personnage au contact d'un autre.
- **Objets immobiles.** Le décor est sauvegardé par tranches de 8 pixels, puis l'objet y est posé (masque ET, dessin OU). Il défile sans coût et n'occupe plus de sprite. Une colonne redessinée par le jeu le fait reposer tout seul.
- **Coupure du HUD.** Interruption, calage en deux lectures du HBlank, puis durée fixe. `m4bg_l0` doit être atteint pendant la ligne 13 : si une section `DI` du jeu ou un BIOS plus lent retarde l'interruption de plus de 160 T environ, régler `M4BG_IRQ`.

## Mesures

Décor seul. openMSX, C-BIOS MSX2+ 50 Hz. Ninja Gaiden, stage 2-1 (la ville ; stage 1, acte 1 dans la RAM du jeu, qui compte depuis 0) : 2 270 images, 1 280 pixels, 158 colonnes. Terrain comparé au relevé SMS à chaque image, au début et à la fin de son affichage : aucun pixel faux.

| Calcul simulé par pas | Images répétées | Vitesse du parcours |
|---|---:|---:|
| 0 ms | 0 | 100 % |
| 7 ms | 0 | 100 % |
| 9 ms | 52 | 100 % |
| 12 ms | 158, une par colonne | 100 % |

Avec les personnages, tous en sprites, même parcours, au plus 6 objets et 23 sprites par image :

| Calcul simulé par pas | Images distinctes par seconde | Plus longue image figée | Vitesse du parcours |
|---|---:|---:|---:|
| 0 ms | 49,7 | 2 images | 100 % |
| 7 ms | 45,6 | 3 images | 100 % |
| 9 ms | 42,6 | 3 images | 100 % |
| 12 ms | 36,6 | 3 images | 100 % |

- Sans charge, sur 2 268 images : 2 072 identiques à la SMS au pixel près, 157 avec un objet simplifié, 38 avec un objet incomplet ou omis, plus l'écran de départ avant le premier pas. Image recalculée depuis la VRAM ; 11 captures d'écran réelles le confirment.
- Avec les bonus dans le décor : 2 208 images complètes sur 2 267, 44 simplifiées, 2 privées d'un bloc, 13 répétées. Sur 17 des images complètes, la SMS elle-même perd un morceau de sprite. Images distinctes par seconde : 49,7, 45,4, 42,8 et 36,8 pour 0, 7, 9 et 12 ms ; plus longue image figée : 4 images. Coupure du HUD à la bonne ligne sur toutes les images.
- HUD : 43 changements sur le parcours, 3 cases au plus à la fois. Sans charge, il est exact sur toutes les images. À 7 et 12 ms, 2 et 8 images montrent un mélange de cases anciennes et nouvelles. 11 captures réelles exactes, HUD et flashs compris.
- Stage 1-1 (la forêt), 1 470 images, 1 280 pixels, 112 colonnes, 10 tuiles animées. Sans charge : 1 360 images exactes, 55 simplifiées, 24 privées d'un bloc, 28 répétées. Images distinctes par seconde : 49,0, 42,2, 36,9 et 24,7 pour 0, 7, 9 et 12 ms. Le jeu garde sa vitesse dans tous les cas.
- Les feuilles changent parfois avec quelques images d'écart : elles passent après tout le reste.
- Essai forcé : bonus décalé de 5 et 3 pixels, ramassé puis remis toutes les 80 images ; aucun reste dans le décor.
- Préparer un pas (lecture du parcours, colonne, sprites) prend 5,3 ms en moyenne, 10,3 ms dans 95 % des cas, 17,3 ms au pire.
- En retard, une colonne du pas suivant peut mordre sur le bord gauche de l'image encore affichée : 2 pixels sur 0,8 % des relevés à 7 ms, jusqu'à 6 pixels sur 5,5 % à 12 ms.

Une colonne se dessine en 7,1 ms quand le Z80 est libre. Rien n'est vérifié sur machine réelle.

## Objets mobiles en bitmap

Le V9958 montre au plus 8 plans de sprites par ligne. Un boss en prend de 7 à 10 : avec le héros et quelques tirs, des morceaux disparaissent. `mode4_mob.inc` dessine alors le boss, les tirs ou les flammes dans l'image. Ils ne prennent aucun sprite et ne clignotent plus.

1. Conversion : `convert.py ... --mobiles mobiles.txt`, avec `--premier CLE` pour que le personnage principal (clés du catalogue à partir de CLE) reste en sprites. L'outil compare, sur le relevé, les morceaux de sprites absents et le temps de dessin ; une liste vide veut dire que le bitmap n'y gagne pas. `commun.py poses` écrit ensuite un fichier `.mob` par partie.
2. Définir `M4MOB_RAM`, `M4MOB_BUF` et `M4MOB_VAR` (tailles en tête du fichier), et inclure `mode4_mob.inc`.
3. Au chargement, après `m4spr_init` : `m4mob_load`. Dans l'attente : `m4bg_idle`, qui convertit les poses peu à peu ; un objet pas encore converti est un sprite.
4. À chaque image : `m4mob_begin`, `m4mob_put` par objet dont le numéro (octet d'avant la fiche) est de 128 à 255, `m4mob_end`. Retenue levée : le donner aux sprites. À la fin : `m4bg_flush`, `m4mob_ready`, `m4bg_scroll`, dans cet ordre.

Principe : la page 2 garde le décor sans objet. Chaque rectangle qui change est refait à part (décor, puis objets), et recopié dans l'image au VBlank, en même temps que les sprites changent. Il n'y a donc ni effacement visible, ni objet à moitié dessiné. Un objet qui n'a pas changé ne coûte rien.

**Salle en secours.** Quand le bitmap permanent coûterait trop, `convert.py` écrit `secours` en tête de `mobiles.txt` : les poses sont prêtes, mais ne servent que pour l'objet qui ne tient pas en sprites, dans l'image où cela arrive. Avec `mode4_objets.inc`, il suffit d'appeler `secours` après le dernier `objets` de l'image, avant `m4spr_end`. Résultats : `TECHNIQUES_AFFICHAGE.md`, 5.9.

Limites : 8 objets à la fois, 64 pixels de large et 2 816 pixels par pose, 256 lignes de poses par salle ; toujours derrière les sprites ; pas sur des tuiles animées ; pas dans une partie qui défile en largeur ou qui a des objets fixes.

## Défilement sur MSX2 : `mode4_pag.inc`

Le V9938 n'a pas de défilement horizontal matériel, sauf le réglage d'écran `R#18` (−8 à +7 pixels). La même ROM reconnaît la puce : sur V9958, rien ne change.

- La page 0 reste l'anneau où travaillent colonnes, objets fixes et tuiles animées. Les pages 2 et 3 sont montrées tour à tour : l'une glisse par `R#18` pendant que l'autre est préparée 16 pixels plus loin.
- Seules les bandes qui changent sont recopiées (HMMM). Les copies attendent dans une file ; le VBlank et l'interruption de ligne les lancent.
- Une colonne qui entre est recopiée en quelques morceaux pris dans les colonnes voisines, déjà dessinées, au lieu d'une copie par cellule : de 4 à 9 morceaux pour 22 cellules sur les parties étudiées de Ninja Gaiden. Elle a sa propre file, prioritaire.
- Le premier saut de l'interruption doit être `m4pag_vite` : les interruptions de ligne sous le HUD évitent ainsi l'attente réservée à la coupure du HUD.
- Le jeu n'attend jamais une page : sans page assez proche, l'image est sautée.
- Tuiles animées : une phase par page neuve, donc plus lentes que sur MSX2+.
- `M4SKIP_MAX` (`frameskip.inc`) : plus il est grand, mieux le jeu garde sa vitesse quand le Z80 sature, avec moins d'images.
- Définitions et ordre des appels : en tête du fichier.

Limites : image large de 240 pixels, bords noirs où un sprite peut dépasser un peu ; un demi-tour brusque peut figer le décor un instant ; `R#18` ne doit pas changer pendant une commande du VDP, ce qu'openMSX ne permet pas de vérifier. Rien n'a été essayé sur une vraie machine.

## Écrans fixes : `mode4_ecran.inc`

Pour un titre, une scène ou un écran de texte. Le code du jeu reste intact : ses écritures en VRAM vont dans une copie en RAM (tuiles et noms), et seules les cases qui changent sont redessinées. MSX2 et MSX2+.

1. Relever chaque écran : une liste `pickle` d'images (numéro, VRAM, CRAM, registres, 256 octets de RAM), format en tête de `ecrans.py`.
2. `ecrans.py SORTIE.inc CAPTURE…` donne la carte des couleurs de chaque écran. Un écran inconnu reçoit une carte faite sur place, une entrée par couleur, dans l'ordre.
3. Inclure le module et le fichier produit, puis définir les adresses décrites en tête du module : 2 816 octets de RAM, plus 14 Ko pour les tuiles et 1 Ko de table.
4. Quand le jeu allume l'écran : `m4ec_allume`. À chaque image : `m4ec_dessine`, puis `m4ec_montre` juste après le retour de trame.
5. En retard ? Sauter `m4ec_dessine` : les cases en attente seront dessinées au passage suivant, le jeu ne ralentit pas.

- **Plus de 16 couleurs** : `ecrans.py` cherche une ligne où changer de palette. Une couleur du haut et une du bas partagent alors la même entrée, soit jusqu'à 31 couleurs, la noire étant commune. Les cases dessinées ne changent pas, l'animation des couleurs non plus. Il faut 8 lignes ne montrant que des couleurs communes ; sinon l'outil rapproche les couleurs les plus voisines. Appeler `m4ec_isr` dans l'interruption, `m4ec_uni` avant de quitter ces écrans.
- SCREEN 8 (256 couleurs fixes) écarté : ses couleurs ne s'animent pas par palette, chaque fondu redessinerait l'écran, avec deux fois plus d'octets.
- Une tuile est convertie une fois par palette, puis recopiée par le VDP. Les cases sous un sprite sont recomposées par le Z80 : aucun sprite matériel, donc ni limite par ligne ni clignotement.
- Une couleur qui clignote n'est jamais réunie à une couleur fixe sans pénalité : sinon un détail immobile clignoterait avec elle.
- Limites : sprites de 8 × 8 et tuiles 0 à 255 pour eux, pas de tuiles retournées ni de priorité du décor sur les sprites, les sprites ne suivent pas le défilement, qui n'est exact que sur fond noir.

## Limites

- Tuiles animées : 8 groupes, 7 bandes par colonne (une bande = des cases identiques l'une sous l'autre, hauteur libre). Au-delà, la case reste figée. Derrière un bonus, l'eau est recomposée hors écran (page 1, x 240-255, lignes 112-143) ; elle reste figée si deux bonus couvrent la même bande, ou s'il n'y a pas au-dessus ou au-dessous assez d'eau de la même bande. Une grande surface (chute d'eau, lave) est étirée par le VDP : une copie par bande, une seule pour plusieurs colonnes semblables. Si un passage dure plus qu'une phase, l'animation ralentit. Pas de motifs du HUD changés en cours de jeu.
- HUD : seuls les caractères vus dans le relevé sont convertis. Relever un parcours où ils apparaissent tous.
- Objets immobiles : 32 × 32 pixels et 15 poses au plus, 6 à la fois, sans recouvrement entre eux. Un personnage passe toujours devant.
- Sprites SMS de 8 × 8 seulement, 512 plans (réglable par `M4SPR_PLANS`, multiple de 256) et 256 poses par stage au plus, sauf avec `commun.py` (fiches des poses : 16 Ko). Pas de sprite derrière le décor (priorité des tuiles).
- Une colonne par image au plus dans `--parcours`.
- 256 cellules distinctes par écran au plus.
- Si le jeu ne masque pas les 8 pixels de gauche, le V9958 laisse 1 à 7 colonnes à la couleur du bord quand le décalage n'est pas multiple de 8.
- Vertical : ±16 lignes autour de la position chargée. Un jeu à défilement vertical continu demandera de dessiner les rangées entrantes.
- Colonnes de droite verrouillées et registres modifiés en cours d'image : refusés ou non gérés.
- MSX2 (V9938) : voir « Défilement sur MSX2 ». Sans `mode4_pag.inc`, décor fixe seulement.
- Tremblement vertical (registre 9 de 240 à 255 ou de 1 à 16) : le HUD suit, comme sur la SMS.
