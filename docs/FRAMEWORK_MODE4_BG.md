# Décor SMS sur MSX2+ : `mode4_bg`

Affiche le décor de n'importe quel jeu Master System (mode 4) sur V9958, en SCREEN 5, avec défilement matériel. Rien n'y est propre à un jeu.

| Pièce | Rôle |
|---|---|
| `tools/mode4/screen_dump.c` | fait tourner une ROM SMS et relève l'écran (VRAM, palette, registres) |
| `tools/mode4/convert.py` | convertit un relevé en banque de 16 Ko : cellules, table de noms, 16 couleurs |
| `src/backend/msx2plus/mode4_bg.inc` | moteur Z80 : charge la banque, fait défiler, fixe le HUD |
| `tests/msx2plus/viewer.asm` | exemple complet, le plus court possible |
| `tests/msx2plus/replay.asm` | rejoue le défilement d'un stage entier, colonnes entrantes comprises |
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

Les relevés, banques, images et ROM contiennent des graphismes du jeu : ne pas les publier.

## L'utiliser dans un portage

1. Définir `M4BG_RAM` (173 octets), puis inclure `mode4_bg.inc`.
2. `m4bg_init` une fois ; placer la banque de l'écran en `$8000`, puis `m4bg_load` et `m4bg_show`.
3. À chaque pas du jeu, dans cet ordre : `m4bg_column` pour la colonne que le jeu vient d'écrire, puis `m4bg_scroll`, avec B = position de la caméra (registre 8 SMS changé de signe) et C = registre 9.
4. Dans l'attente d'image du jeu, appeler `m4bg_work` en boucle : le temps libre dessine les colonnes.
5. `m4bg_vblank` à chaque VBlank, `m4bg_line` en tête de `H.KEYI`.

`m4bg_palette` change toutes les couleurs (flash, fondu) sans toucher aux dessins.

Interruptions coupées pendant les appels, sauf `m4bg_column`, `m4bg_work` et `m4bg_palette`, qui les réautorisent ou les tolèrent. AF, BC, DE et HL sont détruits.

## Choix techniques

- **Anneau.** La page 0 reboucle sur 256 pixels, comme la table de noms SMS. `R#26`/`R#27` la font défiler sans rien redessiner.
- **Colonnes.** 22 copies HMMM de 8 × 8. Une position de caméra n'est montrée qu'une fois ses colonnes dessinées : en cas de retard, l'image précédente reste affichée, le jeu garde sa vitesse, et le décor n'est jamais faux. `m4bg_late` compte ces images.
- **Couleurs.** La SMS en affiche 32, SCREEN 5 en a 16. `convert.py` garde les 16 qui minimisent l'écart visible, sprites compris. Un HUD verrouillé reçoit 4 couleurs à lui.
- **Coupure du HUD.** Interruption, calage en deux lectures du HBlank, puis durée fixe. `m4bg_l0` doit être atteint pendant la ligne 13 : si une section `DI` du jeu ou un BIOS plus lent retarde l'interruption de plus de 160 T environ, régler `M4BG_IRQ`.

## Mesures

openMSX, C-BIOS MSX2+ 50 Hz. Ninja Gaiden, stage 1 acte 1 : 2 270 images, 1 280 pixels, 158 colonnes. Terrain comparé au relevé SMS à chaque image, au début et à la fin de son affichage : aucun pixel faux.

| Calcul simulé par pas | Images répétées | Vitesse du parcours |
|---|---:|---:|
| 0 ms | 0 | 100 % |
| 7 ms | 0 | 100 % |
| 9 ms | 38 | 100 % |
| 12 ms | 158, une par colonne | 100 % |

Une colonne se dessine en 7,1 ms quand le Z80 est libre. Rien n'est vérifié sur machine réelle.

## Limites

- Décor seulement : ni sprites, ni tuiles animées, ni mise à jour du HUD (score, temps).
- Une colonne par image au plus dans `--parcours`.
- 256 cellules distinctes par écran au plus.
- Si le jeu ne masque pas les 8 pixels de gauche, le V9958 laisse 1 à 7 colonnes à la couleur du bord quand le décalage n'est pas multiple de 8.
- Vertical : ±16 lignes autour de la position chargée. Un jeu à défilement vertical continu demandera de dessiner les rangées entrantes.
- Colonnes de droite verrouillées et registres modifiés en cours d'image : refusés ou non gérés.
- MSX2 (V9938) : pas de défilement horizontal matériel, donc décor fixe seulement.
