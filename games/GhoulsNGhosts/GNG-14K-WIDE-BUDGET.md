# GNG14K — budgets VRAM et qualification des zones générales

Candidat expérimental ASCII8 1 Mio, SHA-256 `bc3b550d528272f149b750a71f298a21b496ff330964951010f98d895b193640`. Base GNG14I, témoin GNG14J. Le rebuild de GNG14J et l'assemblage wide sans options restent byte-identiques aux témoins.

## Lot

- Replay des descripteurs du décor plafonné à 32 tuiles par callback, avec quatre blocs VRAM de huit et curseur persistant. La page cachée reste immuable jusqu'à la dernière tuile. En cas de débordement (>128), le chemin synchrone est conservé.
- Parcours des attributs de la PNT optimisé pour les cellules propres, calcul de la colonne à partir du compte restant. Transfert des lignes ordinaires par paires de scanlines.
- Quotas 4/8/16/24/32 mesurés. Un petit quota augmente généralement les ticks mais réduit les publications de décor. Le stockage préalable des bords disjoints a également été essayé, sans gain global de publication. Retenir 32 pour ce candidat. En zone 13, un job réel de 50 tuiles est réparti sur deux callbacks (32 puis 18, ticks 476/477, IRQ 76/77). Le test forcé de 64 tuiles confirme également deux callbacks.

## Mesures openMSX

| Zone | Ticks/s J | Ticks/s K | Publications décor/s J | Publications décor/s K |
|---|---:|---:|---:|---:|
| 2 | 55,54 | 58,10 | 2,71 | 2,81 |
| 3 | 35,23 | 37,90 | 5,33 | 5,66 |
| 5 | 42,24 | 45,51 | 5,62 | 5,70 |
| 10 | 42,12 | 45,09 | 3,99 | 4,09 |
| 11 | 34,29 | 38,35 | 6,44 | 5,69 |
| 12 | 44,10 | 48,54 | 0,89 | 0,76 |
| 13 | 44,73 | 48,22 | 4,36 | 4,07 |

Même scénario de défilement contrôlé qu'en GNG14J. Les publications décor incluent les mises à jour et bascules observées au RET de flip, indépendamment des publications SAT. Les gains sont mixtes sur le rythme d'affichage. 22 initialisations et 2 336 octets source exacts par zone, 243 pages exactes en défilement des 20 zones générales, 4 110 descripteurs figés/rejoués. 32 sauts de caméra, 50 pages exactes. Débordement, file de 64, annulation pendant CE actif et annulation après un replay partiel réussis. Pause/reprise effective au clavier en zone 6. Plantes zones 0 et 1 exactes (0/2 304 et 0/13 056) et traces identiques au témoin plante. Test naturel mouvement/pause/PSG PASS (113 IRQ/2 s). Six sorts PASS 31/31/61/55/94/181 mises à jour.

## Jouabilité avancée et contrat logique

Chaque zone 2..21 démarre par une sélection unique du numéro de zone au chargement, puis 1 200 ticks avec déplacement gauche/droite, saut et tir au clavier (24 000 ticks, X et Y évoluent, aucune erreur de répertoire de motifs). Les huit scénarios de boss 2/5/7/8/10/11/14/15 passent le dispatcher d'acteurs d'origine. Il ne s'agit pas de victoires complètes. La zone 7 revient au début du jeu sur son scénario, les autres restent dans leur zone de départ.

Deuxième oracle : mêmes entrées à chaque tick 1984, mêmes valeurs du registre R exclusivement lors des 14 instructions `LD A,R` identifiées dans la ROM SMS v1.2. Les tirages ne sont pas modifiés dans la ROM livrée. Traces acteurs exactes GNG14J/GNG14K dans 17 des 20 zones. Trois divergences subsistent : zone 5 tick 42 C686, zone 11 tick 270 C693, zone 14 tick 400 C6B0. En zone 5, le code SMS banque 0E 872F lit `CD3A` et retourne tant que la file est occupée. Au tick 41, CD3A=1 sur J, 0 sur K. En zone 14, la porte SMS banque 0E 9D41 lit `CA20` (14 sur J, 0 sur K au tick 399). La cadence de service des files sources dépend encore des VBlank et peut donc influencer le comportement d'acteurs. La zone 11 reste à remonter jusqu'à la porte source. Arthur reste exact sur les 1 200 ticks dans les zones 11 et 14, mais diverge en zone 5 à partir du tick 73. Garder J comme témoin; K reste un candidat de performance, et la qualification intégrale de la logique et des niveaux reste ouverte.

