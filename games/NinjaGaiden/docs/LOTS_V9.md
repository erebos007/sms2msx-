# Lot v9 : CPU de la simulation

Base : v8 (`ccb1edd`, SHA-256 `037ceac5...d217`). Objectif : faire passer plus de ticks de jeu par seconde, sans toucher au contenu simule.

## Contexte mesure (run 17 et 18, parcours marche)
- 35,2 ticks/s, 6,1 presentations/s ; 281 images perdues sur 900.
- Sans aucun rendu (moteur neutralise, essai local), le jeu ne tient que 37,8 ticks/s : le goulot est la simulation (jeu + emulation VDP), pas le rendu.
- CPU de l'etage 2 par routine (part du CPU total) : `sh_try` 6,9 %, `sat_upload` 6,4 %, `msx_names20` 3,2 %, `vdata` 3,0 %, `vset_w` 2,3 %, `msx_outi32` 2,3 %, `vram_load` 2,1 %.

## Changements
1. `msx_sat_upload` ($EB87) : la recopie de la table de sprites ne se fait que si ESTATE = 0. Seul l'etat 0 du moteur lit SATIMG, et l'IRQ qui ramene ESTATE a 0 recopie juste apres. Le compteur de ticks ($DFF9) est incremente a chaque IRQ. Point d'entree de 12 octets en $E2EE.
2. Lecture des noms de `sub_3896` : routine native `msx/v9/nm20.asm` (84 octets, remplissage du ROM SMS en $38C1, sans bascule de banque). Chemin rapide si HL - NTBASE < $600, sinon repli sur `msx_names20` ($E3B5), inchange. IX preserve, V_LATCH remis a 0.
3. `sh_try` ($E013) : saute vers `msx/v9/gen_sh_try.py` (543 octets, remplissage laisse par SAT_Upload en $034A). Une selection de R#14 par page au lieu de 16 ; boucles deroulees ; plus d'appel a `vset_w`. OTIR conserve pour la page 6 (meme cadence d'ecriture VDP qu'avant).

## Verification locale (emulateur maison, pas openMSX)
- Test differentiel sur un interprete Z80 minimal : `nm20` contre `msx_names20` sur 600 cas (250 en chemin rapide, 350 en repli) : tampon de sortie, V_LATCH, SP et IX identiques. `sh_try` contre l'ancien sur 400 cas (143 tuiles traitees, 257 refus) : VRAM finale, R#14, adresse VDP, OB_SRC, CR_OFF, OB_N, banques, drapeaux identiques.
- Parcours marche, 900 images : 623 ticks (v8) -> 716 ticks (v9), soit +14,9 % ; ticks d'une image 397 -> 603. Equivalent 34,6 -> 39,8 ticks/s.
- Ordre de mise en oeuvre mesure : sat conditionnelle +2,4 %, + noms +5,5 points, + `sh_try` +7 points environ.

## Limites
- Verification locale seulement ; la ROM n'a pas encore ete rejouee sous openMSX (run CI a lire).
- 50 ticks/s ne sont pas atteints : il reste environ 33 % de ticks de 2 images ou plus. `vdata`, `vram_load`, `vram_store`, `vset_w`, `msx_outi32` et le distributeur `rst 0` restent les pistes suivantes.
- Ces trois optimisations ne changent pas la cadence de simulation voulue : le saut d'images adaptatif reste a faire.
