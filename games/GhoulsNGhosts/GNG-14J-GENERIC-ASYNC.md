# GNG14J — renderer asynchrone des zones générales

Candidat expérimental ASCII8 1 Mio, SHA-256 `9a7e0a1d8b831b2ff053dd9b2ad3b7652a864b6f8286810db3851e7607f6cf9a`. Base GNG14I. Le renderer bitmap spécialisé des zones 0 et 1 coexiste avec le renderer de tuiles SCREEN5 des zones 2 à 21. Le lot optimise ce deuxième chemin commun, sans modification de la logique SMS.

## Ordonnancement

- Le HMMM transfère le recouvrement vers la page cachée. Le CPU dessine simultanément les bords disjoints, avec les déplacements horizontaux, verticaux et diagonaux (plusieurs tuiles, bouclage).
- Les tuiles modifiées dans le recouvrement sont figées dans des descripteurs de quatre octets en VRAM page 1 (`8000..81FF`). La simulation peut continuer avec une caméra logique différente de l'origine affichée. Les sprites sont compensés à leur publication SAT.
- Après CE=0, lecture par blocs de huit descripteurs (`src/backend/msx2/vdp_vram_job_read.inc`), replay et publication. Les nouvelles modifications restent en attente. Au-delà de 128 descripteurs, repli synchrone. La sortie de mode vide la commande active avant annulation.
- La FIFO de commandes bitmap R32..46 (`vdp_descriptor_queue.inc`, prototype séparé) a produit 438 commandes exactes. Les gains sont mixtes sur les deux premiers couloirs, elle reste hors du candidat. Le benchmark SCREEN4 sur les variantes de tuiles des autres zones indique une perte minimale de 6,73 à 21,89 % des pixels. Conserver SCREEN5.

## Qualification openMSX

22/22 initialisations, 2 336 octets source exacts par zone. 20/20 zones générales contrôlées en défilement, 244 captures de page exactes, 311 copies différées et 4 131 descripteurs figés/rejoués. 32 sauts de caméra synthétiques dans quatre zones, 52 captures exactes. Débordement forcé de la file et changement de mode pendant CE actif contrôlés. Les traces et pixels des plantes sont exacts (zones 0/1, 0/2 304 et 0/13 056 erreurs), six sorts et test de base PASS.

| Zone | GNG14I ticks/s | GNG14J ticks/s |
|---|---:|---:|
| 2 | 40,83 | 55,54 |
| 3 | 21,11 | 35,23 |
| 5 | 14,00 | 42,24 |
| 7 | 20,79 | 48,28 |
| 11 | 22,87 | 34,29 |
| 13 | 21,88 | 44,73 |
| 15 | 51,96 | 52,04 |

Ticks logiques (PC 1984), relevés sur les mêmes scénarios instrumentés. Les zones 16..21 restent près de 60 ticks/s sur leurs scénarios essentiellement stationnaires. Sur les premières zones, 55,40/55,99 ticks/s et 16,02/18,29 SAT/s, pages et cellules contrôlées. Validation des autres zones par injections/défilements contrôlés et non par parcours naturel intégral. Pause/reprise des zones générales et matériel réel restent à qualifier.

## Reproduction

Utiliser le DevEnv et le témoin privé GNG14I. Depuis un répertoire de travail distinct, `D` est le chemin absolu de `games/GhoulsNGhosts` et `SMS`/`BASE` pointent vers les fichiers privés. Le rebuild est byte-identique, l'assemblage sans options est identique au wide historique (897 octets).

```sh
python3 "$D/msx2/tests/experiments/gng13f/build_wide_async.py" "$BASE" gng-ascii8-s5.rom --multi --fast --deferred --queue
python3 "$D/levels.py" "$SMS" zone-source
mkdir -p timing
export GNG_VERIFY_DIR="$PWD" GNG_ZONE_TIMING_DIR="$PWD/timing"
export WIDE_DEFER_ENTRY=0x84e1 WIDE_QUEUE_DRAIN=0x8879 WIDE_SPRITE_DELTA=0x8575
python3 "$D/msx2/zones.py" zone-source ASCII8 -s5
python3 "$D/msx2/zones.py" zone-source ASCII8 -s5 --all-scroll
python3 "$D/msx2/zones.py" zone-source ASCII8 -s5 --jumps
```

Débordement : ajouter `WIDE_QUEUE_OVERFLOW=0x8805` au test `--scroll`. Test de cycle de vie `wide_cancel_probe.tcl` (LOG requis). Première paire de zones : reprendre les oracles du rapport GNG14I.

## Suite

Amortir le replay des tuiles modifiées sur plusieurs fenêtres VBlank, en préservant la page immuable, l'ordre de publication et la compensation de caméra. Mesurer en priorité les zones 3 et 11. Étendre les parcours naturels, les acteurs et le cycle pause/reprise des zones générales avant de qualifier la jouabilité complète. Les primitives VDP resteront communes, les adaptateurs de données dépendront du jeu.
