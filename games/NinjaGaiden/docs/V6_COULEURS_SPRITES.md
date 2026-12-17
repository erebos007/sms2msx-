# Ninja Gaiden MSX2 : couleurs de Ryu et sprites materiels (v6), base v5

Branche unique : `work/ninja-gaiden`. Base : v5 reconstruite (SHA-256 6bff9d7954922d9b09a8bf8c3541ea02f50b2338f9a1da3c893438df85a35bda).
Mesures faites avec `tools/measure_emu.py` (emulateur msxemu compile depuis `msxemu.c`, mapper ASCII8, PAL 50 Hz).

## Jalon 0 : mesure de reference (24 s apres 500 images de boot, marche a droite)
| Mesure | v5 | v5 sans Ryu dans le moteur |
|---|---|---|
| Images de jeu par seconde | 33,25 | 33,4 |
| Images ecran par seconde | 6,5 | 7,3 |
| Part du moteur de commandes VDP | 14,7 % | 20,2 % |

Ryu coute au plus 0,8 image ecran par seconde (environ 12 %) et rien sur la cadence du jeu : les sprites materiels de Ryu ne peuvent pas, seuls, changer l'ordre de grandeur. Le poste principal est ailleurs (redessin du decor au defilement, a profiler).

## Jalon 1 : Ryu cote SMS (stage 1, foret)
- Ryu = emplacements SAT 0 a 7 (8 sprites 8x8, 2 colonnes x 4 lignes), tuiles de sprite 0 a 7, R1 SMS = $E0 (8x8).
- Les motifs de ces tuiles sont reecrits par le jeu a chaque pose ; indices de pixels : 1 a 6 (courants), jusqu'a 15 (rares).
- Autres sprites (emplacements 8-15, 48-63, tuiles 165-179) : chemin actuel (copies HMMM).

## Couleurs de Ryu
- La v5 associe chaque couleur de la palette de sprites SMS (CRAM 16-31) a l'entree la plus proche des 16 entrees de la palette MSX2 (table LUTS, `pal_changed`). Le gris de Ryu vient d'egalites de distance resolues en faveur de la premiere entree (peau $2B : gris, orange dore et jaune clair a egalite).
- Decision du porteur : couleurs de Ryu constantes d'un niveau a l'autre ; peau jaune-orange (255,182,72) ; au besoin, couleurs du decor retirees simulees par pixels disperses.
- Couleurs fixes : noir (0,0,0), blanc (255,255,255), peau (255,182,72), brun-rouge (182,72,72), bleu clair (182,182,255), bleu (72,72,255). Erreur moyenne par pixel de Ryu (L1, max 765) : v5 46,8 ; couleurs fixes 16,1.
- Contrainte : 3 entrees de palette a reserver dans la foret (noir, blanc et peau existent deja). Entrees candidates (usage decor tres faible : 5 a 22 pixels sur 106 tuiles de decor vues) : 10 a 14. Une entree reaffectee teinte les pixels de decor qui l'utilisent.
- Variantes etudiees : (a) table statique par niveau (cout d'execution nul) ; (b) etage de remappage du decor a l'import des tuiles (exact, surcout estime a quelques pour cent sur la conversion de tuiles, non mesure ; une page RAM de 256 octets a trouver) ; (c) brun-rouge remplace par le brun existant (2 entrees a reserver au lieu de 3).

## Arbre de decision
1. Couleurs fixes de Ryu (variante a, b ou c) : validation visuelle sous emulateur sur les 17 palettes observees (fondus compris).
2. Profilage du redessin du decor : cible du gain d'images ecran.
3. Sprites materiels de Ryu : seulement si le profilage montre un gain restant ; plans (tuile x couleur) alloues dynamiquement, 32 plans maximum, repli HMMM au-dela.
