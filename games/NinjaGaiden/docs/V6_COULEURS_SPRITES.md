# Ninja Gaiden MSX2 : couleurs de Ryu, profil et sprites materiels (v6), base v5

Branche unique : `work/ninja-gaiden`. Base : v5 (SHA-256 6bff9d7954922d9b09a8bf8c3541ea02f50b2338f9a1da3c893438df85a35bda).
Outils : `tools/measure_emu.py` + `tools/msxemu.c` + `tools/harness.py` (voir l'en-tete de `measure_emu.py`).
Scenario de mesure : 500 images de boot, puis fleche droite maintenue, emulateur msxemu (ASCII8, PAL 50 Hz). Aucun essai sur materiel reel.

## Lot v6a : couleurs fixes de Ryu (variante a)
- Build : `NG_SRC=<sources SMS> sh games/NinjaGaiden/build-shim-v6.sh` ; ROM 524288 octets, SHA-256 627c6305992a351653550ee5c8479e6f94619951892699e92219272eda0dc8d6, mapper ASCII8.
- `tools/mk_stage2_v6.py` derive `stage2.asm` v6 de la v5 : le code (`ryu_fix`) et la table (`ryu_tab`) occupent des zones d'octets nuls (E1E3, E2EE, E3E7, fin EBE3) ; aucune adresse existante ne change ; l'etage 2 finit en EBFB (< $EC00, tampons du moteur).
- Principe : en fin de `pal_changed`, pour chaque ligne de la table (couleur SMS de sprite, case MSX, octets R/B et G), `LUTS[indice de sprite]` pointe vers la case et la palette MSX de la case recoit la couleur fixe. Condition : CRAM[7] = $1B (palette de la foret a pleine intensite) ; sinon rendu v5 (fondus, autres palettes).
- Couleurs : peau (255,182,72) en case 7 (deja presente), brun-rouge (182,72,72) en case 12, bleu clair (182,182,255) en case 14, bleu (72,72,255) en case 10. Erreur moyenne par pixel de Ryu (L1, max 765) : v5 46,8 ; v6 16,1.
- Mesure (24 s) : v5 33,25 images de jeu/s, 6,5 images ecran/s ; v6 33,4 et 6,4 ; commandes VDP 14,7 % dans les deux cas. Le code ajoute environ 0,005 % de temps CPU.
- Effets de bord vus sur une image : environ 92 pixels de decor (0,17 %) teintes (cases 10, 12, 14) ; d'autres sprites qui utilisent le bleu clair du jeu passent du gris au bleu clair.
- Limites : seule la palette de la foret est couverte ; les autres actes sont a ajouter dans `ryu_tab`.

## Profil du temps CPU (v6, 1000 images de marche, % du temps total)
| Zone | % |
|---|---|
| Jeu SMS (code d'origine) | 23,5 |
| Moteur de copie (banque 51) | 25,0 |
| Etage 2 (emulation VDP/E/S, conversion, SAT, palette) | 51,5 |

Etage 2, regroupement des routines principales (cumul des routines listees, % du temps total) :
- Conversion des tuiles et noms : sh_row 6,5 ; nm_row 2,7 ; autres routines associees (sh_try, calc_off, mark_tdirty, ptb/ptc) : environ 1,7.
- Chargement de la SAT : su_r2 2,6 ; su_fwd 2,0 ; su_r1 1,3 ; ob_sl 1,1 ; ob_fast 0,3.
- Emulation des ports VDP : vset_w 2,2 ; vram_load 2,1 ; vdata 1,6 ; vs_a 0,9 ; shim_rst0 1,0 ; vram_store 0,4 ; rx 0,7 ; do_in_stat 0,7.
- Commandes et attente VDP : vdp_cmd 3,1 ; vdp_busy 2,0 ; dans le moteur, eng_vdp_status 5,3.
- Palette (nearest + LUT + recoloriage + CRAM) : pl_i/pd1/pd2/pl_n/pl_dist 3,8 ; l2c_l 1,8 ; vd_cram 1,7 ; sr_c/sr_l 2,1 (total environ 9,4). Les palettes ne changent que par rafales (18 images sur 600, tous les 5 images pendant des fondus/eclairs), donc ce cout est concentre dans ces moments.
- Changement de banque (L_EA0C, L_EA2F, msx_bank_a, L_EBDD, msx_wfc) : environ 4,0.

Le jeu SMS lui-meme n'utilise que 23,5 % du temps pour 33 images/s : l'essentiel du budget est dans le shim et le moteur, pas dans la logique du jeu.

## Pistes (hypotheses a mesurer, non implementees)
1. Palette : ne pas relancer toute la chaine (nearest + LUT2 + recoloriage) a chaque etape d'un fondu.
2. SAT : eviter le recopiage complet quand la SAT SMS n'a pas change.
3. Changement de banque : regrouper les appels au moteur.
4. Sprites materiels de Ryu : au plus 0,8 image ecran/s (environ 12 %) d'apres l'exclusion de Ryu du moteur ; a faire apres les points 1 a 3.