Les sondages Gearsystem 3.9.27 sur SMS, zones 5/11/14 (90/300/420 ticks), observent des écarts de 1 ou 2 IRQ entre ticks, jamais 0. Une occupation CD3A en zone 5, aucune de ces trois files aux points de mesure en zone 11, 55 ticks CA20 occupé en zone 14. La phase de départ C049 est différente (125 sur SMS, 110 sur MSX2), ce qui en fait des contrôles de cadence. Le test `source_wide_cadence.py` permet de les répéter (SMS, zone, nombre de ticks, préfixe de sortie, option `--rng-fixture` ; GEARSYSTEM_BIN pour sélectionner l’exécutable, compatible Windows). **Alignement trouvé : `--title-phase 75` donne C049=110 et les cinq premiers ticks de la zone 5 byte-identiques à K, avec RNG contrôlé.** Reprendre les comparaisons SMS longues avec cette phase avant de modifier le service des files.

## Reproduction et suite

DevEnv activé, `D` est le chemin absolu de `games/GhoulsNGhosts`, `BASE` la ROM privée GNG14I et `SMS` la ROM source privée v1.2. Depuis un répertoire de travail distinct :

```sh
python3 "$D/msx2/tests/experiments/gng13f/build_wide_async.py" "$BASE" gng-ascii8-s5.rom --multi --fast --deferred --queue --quota=32 --plan-fast --walk-fast --pair-lines
python3 "$D/levels.py" "$SMS" zone-source
mkdir -p timing
export GNG_VERIFY_DIR="$PWD" GNG_ZONE_TIMING_DIR="$PWD/timing"
export WIDE_DEFER_ENTRY=0x84fc WIDE_QUEUE_DRAIN=0x888b WIDE_WINDOW_ENTRY=0x887f WIDE_QUOTA=8 WIDE_SPRITE_DELTA=0x8575
python3 "$D/msx2/zones.py" zone-source ASCII8 -s5
python3 "$D/msx2/zones.py" zone-source ASCII8 -s5 --all-scroll
python3 "$D/msx2/zones.py" zone-source ASCII8 -s5 --jumps
WIDE_QUEUE_OVERFLOW=0x8805 WIDE_DIRTY_ROWS=4 WIDE_DIRTY_COLUMNS=16 python3 "$D/msx2/zones.py" zone-source ASCII8 -s5 --scroll
WIDE_QUEUE_OVERFLOW=0x8805 python3 "$D/msx2/zones.py" zone-source ASCII8 -s5 --scroll
python3 "$D/msx2/bosses.py"
```

`WIDE_QUOTA=8` est la taille du bloc lu par l'oracle, `--quota=32` le budget effectif par callback. Routes `wide_gameplay_route.tcl` via `tests/framework/openmsx_session.py` (ZONE=2..21, LOG=$PWD/keyboard-zN, TICKS=1200, QUEUE_WINDOW=0x887f). Pour le second oracle, FIXED_INPUT=1 RNG_FIXTURE=1 et deux jeux de traces, préfixes `fixed-J` et `fixed-K`. `audit_wide_gameplay.py PREFIX --reference REF_PREFIX` indique les divergences au tick près et retourne un statut non nul si elles existent. Pause `TEST_PAUSE=1`. Annulation `wide_cancel_probe.tcl`, `WIDE_CANCEL_ENTRY=0x84fc` puis `WIDE_CANCEL_ENTRY=0x887f WIDE_CANCEL_PARTIAL=1`.

Prochain lot : étudier `0684`/`0692` (priorité pose, CD3A, CA20, C800) et `pacing.asm` (service 06A0 lors des ticks rattrapés). Mesurer sur SMS les portes CD3A/CA20 et la cadence de leur service; découpler les transferts sources de l'affichage, sans changer l'ordre logique des producteurs/consommateurs. Rejouer les trois traces divergentes puis effectuer de vrais combats complets et transitions avancées. Les mesures physiques restent ouvertes.
