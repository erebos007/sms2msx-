# Retours et propositions pour le framework SMS2MSX (issus du port Ninja Gaiden)

## 1. Extracteur directement depuis le désassemblage ASM (sans rejeu)
- **Constat :** L'extraction par rejeu émulateur échoue ou se corrompt dès que le joueur meurt ou que le scroll R8 se réinitialise.
- **Bonne pratique généralisable :** Décoder directement les tables de niveau et les flux compressés (LZ/RLE) depuis les sources ASM ou la ROM binaire. Cela produit un pipeline déterministe, vérifiable par manifeste JSON et indépendant de l'émulateur.

## 2. Cache de tuiles 8x8 en VRAM Page 2 + HMMM/LMMM (SCREEN 5)
- **Architecture :** En SCREEN 5 (128 Ko VRAM), stocker le jeu de tuiles (jusqu'à 256 tuiles 8x8 = 8 Ko) en Page 2 (`Y = 512..575`), le HUD en `Y = 0..15` de la Page 0 et la zone de jeu en `Y = 16..191`.
- **Gain :** Les blits fond utilisent `HMMM` (`$D0`) et les sprites bitmap (comme Ryu) utilisent `LMMM` (`$90`, transparence couleur 0 = `TIMP` `0x08`), ce qui évite les limitations des sprites hardware Mode 2 (1 couleur par ligne) pour les héros multicolores SMS.
- **Brique candidate pour `src/backend/msx2/` :** Une primitive générique `sms2msx_s5_upload_tiles_page2` et `sms2msx_s5_blit_tile_hmmm` / `sms2msx_s5_blit_sprite_lmmm`.

## 3. Fusion de palette 32 couleurs SMS -> 16 couleurs V9938
- **Constat :** Les jeux SMS utilisent 16 couleurs fond + 16 couleurs sprites, souvent avec des doublons (`$00` noir, `$3F` blanc, gris `$2A`/`$15`).
- **Stratégie :** Dédupliquer d'abord les couleurs communes, puis remapper les couleurs sprites restantes (en priorité le héros : bleu/rouge/peau de Ryu) dans les slots libérés (ex. doublon noir index 3 de la palette fond du stage 1).
