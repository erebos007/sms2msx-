# GNG13F — concurrence réelle avec la préparation du scrolling (2026-12-17)

Parent f848f00331669e01307e776c91566e1c55640f5f. GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff; témoin optionnel GNG13E SHA256 c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463. DevEnv-v1.1, openMSX22.0, z88dk-z80asm. Aucun prototype promu, aucun changement de build normal, aucune Action. Le code est conservé sous msx2/tests/experiments/gng13f, indépendant du build normal. Ce n'est pas la refonte transactionnelle complète.

## 1. FIFO dans le peintre réel

paint_pipeline.asm : queue 4 entrées FB00..FB42 utilisée après admission et avant construction SAT, deux HMMM/LMMM de backup et blit, draw_cell HUD pendant le scan. Copie immuable R32..46, backpressure si pleine, drain avant réutilisation SAT; variante tail déplace le dernier descripteur dans E792..E7A0, avec marqueur E7A3 et service après SAT. Autres variantes direct (fast issue si CE=0), advance (poll aux frontières du scan). Mapper, ABI, buffers restent sérialisés sous DI. Aucune réentrance logique. Ne pas combiner avec hidden_cleanup : mêmes adresses expérimentales.

10 prototypes (20 routes), 2320 séquences, 8366 descripteurs produits et soumis exactement dans l'ordre avec CE=0, 343 derniers descripteurs différés et exécutés. Audit FIFO PASS. Aucun gain robuste par rapport aux témoins correspondants; le transfert de quelques centaines de cycles de traitement dans la fenêtre CE est insuffisant, car le peintre doit encore drainer dans l'IRQ. Les variantes plus anciennes sont préservées dans l'archive privée, le builder source final permet d'explorer direct/tail/advance. Ne pas considérer la FIFO seule comme moteur asynchrone entre ticks.

## 2. Nouveau mécanisme dans le jeu

hidden_cleanup.asm, A A00 (banque33), E7A3 état; au lieu d'effacer les acteurs bitmap du front avant chaque HMMM de scrolling, copier le front composé vers le back, puis restaurer exclusivement les intersections de la bande avec les sauvegardes des anciens overlays, dans l'ordre inverse. Les rectangles de sauvegarde 10x16 sont alignés à l'octet et tronqués horizontalement et verticalement au recouvrement réel. E7A3 verrouille liste E7B0 et sauvegardes VRAM 1F800 jusqu'à la fin; ne publier la progression de bande qu'après drain. Le HUD continue d'utiliser son mécanisme de restauration sur commit, les arêtes restent sur l'ancien chemin. Ce mécanisme fait passer la longue HMMM de préparation entre de vrais ticks de gameplay. Les petites restaurations sont soit une par service (hidden), soit groupées avec attente CE locale (FAST_CLEAN); la variante groupée n'est donc pas intégralement non bloquante.

draw_guard conserve la génération précédente pendant le verrou; sat_guard peut conserver aussi la SAT (coherent, hiddenfast). LAYERED filtre C200 sans modifier bitmap ni sauvegardes puis reconstruit uniquement la couche matérielle; l'âge des couches peut différer et l'occlusion visuelle n'est pas qualifiée. HYBRID utilise l'ancien chemin sur petites bandes. RESERVE essaie de réserver les fenêtres de présentation selon urgence caméra; foreground appelle clean_service à la frontière DI avant 06A0. ZONE1_ONLY limite le nouveau scrolling au deuxième couloir. erase_guard constitue une barrière synchrone pour mutation explicite; remise à zéro sur enter/leave. Aucune déclaration de RAM libre générale; E7A3 a été choisie pour ces expérimentations, à qualifier tous modes avant intégration.

## 3. Mesures des 22 prototypes / 44 routes

