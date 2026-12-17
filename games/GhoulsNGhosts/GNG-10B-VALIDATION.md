# GNG10B — profil HMMM non uniforme (2026-12-17)

Parent 74c7f078121aab87b6a21853a04a73dd9b736bfe, branche development/gng05-spell16-cram. ROM témoin GNG10A SHA256 58e0182d1cbd2603dd57011e6012efab08c41eff1bed5b19029251a937781d89, candidat SCREEN5 ASCII8 1 MiB SHA256 a30e892dc0cd954ad7b3449cbd7c7de50ceb9c32f83943243126fbb655409e8c. Build complet depuis les mêmes entrées privées que GNG10A; identique au prototype testé. 254 octets différents, tous banque physique ASCII8 67. Aucune Action.

## Contrat et modification

Conserver la garde R18/CE=0 et la publication avant HMMM de GNG10A. Un découpage uniforme impose des durées similaires aux commandes successives, malgré la concurrence variable des uploads CPU et du rendu. Expérimenter une partition statique non uniforme des 192 lignes. Paramètre optionnel GNG_SCROLL_PROFILE (liste d'entiers séparés par des virgules), exige GNG_SCROLL_OVERLAP=1 et GNG_SCROLL_STRIPE valide. Build vérifie somme=192, tailles 8..96 multiples de 8, et l'allocation du worker. Table indexée par SY/DY de départ; le NY du descripteur est renseigné avant soumission et le curseur avance de NY. Pas de changement de l'algorithme de commit ni de la logique SMS. Sans paramètre, worker fixe 48 lignes assemblé et comparé : 83 octets identiques au témoin.

## Sélection expérimentale

15 partitions évaluées avec captures caméra/CE et simulation sur le parcours GNG10A de 800 ticks, deux inversions. Chaque profil a été assemblé dans la banque du worker, puis le candidat sélectionné a été reconstruit par build.py (égalité binaire). Toutes les variantes ont zéro écriture R18 avec CE=1 et 922400 octets de simulation identiques. Les valeurs sont des mesures à EB4F, pas des mesures vidéo ni une garantie physique.

| Partition (ordre) | Erreur moy/max px | Répétitions | Sauts >2 px | Saut max px | Basculements |
|---|---:|---:|---:|---:|---:|
| 48 x4 (GNG10A) | 3.04 / 7 | 282 | 83 | 5 | 53 |
| (16,48) x3 | 2.99 / 9 | 219 | 53 | 4 | 53 |
| (48,16) x3 | 3.13 / 10 | 243 | 68 | 6 | 53 |
| (16,32,48) x2 | 3.16 / 10 | 275 | 63 | 4 | 53 |
| (32,16,48) x2 | 3.51 / 13 | 276 | 71 | 4 | 53 |
| (16,16,64) x2 | 3.18 / 10 | 259 | 95 | 6 | 53 |
| (8,40) x4 | 5.55 / 16 | 345 | 76 | 4 | 51 |
| 32 x6 | 5.11 / 15 | 414 | 113 | 4 | 51 |
| (8,56) x3 | 4.50 / 13 | 383 | 105 | 6 | 51 |
| (24,40) x3 | 5.51 / 17 | 361 | 99 | 4 | 53 |
| (16,32,16,32) x2 | 4.31 / 15 | 316 | 66 | 4 | 51 |
| (16,16,32) x3 | 4.54 / 16 | 289 | 49 | 4 | 51 |
| (16,48,32) x2 | 3.28 / 11 | 281 | 69 | 4 | 53 |
| 16,48,16,32,16,48,16 | 3.04 / 9 | 233 | 57 | 4 | 53 |
| 16,48,16,48,32,32 | 3.64 / 14 | 276 | 68 | 4 | 53 |
| 16,64,16,64,16,16 | 3.22 / 10 | 263 | 94 | 6 | 53 |

Candidat (16,48)x3 : meilleur compromis parmi les profils évalués à nombre de flips conservé, pas optimum global. 774 passages IRQ échantillonnés contre 779; 595 écritures R18, CE=1 zéro. Répétitions -22.3%, sauts >2 -36.1%, max 5->4; erreur caméra maximale 7->9 px, moyenne 3.04->2.99. Le témoin pré-garde GNG09B reste à 50 répétitions, zéro saut >2, mais 494 changements R18 CE=1; ne pas prétendre avoir retrouvé sa fluidité.

## Qualification exécutée (profil sélectionné)

test_r18_guard.py avec GNG09B et test_scroll_profile.py avec GNG10A : PASS, 54/54 pages conformes, 53 flips dont six à gauche, correction RAM/R18 conforme à tous les échantillons, 922400 octets identiques SHA256 c13b9e55fd0008bac6c7cb930f2e58a2de5550beb26ee3f24d571d67bc27c1d4. Six mutations plante, 2304/2304 pixels conformes, quatre origines 1032/1048/1080/1128 avec 640/640 pixels chacune après retrait overlays hors ligne, trace 1000 ticks identique SHA256 78a1125c9d23ea259d529d033043c9e2b40c49c5917f6b40389d08c2a39622e9. verify.py PASS 113 IRQ/2s, 20 VBlanks supplémentaires/18s (identique GNG10A), spells.py PASS six sorts 31/31/61/55/94/181. Aucun test physique, autres scènes et modes non qualifiés.

## Reproduction

Depuis la racine, DevEnv actif, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy, mêmes chemins de ROM source et outils graphiques que GNG10A :
```sh
export GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5
export GNG_SCROLL_PROFILE=16,48,16,48,16,48
python3 games/GhoulsNGhosts/msx2/build.py "$SMS" --arthur "$ARTHUR_ZIP"
D=games/GhoulsNGhosts/msx2/tests
LOG="$EVIDENCE/new" ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$CANDIDATE" -romtype ASCII8 -script "$D/r18_route.tcl"
python3 "$D/test_scroll_profile.py" "$GNG10A" "$EVIDENCE/fixed" "$CANDIDATE" "$EVIDENCE/new"
```
GNG_SPRITE_CONVERTER doit pointer vers le convertisseur propriétaire. Le préfixe fixed provient du même script sur GNG10A. Pour tester les profils, remplacer GNG_SCROLL_PROFILE et ne pas changer les autres paramètres. Les captures accélérées exploratoires n'incluent pas les pages; audits complets seulement pour le candidat.

## Capitalisation et suite

Le découpage est un paramètre du scheduler vidéo, et non une propriété du jeu; la mesure doit considérer à la fois débit de préparation, délais de publication fine, corrections caméra et intégrité des pages. La liste fixe 16/48 est spécifique aux mesures de GNG et ne constitue pas un choix générique pour MSX2. Une qualification indépendante 50/60 Hz, plusieurs tailles et charges, et une sonde matérielle R18/CE restent nécessaires avant promotion runtime dans main. Prochaine piste : découpler le choix de NY de la seule position de bande, sur la base de fenêtres CE mesurées; conserver un repli déterministe et borner le retard, plutôt que multiplier les profils empiriques. GNG11 : masques bordures à comparer sans dégrader le budget SAT.
