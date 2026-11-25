# A001 — Contrôle indépendant du déplacement P0

- TASK_ID A001 · OWNER Agent A · STATUS validation partielle, fidélité SMS ouverte
- BASE_SHA main c471c408d962c957de08dd68f993d92bfb7f9112
- HEAD_SHA testés dc2fa8bc328122fd291695b45589eb0ad2a558f4 et 9ed946f65f193a58f4491379a7d2ad3bd81b964f
- DEPENDENCIES archives Git épinglées 448bc6f4e94745120f3057cc9bfac6536c7ee6a4 et b939db5626aed0778fb2c1606ff0a9346de04ed3, oracle B013 c69edaf
- LAST_UPDATE_UTC 2026-11-25 00:23:23 UTC

## Tests exécutés

SHA-256 des ZIP conforme aux empreintes publiées (walk 0683fe06675b105079429a8c62d4437bb8263399a666572538774080fd0f53ad, jump 46bfecdc7adb0a22dcc08906a6082bd1ba1a039dadbb7f97e49f30c2b417631d). CRC, chemins, doublons, liens symboliques et SHA-256 de 40 et 37 entrées contrôlés avant extraction.

Six replays indépendants sur les ROM tracées archivées avec openMSX 22.0, C-BIOS_MSX2_64K, `-cart ROM -romtype ascii8|ascii16 -script TCL`, SDL offscreen. `PROBE_OUT` désigne la sortie et, pour le saut, `PLAYER_VY_ADDR` provient du symbole `_pl_player_vy_fp` de la map du mapper. Démarrage normal, entrées clavier, lectures de traces.

- dc2fa8b, walk 2/2 et dig 2/2, scripts `penguinland_walk_animation_replay.tcl` et `penguinland_dig_platform_replay.tcl`. Marche X initial 128, minimum 80, final 126, six valeurs du motif SAT échantillonné. Après creusement, X112 et Y80 après départ Y64, VRAM échantillonnée 25/27. Caméra à 0 dans ce scénario. Premiers écarts par rapport aux traces producteur dans la fenêtre des entrées, échantillons walk 54/53 et dig 59/53 (base zéro, ASCII8/ASCII16). Résultats fonctionnels reproduits, traces différentes.
- 9ed946f, jump 2/2, `penguinland_jump_impulse_replay.tcl`. 2200 échantillons par mapper, départ Y64, minimum Y43 pour l’appui court et Y14 pour l’appui long, Vy min -864 (8.8 brute), retour Y64 et contact au sol. Première différence avec le producteur dès l’échantillon zéro sur le compteur, 87 contre 105. SHA-256 des traces locales ASCII8 0d5859e0a089a78a08636be72d1b6744e0b90a552c881676b616bf7c9e6b74fb et ASCII16 ca69f6847d928ccc119e33be7dc0419e61fcc47afbbaef17698c1aa75ca87b95.
- Lecture des maps tracées 9ed946f, fins CODE fixes 5DE4h/5DC5h et banque 4 CODE + RODATA 3EC6h sur les deux mappers, marge 314 octets jusqu’à 4000h.

Recompilation à SHA exact, replay Sony, comparaison visuelle SMS/MSX2 des ancres et des motifs initiaux/dynamiques B013 encore ouverts. La descente de 16 pixels valide le trou supérieur sur dc2fa8b. La descente prolongée et le scrolling restent à tester.

NEXT_ACTION Recompiler 9ed946f avec le DevLab précompilé, puis comparer un replay normal-start SMS/MSX2 avec ancres et descente prolongée, en alignant sur les événements gameplay. H32 reste suspendu selon main. Aucun changement runtime, aucune Action.
