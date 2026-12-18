# GNG10C — politique adaptative HMMM (2026-12-17)

Parent f910636fd9d1ebc0e86e48055b4a71662b37f010. GNG10B SHA256 a30e892dc0cd954ad7b3449cbd7c7de50ceb9c32f83943243126fbb655409e8c. Candidat GNG10C SCREEN5 ASCII8 1 MiB SHA256 8f27dae6113ef1366b03e086a419891165186e04a937a808ab111dcbbc8e38f1. Build complet identique au prototype sélectionné. Diff ROM 225 octets, tous banque physique 67. Aucune Action.

## Contrat et limites

Option de compilation GNG_SCROLL_ADAPT=6,16,48 : seuil, tranche courte, tranche longue. Exige overlap et stripe valides; exclut GNG_SCROLL_PROFILE. À chaque soumission HMMM, utiliser la distance absolue signée modulo 256 entre caméra demandée C05E et origine de page E762. Sous le seuil, préférer une courte commande qui laisse une fenêtre CE libre plus tôt; au-delà, favoriser l'achèvement de la page avec une longue commande. NY borné au nombre de lignes restant. Worker 115 octets. La garde CE et l'ordre publication R18 puis HMMM restent ceux de GNG10A. Ce n'est pas une prédiction temporelle du prochain VBlank ni une mesure directe de la durée restante de CE. Distance modulo 256 fiable comme distance réelle seulement dans la plage signée; les écarts extrêmes et téléportations exigent une politique de resynchronisation distincte. Sans option, assemblage contrôlé : workers fixe 83 octets et profil 16/48 286 octets identiques aux versions précédentes. Pas de modification de la logique SMS.

## Exploration, route GNG10A de 800 ticks avec inversions

Toutes les sept variantes : zéro écriture R18 CE=1, 922400 octets de simulation identiques, SHA256 c13b9e55fd0008bac6c7cb930f2e58a2de5550beb26ee3f24d571d67bc27c1d4. Mesures aux passages EB4F, pas vidéo brute.

| Seuil/court/long | Erreur moy/max px | Répétitions | Sauts >2 px | Saut max | Flips (gauche) |
|---|---:|---:|---:|---:|---:|
| GNG10B statique | 2.99/9 | 219 | 53 | 4 | 53(6) |
| 2/16/48 | 2.99/9 | 246 | 71 | 6 | 53(6) |
| 4/16/32 | 4.49/14 | 297 | 59 | 4 | 51(5) |
| 4/16/48 | 3.00/12 | 182 | 49 | 6 | 53(6) |
| 4/16/64 | 3.08/9 | 220 | 72 | 6 | 53(6) |
| 4/32/48 | 3.46/12 | 328 | 97 | 5 | 53(6) |
| 6/16/48 | 3.12/11 | 142 | 20 | 4 | 53(6) |
| 6/16/64 | 3.29/13 | 163 | 32 | 6 | 53(6) |

Sélection provisoire 6/16/48 pour réduire les sauts >2 (-62.3%) et répétitions (-35.2%) par rapport à GNG10B. Le retard caméra maximal augmente de 9 à 11 px, moyenne de 2.99 à 3.12. Pas de garantie d'optimalité. GNG09B non sécurisé conserve une meilleure fluidité.

## Qualification du build complet exécutée

- Route adaptive_route.tcl, test_adaptive_scroll.py PASS : 708 écritures R18, zéro CE=1; 54/54 pages conformes, 53 flips dont six à gauche; 539 commandes HMMM réellement inspectées (463 x16, 15 x32 terminales, 61 x48), CE=0, SY=DY, NY conforme à la politique et aux bornes, simulation identique.
- Route plant_rows_origin_route.tcl : les captures à ticks fixes ne trouvaient plus qu'une des quatre origines en raison du changement de cadence. Capture désormais à première publication après tick876 pour chaque origine 1032,1048,1080,1128. Six événements, 2304/2304 pixels et 640/640 pixels à chacune des quatre origines, après retrait hors ligne des overlays. Simulation 1153000 octets identiques SHA256 78a1125c9d23ea259d529d033043c9e2b40c49c5917f6b40389d08c2a39622e9. Audit test_plant_rows.audit réellement exécuté sur témoin et candidat, attendu (0,2304,[0,0,0,0]) pour les deux. 
- verify.py PASS 112 IRQ/2s, 21 VBlanks supplémentaires/18s contre 113/20 GNG10B : faible régression de ce métrique, ne pas annoncer un gain global CPU/VDP. spells.py PASS six sorts 31/31/61/55/94/181. Aucune validation visuelle propriétaire ni physique.

## Reproduction

DevEnv actif, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy, mêmes ROM privée SMS v1.2 et outils graphiques que GNG10B. Enlever GNG_SCROLL_PROFILE :
```sh
export GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5
export GNG_SCROLL_ADAPT=6,16,48
python3 games/GhoulsNGhosts/msx2/build.py "$SMS" --arthur "$ARTHUR_ZIP"
D=games/GhoulsNGhosts/msx2/tests
LOG="$EVIDENCE/new" ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$CANDIDATE" -romtype ASCII8 -script "$D/adaptive_route.tcl"
python3 "$D/test_adaptive_scroll.py" "$GNG10B" "$EVIDENCE/fixed" "$CANDIDATE" "$EVIDENCE/new"
ZONE=0 LOG="$EVIDENCE/plant" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$CANDIDATE" -romtype ASCII8 -script "$D/plant_rows_origin_route.tcl"
```
Le script adaptive_route utilise les adresses de map FF5C/FF15/FF09 de ce lot. Vérifier les symboles si le worker change. Le préfixe fixed provient du script r18_route sur GNG10B. La route force la zone de départ et les entrées; elle n'est pas une partie complète naturelle. Traces privées hors Git.

## Suite

Évaluer la robustesse sur autres routes, charges et 50/60 Hz, quantifier la dette et les cycles; ne pas relâcher CE=0. L'expérience masques de bordures GNG11 peut maintenant partir d'une politique optionnelle et utiliser les compteurs SAT. Conserver les alternatives fixe/statique pour tests A/B. Généraliser la mesure et le contrat scheduler avant l'algorithme; cette politique repose sur les adresses et la géométrie GNG, pas une API commune qualifiée.
