# Ninja Gaiden jouable sur MSX2+ : les 27 parties, avec menu

Commencé par la forêt (1-1), d'où les noms de fichiers. Le jeu compte les stages depuis 0 et démarre au stage 0, acte 2 : c'est le 1-1 du joueur.

Le code SMS tourne tel quel. L'affichage est celui du framework (`src/backend/msx2plus`), sans émulation de la VRAM SMS.

## Construire

Une partie = un stage et un acte du jeu, un dossier de même nom dans `NG_DATA` : `02`, `03`, `11`… `72`, `73`.

1. Relever, sur un émulateur SMS instrumenté, tout ce que la partie peut montrer (poses et cases) et un parcours de référence (`.dump`, `.objs`).
   Pour voir toutes les salles sans savoir jouer : écrire salle, y, x en `$DFD3-5` et faire recharger le jeu (`$C80D` ≠ 0, `$DFC8` = 0).
2. Catalogue : `tools/catalogue_foret.py ROM cat.bin POSES.bin NOMS.bin`.
3. Conversion : `convert.py X.dump 150 ps.bin --fin 1700 --objets X.objs --poses poses.bin --fixes fixes.bin --catalogue cat.bin --index index.txt`.
4. `NG_SRC=… NG_ROM=… NG_DATA=… sh build-foret.sh` donne `foret.rom` : ASCII16, 4 Mo, 252 banques utilisées sur 256.

Sources SMS, ROM et données converties sont privées : jamais dans le dépôt.

## Commandes

Flèches, Espace et N pour les deux boutons, P pour la pause. Une manette en port 1 est lue aussi (non essayée).

## Comment c'est branché

| Fichier | Rôle |
|---|---|
| `msx/foret/foret.asm` | démarrage, interruption, attente d'image, liaison avec le moteur |
| `msx/foret/menu.asm` | menu de choix du stage, sous BIOS, avant le jeu |
| `msx/foret/manette.inc` | clavier et manette, au format du port SMS |
| `tools/foret.py` | remplace les accroches du code SMS, écrit les tables, assemble la cartouche |

L'objet est noté à l'appel `$1A53` ; l'image est construite à l'attente `$00BC`. La région est fixée à PAL.

Chaque partie a ses banques : écran, poses, objets fixes, tables. La table `parties` donne leurs numéros ; `charger` les prend quand le jeu rallume l'écran.
Exception : le 8-2 change de décor écran allumé (`combat`). Fin de partie ou fin du jeu : la machine redémarre sur le menu.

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
- 8 captures par parcours : quelques centaines de pixels d'écart au plus, sauf éclair du pouvoir ninja, et eau et lave (voir Limites).
- Vitesse 47 à 50 pas par seconde, 26 (3-1) à 47 images par seconde en moyenne, chargements compris. Aucune pose manquante.
- Enchaînement forcé des 27 parties, puis retour au menu : joué. Partie perdue, retour au menu : joué. 8-2 : regardé, non comparé.

## Limites

- Eau (4-1 à 4-3) et lave (6-1, 6-3, boss 6) : plus de 4 cases animées par colonne. Une partie reste figée ou en retard.
- Boss 6 : son apparition par morceaux n'est pas rendue, il se montre entier. 8-2 : le changement de décor est immédiat, sans fondu par cases.
- Un dessin vu sous plusieurs contenus de tuiles ne garde que le plus fréquent.
- Pas de titre, d'introduction, de scène entre les stages, d'écran « continuer » ni de fin.
- Son : conversion approchée vers le PSG du MSX, le bruit partage la voie 3. Jamais comparé à l'oreille.
- Rien n'est essayé sur une vraie machine.
