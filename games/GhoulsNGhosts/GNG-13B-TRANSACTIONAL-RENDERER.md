# GNG13B — composition transactionnelle et régions sales (2026-12-17)

Parent 4b215d86b2f98e124b6ecca83b0736d35ac64147. Témoin jouable GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. DevEnv-v1.1 restauré et overlays source GNG07B..11B réappliqués. Aucun changement de ROM jouable, aucune Action. Le nouveau renderer n'est pas encore intégré à la boucle du jeu. Ce lot contient une primitive ASM réelle, sa qualification autonome et le rejeu de commandes réelles issues du peintre GNG.

## 1. Contrat du module

src/backend/msx2/vdp_transaction.inc, 8 octets privés de RAM en plus des 67 de la FIFO GNG13A. Un seul job actif, révision de décor 8 bits (interdire un tour complet pendant un job), R2/R5/R18 proposés. begin capture la révision et les registres; producer remplit la FIFO par étapes; seal marque la fin de production. poll ne boucle pas sur CE et ne rend prêt que si sealed, FIFO vide et CE=0. Une FIFO temporairement vide non scellée ne doit pas publier. publish, appelé uniquement dans une fenêtre VBlank vérifiée et assez longue, compare révision courante et capturée; commit des trois registres sous propriétaire exclusif ou abandon sans modification des registres visibles. Pas de STOP asynchrone; laisser finir les commandes déjà en cours. Les zones de VRAM et la SAT cachée doivent rester possédées jusqu'au drain. Le module ne gère ni arbitrage multi-écrivains, ni validation des descripteurs/regions, ni timeout, ni invalidation d'assets. Aucune ISR réelle dans cette qualification (DI + sondage S0).

## 2. Fixture autonome — vraie cadence VBlank synthétique

tests/framework/vdp_transaction_fixture.asm, .tcl, test_vdp_transaction.py. Mode SCREEN5, deux pages 2/3 front/back; page1 terrain immuable, page0 atlas transparent et deux paires SAT/SCT 1800/1A00 et 1C00/1E00; motifs immuables 4000. Initialisation VRAM debugger, puis opérations réelles Z80/VDP. 120 ticks logiques synthétiques par run, S0 VBlank, mutation de deux rectangles tous les huit ticks (un rectangle recouvre la trajectoire de l'acteur). Snapshot X et révision; HMMM restauration, LMMV mutation, LMMM transparent, LMMV mutation hors bande. Écriture réelle de la SAT cachée avant les commandes; R5 et R2 alternent ensemble, R18 de la génération. Arrêt de production à tick116 pour drainer. Tests 50/60 Hz sur C-BIOS_MSX2_64K helper commun.

Comparer restauration d'une bande 256x64 à rectangle sale 34x32 aligné HMMM (inclut les deux bords impairs de l'acteur 32x32). Le rectangle est celui du dernier acteur résidant sur la page cachée, même si sa composition achevée n'a jamais été publiée. Dans ce cas précis les deux mutations sont rejouées à chaque composition, en ordre avant/après acteur comme spécifié. Pas de copie complète de page entre publications.

| Variante | Hz | Ticks | Ticks CE=1 | Jobs | Commits | Rejets révision | Latence commit (ticks) | Âge max affiché (ticks) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| strip | 50 | 120 | 77 | 38 | 24 | 14 | 3..4 | 9 |
| dirty | 50 | 120 | 1 | 114 | 100 | 14 | 1..2 | 5 |
| strip | 60 | 120 | 87 | 29 | 15 | 14 | 4 | 11 |
| dirty | 60 | 120 | 58 | 58 | 44 | 14 | 2 | 5 |

Audit réellement exécuté PASS : 480 captures à la fin des ticks, chacune 24576 octets de bitmap visible et cinq octets SAT (une entrée + terminateur; initialement seul le terminateur). 956 descripteurs exacts, destination cachée, CE=0 à la soumission; 183 commits, 56 rejets à révision périmée, aucune publication prématurée. Toutes les valeurs R2/R5/R18 et pixels du bitmap sont vérifiées; couleurs/motifs statiques initialisés, pas de test RGB vidéo continu ou d'upload de motifs dynamiques. Commit observé moins de 1ms après hook de tick S0. Intervalles mesurés après premier intervalle (changement R9 initial) : 50.159..50.160 et 59.923..59.924 ticks/s; aucun intervalle hors tolérance de 1ms. Le premier essai strip seul sans seal a ensuite été remplacé par le protocole scellé, puis par la comparaison strip/dirty. Les chiffres de commits ne sont PAS des FPS du jeu : la logique est synthétique et le terrain fixe.

## 3. Rejeu du peintre GNG réel

