# Etude d'architecture - mesures de reference de la v19 en trois scenarios (22/12/2026)

ROM v19 `e7b20bc13da0935c7116088be422503de8f7d124a60d5f01c84b05f701ea63b1`, run `scenarios` n.1 (commit 1afd261), images 800 a 1100, openMSX 22.0 / C-BIOS MSX2 64K, emulateur a 50 Hz.
Scenarios (`tools/scenario_input.tcl`, entrees a partir de l'image 650) : arret = aucune entree ; marche = fleche droite maintenue ; combat = fleche droite + Espace toutes les 30 images + N toutes les 45 images.
Ligne 31 (7-3) : en marche et en combat le personnage atteint la fin du stage (DFD0 passe a 8, mode 10, RESULTAT=ECHEC) : ces deux mesures ne sont pas representatives et sont exclues des moyennes.

## Resultats

| Ligne | Scenario | Ticks/image | Presentations/s (50 / intervalle moyen) | VDP (% du temps) | Echantillons recolorage | Echantillons attente VDP + statut |
|---|---|---|---|---|---|---|
| 13 (3-1) | arret | 0,624 | 2,8 | 9,9 | 333 | 169 |
| 13 (3-1) | marche | 0,680 | 2,9 | 26,2 | 335 | 712 |
| 13 (3-1) | combat | 0,624 | 4,0 | 17,6 | 964 | 483 |
| 8 (2-0) | arret | 0,767 | 5,4 | 12,0 | 335 | 251 |
| 8 (2-0) | marche | 0,745 | 4,7 | 18,5 | 334 | 347 |
| 8 (2-0) | combat | 0,672 | 4,4 | 20,1 | 665 | 481 |
| 24 (6-0) | arret | 0,680 | 4,4 | 11,3 | 331 | 210 |
| 24 (6-0) | marche | 0,728 | 4,1 | 16,7 | 335 | 697 |
| 24 (6-0) | combat | 0,614 | 5,4 | 12,2 | 1 001 | 278 |
| 31 (7-3) | arret | 0,759 | 7,9 | 10,9 | 340 | 267 |

Moyennes sur les lignes 13, 8 et 24 : arret 0,690 tick/image et 4,2 presentations/s ; marche 0,718 et 3,9 ; combat 0,637 et 4,6.

## Constats

- Aucun scenario ne depasse 8 presentations/s ; les 25 presentations/s visees sont a un facteur 5 a 9 des mesures.
- Le defilement (marche) ajoute des copies de plein ecran : au 3-1, 10 HMMM de 242x176 px et 9 de 14x176 px en 300 images, VDP de 9,9 a 26,2 % du temps, et jusqu'a 712 echantillons d'attente du VDP (12 % du CPU). Le defilement par registres du V9938 supprimerait ces copies.
- Le recolorage de palette (`moteur_remap`) coute 333 a 340 echantillons par evenement (environ 0,46 s). En combat, il se declenche 2 a 3 fois dans la fenetre : 964 (3-1), 665 (2-0) et 1 001 (6-0) echantillons, soit 11 a 17 % du CPU, sans compter `pal_nearest` (93 a 114).
- Les conversions de motifs ne sont plus identiques a la precedente en marche et en combat (1,8 a 6,2 % contre 17 a 32 % a l'arret) : le filtre des conversions identiques ne rapporterait presque rien hors du cas a l'arret.
- Les copies sans effet restent elevees dans tous les scenarios : etat 5 (tuiles de sprites) 235 a 613 sur 428 a 688 a l'arret, 242 a 296 en combat ; etat 1 (cellules) 281 a 552.

## Correction sur la coherence du terrain

Le compte « obsoletes_non_marquees » (143, 167, 115 au 3-1 a l'arret) inclut les rangees 24 a 27 de la table de noms, hors de l'ecran de 192 lignes (128 cellules ; les exemples des lignes 8 et 24 sont tous dans la rangee 24). La part visible n'est donc pas etablie par ce compte. Cas visibles confirmes au 3-1 : le bloc (12..15, 2..4) et la rangee 19 (cellules 18..29). La sonde doit etre restreinte aux rangees 0 a 23 avant de chiffrer l'impact graphique.
