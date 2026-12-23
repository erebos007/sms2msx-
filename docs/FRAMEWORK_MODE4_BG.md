# Décor SMS sur MSX2+ : `mode4_bg`

Affiche le décor de n'importe quel jeu Master System (mode 4) sur V9958, en SCREEN 5, avec défilement matériel. Rien n'y est propre à un jeu.

| Pièce | Rôle |
|---|---|
| `tools/mode4/screen_dump.c` | fait tourner une ROM SMS et relève l'écran (VRAM, palette, registres) |
| `tools/mode4/convert.py` | convertit un relevé en banque de 16 Ko : cellules, table de noms, 16 couleurs |
| `src/backend/msx2plus/mode4_bg.inc` | moteur Z80 : charge la banque, fait défiler, fixe le HUD |
| `tests/msx2plus/viewer.asm` | exemple complet, le plus court possible |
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

Les relevés, banques, images et ROM contiennent des graphismes du jeu : ne pas les publier.

## L'utiliser dans un portage

1. Définir `M4BG_RAM` (40 octets), puis inclure `mode4_bg.inc`.
2. `m4bg_init` une fois ; placer la banque de l'écran en `$8000`, puis `m4bg_load` et `m4bg_show`.
3. À chaque pas du jeu : `m4bg_scroll`, avec B = registre 8 SMS changé de signe et C = registre 9.
4. `m4bg_vblank` à chaque VBlank, `m4bg_line` en tête de `H.KEYI`.

Interruptions coupées pendant les appels. AF, BC, DE et HL sont détruits.

## Choix techniques

- **Anneau.** La page 0 reboucle sur 256 pixels, comme la table de noms SMS. `R#26`/`R#27` la font défiler sans rien redessiner.
- **Couleurs.** La SMS en affiche 32, SCREEN 5 en a 16. `convert.py` garde les 16 qui minimisent l'écart visible, sprites compris. Un HUD verrouillé reçoit 4 couleurs à lui.
- **Coupure du HUD.** Interruption, calage en deux lectures du HBlank, puis durée fixe. `m4bg_l0` doit être atteint pendant la ligne 13 : si une section `DI` du jeu ou un BIOS plus lent retarde l'interruption de plus de 100 T environ, régler `M4BG_IRQ`.

## Limites

- Décor seulement : ni sprites, ni colonne entrante, ni tuiles animées.
- 256 cellules distinctes par écran au plus.
- Si le jeu ne masque pas les 8 pixels de gauche, le V9958 laisse 1 à 7 colonnes à la couleur du bord quand le décalage n'est pas multiple de 8.
- Vertical : ±16 lignes autour de la position chargée. Un jeu à défilement vertical continu demandera de dessiner les rangées entrantes.
- Colonnes de droite verrouillées et registres modifiés en cours d'image : refusés ou non gérés.
- MSX2 (V9938) : pas de défilement horizontal matériel, donc décor fixe seulement.
