# ADR - rendu natif V9958 (MSX2+, SCREEN 5) sans emulation du VDP SMS (23/12/2026)

## Decisions du porteur

1. La couche qui emule le VDP de la SMS (shim `RST $00`, moteur de presentation, stock de tuiles) est abandonnee. La logique comportementale des sprites et la cadence des objets sont reprises a 100 % ; la couche graphique est reecrite pour le VDP.
2. (09:19) Cible : MSX2+ (V9958), SCREEN 5.
3. (09:46) La fidelite graphique, sprites compris, est un objectif dans la limite du V9958 ; le but de la cible MSX2+ est un beau rendu et une animation a 50 images par seconde. (Correction d'une lecture erronee du 08:03 selon laquelle la fidelite des sprites ne comptait pas.)

## Pourquoi SCREEN 5 sur V9958

- Defilement horizontal materiel (R#26 : pas de 8 pixels, R#27 : 0 a 7 pixels, R#25 : SP2 et MSK) ; le masque cache le bord droit et reduit l'ecran a 248 pixels, comme la colonne masquee de la SMS. Une page de 256 pixels joue le role de l'anneau de 32 colonnes de la SMS : seule la colonne qui entre est dessinee a chaque pas de 8 pixels.
- Fond : pixels 4 bits exacts. Palette unifiee de 16 entrees : l'ajustement des palettes SMS (fond + sprites, 32 entrees) modifie 0 a 0,83 % des pixels (`ci-logs/assets-last.txt`).
- Defilement vertical : R#23.

## Sprites : decomposition en plans de bits

Mode 2 : 32 sprites, 8 par ligne, 64 motifs de 16x16 (256 de 8x8), une couleur par ligne et par sprite ; un sprite avec CC=1 se combine en OR avec le sprite de plus bas numero qui a CC=0, et n'est affiche que sur les lignes ou un tel sprite existe.
Pour reproduire des sprites SMS de 15 couleurs : l'indice de palette v d'un pixel est la somme de plans de bits ; le plan k est un sprite de couleur 2^k, CC=1 sauf le plan de plus bas numero (CC=0). L'OR des plans qui couvrent le pixel redonne v. Le nombre de plans d'un objet est la longueur en bits de son plus grand indice ; les couleurs de sprites les plus frequentes recoivent les indices les plus bas. Les couleurs de ligne sont constantes par plan : seuls les motifs et la table d'attributs changent d'une image a l'autre.

Mesure (ROM v19, sprites SMS de 8x8, chacun traite comme un objet a part) :

| Stage | Sprites SMS visibles | Couleurs de sprites | Plans au total (limite 32) | Plans maximum sur une ligne (limite 8) |
|---|---|---|---|---|
| 3-1 | 10 a 16 | 6 | 30 a 44 | 6 a 9 |
| 5-0 | 8 | 3 a 6 | 16 a 22 | 4 a 6 |
| 6-0 | 16 | 6 | 46 a 47 | 12 |
| 1-2 | 8 | 6 | 22 a 24 | 6 a 9 |
| 2-0 | 16 | 6 | 47 | 8 |

Fusionner les sprites SMS adjacents d'un meme objet en blocs de 16x16 reduit ces chiffres ; la structure des objets vient des tables de composition du jeu, a lire dans les sources. Les lignes surchargees demandent une politique de rotation (scintillement) ou de reduction du nombre de plans pour les objets lointains.

## Architecture cible

1. Logique du jeu : code Z80 SMS inchange ; son contrat avec l'ecran passe par 41 routines (`ci-logs/audit-vdp-last.txt`) dont `SAT_Upload`, `VRAM_NameTable_Update`, `sub_0648`, `VRAM_Copy`, `VRAM_CopyDI`, `Gfx_DecodeOp`, `Palette_Upload`.
2. Backend Z80 : stock de tuiles 4 bits, anneau de 32 colonnes avec R#26/R#27, sprites 16x16 en plans de bits avec cache de motifs (64 emplacements), palette ecrite en VBlank.
3. Convertisseur hote : palette par stage, indices de sprites ordonnes par frequence, blocs 16x16 par objet.

## Budget CPU du jeu seul (ROM v19)

Environ 7,3 ms par tick au 1-2 et 10,5 ms au 3-1 (zones du jeu, hors `sh_try` et hors moteur ; estimation a verifier, ces zones contiennent encore les appels aux crochets). Une image de 50 Hz dure 20 ms.

## Etapes

1. Preuve du defilement R#26/R#27 en SCREEN 5 sous openMSX (machine MSX2+) et du comportement CC des plans de bits.
2. Lecture des routines VDP et des tables de composition des sprites dans les sources privees.
3. Convertisseur et prototype du 3-1 : fond en anneau, sprites en plans de bits, mesure en trois scenarios a 50 Hz.