transaction_capture.tcl : GNG11B, route 800 ticks par zone, zone1 tirs et inversions. Début EC48 si atlas et HUD résidents, fin EC4B; A421 banque33 après wait_ce, cmd E792. Capturer VRAM 128K avant la première commande et avant la 13e (les 12 premières terminées), cinq préfixes zone1 ticks 91/97/103/363/369, quatre front2, un front3. Aucun préfixe de cette longueur en zone0 sur ce parcours. Ce ne sont pas cinq frames complètes. Oracle Python reproduit HMMM (X aligné en octets, NX pair, ARG=0) et LMMM IMP transparent pixel à pixel; les 5x131072 octets postérieurs correspondent à l'oracle des commandes originales, donc aucune autre écriture VRAM non modélisée dans les segments capturés.

transaction_replay.asm/.tcl, test_transaction_replay.py : sur fixture séparée, déplacer les références Y de la région visible du front vers le back (en rejetant tout franchissement de limite ou référence visible étrangère), conserver atlas et backups hors région visible. R5=3F fixe et SAT originale non modifiée : test bitmap seulement, pas une nouvelle SAT GNG cohérente. Deux variantes de préparation du back :
- prepared : initialisation privée debugger du back avec les 24576 octets visibles du front (ancienne composition incluse), coût de préparation exclu.
- full : partir des deux pages GNG originales, copier le front entier au back via une HMMM 256x192 réellement exécutée, puis les mêmes 12 commandes relocalisées.

Production streamée au-delà de 4 entrées, drain volontaire de la première rafale avant seal : l'état reste composing même si CE=0 et count=0. Puis flux des descripteurs restants, seal, drain, commit VBlank. 10 replays exécutés sur C-BIOS_MSX2_64K, 125 descripteurs exacts (60+65), 10 drains non scellés sans publication, 10 commits. 1 310 720 octets VRAM finaux comparés à l'oracle relocalisé; page visible d'origine intacte et nouvelle page visible identique à l'original après ses 12 commandes. Temps émulé du début de transaction jusqu'au commit inclus, 26.318..26.329ms (2 VBlanks observés) avec page préparée, 159.826..159.838ms (10 VBlanks) avec HMMM entière. Le coût inclut alignement au VBlank et drain volontaire. Ni capture de la logique SMS pendant ces replays ni comparaison temporelle directe contre le peintre synchrone. Ne pas extrapoler à un framerate GNG. Le benchmark est un discriminant de coût du seed, non une intégration.

## 4. Conséquences architecturales

Écarter le double buffering avec copie intégrale à chaque publication (environ 160ms ici, très loin du budget 16.7ms). Le prototype regions sales est fonctionnel et l'état physique de résidence par page est distinct de la dernière génération publiée. Le port nécessite désormais l'adaptation à plusieurs régions (anciens overlays, HUD, acteurs, mutations) et au déplacement horizontal des origines. Attention : les pages 2/3 du GNG actuel servent déjà à prédire deux origines adjacentes; la page1 est utilisée par cache_copy et seed, et les backups/atlas occupent des zones hors visible, pas une allocation libre. Ne pas intégrer les adresses de la fixture à GNG. Il faut d'abord une carte des propriétaires VRAM/RAM, un état par page (origine, révision décor, liste d'overlays résidents, génération SAT), et un moyen de restaurer la zone propre à partir des ressources de terrain sans contaminer les HMMM. Rejouer toutes les mutations nécessaires lors du changement de page, y compris si une composition est rejetée. Snapshot de C200 et des références pose/atlas, ne pas muter la logique pendant production. Insérer les services coopératifs aux frontières sûres du Z80, pas de réentrance dans IRQ ou wait_ce. Tester d'abord zone1 avec un nombre borné de regions sales et projection à l'origine de la page, comparer au GNG11B. Revenir aux mesures de cadence réelles de GNG12A, délais SAT, temps de parcours, R18/CE, clipping, HUD, plantes, six sorts et autres armes. La primitive est indépendante mais son usage concurrent avec ISR réelle reste à qualifier avant intégration runtime main.

## Reproduction

DevEnv activé, OPENMSX_USER_DATA configuré, SDL_AUDIODRIVER=dummy :
```sh
python3 tests/framework/test_vdp_transaction.py
D=games/GhoulsNGhosts/msx2/tests
ZONE=1 LOG="$EVIDENCE/actual-1" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$GNG11B" -romtype ASCII8 -script "$D/transaction_capture.tcl"
python3 "$D/test_transaction_replay.py" "$EVIDENCE"
```
Fixture : --output DIR préserve les captures; --captures DIR les audite. Rejeu : --audit-only audite des captures existantes. Archive privée contient les sources exactes, traces, pages et SHA256; aucun actif ni dump VRAM de jeu dans Git.
