# PERF-04 — Interruptions, échéances et découplage du rendu
2026-12-20 | SMS2MSX, banc générique original SCREEN5, sans code ni assets de jeu.

## Reproduction
DevEnv-v1.1 fourni : z88dk-z80asm, openMSX 22.0, machines C-BIOS_MSX2 (60 Hz nominal) et C-BIOS_MSX2_EU (50 Hz nominal).
Décompresser perf-irq04 à côté du DevEnv, ou définir DEVENV vers son chemin absolu.
```sh
bash perf-irq04/run.sh
bash perf-irq04/control.sh
```
Aucune CI ou connexion réseau nécessaire. Les traces et ROM sont des fixtures indépendantes. Les durées sont celles de la machine émulée, pas de l'hôte.

## Architecture
- IRQ VBlank produit une horloge logique nominale 60 Hz via accumulateur rationnel (60/refresh). La simulation consomme les événements dans le premier plan, avec dette explicite et groupes bornés de 3 ticks. Le PSG reçoit un événement de test par tick produit dans les variantes découplées.
- Rendu double buffer SCREEN5 : HMMV synthétique 256 px x 8, 32 ou 64 lignes ; le moteur n'écrit que la page arrière. Un nouveau rendu ne démarre que si la commande précédente est terminée et qu'il ne reste pas de dette logique. Le test démarre un rendu du dernier état disponible, sans rejouer les états intermédiaires.
- R15=0 avant de rendre les interruptions possibles. Lecture CE, sélection de R17 et émission du bloc de paramètres, bascule R2 : transactions protégées par DI/EI. Les helpers verrouillés appelés en ISR ne font jamais EI.
- Variante native : IM2 et table 257 octets à E000h, remplie avec E2h, trampoline JP à E2E2h ; tout vecteur 8-bit pointe vers ce trampoline. L'ISR reconnaît VBlank par lecture S0, préserve les registres utilisés et retourne EI/RETI. Aucune routine BIOS appelée une fois l'IM2 activée. La RAM et la page ROM de l'ISR doivent rester mappées ; aucune autre source IRQ configurée dans ce banc.
- Variante préférée native_vblank : l'ISR vérifie une seule fois CE et ne fait basculer la page que si le rendu est terminé, avant de produire les ticks. Les calculs CPU ne peuvent donc pas repousser la bascule au milieu de la frame. Aucun apport de rendu instantané/tearing-free démontré par capture vidéo : le contrat testé est R2/CE/VRAM/page.
- Arrêt après 240 interruptions, éventuellement prolongé pour terminer le rendu et consommer la dette restante. La limite délibérément surchargée gèle à l'arrêt et expose la dette sans l'effacer.

