# GNG11B — lissage basé sur l'origine réellement publiée (2026-12-17)

Parent 8d85de6fec8ecb92c3785725fcf53d31043f4011. Témoin GNG10C SHA256 8f27dae6113ef1366b03e086a419891165186e04a937a808ab111dcbbc8e38f1. Candidat SCREEN5 ASCII8 1 MiB SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. Build complet depuis sources et entrées privées habituelles, strictement identique au prototype. Diff 37 octets, dans le helper de la banque physique ASCII8 62, à partir de la banque 16K 31 (offset 7C000). Aucune Action.

## Cause et correction

Le helper FBA0 faisait avancer E786 depuis sa propre valeur précédente, y compris si CE interdisait la publication R18. Le curseur souhaité accumulait alors des déplacements non publiés; le prochain adjust pouvait les appliquer en un seul saut. Modifier mirrors.asm : reconstruire le point de départ à chaque appel depuis E762 (origine de page) + E777 (correction signée réellement publiée). Mesurer l'écart signé modulo 256 avec C05E, avancer de 0 si nul, 1 si |écart|<=3, 2 autrement, dans la direction de la caméra. Conserver E786 comme proposition pour adjust et commit_page, ne jamais considérer une proposition refusée comme publiée. Garde CE inchangée. Helper FBA0..FBC8 (41 octets réservés), ABI AF préservé, HL/DE scratch, rebase FBC9 et reste de la banque inchangés. Le modulo suppose une distance dans la plage signée et les mêmes invariants de page que le moteur existant; grands sauts, téléportations et reprises de mode à qualifier séparément.

## Résultats réellement mesurés

Deux routes de 800 ticks via published_cursor_route.tcl, zone forcée à 4414, phase initiale C049=90, entrées injectées à 1984, deux inversions, sauts; zone1 ajoute tir périodique. Les mesures caméra sont aux passages EB4F et ne sont pas une mesure vidéo/physique du mouvement. Audit test_published_cursor.py exécuté PASS pour les deux routes.

| Route / indicateur | GNG10C | GNG11B |
|---|---:|---:|
| zone0 écritures R18 / CE=1 | 708 / 0 | 704 / 0 |
| zone0 passages IRQ | 784 | 782 |
| zone0 répétitions | 142 | 128 |
| zone0 sauts >2 px / max | 20 / 4 | 0 / 2 |
| zone0 erreur caméra moy/max px | 3.12 / 11 | 3.27 / 11 |
| zone0 flips (gauche), pages | 53 (6), 54/54 | 53 (6), 54/54 |
| zone1 écritures R18 / CE=1 | 757 / 0 | 750 / 0 |
| zone1 passages IRQ | 780 | 772 |
| zone1 répétitions | 405 | 389 |
| zone1 sauts >2 px / max | 2 / 3 | 0 / 2 |
| zone1 erreur caméra moy/max px | 0.98 / 6 | 1.05 / 6 |
| zone1 flips (gauche), pages | 24 (4), 25/25 | 24 (4), 25/25 |

Simulation C049 + C300..C77F : 922400 octets par route identiques, SHA256 zone0 c13b9e55fd0008bac6c7cb930f2e58a2de5550beb26ee3f24d571d67bc27c1d4, zone1 243835985502df813135d7b449371ebe4cdf1ff30fffc9604c34a5c6534a2cf7. 819 descripteurs adaptatifs du candidat vérifiés CE=0 et NY/SY/DY conformes (zone0 537; zone1 282). 

Rebase SAT : capturer FB00 (shadow), VRAM 1E00 et E736 à FBC9 puis FD98. Vérifier la longueur, l'absence de D8 prématuré, le déplacement de X = ancienne origine - nouvelle origine modulo 256, l'identité des autres attributs et du résultat VRAM. Candidat : zone0 592 entrées sur 53 flips; zone1 298 sur 24 flips, tous conformes. Témoin : 593 et 298, conformes aussi. Quatre abscisses zone0 franchissent la limite 0/255 dans chaque ROM; le test confirme l'arithmétique, non la validité visuelle du wrap. Ne pas considérer le clipping comme résolu. Aucune erreur de rebase démontrée. La cohérence entre sprites relatifs au monde, sprites écran/HUD et caméra source/destination est une question distincte : le code original 11FD/1214 soustrait C05E pour les acteurs marqués bit5; l'adaptateur applique E777-8. Évaluer le décalage entre caméra source et caméra publiée avant de modifier cette transformation. Ne pas appliquer une correction monde uniforme aux sprites écran.

Plante, route 1000 ticks : six mutations, 2304/2304 pixels et 640/640 sur chacune des quatre origines 1032,1048,1080,1128, après retrait des overlays; audit réel sur captures. Simulation identique SHA256 78a1125c9d23ea259d529d033043c9e2b40c49c5917f6b40389d08c2a39622e9. verify.py PASS 112 IRQ/2s, 21 VBlanks supplémentaires/18s (identique GNG10C). spells.py PASS six sorts 31/31/61/55/94/181. Aucune validation physique ni visuelle propriétaire.

## Reproduction

DevEnv actif, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy; mêmes ROM SMS et ressources graphiques privées que GNG10C.
```sh
export GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5 GNG_SCROLL_ADAPT=6,16,48
unset GNG_SCROLL_PROFILE
python3 games/GhoulsNGhosts/msx2/build.py "$SMS" --arthur "$ARTHUR_ZIP"
D=games/GhoulsNGhosts/msx2/tests
for zone in 0 1; do
 ZONE=$zone LOG="$EVIDENCE/base-$zone" ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$BASE" -romtype ASCII8 -script "$D/published_cursor_route.tcl"
 ZONE=$zone LOG="$EVIDENCE/new-$zone" ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$CANDIDATE" -romtype ASCII8 -script "$D/published_cursor_route.tcl"
 python3 "$D/test_published_cursor.py" "$BASE" "$EVIDENCE/base-$zone" "$CANDIDATE" "$EVIDENCE/new-$zone"
done
```
GNG_SPRITE_CONVERTER doit pointer sur le convertisseur propriétaire. Le script capture les adresses de map de ce lot (FF09, FF5C, FF15, FBC9, FD98), les vérifier si le code est déplacé. Comparaison plante via plant_rows_origin_route.tcl et test_plant_rows.audit. Traces et ROM privées hors Git.

## Décision et généralisation

Retenir GNG11B : les 22 sauts >2 pixels disparaissent sur les deux parcours, répétitions diminuées sans changer la simulation, mais le retard moyen augmente légèrement et reste maximal à 11/6 px. Aucun gain physique global garanti. Règle générique candidate : calculer le prochain déplacement borné depuis l'état effectivement publié et non depuis une demande précédente non servie; séparer proposition, préparation et publication, tester CE occupé et commits de page. Une fixture indépendante et les reprises de mode sont encore requises avant promotion runtime dans main. Prochaine priorité : clipping des quatre wraps SAT observés et vérification de la projection monde/écran, puis progression et ressources des autres zones; ne pas relancer des masques coûteux sans nouvelle preuve.
