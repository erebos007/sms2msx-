# GNG14L — service des files sources au tick logique

Candidat expérimental ASCII8 1 Mio SHA-256 `5fe77bc36121caf344c4cb7f3b4fc2cd88823b06ee71ea2cf1878adbc57747d5`, base GNG14K. Le budget 32 tuiles et le renderer de K restent actifs.

## Contrat et correction

Sur SMS 0684 est le service de transfert du VBlank. L'ordre est pose (C143/C135), CD3A, CA20 et C800. Les routines sources banque 0E 872F et 9D41 interrogent respectivement CD3A et CA20. Ces flags font partie du comportement des acteurs. Les reproductions K avec phase C049=110 et tirages R contrôlés divergent de SMS en zone 5 au tick 26 (CD3A), zone 11 au tick 32, zone 14 au tick 400 (CA20). La cadence variable des IRQ MSX2 provoque parfois la consommation des files au milieu d'un tick ou deux services entre ticks.

Essai 1 : compléter uniquement les ticks rattrapés sans IRQ, résultat insuffisant. Essai 2 : retirer le service source de l'IRQ pendant le tick puis le jouer à chaque fin de tick. Résultat exact sur les trois références source. Essai 3 retenu : E774 vaut 0 hors renderer général, 1 pendant la simulation ou après le service, 2 quand la simulation est terminée et attend le VBlank. L'IRQ appelle la routine source originale 0684 une seule fois après la fin de simulation, avant la publication graphique pour les ticks normaux. Le chemin rattrapé utilise le même service en fin de tick, et l'état 2 non consommé dispose d'un repli. La sortie de mode remet E774 à zéro. Les modes historiques conservent leurs services. Le programme utilise les 69 octets libres 7FAB..7FEF et 23 octets du chemin de registres VDP Sega déjà contourné par JP 0399 en 037C. Aucun changement de tables d'acteurs, collisions ou règles du jeu.

## Qualification

Source SMS v1.2 Gearsystem 3.9.27, phase de titre 75, départ C049=110, entrées et valeurs de R contrôlées dans l'oracle seulement. Comparaisons **byte-identiques** des acteurs et entrées sur 600 ticks chacune dans les zones 5/11/14 (1 800 ticks), y compris les reprises après mort en zones 5 et 11. Les flags CD3A/CA20/C800 sont exacts à 1 799 frontières sur 1 800. L’écart isolé est CA20 au tick 438 en zone 14 (SMS 0, MSX2 14), résorbé au tick 439, sans divergence d’acteurs jusqu’au tick 600. Sur les premiers 100/300/420 ticks, K avait 75/269/21 ticks d’acteurs divergents. L’oracle prolongé retourne un échec sur cet écart de flag, tout en rapportant la trace logique exacte. Dans les 20 zones générales, 24 000 ticks contrôlés : les variantes fin de tick et service avant publication produisent exactement les mêmes traces. Les 17 autres zones restent identiques à K, et 23 184 frontières de simulation dans une zone active présentent exactement un service source (14 sorties de mode et 782 frontières vers/depuis d'autres zones sont exclues de ce compteur). Les 20 parcours clavier de 1 200 ticks passent tous, huit dispatchs de boss PASS.

22 initialisations et 2 336 octets source exacts par zone, 243 pages exactes en défilement, 51 pages de sauts de caméra, tests quota 64 et débordement (44 pages chacun), pause/reprise zone 6, annulation CE active et replay partiel avec E774 revenu à zéro. Plantes zones 0 et 1 exactes (0/2 304 et 0/13 056 pixels erronés, traces identiques). Rejeu mouvement/pause/PSG 113 IRQ/2 s, six sorts 31/31/61/55/94/181 mises à jour PASS.

| Zone | Ticks/s K | Ticks/s L | Publications décor/s K | Publications décor/s L |
|---|---:|---:|---:|---:|
| 5 | 45,51 | 43,84 | 5,70 | 5,82 |
| 11 | 38,35 | 38,53 | 5,69 | 5,82 |
| 12 | 48,54 | 44,29 | 0,76 | 1,01 |
| 14 | 48,40 | 47,92 | 3,38 | 3,47 |

Le lot privilégie la fidélité aux comportements SMS. La cadence logique et les publications de décor restent distinctes. Les combats complets, transitions naturelles et validation physique restent ouverts.

## Reproduction

DevEnv activé, D chemin absolu de `games/GhoulsNGhosts`, BASE la ROM GNG14K privée. Depuis un répertoire de travail distinct :

```sh
python3 "$D/msx2/tests/experiments/gng13f/build_source_queue_cadence.py" "$BASE" gng-ascii8-s5.rom --ready
```

Les maps wide.bin et wide.map de K restent identiques; reprendre les commandes de [GNG14K](GNG-14K-WIDE-BUDGET.md). Pour les routes générales, `wide_gameplay_route.tcl` avec FIXED_INPUT=1 RNG_FIXTURE=1 FLAGS_LOG=1. Les routes sans ces variables restent des parcours clavier. `audit_wide_gameplay.py PREFIX --service-cadence` valide les services logiques et les entrées; `audit_source_queue.py SOURCE_PREFIX MSX_PREFIX` compare une référence SMS et ses flags. Générer la source à l'aide de `source_wide_cadence.py SMS ZONE TICKS PREFIX --rng-fixture --title-phase 75`. Annulation : `GNG_LOGICAL_QUEUE=1` dans `wide_cancel_probe.tcl`.

Prochain lot : isoler le CA20 transitoire au tick 438 et étendre les références SMS, puis qualifier les combats et transitions naturelles des niveaux avancés. En parallèle, profiler les tuiles de décor et les commandes VDP sans réintroduire de service source entre producteurs du même tick.