800 ticks chacun. Toutes les 44 traces C049+C300..C77F (922400 octets par route) sont identiques aux traces GNG13E pour leur zone; tous les R18 observés sont écrits à CE=0. Cadence issue du temps machine, SAT/s = publications EC28, pas FPS vidéo. Tableau sélectionné (toutes variantes et captures dans l'archive) :

| Variante | Zone0 ticks/s / SAT/s / gap SAT ms / lag max px | Zone1 ticks/s / SAT/s / gap SAT ms / lag max px |
|---|---|---|
| GNG11B | 55.598 / 15.726 / 148.1 / 11 | 53.236 / 11.793 / 157.2 / 6 |
| GNG13E | 56.636 / 14.744 / 154.2 / 14 | 54.836 / 12.971 / 177.5 / 6 |
| direct FIFO | 56.314 / 14.307 / 160.8 / 14 | 54.714 / 12.669 / 176.6 / 6 |
| direct-tail | 56.636 / 14.744 / 154.3 / 14 | 54.724 / 13.219 / 184.0 / 6 |
| hidden | 57.349 / 14.212 / 571.5 / 22 | 56.854 / 12.168 / 544.1 / 17 |
| hiddenfast | 57.202 / 13.746 / 383.6 / 13 | 56.937 / 10.974 / 432.9 / 8 |
| hiddenfast-fg | 56.914 / 12.394 / 409.2 / 15 | 55.165 / 12.497 / 409.4 / 7 |
| hiddenfast-r6 | 57.175 / 14.097 / 383.7 / 17 | 55.407 / 12.621 / 281.4 / 10 |
| layered | 57.454 / 13.950 / 175.1 / 20 | 55.294 / 13.495 / 185.4 / 8 |
| layered-fg | 56.190 / 14.979 / 188.2 / 15 | 55.148 / 12.355 / 195.1 / 6 |
| layered-fg-r6 | 56.026 / 15.286 / 188.2 / 16 | 55.291 / 12.110 / 185.7 / 6 |
| layered-r6 | 56.491 / 14.989 / 188.2 / 15 | 55.924 / 12.179 / 185.7 / 8 |
| hybrid | 56.637 / 15.028 / 154.1 / 16 | 55.038 / 12.675 / 243.9 / 6 |
| layered-hybrid | 56.637 / 15.028 / 154.1 / 16 | 55.038 / 12.744 / 177.3 / 6 |
| layered-hybrid-z1 | 56.567 / 14.584 / 158.9 / 16 | 55.038 / 12.744 / 177.3 / 6 |
| layered-z1 | 56.567 / 14.584 / 158.9 / 16 | 55.294 / 13.426 / 185.4 / 8 |

Hidden initial 138 transactions terminées (55/83), 466560 octets comparés, max ~150ms. Version groupée hiddenfast 164 transactions (61/103), 518400 octets, 242 intervalles de ticks pendant les transactions, max 50.45ms. Layered-z1 110 transactions zone1, 330240 octets, 137 intervalles, max 52.60ms. Oracle Tcl retire les overlays de la source sur copie hôte puis compare chaque bande de destination au recouvrement propre; contrôle aussi intégralité du front et des 2048 octets de sauvegardes avant/après, identité de propriétaire et CE=0 à chaque issue/finish. Pour les deux prototypes finaux : 274 transactions / 848640 octets et 379 intervalles de simulation vérifiés (ce nombre n'est pas un nombre de ticks intégralement sous CE=1). Les hooks live mesurent de vrais ticks, pas de charge synthétique. 158 captures de page conformes, 154 rebases (1787 slots), 1450 descripteurs HMMM adaptatifs, aucun saut caméra >2px. Les 12 filtres layered-z1 sont exacts pour la liste C200 et ABI (IX, pile : unwind 6 octets, le log historique en soustrait 4). L'oracle ne prouve pas une image visuellement cohérente au fil du temps.

## 4. Tests de mutation et pause : limite bloquante

verify.py et spells.py exécutés sur hiddenfast/layered-z1 : PASS 114 IRQ/2s, 18 VBlanks supplémentaires/18s; 31/31/61/55/94/181 mises à jour des six sorts. verify teste zone0, donc pas le nouveau chemin zone1-only. pending_pause.tcl déclenche P à un vrai hook avec E7A3=4, CE=1 en zone1; pause stable, mode4, E760/E7A3/CE/part nuls dans les deux échantillons, position figée; reprise logique et retour SCREEN5 observés. Pas de preuve vidéo exhaustive de la reprise.

Rejeu plante 1000 ticks, traces 1153000 octets identiques GNG13E. Layered-z1 : 2304/2304 pixels à la mutation et 640/640 à chacune des quatre origines 1032/1048/1080/1128. Hiddenfast : test ancien suppose une ligne intégralement contenue dans les deux pages et échoue à tick873. Audit de l'intersection (origine 984, mutation déborde à droite), 240 pixels incorrects sur 2176 pixels attendus pour les régions effectivement dans les pages, 120 à chacun des ticks873 et875. Le premier est visible, le second sur la page précédente cachée. Les 640 pixels persistants sont corrects aux quatre origines ultérieures. Dépendance au moment des flips : plant_rows.asm refuse actuellement une ligne entière si elle déborde. C'est un blocage graphique réel, même si transitoire, et non une corruption de logique. Ne pas généraliser l'ancrage PNT utilisé dans ce diagnostic au-delà de cette route; déterminer la coordonnée monde du producteur, clipper les écritures à chaque origine et préserver le journal de mutation. Aucun prototype global à livrer comme release.

## 5. Reproduction et suite

Sources expérimentales, scripts de capture, ROM hashes et captures privées dans GNG13F-qualification.zip. Les deux prototypes finaux ont été reconstruits à l'identique depuis GNG13E :
```sh
cd games/GhoulsNGhosts/msx2/tests/experiments/gng13f
python3 build_hidden.py "$GNG13E" hiddenfast.rom --fast
python3 build_hidden.py "$GNG13E" layered-z1.rom --fast --layered --zone1
```
SHA256 hiddenfast a04286663272b08db8e7a00dec87378444879bbca71c75edc53bcbc860aaa590; layered-z1 01e3caed2d5199eabe6ad77a514e3de4a9bebee932588de514fda8a9e8db44f7. DevEnv et OPENMSX_USER_DATA/SDL_AUDIODRIVER comme précédemment. Pour chaque nom/zone, LOG=prefix, ZONE=0/1, AUDIT=0, ADJUST_OK=0xff09, lancer openMSX avec ASCII8 et le script <nom>_route.tcl. Lancer pending_pause.tcl sur chacun. Rejouer plant_rows_origin_route.tcl en zone0. Audit complet : PYTHONPATH vers msx2/tests, python audit_async.py GNG11B_ROM GNG13E_ROM SMS BASE13E_CAPTURE_DIR EVIDENCE; nécessite aussi les 20 logs FIFO privés. Pour builder pipeline, copier src/backend/msx2/vdp_command_queue.inc dans répertoire de travail. Aucune ROM du jeu ni dump VRAM dans Git.

Décision : garder GNG13E comme candidat optionnel et GNG11B comme témoin. Hiddenfast améliore la simulation zone1 de 54.836 à 56.937 Hz (+3.83%) mais ralentit/fixe la SAT jusqu'à 433ms et révèle la mutation partielle. Layered-z1 améliore légèrement les deux cadences zone1 mais n'offre pas de preuve de cohérence bitmap/SAT; régression de lag maximal. Ne pas multiplier les réglages empiriques. Prochain jalon : rendre le propriétaire des sauvegardes indépendant de la génération affichée (snapshot/backup par transaction ou restauration depuis terrain propre), puis qualifier l'âge des couches, occlusion et mutations à coordonnées monde, avec un budget et des échéances bornés en temps réel. Les tests ici démontrent la concurrence effective de la préparation du scrolling, mais pas encore la composition asynchrone atomique des nouveaux acteurs. Aucun changement de main.
