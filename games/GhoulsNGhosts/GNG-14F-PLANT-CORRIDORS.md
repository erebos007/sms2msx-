# GNG14F — plantes des deux couloirs SCREEN5

Base GNG14B. Le propriétaire constate que le corps des plantes reste erroné dans le second couloir. Le replay zone1 `JUMP_PERIOD=35 TICKS=2400` reproduit le défaut à partir du tick786, acteur 0B à C500, code SMS banque03 99C7→5E7C. Deux causes supplémentaires: le dispatcher 9D00 exclut la zone1, et des lignes de destruction émettent les noms 30..33/39..3B, avec attr 01 ou 03 (flip horizontal). Le scroll vertical peut aussi placer les lignes à Y=105/113, auparavant rejetées.

La routine traite désormais les deux couloirs, les sept noms supplémentaires, les flips, les Y impairs, le changement de R14 à Y128 et le clipping vertical. Motifs source 193..1A9 identiques dans les deux banques de décor, palette différente pour l'indice13 (115 pixels source concernés). Atlas distincts B700..BABF et BB00..BEBF. Le code SMS et les collisions ne changent pas.

| Contrôle | GNG14B | GNG14F |
|---|---:|---:|
| Zone0, 6 lignes, pixels incorrects | 0/2304 | 0/2304 |
| Zone1, 33 lignes (dont 30 tuiles de destruction, 18 inversées) | 8462/13056 | 0/13056 |

Traces logiques identiques sur 1000/2400 ticks. Fixture 190 cas de clipping, 24 903 680 octets VRAM exacts. Rejeu naturel mouvement/pause/PSG PASS (112 IRQ en 2 s). Les autres zones et le retour hors champ après rechargement terrain complet restent à qualifier.

Rebuild privé `build_plant_corridors.py GNG14B SMS GNG14F`, SHA-256 `6ed50f09457c599584e877620db4be00cb10d7265a7d58afb9c1483d0712fa15`. Rejouer `plant_rows_route.tcl` avec GNG_PLANT_AUDIT=1, ZONE=0 ou ZONE=1 avec JUMP_PERIOD=35 TICKS=2400; `audit_plant_corridors.py SMS BASE_PREFIX CANDIDAT_PREFIX`. ROM locale `GNG14F-test.rom`.
