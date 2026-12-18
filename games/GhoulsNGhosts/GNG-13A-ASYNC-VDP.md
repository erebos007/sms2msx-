# GNG13A — ordonnanceur coopératif V9938 et limites du renderer existant (2026-12-17)

Parent 1a12e5bdaa1b7cbee8119ee306201d344040a098. ROM de référence GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. Le propriétaire autorise une refonte du renderer si justifiée par la performance; priorité temps de jeu SMS et fidélité. Aucun prototype GNG promu, aucune modification du build du jeu, aucune Action. DevEnv-v1.1, openMSX22.0, z88dk-z80asm.

## 1. Expériences sur l'ordonnancement actuel

Le hook EB10 appelle paint_tick avant la copie SAT demandée par C143 dans l'IRQ verticale. Une nouvelle HMMM de préparation lancée à ce moment peut provoquer une attente dans paint. Tester trois stratégies puis leurs variantes : abandonner la présentation si CE=1 (gate), réserver l'intervalle à la SAT quand C143!=0 (reserved), combiner les deux; borner l'abandon à 1/2/3 demandes consécutives par compteur expérimental E72B (b2/b3/b4); service reporté en fin d'IRQ si marqueur et part valides, CE=0, aucun overlay à effacer, sans nouvelle publication R18 (tail); réservation seulement si |C05E-E762| signé modulo 256 inférieur à 4/6/8/10/12 pixels (u4..u12). Les stubs expérimentaux utilisent le tail résident EEEC..EEFF et la banque 33 A900; E72B est un emplacement expérimental, pas une allocation qualifiée tous modes. Toutes les ROM sont reconstruites à l'identique depuis GNG11B (build_prototypes.py, ROM-SHA256SUMS dans l'archive privée). Les variantes ne doivent pas être utilisées pour jouer.

30 routes de 800 ticks (15 prototypes x deux zones), test audit_experiments.py exécuté PASS : timestamps et compteur C049 monotones, C049/C306/C05E/C300/C031 identiques au témoin à chaque tick. Temps émulé, SAT/s = publications EC28, minimum sur fenêtre complète d'une seconde débutant à un tick. Pas une preuve de VRAM ou de simulation exhaustive pour ces 30 routes.

| Variante | Zone0 ticks/s / SAT/s / max gap ms | Zone1 ticks/s / SAT/s / max gap ms |
|---|---|---|
| GNG11B | 55.598 / 15.726 / 148.1 | 53.236 / 11.793 / 157.2 |
| gate | 57.954 / 4.425 / 1629.5 | 57.202 / 9.379 / 637.6 |
| reserved | 55.645 / 14.973 / 149.0 | 53.714 / 12.101 / 149.6 |
| reserved-gate | 55.867 / 11.956 / 434.2 | 55.156 / 11.528 / 264.8 |
| b2r0 | 57.060 / 10.141 / 244.1 | 54.777 / 10.626 / 264.9 |
| b2r1 | 55.871 / 11.678 / 237.2 | 54.571 / 11.816 / 264.8 |
| b3r0 | 57.670 / 7.651 / 356.5 | 56.584 / 9.985 / 370.8 |
| b3r1 | 55.713 / 11.435 / 329.8 | 54.849 / 12.013 / 327.4 |
| b4r0 | 57.657 / 7.288 / 454.7 | 56.704 / 10.078 / 450.4 |
| b4r1 | 55.902 / 11.614 / 434.2 | 54.652 / 12.107 / 248.0 |
| tail | 54.597 / 14.486 / 149.0 | 53.835 / 12.397 / 159.3 |
| u4 | 55.544 / 15.711 / 144.4 | 53.086 / 11.760 / 149.6 |
| u6 | 54.588 / 15.167 / 149.9 | 53.441 / 12.574 / 166.3 |
| u8 | 54.784 / 14.742 / 149.0 | 53.594 / 12.074 / 149.6 |
| u10 | 54.906 / 15.530 / 143.7 | 53.594 / 12.074 / 149.6 |
| u12 | 55.094 / 15.032 / 137.9 | 53.594 / 12.074 / 149.6 |

Le gate révèle un gain potentiel de cadence mais rend les sprites parfois figés plus d'une seconde; rejet. Borne en nombre de demandes != borne de latence en temps réel; plusieurs centaines de ms encore; rejet. Tail diminue le pic paint en zone1 41.452->25.757 ms mais régresse en zone0. Première compilation tail erronée (defs absolu mal interprété par z80asm), rejetée par l'assertion de taille avant création de ROM; corrigée par taille relative au label.

Reserved soumis à deux replays complets supplémentaires via published_cursor_route.tcl : 1 844 800 octets de simulation identiques à GNG11B; 79/79 pages exactes après retrait des overlays; 77 rebases SAT, 885 slots conformes (585+300), 562 descripteurs HMMM exacts, 1302 écritures R18 sans CE=1. Mais retard caméra zone0 3.27/11 -> 13.46/33 px moyen/max, zone1 1.05/6 -> 1.18/7; répétitions zone0 128->288. Rejet. Les cinq seuils d'urgence testés régressent tous le retard maximal zone0 (17..23 au lieu de 11). Aucun de ces réglages ne constitue une solution asynchrone complète. Les autres armes, sorts, mutations, changements de mode et validation physique n'ont pas été qualifiés pour les prototypes rejetés.

