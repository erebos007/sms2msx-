# ADR - rendu natif V9938 sans emulation du VDP SMS (23/12/2026)

## Decision du porteur

La couche qui emule le VDP de la SMS (shim `RST $00`, moteur de presentation par copies VDP, stock de tuiles en bitmap) est abandonnee. Seules comptent la logique comportementale des sprites et la cadence des objets, reprises a 100 % ; la couche graphique est reecrite pour les specificites du V9938. La fidelite visuelle n'est pas un objectif.

## Donnees de depart (ROM v19, lignes 13, 8, 24, 20, 6, 31, images 1000 et 1100, `ci-logs/assets-last.txt`)

| Stage | Rangees de 8 px a 2 couleurs ou moins (fond) | Cellules exactes en SCREEN 4 | Couleurs RGB distinctes (fond + sprites) | Sprites SMS visibles | Sprites V9938 si une couche par couleur | Maximum par ligne |
|---|---|---|---|---|---|---|
| 3-1 | 57 % | 10 % | 19 | 10 a 16 | 41 a 50 | 9 a 10 |
| 5-0 | 70 % | 61 % | 15 a 16 | 8 | 24 a 29 | 6 a 9 |
| 6-0 | 66 % | 44 % | 15 | 16 | 64 a 65 | 18 |
| 1-2 | 78 % | 65 a 67 % | 18 | 8 | 29 | 9 |
| 2-0 | 76 % | 67 % | 18 | 16 | 63 a 64 | 9 |

Lecture : le mode SCREEN 4 n'offre que 2 couleurs par rangee de 8 pixels et une palette de 16 entrees ; le mode 2 des sprites donne 1 couleur par ligne de sprite, 8 sprites par ligne, 32 sprites. Reproduire les assets SMS tels quels depasse ces limites (couleurs, nombre de sprites, sprites par ligne). Les assets doivent donc etre redessines ou quantifies par un outil de conversion, avec une mesure d'erreur par stage.

## Budget CPU du jeu seul (ROM v19, echantillons PC de 1,37 ms)

Zones `jeu_0000_7fff` + `jeu_8000_bfff` + `v9_nm20`, divisees par les ticks mesures : 1-2 environ 7,3 ms par tick, 3-1 environ 10,5 ms par tick (hors `sh_try`, hors etage 2, hors moteur). A 50 ticks par seconde (20 ms), cela laisse environ 9,5 a 12,7 ms par image pour le nouveau backend. Estimation a verifier : ces zones contiennent encore les appels aux crochets de l'emulation.

## Architecture cible

1. Logique du jeu : code Z80 SMS inchange (objets, etats, collisions, cadence). Son contrat avec l'ecran passe par des routines nommees plutot que par des E/S : `SAT_Upload`, `VRAM_NameTable_Update`, chargeurs de tuiles (`sub_0648` et boucles de copie), `Palette_Upload`, ecriture des registres de defilement. Le lot d'audit `audit_vdp_io.py` les inventorie.
2. Backend V9938 en Z80 : SCREEN 4 (tables de motifs et de couleurs, table de noms 32x24), sprites mode 2 (table d'attributs, table de couleurs par ligne, masques 16x16), defilement horizontal par R#18 (8 pixels) avec reecriture de la table de noms depuis un plan visuel en RAM tous les 8 pixels, deux tables de noms alternees par R#2, palette 16 entrees ecrite en VBlank.
3. Convertisseur hote : tuiles SMS vers motifs et couleurs SCREEN 4 (meilleure paire de couleurs par rangee), objets SMS vers sprites 16x16 en couches, avec rapports d'erreur.
4. Plus de VDP commands (HMMM, LMMM) : SCREEN 4 n'en dispose pas.

## Risques non mesures

- Temps CPU de la reecriture de la table de noms (768 octets) et de la conversion de la SAT sur un Z80 a 3,58 MHz.
- Sprites : 32 au maximum et 8 par ligne ; 6-0 et 2-0 demandent environ 64 couches si l'on conserve les couleurs de chaque sprite SMS, donc des sprites redessines ou fusionnes.
- Palette : 15 a 19 couleurs distinctes pour 16 entrees.
- Cadence : l'ecart entre 60 Hz (SMS NTSC) et 50 Hz (profil PAL) change la vitesse reelle des objets si les ticks restent un par image.
