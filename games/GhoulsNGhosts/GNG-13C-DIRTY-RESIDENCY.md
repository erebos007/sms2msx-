# GNG13C — résidence des pages et rejeu des compositions complètes (2026-12-17)

Parent d2c0374c82427900753104016f1f21feab58a890. ROM jouable de référence GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. Aucun patch de la ROM jouable, aucune Action. DevEnv-v1.1, openMSX22.0, z88dk-z80asm. Le lot valide la composition bitmap réelle avec une planification hôte et un exécuteur Z80, pas l'intégration complète dans la simulation. Les entrées du jeu et les dumps VRAM restent privés.

## Captures et séparation terrain/composition

Route 800 ticks par zone, même protocole que GNG11B : 226 publications zone0 et 177 zone1 au retour EC28, VRAM 128K + E790..E7CF, origine E762, front E761, R18, CE, longueur SAT E736, propriétaire et nombre d'overlays, six IDs HUD E7A8. Sur zone1, capturer aussi chaque commande paint A421 entre EC48 et EC28 (E792). SHA256 des traces de simulation identiques à GNG11B : zone0 c13b9e55fd0008bac6c7cb930f2e58a2de5550beb26ee3f24d571d67bc27c1d4; zone1 243835985502df813135d7b449371ebe4cdf1ff30fffc9604c34a5c6534a2cf7. Aucun changement de la simulation démontré par ces captures du témoin.

Retirer hors ligne les overlays en ordre inverse avec leurs sauvegardes, puis les deux strips HUD. Les 177 fonds zone1 correspondent exactement aux bandes de terrain extraites indépendamment de la ROM par check_bitmap.read_page. Zone0 : neuf fonds diffèrent du terrain statique, 655 octets au total, tous à X monde 608..623 et Y112..127, compatibles avec la mutation plante connue. Ne pas traiter ces fonds comme des corruptions ni les écraser avec la ROM propre. Le planner statique refuse un tel écart; la gestion dynamique requiert un journal et une révision par page.

Sur les 177 publications zone1, huit à CE=1 sont exclues de l'oracle des compositions complètes. Pour les 169 restantes, partir uniquement des bandes ROM et reconstruire le HUD à partir des six IDs et de l'atlas (source Y992) puis les 360 cellules LMMM observées (Y960/976, ordre original). 4 153 344 octets visibles exacts. L'atlas sur Y960..1007 est constant dans ce corpus, SHA256 9111652c6ed989895dc81c475d4b50dac85b86c51bf5b8c7d705537119f7df54. Le résultat visible du témoin n'est utilisé que comme oracle, pas comme payload pour construire la page.

## Planificateur et exécution

