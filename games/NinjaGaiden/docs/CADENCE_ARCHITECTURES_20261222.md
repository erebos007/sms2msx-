# Ninja Gaiden MSX2 - comparaison chiffree des architectures de presentation (22/12/2026)

Base de mesure : ROM v19 `e7b20bc13da0935c7116088be422503de8f7d124a60d5f01c84b05f701ea63b1`, ligne 13 (stage 3-1), images 800 a 1200, 22 presentations. La machine de test tourne a 50 Hz (1 image = 19,9 ms : 5 814 echantillons de 1,37 ms pour 400 images). Correction : les textes precedents parlaient de 60 Hz ; au 3-1 l'intervalle median de 15 images correspond a 3,3 presentations par seconde (moyenne 17,7 images = 2,8 par seconde).

## Mesures de depart

- CPU du moteur hors recoloration de palette : 1 574 echantillons sur 5 814 (27 %), soit 98 ms par presentation.
- CPU hors moteur : environ 21,5 ms par tick du jeu (249 ticks sur 400 images).
- Commandes VDP par presentation : 108 (cellules 48,7 ; tuiles de sprite 19,5 ; restauration 21,0 ; dessin des sprites 18,5).
- Temps VDP par presentation : environ 30 ms, calcule avec les debits de Grauw a 50 Hz, ecran allume, sprites actifs, 212 lignes (HMMM 3 552 octets par interruption, LMMM 1 232 octets par interruption).

## Budget pour 25 presentations par seconde

25 par seconde a 50 Hz = 1 presentation toutes les 2 images (40 ms). Si le jeu garde 1 tick par presentation (21,5 ms), il reste environ 18,5 ms de CPU pour le moteur, contre 98 ms. Facteur a gagner : 5,3.

## Comparaison (modele, hypotheses ci-dessous)

| Architecture | Commandes / presentation | CPU moteur (ms) | VDP (ms) | Intervalle moyen (images) | Presentations / s | Facteur restant vs 18,5 ms |
|---|---|---|---|---|---|---|
| v19 actuelle (mesuree) | 108 | 98 | 30 | 17,7 | 2,8 | 5,3 |
| Corrections locales (copies sans effet, constructeur) | 74 | 74 | 24 | 13,3 | 3,8 | 4,0 |
| Sprites materiels V9938 (etats 3, 5, 6 supprimes) | 49 | 47 | 9 | 8,5 | 5,9 | 2,5 |
| Sprites materiels + filtre des copies sans effet | 26 | 25 | 5 | 4,6 | 10,9 | 1,35 |

Modele : intervalle = 17,7 x (CPU moteur / 98), le moteur gardant la meme part de CPU (27 %).

## Hypotheses

- Corrections locales : -16 % (copies sans effet de l'etat 1), -4 % (etat 5), -5 % (constructeur de commandes) du CPU moteur ; commandes sans effet retirees (33 par presentation).
- Sprites materiels : le CPU des etats 3, 5 et 6 disparait ; il reste les cellules (48,7 x 0,7 ms) et l'etat 0 / palette / `ptb` (environ 12 ms par presentation). Le CPU de maintenance des sprites cote jeu (conversion des motifs, table d'attributs, de l'ordre de 1 a 2 ms par image, non mesure) n'est pas compte.
- Filtre des copies sans effet applique aux cellules : -46 % des commandes de cellules, CPU proportionnel.

## Conditions de faisabilite des sprites materiels (non verifiees)

- V9938, mode sprite 2 : 32 sprites, 8 par ligne, 1 couleur par ligne de sprite (3, 7 ou 15 couleurs par ligne en combinant des sprites via le bit CC).
- Le SMS a 64 sprites (8 par ligne) en 4 plans de bits : un sprite SMS a plusieurs couleurs par ligne demande plusieurs sprites materiels. Il faut mesurer le nombre de couleurs distinctes par ligne de sprite et le nombre de sprites a l'ecran avant de decider.
- Le plan de bits du SMS et la table de couleurs par ligne imposent une conversion de motifs a chaque changement d'animation.

## Defilement

Le V9938 n'a qu'un registre d'ajustement horizontal de 16 pas (R#18) : un defilement horizontal fluide demande une copie logicielle d'une fraction de l'ecran a chaque pas (article de Grauw : 50 images par seconde possibles, mais avec un seul sprite logiciel a dessiner en plus). Cette architecture n'a pas ete modelisee ici ; la mesure du 3-1 est presque statique (4 commandes de defilement).
