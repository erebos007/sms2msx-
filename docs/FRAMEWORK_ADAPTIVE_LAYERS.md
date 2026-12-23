# Cadence adaptative en couches

Module : `src/backend/msx2/adaptive_layers.inc`. Z80 pur, sans E/S ni BIOS, 225 octets de code environ et 20 octets de RAM. Compatible V9938 et V9958.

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
   - Demander la bascule de page, **puis** appeler `alay_heavy_end`.
   - Dans l'IRQ, basculer la page, **puis** appeler `alay_vblank`. Entre les deux, `alay_heavy_go` refuse tout pas : la page à dessiner est encore affichée.
   - Décor animé dessiné sur la page visible : définir `ALAY_DIRECT`. Pas de page à attendre.
7. Encadrer les chargements par `alay_suspend` et `alay_resume`.

## Mesures

openMSX, C-BIOS MSX2, 12 s par cas. Logique : 256 durées réelles d'un jeu SMS (fenêtre la plus chargée, 8 ms en moyenne, 15 ms au plus). Base : 2,5 ms. Le reste est une charge synthétique. Chaque case donne base / couche lourde, en images par seconde.

| Couche lourde | Tout ou rien | Couches | Couches, `ALAY_AGE=1` | Page visible, avec reprise |
|---|---:|---:|---:|---:|
| 8 ms | 42 / 42 | 50 / 35 | 50 / 35 | 50 / 45 |
| 12 ms | 34 / 34 | 50 / 24 | 47 / 27 | 50 / 33 |
| 16 ms | 28 / 28 | 50 / 20 | 36 / 25 | 39 / 26 |
| 20 ms | 23 / 23 | 47 / 17 | 27 / 21 | 28 / 22 |

Le tout ou rien attend lui aussi la bascule de page. Les ticks restent à la vitesse demandée dans tous ces cas, sans perte. Quatre rapports vérifiés : 50/50, 60/50, 60/60 et 50/60 (VBlanks/ticks).

**Choisir le réglage**

- Défaut (`ALAY_AGE=2`) : défilement et sprites d'abord.
- `ALAY_AGE=1` : favorise la couche lourde et réduit son retard. À préférer sans défilement.
- Reprise dans le même tick (si `alay_heavy_end` rend NZ) : utile seulement avec `ALAY_DIRECT`. Avec deux pages, elle n'apporte rien au réglage par défaut jusqu'à 8 ms et prend du temps à la base au-delà.
- Scène fixe entièrement en bitmap : le tout ou rien reste préférable.

Coût : IRQ 350 T, attente d'un tick déjà dû 161 T, `alay_base_go` 78 T, `alay_heavy_go` 108 T, attentes M1 comprises.

## Limites

- Si la logique seule dépasse durablement une image, l'âge de la couche lourde n'est plus borné (30 ticks après 20 ticks de 24 ms). Lire `alay_age` et refiger l'état.
- 40 ticks de 30 ms : 18 ticks perdus. `alay_lost` doit rester à 0 sur les parcours de qualification.
- Le module ne mesure pas le temps : il ne connaît que les VBlanks. La durée d'un pas est le retard maximal ajouté à la logique.
- Non essayé dans un jeu ni sur machine réelle.

## Test

    . DevEnv-v1.1/activate.sh
    export OPENMSX_USER_DATA="$OPENMSX_SYSTEM_DATA"     # si les BIOS viennent de DevEnv
    python3 tests/framework/test_adaptive_layers.py

Trois variantes volontairement fautives (manette lue hors file, couche lourde prioritaire, dessin avant la bascule) doivent être refusées par le test.