## 2. Implémentation indépendante de la primitive

src/backend/msx2/vdp_command_queue.inc, ASM Z80 pur, 67 octets RAM exclusivement possédés (3 contrôle + 4*16); descripteurs R32..46 copiés à l'enqueue, FIFO avec wrap. Le count ne compte pas la commande en cours.
- vdpq_init : uniquement CE=0 et aucune transaction restante.
- vdpq_enqueue : HL adresse d'un descripteur valide, A=0 succès, 1 plein, 2 type non supporté. Copie 15 octets, aucun accès VDP. Pas de validation exhaustive de géométrie/arguments; contrat producteur.
- vdpq_poll : échantillonne S#2.CE une fois, restaure S#0; A=0 drainé (CE=0 et FIFO vide), 1 occupé, 2 commande soumise. Si CE=0 et FIFO non vide, transfère exactement 15 registres puis retire le descripteur. Pas d'attente de CE. AF/BC/DE/HL scratch. Supporte les familles HMMM/HMMV/LMMM/LMMV, refuse notamment LMMC/HMMC/LMCM. Appel sous propriétaire VDP unique, interruptions sérialisées. Pas de gestion de timeout, d'annulation, de priorité ou de conflits de régions incorporée; ne pas en déduire une sécurité d'accès concurrent quelconque. Les sources/destinations et registres de mode doivent rester valides jusqu'au drain.

## 3. Fixture autonome et preuves exécutées

tests/framework/vdp_queue_fixture.asm/.tcl, test_vdp_command_queue.py; aucun asset jeu. Mode SCREEN5, R9 réglé 50/60, sprites désactivés, DI durant fixture. Deux HMMM dépendantes de 256x96, HMMV 256x16, LMMV 248x16 à X impair (nibbles adjacents), LMMM transparent 256x16 utilisant la sortie LMMV. Test plein (5e commande refusée, réinsérée après issue), rejet d'une commande CPU, wrap FIFO. Comparaison mode bloquant (drain avant travail CPU) vs coopératif (poll puis bloc de 64 incréments, 160 blocs, somme 0x2800). Initialisation VRAM par debugger avant début de mesure; temps machine_info time jusqu'à queue drainée et résultat CPU fini. Les 159 blocs comptés busy le sont au sondage CE avant le bloc, pas sur chaque cycle de celui-ci.

| R9 | Bloquant ms | Coopératif ms | Réduction |
|---|---:|---:|---:|
| 50 Hz | 227.830 | 162.380 | 28.73% |
| 60 Hz | 229.975 | 164.384 | 28.52% |

20 commandes inspectées au point de soumission; CE=0 et R15=0, descripteurs exacts dans l'ordre; 4 x 65536 octets VRAM identiques à un oracle Python indépendant, y compris transparence et bords impairs; count=0 et CE=0 à fin, 10240 incréments CPU dans chaque run. Répété via helper commun C-BIOS_MSX2_64K, résultats identiques à C-BIOS_MSX2. Première fixture cinq HMMM seulement : 138.706/204.220 ms 50 Hz, 139.736/205.337 ms 60 Hz; remplacée par fixture mixte plus discriminante. Le benchmark mixte est la référence. Résultats synthétiques, pas FPS du jeu, pas de test physique ni de cohabitation avec ISR réelle.

Reproduire depuis racine, DevEnv activé et OPENMSX_USER_DATA configuré :
```sh
python3 tests/framework/test_vdp_command_queue.py
```

## 4. Décision d'architecture

Arrêter de multiplier les réglages du renderer synchrone. La primitive est qualifiée en isolation, pas encore intégrée à GNG. Construire un renderer transactionnel : (1) capturer une génération cohérente des données graphiques après tick, ne pas réutiliser C200 mutable comme file de travail; (2) produire un lot de commandes dont les références et régions restent valides, remplir la FIFO par étapes; (3) exécuter des ticks logiques pendant CE, sonder entre unités bornées; (4) publier uniquement un état complet (R2/R18/SAT cohérents, CE=0, VBlank); (5) journaliser les mutations du décor indépendamment de la cadence, contrôler les pages/cache et invalider les générations obsolètes sans perdre une mutation logique. Les pages 2/3 actuelles sont aussi utilisées pour la prédiction de terrain, les overlays modifient le front, la page 1 contient le cache de terrain; une refonte exige un plan VRAM/RAM et l'identification des propriétaires d'écriture. Une FIFO seule ne rend pas une composition visible atomique. Prototype sur page cachée puis migration de l'adaptateur; conserver la ROM actuelle comme référence et mesurer sur les mêmes routes (temps de déplacement SMS, ticks/s, min 1 s, SAT/s, max intervalle, retard caméra, pages, mutations, sons). Ne pas introduire de boucle logique réentrante depuis wait_ce. Les expériences et traces de GNG sont dans GNG13A-qualification privé; aucun actif ou ROM du jeu dans Git.
