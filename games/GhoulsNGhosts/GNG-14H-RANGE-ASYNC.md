# GNG14H — cache par plages et admission concurrente

Base GNG14F/GNG14G. `build_source_cache.py --ranges` protège les motifs et encres des IDs 28..43 et 60..255 pendant les transferts de pose dont les destinations converties restent dans les plages 0..223 ou 352..479 octets. Les autres écritures invalident l'ensemble du cache. Le helper avec changement de banque sauvegardé laisse intactes les opérations Z80 du jeu. L'autorisation partielle se stocke dans E7A1 (3=cache intégral valable, 2=plages objets valables, 0=invalide). Le probe compare intégralement les plages protégées entre publications.

Zone1, cache par plages: 271/371 cellules simples et 265/331 paires réutilisées, 3,563 ms/SAT contre 4,188 ms GNG14G. SHA `56eb36042d4abf9395d1429ea900c8694af5dcedd06c6dc62a4d2b177339ceb5`.

`build_async_admission.py` vérifie les acteurs matériels avant d'attendre CE lorsque la réserve HUD est prête. Une admission sûre permet de préparer la SAT pendant le HMMM; si elle échoue, l'attente CE et le painter bitmap sont conservés sans refaire l'admission. Les changements HUD conservent leur barrière VDP. Trois admissions CE actives en zone0, aucune en zone1 sur ces routes. Le profil combine le cache par plages et cette décision; SHA `6245ce1f07b2a3d60bdb940d82625158531b0f944deb3ea17928c3e94a646a77`.

| Indicateur | GNG14G Z0/Z1 | GNG14H Z0/Z1 |
|---|---:|---:|
| Ticks/s | 56,706 / 55,268 | 56,786 / 56,331 |
| SAT/s | 14,975 / 17,016 | 14,996 / 16,075 |
| SAT ms Z1 | 4,188 | 3,605 |
| Changements visuels combinés/s | 50,962 / 46,894 | 51,236 / 48,272 |
| Gap sprite max Z1 (ms) | 183,579 | 150,209 |

Le cache et l'admission améliorent le débit logique, le temps SAT et les états visuels échantillonnés; le rythme des publications SAT zone1 est légèrement inférieur. Le gap combiné Z1 reste ~116,8 ms. Le profil globalasync (cache global) et les balayages cap4/5, seuils et tranches HMMM 6/8/32, 6/16/32, 4/16/32, 8/16/32, 6/24/48, 4/16/48 n'ont pas donné de gain complet. Le sondage de `C143` à la commande Stripe détecte seulement une longue tranche concomitante Z1; ne pas adopter un blocage systématique.

Qualification: 923 cellules exactes, 79 pages et rebases, deux traces de 800 ticks identiques; 2365 cellules route longue Z1 et trace de 2400 ticks identique, 33 mutations plantes 0/13056 et zone0 0/2304. Aucun avertissement des oracles. Rejeu naturel mouvement/pause/PSG PASS (114 IRQ/2s, 15 VBlanks extra/18s); six sorts PASS. Pas de test physique ni de tous les niveaux.

Rebuild `build_source_cache.py GNG14F RANGECACHE --ranges`, puis `build_async_admission.py RANGECACHE GNG14H`. Rebuild byte-identique. Routes `async_admission_route.tcl` avec GNG_RANGE_CACHE=1 GNG_SOURCE_CACHE=1 CELL_ENTRY=0x81bf PAIR_ENTRY=0x8452 MISS_ENTRY=0x81f7 ADJUST_OK=0xff09 ZONE=0/1; `audit_sprite_profiles.py DOSSIER rangeasync`. Route longue GNG_LONG_ROUTE=1 GNG_PLANT_AUDIT=1 TICKS=2400 JUMP_PERIOD=35, source_cache_route en zone0. ROM locale GNG14H-test.rom, GNG14G témoin.

Prochain axe: préparer les seuls motifs du joueur dans une réserve de deux banques de 16 slots (maximum vérifié 14 slots par pose), dissocier publication de SAT et chargement anticipé pendant CE actif; conserver les couleurs par entrée et les décisions d'admission du painter. Tester l'absence de corruption du sprite visible avant la bascule.
