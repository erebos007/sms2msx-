# Cadence adaptative en couches

Module : `src/backend/msx2/adaptive_layers.inc`. Z80 pur, sans E/S ni BIOS, 225 octets de code et 21 octets de RAM. Compatible V9938 et V9958.

Il s'ajoute à `adaptive.inc` et à `src/core/clock.asm`, qui ne changent pas. **Penguin Land et Ghouls'n Ghosts ne sont pas migrés.**

## Ce qui change

| | `adaptive.inc`, Penguin Land | Couches |
|---|---|---|
| Image trop chère | Tout le rendu est sauté | La couche lourde attend, défilement et sprites continuent |
| Retard | Abandonné ou resynchronisé | Rattrapé jusqu'à 8 ticks ; au-delà, compté dans `alay_lost` |
| Manette en rattrapage | Dernier état | Une lecture mémorisée par tick |
| Chargement | Crée une dette | Horloge suspendue, son toujours servi |

La règle de fond ne change pas : on saute des présentations, jamais des ticks. Aucun état n'est interpolé.

## Branchement

1. `alay_init` avec B = VBlanks/s et C = ticks/s de la version SMS reprise.
2. Dans l'IRQ VBlank : `alay_vblank` avec A = manette. Servir le son autant de fois que la valeur rendue.
3. Remplacer l'attente d'image du jeu par `alay_tick_wait`. Donner la manette rendue à la lecture d'origine, qui calcule ses propres fronts.
4. Après la logique, faire **toujours** les envois dont l'état dépend : table de noms, colonne entrante, tuiles.
5. `alay_base_go`, puis défilement et sprites si NZ.
6. Couche lourde par pas d'environ 1 ms : `alay_heavy_begin`, `alay_heavy_go`, `alay_heavy_end`. Dessiner depuis un état figé et ne montrer qu'une page complète.
7. Encadrer les chargements par `alay_suspend` et `alay_resume`.

## Mesures

openMSX, C-BIOS MSX2, 12 s par cas. Logique : 256 durées réelles d'un jeu SMS (fenêtre la plus chargée, 8 ms en moyenne, 15 ms au plus). Base : 2,5 ms. Le reste est une charge synthétique.

| Couche lourde | Tout ou rien | Couches : base | Couches : lourde | Âge maximal |
|---|---:|---:|---:|---:|
| 8 ms | 47,4 images/s | 50,2 | 39,8 | 2 ticks |
| 12 ms | 36,4 | 50,2 | 25,6 | 2 |
| 16 ms | 28,8 | 50,1 | 20,9 | 2 |
| 20 ms | 23,8 | 49,5 | 17,8 | 2 |

Les ticks restent à la vitesse demandée dans tous ces cas, sans perte. Quatre rapports vérifiés : 50/50, 60/50, 60/60 et 50/60 (VBlanks/ticks).

**Le compromis** : la couche lourde perd jusqu'à 30 % de sa cadence, car le défilement et les sprites passent devant à chaque tick. Pour une scène fixe où tout est en bitmap, le tout ou rien reste préférable.

## Limites

- Si la logique seule dépasse durablement une image, l'âge de la couche lourde n'est plus borné (28 ticks sur 20 ticks de 24 ms). Lire `alay_age` et refiger l'état.
- 40 ticks de 30 ms : 18 ticks perdus. `alay_lost` doit rester à 0 sur les parcours de qualification.
- Le module ne mesure pas le temps : il ne connaît que les VBlanks. La durée d'un pas est le retard maximal ajouté à la logique.
- Non essayé dans un jeu ni sur machine réelle.

## Test

    . DevEnv-v1.1/activate.sh
    export OPENMSX_USER_DATA="$OPENMSX_SYSTEM_DATA"     # si les BIOS viennent de DevEnv
    python3 tests/framework/test_adaptive_layers.py

Deux variantes volontairement fautives (manette lue hors file, couche lourde prioritaire) doivent être refusées par le test.
