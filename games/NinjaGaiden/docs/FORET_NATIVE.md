# Forêt (1-1) jouable sur MSX2+

Le code SMS tourne tel quel. L'affichage est celui du framework (`src/backend/msx2plus`), sans émulation de la VRAM SMS.

## Construire

1. Catalogue de tout ce que le jeu peut montrer : `tools/catalogue_foret.py ROM POSES.bin NOMS.bin cat.bin`.
2. Conversion : `tools/mode4/convert.py` avec `--catalogue cat.bin --index index.txt` (voir `docs/FRAMEWORK_MODE4_BG.md`), sortie dans un dossier `NG_DATA`.
3. `NG_SRC=… NG_ROM=… NG_DATA=… sh build-foret.sh` donne `foret.rom` (ASCII16, 512 Ko).

Sources SMS, ROM et données converties sont privées : jamais dans le dépôt.

## Commandes

Flèches, Espace et N pour les deux boutons, P pour la pause. Une manette en port 1 est lue aussi (non essayée).

## Comment c'est branché

| Fichier | Rôle |
|---|---|
| `msx/foret/foret.asm` | démarrage, interruption, attente d'image, liaison avec le moteur |
| `msx/foret/manette.inc` | clavier et manette, au format du port SMS |
| `tools/foret.py` | remplace les accroches du code SMS, écrit les tables, assemble la cartouche |

L'objet est noté à l'appel `$1A53` ; l'image est construite à l'attente `$00BC`. La région est fixée à PAL.

## Mesures (openMSX, C-BIOS MSX2+, parcours de 1 550 pas)

- Logique : RAM du jeu identique à la SMS à chaque pas, hors tampon de sprites, zone du son, `$C6E1` et `$DFF9` (parité des images).
- Vitesse : 50,1 pas par seconde.
- Images : environ 39 par seconde en moyenne, 17 au plus bas sur une seconde (défilement, plusieurs ennemis, coup porté). Hors arrêts sur image voulus par le jeu.
- Pixels, sans le HUD : 13 captures valides, 7 exactes, 6 avec 13 à 118 pixels d'écart (feuilles animées, une phase d'écart, ou sprites réduits à 8 par ligne).

## Limites

- Acte 3 (boss) non fait : la fin de l'acte relance la forêt.
- Pas de titre ni d'introduction.
- Son : conversion approchée vers le PSG du MSX, le bruit partage la voie 3. Jamais comparé à l'oreille.
- Rien n'est essayé sur une vraie machine.