## Matrice
Sept variantes fonctionnelles (coupled, blocking, async, native_blocking, native_async, native_early, native_vblank) x trois charges CPU (0/400/1000 tours d'une boucle fixe) x deux cadences = 42 exécutions.
Deux surcharges de capacité à 2500 tours, deux contrôles négatifs (latch/R15) => 46 configurations.
La référence coupled effectue seulement un tick logique/audio par rendu. blocking découple les ticks mais attend la fin de HMMV. async limite les contrôles CE aux VBlank, avec bascule dans le premier plan après simulation. native_early contrôle avant simulation ; native_vblank bascule dans l'ISR elle-même.

### Exemples charge 1000 tours
| Mode | Hz nominal | VBlank | Ticks logiques / dus | Ticks PSG | Rendus terminés | Retard logique p95 ms | Bascule p95 depuis marqueur IRQ ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| coupled | 60 | 240 | 169/240 | 169 | 169 | 1141.61 | 16.40 |
| blocking | 60 | 241 | 241/241 | 241 | 151 | 26.68 | 14.61 |
| async BIOS | 60 | 240 | 240/240 | 240 | 179 | 10.25 | 10.53 |
| native_async | 60 | 240 | 240/240 | 240 | 179 | 8.51 | 8.79 |
| native_vblank | 60 | 240 | 240/240 | 240 | 150 | 8.51 | 0.111 |
| coupled | 50 | 240 | 206/288 | 206 | 206 | 1308.58 | 17.09 |
| blocking | 50 | 241 | 289/289 | 289 | 174 | 26.57 | 17.77 |
| async BIOS | 50 | 240 | 288/288 | 288 | 186 | 17.02 | 19.04 |
| native_async | 50 | 240 | 288/288 | 288 | 190 | 16.96 | 17.30 |
| native_vblank | 50 | 241 | 289/289 | 289 | 133 | 16.96 | 0.111 |

Le retard logique mesure l'instant de fin du traitement moins le marqueur de l'IRQ qui a produit le tick, pas une latence de manette. Les rendus sont des commandes terminées et bascules validées, pas des FPS mesurés à l'écran. Les bascules p95 sont relatives au marqueur logiciel VBlank après l'incrément du compteur, pas à l'instant électrique du signal.

Sans travail logique à 60 Hz : p95 async BIOS 1.87 ms contre 0.13 ms native_vblank. Tous les chemins découplés conservent les ticks dus sur les charges 0/400/1000.
Le mode native_vblank privilégie l'intégrité de la présentation et la régularité des bascules au nombre de rendus : sous forte charge, il termine moins de rendus que native_async. Ce compromis est mesuré, pas un gain universel de FPS.

## Validation
- Compteurs d'IRQ continus, intervalles observés compatibles avec les fréquences réelles (environ 59.93 / 50.16 Hz au lieu de 60 / 50 exacts). Accumulateur testé à chaque IRQ. Checksums triangulaires 16-bit et séquences de ticks sans trou.
- À chaque bascule : CE=0, R2 correspond à la page arrière terminée, comparaison de tous les octets de la région écrite (jusqu'à 8192 octets), correspondance exacte des descripteurs de soumission/fin. À chaque soumission : R2 est la page avant et destination différente.
- PSG : registre 8 vérifié après chaque tick. Contrôles supplémentaires sur les deux ROM native_vblank charge 1000 : traces et horodatages identiques avec/sans points de mesure DI/ISR, watchpoints de port confirment 240 et 289 couples d'écritures (sélecteur/donnée).
- Deux contrôles négatifs : interrompre une paire d'écritures du latch de contrôle corrompt la sélection de page dès les premières IRQ puis timeout ; permettre l'IRQ avec R15=2 conduit à un timeout après 2 VBlank comptées. Ne pas supprimer ces sections critiques.
- Sur native_vblank : DI maximal mesuré pour les transactions instrumentées ~105.6 µs ; ISR native maximale mesurée entre entrée de routine et instruction EI ~252 µs à 60 Hz et 314 µs à 50 Hz (hors cycle d'entrée, EI/RETI). Bascule maximum ~111 µs depuis le marqueur VBlank.
- Surcharge 2500 tours : 60 Hz 245 dus, 192 consommés, 53 en dette, 245 audio, zéro rendu ; 50 Hz 291 dus, 228 consommés, 63 en dette, 291 audio, zéro rendu. Le test s'arrête explicitement ; le frame skip ne peut pas résoudre une simulation qui dépasse seule son budget.

## Limites / décision
Retenir IM2 + bascule VBlank comme candidat natif, avec la variante BIOS comme référence de compatibilité. Ne pas activer sans qualification des zones RAM, slots/banking, autres sources IRQ, clavier/joystick et coexistence audio. Aucune mesure sur matériel réel ni validation vidéo du tearing. Les sections critiques testées sont courtes mais le budget réel dépend du renderer.

À 50 Hz, le rééchantillonnage donne 60 ticks nominaux par seconde (288 pour 240 VBlank), mais deux écritures PSG peuvent être espacées de seulement ~62 µs, au lieu de ~16.7 ms. C'est une cadence moyenne, PAS une reproduction de l'espacement musical d'origine. Une source temporelle plus fine doit être qualifiée avant de considérer la synchronisation audio 50 Hz résolue.

Prochaine étape : source audio 50/60 Hz à cadence régulière, validation de la contention IRQ et du banking sur un renderer natif indépendant, instrumentation du budget CPU/VDP et des échéances de présentation réelles.

Aucune modification de ROM ou code de jeu existant, aucun commit GitHub, aucune CI.
