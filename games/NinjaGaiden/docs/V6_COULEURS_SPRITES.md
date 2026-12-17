# Ninja Gaiden MSX2 : couleurs de Ryu, profil, maquette complete (v6), base v5

Branche unique : `work/ninja-gaiden`. Base : v5 (SHA-256 6bff9d7954922d9b09a8bf8c3541ea02f50b2338f9a1da3c893438df85a35bda).
Outils : `tools/measure_emu.py` + `tools/msxemu.c` + `tools/harness.py` (emulateur maison), `tools/openmsx_replay.tcl` (openMSX 22.0 en CI),
workflow `.github/workflows/ninja-gaiden-v6-openmsx.yml` (build + rejeu a chaque push sur `games/NinjaGaiden/{msx,tools}/**`).
Aucun essai sur materiel reel.

## Lot v6a : couleurs fixes de Ryu (variante a)
- Build : `NG_SRC=<sources SMS> sh games/NinjaGaiden/build-shim-v6.sh` ; ROM 524288 octets, mapper ASCII8, SHA-256 attendu dans le script
  (60457ec2273a01fcf69f21ea72dba65e37a7a544de38740e0ad70dfd8271e97d). La CI reconstruit la meme ROM avec z88dk 2.5 du depot.
- `tools/mk_stage2_v6.py` derive `stage2.asm` v6 de la v5 : code `ryu_fix` et table `ryu_tab` dans des zones d'octets nuls (E1E3, E2EE, E3E7, fin EBE3),
  sans deplacer d'adresse ; l'etage 2 finit en EBFB (< $EC00, tampons du moteur).
- Principe : en fin de `pal_changed`, pour chaque ligne de la table (couleur SMS de sprite, case MSX, octets R/B et G), `LUTS[indice de sprite]` pointe
  vers la case et la palette MSX de la case recoit la couleur fixe. Les fondus (CRAM differente) gardent le rendu v5.
- Garde : CRAM[12] = $2F, valeur propre a la palette de la foret parmi les 9 palettes de decor releves (stage 0). La garde precedente (CRAM[7] = $1B) etait
  aussi vraie au stage 3 : corrigee.
- Couleurs : peau (255,182,72) case 7, brun-rouge (182,72,72) case 12, bleu clair (182,182,255) case 14, bleu (72,72,255) case 10. Erreur moyenne par pixel
  de Ryu (L1, max 765) : v5 46,8 ; v6 16,1. Environ 92 pixels de decor (0,17 %) teintes dans la scene testee.
- Verifie sous emulateur : foret (stage 0) LUTS[3..6] = 7, 12, 14, 10 avec les octets de palette de la table ; stage 3 et stage 1 : aucune modification.

## Palettes relevees (stages et actes numerotes de 0, 32 couples, chargement force par poke de $DFD0, $DFD1, $DFF4 = 7)
- Palette de sprites : identique pour 31 couples sur 32 (indices 2 a 6 = $3F, $2B, $16, $3A, $35) ; seule la scene sombre du stage 3 acte 1 differe.
  Les couleurs de Ryu sont donc constantes : seule la palette de decor change.
- Palettes de decor distinctes : 9 (stage 0 commune aux 4 actes ; stages 1, 2, 4, 5, 6, 7 : une par stage ; stage 3 : deux).
- Les 32 couples demarrent, font avancer le compteur de ticks et affichent du contenu pendant 700 images (emulateur maison). Seul le stage 0 a la table fixe de Ryu.

## Maquette complete (ROM avec intro, `NG_KEEP_INTRO=1`)
- openMSX (CI, C-BIOS MSX2, PAL) : le jeu complet passe de l'intro (mode 1) aux modes 2, 4/5, 6 puis 7 (jeu, stage 0 acte 2) vers l'image 2150 avec
  seulement des appuis sur Espace, puis tourne sans blocage jusqu'a l'image 4000 (fleche droite maintenue, impulsions sur N). Le compteur de ticks
  s'arrete quelques centaines d'images au debut du mode 7 (attente du debut de manche), puis reprend.
- Le script balaye ensuite les 32 couples stage/acte (200 images chacun) et journalise ticks, etat et somme de controle de la palette.

## Cadence mesuree
| Mesure (parcours marche a droite, PAL) | Images de jeu/s | Images ecran/s |
|---|---|---|
| Emulateur maison, v5 | 33,25 | 6,5 |
| Emulateur maison, v6 | 33,4 | 6,4 |
| openMSX 22.0 (CI), images 800 a 1600 | environ 34 | environ 6,2 |
| openMSX 22.0, parcours complet (mode 7, images 2600 a 4000) | environ 32 | environ 4,8 |

## Profil du temps CPU (v6, 1000 images de marche, % du temps total)
| Zone | % |
|---|---|
| Jeu SMS (code d'origine) | 23,5 |
| Moteur de copie (banque 51) | 25,0 |
| Etage 2 (emulation VDP/E/S, conversion, SAT, palette) | 51,5 |

Etage 2 : conversion des tuiles et noms environ 10,9 % ; chargement de la SAT environ 7,6 % ; emulation des ports VDP environ 9,6 % ;
commandes et attente VDP 5,1 % (etage 2) + 5,3 % (moteur) ; palette environ 9,4 % en moyenne (par rafales, environ 187 000 cycles par changement de CRAM) ;
changements de banque environ 4,0 %. Le jeu SMS ne prend que 23,5 % du temps pour 33 images/s : le surcout est dans le shim et le moteur.

## Defilement : pistes (hypotheses a valider sous openMSX)
- SCREEN 4 (tuiles) ecarte : 70 % des lignes de 8 pixels des tuiles du decor ont plus de 2 couleurs.
- R#18 + anneau de 16 px avec bascule de page (copie de 1/16 d'ecran par pas), pas pairs pour garder HMMM aligne, zone de HUD fixe par interruption de ligne.
- Camera a zone morte ; parallaxe a cadences differentes.
- Penguin Land : frameskip adaptatif (`SMS2MSX_FAST_GAME=auto`) : la simulation tourne a chaque tick, le rendu est saute au plus 3 fois de suite.
  Ici le surcout fixe par tick (environ 30 ms pour 20 ms disponibles en PAL) empeche ce gain.

## Suite
1. Maquette : jouer les 4 actes du stage 0 puis les autres stages ; consigner ce qui s'affiche mal (palettes, sprites, son).
2. Table `ryu_tab` par palette (9 palettes) : demande de deplacer la table dans la banque 51 (la RAM de l'etage 2 est pleine).
3. Prototype de defilement R#18 sous openMSX ; puis SAT et attente VDP seulement si elles bloquent la maquette.
