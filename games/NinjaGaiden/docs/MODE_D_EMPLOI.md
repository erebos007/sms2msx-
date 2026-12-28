# Ninja Gaiden pour MSX2 et MSX2+ : mode d'emploi

Portage du jeu Master System (version européenne). Version 20, à l'essai : contrôlée dans l'émulateur openMSX, pas encore sur une vraie machine.

## Il faut

- un MSX2 ou un MSX2+, avec 128 Ko de mémoire vidéo ; la même ROM reconnaît la machine ;
- 64 Ko de RAM avec memory mapper ;
- une cartouche flash de 512 Ko qui accepte le mapper **Konami SCC** (« konami5 »).

Dans openMSX : `openmsx -machine <machine> -cart <rom> -romtype KonamiSCC`.

Le jeu tourne en 50 Hz, comme la version européenne.

## Au démarrage

Un menu apparaît. « DEBUT » joue tout le jeu avec l'introduction ; un stage choisi enchaîne ensuite sur la suite.

| Touche | Effet |
|---|---|
| Flèches | choisir |
| Espace | jouer |
| I | invincible, oui ou non |
| S | son par la SCC ou par le PSG, si une SCC est présente |

## En jeu

| Action | Clavier | Manette, port 1 |
|---|---|---|
| Se déplacer | flèches | directions |
| Sabre | Espace | bouton 1 |
| Sauter | N | bouton 2 |
| Pouvoir ninja | M, ou Espace et N ensemble | les deux boutons ensemble |
| Pause | P | |
| Revenir au menu | Échap | |

## Différences avec la Master System

- MSX2 : l'image fait 240 pixels de large au lieu de 248, et les feuilles de la forêt sont fixes.
- Quand l'écran est chargé, le jeu garde sa vitesse et montre moins d'images.
- L'eau et la lave coulent deux fois moins vite.
- 6 BOSS : il apparaît d'un coup. 8-2 : le décor change d'un coup, sans se dissoudre.
