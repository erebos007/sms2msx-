# Ninja Gaiden MSX2 - commandes VDP du moteur par etat (22/12/2026)

Suite de `CADENCE_V19_20261222.md`. Sonde : `tools/probe_engine.tcl` (commit 4ec2ae6), point d'arret en `$E9F3` (vdp_cmd), lecture du tampon `CMD` ($F090, 15 octets) et, pour les HMMM ($D0, ARG=0), comparaison ligne par ligne de la source et de la destination en VRAM avant la commande (screen 5, 128 octets par ligne).

ROM : v19, SHA-256 `e7b20bc13da0935c7116088be422503de8f7d124a60d5f01c84b05f701ea63b1`. Ligne 13 (stage 3-1), images 800 a 1200 (400 images, 22 presentations). Detail : `ci-logs/v19/ligne-13.txt`.

## Commandes par etat du moteur

| Etat | Role | Commandes | Par presentation |
|---|---|---|---|
| 1 | copie d'une cellule du terrain (HMMM) | 1 071 | 48,7 |
| 5 | tuile de sprite vers la zone de travail (HMMM) | 428 | 19,5 |
| 6 | restauration du fond sous les sprites (HMMM) | 461 | 21,0 |
| 3 | dessin des sprites (LMMM) | 408 | 18,5 |
| 2 | liste de defilement (HMMM) | 4 | 0,2 |
| Total | | 2 372 | 107,8 |

## Copies sans effet

HMMM dont la destination valait deja la source avant la commande : etat 1 498 sur 1 071 (46 %), etat 5 235 sur 428 (55 %), etat 6 59 sur 461 (13 %). Total 792 sur 1 964 HMMM (40 %), soit un tiers des 2 372 commandes.

Destinations ecrites plusieurs fois dans une meme presentation (meme x, y, largeur, hauteur) : 66, toutes en etat 1 (6 % des cellules).

## Estimation (non mesuree)

Si toutes les copies sans effet pouvaient etre evitees sans cout : environ 0,7 ms de CPU par cellule en etat 1 (A1 + AE + envoi) et environ 0,4 ms par copie en etat 5, soit de l'ordre de 15 a 20 % du CPU du moteur au 3-1. Le cout de detection n'est pas inclus : lire 8 lignes de VRAM en Z80 coute a peu pres autant que la copie.

## A faire

Identifier les cellules et tuiles responsables des copies sans effet (liste par colonne/ligne, tuile, page), et verifier si elles viennent d'animations periodiques (images identiques une presentation sur deux) ou de cellules marquees sales sans changement d'image.
