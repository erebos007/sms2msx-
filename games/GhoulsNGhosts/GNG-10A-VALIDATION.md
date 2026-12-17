# GNG10A — publication R18 lorsque CE=0 (2026-12-17)

Parent b0681d93cfcdb7894930d73d136477f143137201. Témoin GNG09B SHA256 b939a0bc6f354842e0084856538fac89cb5d8986b6d1723791e09499e4810096. Candidat SCREEN5 ASCII8 1 MiB SHA256 58e0182d1cbd2603dd57011e6012efab08c41eff1bed5b19029251a937781d89. SMS v1.2 SHA256 19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb. Mêmes entrées graphiques privées et convertisseur, GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5. Rebuild final identique. ROM diff: 219 octets banque ASCII8 63 et 22 banque 67, aucune autre banque modifiée. Aucune Action.

## Observation et correctif

Voir GNG-10-SCROLL-R18-RESEARCH.md et main/docs/FRAMEWORK_SCROLLING.md. Au point adjust_ok (FF05 témoin), lire S2.CE via le debugger openMSX et R18 avant l'écriture. Sur 800 ticks zone0, deux périodes de marche gauche (200–259, 600–649), 774 écritures instrumentées dont 511 CE=1, dont 494 modifient effectivement le registre. Il s'agit d'une violation de la précaution matérielle, pas d'une corruption observée sur l'émulateur. Ajustement : call ce_status / ret nz à l'entrée d'adjust; conserver la correction publiée quand CE=1. Les chemins de soumission de tranche HMMM et de cache publient avant la commande. Pas d'attente CE ajoutée dans adjust. Les symboles sont repris de la map. Worker RAM FC00–FFDF 992/992 octets (avant 988), adjust_ok FF09. CE lu/restauration S0, transaction sous propriétaire VDP existant. Les autres écritures de R18 hors de ce worker (modes legacy, menus, initialisation) ne sont pas couvertes par ce test.

## Mesures comparatives

Route instrumentée identique, états C049+C300..C77F, 922400 octets identiques pour tous les profils ci-dessous (SHA256 c13b9e55fd0008bac6c7cb930f2e58a2de5550beb26ee3f24d571d67bc27c1d4). Origine publiée = origine de page + R18 signé. Échantillonnage à EB4F (passages IRQ instrumentés); les répétitions/sauts ne constituent pas une mesure vidéo brute.

| Profil | Écritures CE=1 | IRQ échant. | Flips (gauche) | Erreur caméra moy/max px | Répétitions | Sauts >2 px | Saut max px |
|---|---:|---:|---:|---:|---:|---:|---:|
| GNG09B 48 | 511 | 774 | 53 (6) | 2.63 / 6 | 50 | 0 | 2 |
| GNG10A 48 | 0 | 779 | 53 (6) | 3.04 / 7 | 282 | 83 | 5 |
| GNG10A 16 | 0 | 780 | 51 (5) | 5.10 / 16 | 213 | 0 | 2 |
| GNG10A 24 expérimental | 0 | 786 | 38 (1) | 46.66 / 97 | 508 | 49 | 4 |
| GNG10A 32 | 0 | 776 | 51 (5) | 5.11 / 15 | 415 | 114 | 4 |
| GNG10A 64 | 0 | 774 | 53 (6) | 3.37 / 8 | 362 | 152 | 6 |

Choix provisoire : 48 conserve le mieux le suivi caméra parmi les profils sûrs échantillonnés; ce choix dégrade la régularité des déplacements. 16 est une variante intéressante pour le prochain A/B, mais les audits complets de pages/plantes et sorts n'ont été faits que sur 48. 24 autorisé temporairement dans les deux assertions de build puis retiré : retard excessif; cause non isolée. Aucun profil déclaré optimal. SHA256 des variantes locales : 16 72c2a4e86b7db3edfa82011bac0d72931b643061eeae0f6ce876292ba850218c; 24 80565bb8508da0a4e19a42763bc3ff3e8a54f30c74e0007b30f53cdf26aa5662; 32 a5f79a0a8660d2177529e6e7777beeddd9bd8103e1e20d9cea39ea1542bc26c6; 64 e716509fb9f0e4a3a7f381e32677b7f26056447a9235c1b56c6c93b641e7019d.

## Non-régression exécutée, profil 48

- test_r18_guard.py PASS: 529 écritures, aucune CE=1, aucune divergence R18 vs E777 aux échantillons, 54/54 pages conformes (54/54 témoin), dont 53 basculements, six vers gauche. check_bitmap.check_capture retire overlays et HUD selon leurs sauvegardes et compare à la page reconstruite depuis les bandes ROM. Ce n'est pas une preuve d'absence de corruption matérielle.
- Rejeu plant_rows_route.tcl : 6 événements, 2304/2304 pixels conformes, quatre origines 1032,1048,1080,1128, 640/640 pixels à chacune. Capture finale déplacée de tick972 à974 car la cadence des publications a changé; test de base inchangé. 1153000 octets de simulation identiques à GNG09B, SHA256 78a1125c9d23ea259d529d033043c9e2b40c49c5917f6b40389d08c2a39622e9. Pas de sortie/réentrée de cette plante testée.
- verify.py PASS 113 IRQ/2s, 20 VBlanks supplémentaires/18s contre 19 témoin. spells.py PASS six sorts 31/31/61/55/94/181 updates. Pas de qualification visuelle ni de test physique.

## Reproduction

DevEnv actif, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy, sources à la racine. Construire via build.py avec entrées privées et paramètres ci-dessus. Définir ADJUST_OK à partir de la map de chaque build, FF05/FF09 pour ces binaires. LOG désigne le préfixe de capture.

```sh
D=games/GhoulsNGhosts/msx2/tests
LOG="$EVIDENCE/base" ADJUST_OK=0xff05 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$BASE" -romtype ASCII8 -script "$D/r18_route.tcl"
LOG="$EVIDENCE/new" ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$CANDIDATE" -romtype ASCII8 -script "$D/r18_route.tcl"
python3 "$D/test_r18_guard.py" "$BASE" "$EVIDENCE/base" "$CANDIDATE" "$EVIDENCE/new"
ZONE=0 LOG="$EVIDENCE/plant" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$CANDIDATE" -romtype ASCII8 -script "$D/plant_rows_route.tcl"
```

Comparer test_plant_rows.audit pour GNG09B et candidat : les deux attendus (0,2304,[0,0,0,0]), traces égales. Les entrées de zone et du pad injectées rendent les routes déterministes, non parties naturelles complètes. Traces et binaires privés hors Git.

## Suite / capitalisation

GNG10B/11 : améliorer la répartition des fenêtres CE=0 et la cadence de la correction effectivement publiée; ne pas relâcher la règle CE=0. Examiner aussi la cohérence des sprites déjà publiés au changement de correction, les chemins hors corridor et les mutations lors de sortie/réentrée. Expérimenter masques de bords après mesure de la cadence, évaluer coût SAT et alternative bitmap. Réaliser une sonde matérielle indépendante R18/CE, puis une interface commune seulement si généralité démontrée. Le candidat sécurisé n'est pas une release qualifiée.
