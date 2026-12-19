# GNG14M — cloud, qualification des pilotes de boss (19 décembre 2026)

Base branche `development/gng05-spell16-cram`, head initial `2470b8d66c2f93acef7276da0ffc6b4f07c77c78`. **Aucun octet de jeu ni de renderer modifié.** Lot de diagnostic uniquement, sans nouvelle release ROM.

## Entrées et environnement vérifiés

- SMS v1.2 headerless : 262144 octets, SHA-256 `19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb`.
- GNG14L-dev : 1048576 octets, SHA-256 `54c2b16a705b9f1d55b696150c69bd5b5fe1ec520bc4dab1890b0157bd197619`.
- DevEnv-v1.1 ZIP : SHA-256 `fed9f9905ec46d7afb9459c017550460649cc406da162b6df0f46e87b2850571`.
- openMSX 22.0 lancé en C-BIOS_MSX2, ASCII8 avec `xvfb-run`; une exécution de smoke à 1 seconde simulée s'est terminée proprement.
- `z88dk-z80asm` présent ; `zcc` absent de l'archive. Le clonage Git shell est bloqué (DNS GitHub), donc les scripts du dépôt n'ont pas été lancés par un checkout et **doctor, validate-local, framework-check ne sont pas déclarés PASS**. Lecture et commit via le connecteur GitHub.

## Observations locales sur la ROM privée, sans écriture mémoire de gameplay

La route Tcl locale dérive de `dev_boss_combat_route.tcl` et garde le menu clavier. Elle journalise les acteurs (type, slot, position, deux octets d'état bruts), les cibles, X/Y joueur et touches. Les runs quittent au premier changement de zone, contrairement à `FOLLOW=1` du pilote original.

| Zone | REACH/JUMP_PERIOD | Acteur 4B | Première transition | Verdict |
|---|---|---|---|---|
| 05 | 32/96 | T1461 | 05→18 T1558 | **Victoire reproduite**, identique au résultat de qualification antérieur ; interlude 18→06 non rejoué dans cette route courte. |
| 07 | 20/32 (cibles originales) | absent | 07→00 T831 | Défaite, aucune victoire. |
| 07 | 20/32 (cibles 50/51 seulement) | absent | 07→00 T633 | Défaite plus précoce, exclusion de la cible 32 inefficace. |
| 07 | 20/8 (cibles originales) | absent | 07→00 T1754 | Survie prolongée, **aucune victoire**. |
| 08 | 20/8 (cible originale) | absent | 08→00 T2045 | Survie jusqu'à trois événements d'état brut, **aucune victoire**. |

Toutes les transitions sont observées, sans injection de PV, victoire ou phase. Les quatre chiffres des tests ci-dessus ne sont **pas** des métriques FPS. Les cycles RNG du menu et les effets de touches sont potentiellement différents de la ROM standard.

Le run zone05 (32/96) : X joueur dans [3918,3998] aux 25 échantillons de 60 ticks ; log SHA-256 `1d62c10dff226491e2e6308708276326074d7c43ced45fd142e06a77d04b16de`.

Le run zone07 (20/8) : X joueur dans [58,146] aux 29 échantillons ; acteur 4B jamais observé ; trois événements bruts au tick 1753 puis transition 07→00 T1754. Log SHA-256 `41d4aa65f29802fc466b5c2cc7bf48274e6f1e36774bfbe8f0180951532f96fe`. L'analyse de la géométrie/navigabilité et du changement de phases des acteurs est prioritaire. L'immobilisation à X≈146 n'établit pas à elle seule une collision erronée.

## Nouveau code et validation

`msx2/tests/experiments/gng13f/analyze_boss_route.py` accepte les journaux historiques `dev_boss_combat_route.tcl` ainsi que le format détaillé local. Il calcule acteurs vus, apparition de 4B, premier changement de zone, plage X et stagnation sur les points d'échantillonnage, en laissant les états bruts sans interprétation. Compilation Python (`py_compile`) PASS, exécution locale sur deux logs PASS. SHA-256 du script exécuté : `5a571f838f5a146e28402d59cb6c5d161fc7e52c81e4fa214b77a686a19a4cf2`. Il ne modifie pas la ROM ni les entrées.

## Arbre de décision

1. **Si une zone échoue** : recueillir la position joueur, les acteurs et les phases aux ticks de changement de comportement; reproduire sur SMS Gearsystem avec mêmes entrées et RNG/phase lorsque c'est techniquement possible.
2. **Si les acteurs SMS/MSX2 divergent** : identifier la première divergence, puis remonter au service Z80 original et corriger une seule cause prouvée.
3. **Si les acteurs sont conformes mais le pilote meurt** : tester des trajectoires clavier différentes, ciblage des parties vulnérables et positionnement de saut. Ne pas modifier le moteur pour masquer la défaite du pilote.
4. **Après victoire** : vérifier 4B, transition interlude puis zone suivante, sur DEV puis sur standard, et journaliser SHA des ROMs et traces.
5. **Seulement après qualification de la logique** : profiler VDP, CPU, publications SAT/décor et cadence logique, puis tester une optimisation isolée avec oracle non-régression.

Le run zone08 (20/8) se termine au tick 2045 en zone00, aucun acteur 4B, 34 échantillons X dans [3928,3998]. Log SHA-256 `4e5895480046f41b361ff04a21ec691ff79181f28574fc14d8aa0439e4ee4213`.

Archive locale `GNG14M-cloud-diagnostics.zip` SHA-256 `52bb2f104e4218021f5709077e332147dae6febb0495cd59131cbb8b1a4d3f31`, contient ROM DEV **inchangée**, trois journaux de diagnostic, analyseur et manifeste SHA. Archive privée livrée dans la conversation, jamais dans Git.

En attente : six boss 07/08/10/11/14/15, transitions avancées, CA20 transitoire T438, et qualification complète de l'environnement `zcc`. Aucun artefact privé publié dans GitHub.