test_dirty_residency.py : simuler deux pages distinctes avec origine, HUD et liste des overlays réellement résidents. Restaurer les rectangles des anciens acteurs depuis les données propres ROM (union de spans alignés à l'octet pour préserver les nibbles voisins), refaire le HUD si modifié ou recouvert par une restauration; appliquer les nouveaux acteurs dans l'ordre. Si origine change, restaurer les anciens overlays/HUD puis soit déplacer le recouvrement par HMMM in-place avec direction adéquate et uploader le bord, soit reconstruire les différences de terrain propre entre les origines (fusion de runs séparés par au plus 8 octets, union avec rectangles anciens), avant de composer. Aucun transfert bitmap si état résident identique. Alterner les pages pour les 169 jobs, même si aucune composition nécessaire. Initialiser les deux pages propres à l'origine initiale par debugger une fois; les uploads/commandes suivants sont exécutés par le Z80.

dirty_replay.asm/.tcl : exécuteur isolé ROM Normal avec vdp_command_queue.inc et vdp_transaction.inc. Stream RAM C400 de records immuables: upload d'une ligne (R14/adresse/longueur/payload), commande de 15 octets, refill, seal. Refill par debugger à frontière de record, chunks <0x1800. Coût de génération, mapper et alimentation RAM par CPU du jeu NON compris. S0 sondé entre unités; pas d'ISR de jeu ni simulation SMS. Upload seulement si FIFO vide et CE=0 (politique conservatrice). Soumission uniquement avec CE=0, destination cachée, seal puis commit R2/R5/R18 dans le service VBlank. R5 reste fixe à 3F, sprites matériels et leurs motifs/couleurs dynamiques ne sont PAS qualifiés dans cette fixture. Le test vérifie R2 lors de chaque issue/upload, CE, nombre de lignes/commandes, origine de page/registre et R18 au commit, nouvelle page exacte, ancienne page inchangée à chaque commit. Pas de preuve vidéo RGB continue ni test physique.

## Résultats réellement exécutés (60 Hz, C-BIOS_MSX2)

| Indicateur | HMMM overlap | Différences CPU (gap8) |
|---|---:|---:|
| Jobs exacts | 169 | 169 |
| Changements d'origine | 48 | 48 |
| Jobs sans travail bitmap | 76 | 76 |
| Blits LMMM | 663 | 663 |
| HMMM | 48 | 0 |
| Octets terrain envoyés par CPU (hors seed) | 116480 | 911744 |
| Lignes CPU émises | 16656 | 19867 |
| Volume HMMM (octets copiés) | 1105920 | 0 |
| Temps moyen à origine constante (121 jobs) | 18.699 ms | 18.700 ms |
| Temps max à origine constante | 33.405 ms | 33.417 ms |
| Temps moyen quand origine change | 209.294 ms | 195.386 ms |
| Temps max quand origine change | 216.974 ms | 200.293 ms |
| VBlanks sur un changement d'origine | 12..13 | 11..12 |
| Temps cumulé des replays | 12308.729 ms | 11641.214 ms |

À origine constante : 45 jobs non vides, 30 publiés en un VBlank, 15 en deux; moyenne 22.102 ms pour les deux variantes. 76/169 jobs ne nécessitent aucune modification bitmap (ne pas en déduire qu'aucune mise à jour SAT ou R18 est requise). 338 commits effectifs et 8 306 688 octets bitmap exacts, 1374 commandes et 36523 uploads de lignes observés sans CE occupé. L'ancienne page demeure identique au commit. Audit PASS. Les premiers essais du harness ont déclenché des callbacks non filtrés au boot et une poursuite du Tcl après exit; corrigés avec signature C100 + AB et return, rejeux finaux complets sans FAIL/TIMEOUT. Un saut JR hors plage dans la version refill a été corrigé en JP avant exécution. Le temps de changement d'origine inclut tout le travail de la transaction et l'attente de VBlank, pas seulement HMMM; ne pas comparer directement aux temps GNG13B qui commencent avec page préparée. Les 169 jobs ne sont pas espacés selon le temps de jeu original : ils sont sériels. Pas de mesure FPS GNG ni de garantie d'absence de tick manqué de la logique réelle.

## Carte des propriétaires existants (éléments vérifiés dans paint/bitmap/sprites16.asm)

- Page0: SAT 1E00, SCT 1C00, motifs matériels 4000, motifs SMS live 3800, sauvegardes HUD dans 5000..77FF (strips répartis selon front).
- Page1: cache du terrain (seed HMMM 256x160, Y256..415), consommé par cache_copy; non libre.
- Pages2/3: régions visibles 10000..15FFF et 18000..1DFFF; actuellement front et prédiction d'origine adjacente, pas deux backbuffers indépendants de scrolling.
- Page3 hors visible: atlas 1E000..1F7FF (Y960..1007), sauvegardes d'overlays à 1F800..1FFFF (Y1008..1023). E790..E7CF contient le suivi des overlays/HUD; le shadow SAT FB00 et la liste source C200 sont mutables. Les adresses de la fixture ne constituent pas une allocation RAM GNG qualifiée.

## Décision de migration

Rejeter l'alternance de pages avec reconstruction de l'origine au moment de publier : même le transfert CPU différentiel (gap8) n'est que ~6.6% plus rapide sur les changements et nécessite 7.8x plus de trafic CPU. Préparer l'origine en avance, indépendamment de la composition des acteurs; conserver le prédicteur GNG11B comme point de comparaison. Évaluer une politique explicite de propriété et d'échéance par page: front, terrain en préparation, prêt à composer; une troisième page n'est pas gratuitement disponible (cache). Évaluer le coût de libération/relocalisation du cache et le débit réel avec les prédictions plutôt que multiplier les copies. Les jobs à origine constante montrent l'intérêt de la résidence par page, mais l'architecture complète doit aussi gérer la composition lorsque le back a une autre origine, les mutations, les références dynamiques et une SAT double-buffer avec motifs protégés. Intégrer d'abord un service à frontière sûre et un snapshot minimal, avec route réelle mesurant ticks/s, min 1s, SAT/s, retard caméra, décalage sprites/décor, cadence PSG; aucune réentrance logique. Ne pas annoncer une nouvelle ROM de jeu. Aucun runtime GNG13C promu dans main.

## Reproduction

DevEnv actif, OPENMSX_USER_DATA et SDL_AUDIODRIVER=dummy :
```sh
D=games/GhoulsNGhosts/msx2/tests
ZONE=1 LOG="$EVIDENCE/full1" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$GNG11B" -romtype ASCII8 -script "$D/dirty_residency_capture.tcl"
python3 "$D/test_dirty_residency.py" "$GNG11B" "$EVIDENCE/full1" "$EVIDENCE/results"
```
Le script compile l'exécuteur, génère les deux plans, lance openMSX et contrôle les logs. --audit-only régénère les plans et audite des logs déjà capturés. L'archive privée contient les captures, sources et journaux finaux. Le modèle et l'exécuteur sont spécifiques à ce corpus pour la qualification, ne pas les confondre avec un renderer runtime intégré.
