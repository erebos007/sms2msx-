# Ninja Gaiden MSX2 : lots v7 et v8

Redige le 17 decembre 2026. Profil commun : MSX2, SCREEN 5, mapper ASCII8, 524 288 octets, PAL, test sous openMSX 22.0 (C-BIOS MSX2).
Commande de build : `NG_SRC=<sources SMS> NG_Z80ASM=<z88dk-z80asm> sh games/NinjaGaiden/build-shim-v8.sh` (v7 : `build-shim-v7.sh`).

## Lot v7 : couleurs fixes de Ryu par stage

- Commit `82b2fa68bccce376d0fab099f1520f83c58614c0`. ROM directe : SHA-256 `e15d6dd966826833172f3f12a3d811e030de687051afec3be7e96365f1869d73` (reproduit par la CI, runs 10 a 16).
- Contenu : `msx/v7/ryu_apply.asm` (191 octets en banque 51), `tools/apply_ryu_stage_table.py`, `build-shim-v7.sh`.
- Valide : construction reproductible en CI ; rendu des stages verifie dans l'emulateur local avec stages charges de force. Non valide : parcours complet joue sans injection, materiel reel. Pendant un fondu, la garde sur les 4 premiers octets de palette echoue et Ryu reprend brievement une couleur proche de la v5.

## Mesures de cadence (runs 11 a 16, parcours marche et sauts, openMSX PAL)

- 34,2 ticks de jeu/s, 5,9 presentations/s ; un tick dure 1,46 image video en moyenne (1 image : 64 %, 2 images : 29 %). Cible : duree de parcours identique au SMS ; la region de la ROM SMS (50 ou 60 ticks/s) reste a relever.
- CPU : moteur 38,8 % (calcul 23,7 %, attente VDP au plus 12,4 %), etage 2 (emulation VDP, conversions) 37,3 %, code du jeu 23,9 %.
- Aucune bascule de page ni ecriture de palette hors retour de balayage dans le parcours marche et sauts. L'intro en compte 7 et 224.
- Deux coupures d'affichage (images 1079 a 1101 et 1569 a 1589) de 23 et 21 images = deux ticks longs. Cause : la routine SMS sub_14E2 ($14E2) recopie 704 entrees de $C400 vers la table de noms $3880 par 1 408 OUT ($BE),A emules, environ 1 000 cycles chacun.
- Outils : `tools/openmsx_replay.tcl`, `tools/probe_engine.tcl` (etats du moteur, duree des ticks, PC par zone, appelants du RST 0, images ecran eteint), `tools/analyze_frames.py`.

## Lot v8 : recopie native de la table de noms

- Commit `ccb1edd8f24c85a49a10308edb2d7473a8df75f8`. ROM attendue : SHA-256 `037ceac54ab3485a764ca9f601e02be21c05f813dbe5ae5b1bb74079b3c9d217` (obtenue en local par les deux outils appliques a la v5 ; reconstruction par la CI en attente).
- Contenu : `msx/v8/nt_blit.asm` (243 octets en banque 51, $A840), passerelle de 19 octets en $E3E7, boucle SMS $14F3-$1504 remplacee par CALL + JR, `tools/apply_nt_blit.py`, `build-shim-v8.sh`.
- Principe : les entrees identiques a la table NAMES emulee sont sautees ; les autres passent par vdata comme avant ; repli octet par octet si les conditions ne sont pas remplies.
- Valide (emulateur local, parcours marche) : coupures de 23 et 21 images ramenees a 10 et 8 ; table de noms et compteurs d'usage des tuiles identiques a ceux de la v7 aux deux fins de coupure ; 43 entrees sur 704 modifiees. Non valide : openMSX, parcours complet, chemin de repli, materiel reel.
- Limites : il reste 8 a 10 images d'ecran eteint par coupure (ecritures de motifs de tuiles par OUT/OUTI) ; le chemin de repli n'est pas exerce par le parcours.

## Suite prevue

1. Lire le rapport CI de la v8 (SHA-256, images d'ecran eteint, duree des ticks longs).
2. Traiter les autres ecritures VRAM de la coupure (appelants $06B0, OUTI).
3. Ordonnanceur par rattrapage avec saut d'images : le temps de simulation prime sur les images presentees.
4. Analyseur de captures : ne pas classer les images presque uniformes ou ecran eteint comme dechirees.
