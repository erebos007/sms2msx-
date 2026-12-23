# Forêt et boss (1-1) jouables sur MSX2+

Le code SMS tourne tel quel. L'affichage est celui du framework (`src/backend/msx2plus`), sans émulation de la VRAM SMS.

## Construire

1. Catalogue de tout ce que le jeu peut montrer : `tools/catalogue_foret.py ROM cat.bin POSES.bin NOMS.bin [POSES.bin NOMS.bin ...]`, une paire par acte.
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

## Mesures (openMSX, C-BIOS MSX2+)

Parcours enregistrés : forêt (acte 2, 1 574 pas) et combat gagné contre le boss (acte 3, 695 pas).

- Logique : RAM du jeu identique à la SMS à chaque pas, hors tampon de sprites, zone du son, `$C6E1`, `$DFF9` (parité des images) et `$CDA6-7` (lecture par pointeur nul).
- Vitesse : 50,2 pas par seconde.
- Images, forêt : 41 par seconde en moyenne ; hors arrêts voulus par le jeu, 42 et 22 au plus bas sur une seconde. Boss : 41 en moyenne, arrêts compris.
- Pixels du boss, sans le HUD : 9 captures, 0 à 82 pixels d'écart (feuilles en retard d'une phase, sprites réduits à 8 par ligne). 0 pendant un tremblement.
- Enchaînement forêt, boss, victoire, retour au 1-1 : joué au clavier simulé, énergie du héros et du boss forcées.

- Passages d'un écran à l'autre (`sub_14E2`, position 1280 vers 1536 et retour) : décor redessiné en 5 images environ.
- Parcours au hasard : 8 de 5 490 pas, avec allers-retours et passages, plus 2 avec bonus ramassé. RAM identique à la SMS, captures à moins de 500 pixels d'écart, sauf pendant l'éclair du pouvoir ninja dont les couleurs sont approchées.

## Limites

- Après le boss, le jeu passe au stage suivant, non fait : la cartouche relance le 1-1.
- Pas de titre, d'introduction ni de scène entre les stages.
- Son : conversion approchée vers le PSG du MSX, le bruit partage la voie 3. Jamais comparé à l'oreille.
- Rien n'est essayé sur une vraie machine.
