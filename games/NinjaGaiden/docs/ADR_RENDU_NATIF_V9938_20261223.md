# ADR - rendu natif V9958 (MSX2+, SCREEN 5) sans emulation du VDP SMS (23/12/2026)

## Decisions du porteur

1. La couche qui emule le VDP de la SMS (shim `RST $00`, moteur de presentation, stock de tuiles) est abandonnee. Seules comptent la logique comportementale des sprites et la cadence des objets, reprises a 100 % ; la couche graphique est reecrite pour le VDP.
2. (23/12, 09:19) Cible : MSX2+ (V9958), SCREEN 5. Cela remplace la piste SCREEN 4 sur MSX2 : le fond garde ses pixels 4 bits exacts et le defilement horizontal passe par les registres R#25, R#26 et R#27.

## Pourquoi SCREEN 5 sur V9958

- Le V9958 ajoute le defilement horizontal materiel (R#26 : pas de 8 pixels, R#27 : 0 a 7 pixels, R#25 : bit SP2 pour une ou deux pages, bit MSK pour masquer les 8 pixels de gauche). Le bord droit change a chaque pas de 8 pixels ; le masque le cache et reduit l'ecran a 248 pixels, comme la colonne masquee de la SMS.
- La table de noms SMS est un anneau de 32 colonnes : une page SCREEN 5 de 256 pixels joue le meme role. A chaque franchissement de 8 pixels, seule la colonne qui entre est dessinee (24 cellules de 8x8 par HMMM depuis le stock de tuiles, soit environ 8 ms de CPU au rythme mesure du moteur actuel de 0,32 ms par commande, a ameliorer par une routine dediee).
- Sprites de mode 2 identiques au V9938 : 32 sprites, 8 par ligne, 1 couleur par ligne, mode OR.
- Le defilement vertical reste R#23.

## Contraintes

- Palette de 16 entrees (3 bits par composante) partagee par le fond et les sprites ; l'indice 0 des sprites est transparent. L'analyse `analyse_assets.py` chiffre l'ajustement de la palette SMS (32 entrees) a 16.
- Sprites : 41 a 65 couches par scene si l'on conserve une couche par couleur, jusqu'a 18 par ligne : les sprites doivent etre fusionnes ou redessines (mesure du 22/12, `ci-logs/assets-last.txt`).
- MSX2 sans V9958 : hors cible. Un profil de repli SCREEN 4 reste possible plus tard.
- Le processeur reste un Z80 a 3,58 MHz ; la cadence de 50 ou 60 Hz depend de la machine.

## Architecture cible

1. Logique du jeu : code Z80 SMS inchange. Son contrat avec l'ecran passe par 41 routines (audit `ci-logs/audit-vdp-last.txt`) dont les plus importantes sont `SAT_Upload`, `VRAM_NameTable_Update`, le chargeur de tuiles `sub_0648`, `VRAM_Copy`, `VRAM_CopyDI`, `Gfx_DecodeOp`, `Palette_Upload` et les ecritures de registres.
2. Backend Z80 : tuiles en VRAM sous forme de stock 4 bits (conversion des tuiles planaires SMS en demi-octets), anneau de 32 colonnes en page 0 avec R#26/R#27, table d'attributs des sprites et table de couleurs par ligne, palette ecrite en VBlank.
3. Convertisseur hote : ajustement de la palette par stage, sprites fusionnes en masques 16x16, rapports d'erreur.

## Budget CPU du jeu seul (ROM v19)

Zones `jeu_0000_7fff` + `jeu_8000_bfff` + `v9_nm20` : environ 7,3 ms par tick au 1-2 et 10,5 ms au 3-1 (hors `sh_try` et hors moteur). Estimation a verifier : ces zones contiennent encore les appels aux crochets de l'emulation.

## Etapes

1. Preuve du defilement R#26/R#27 en SCREEN 5 sous openMSX (machine MSX2+).
2. Ajustement de palette par stage (rapport `assets-last.txt`).
3. Lecture des routines VDP du code SMS pour definir leur remplacement (necessite les sources privees).
4. Prototype du 3-1 : fond en anneau, sprites natifs, mesure en trois scenarios.
