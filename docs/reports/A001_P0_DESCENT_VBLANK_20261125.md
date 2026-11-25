# A001 — Dépassement VBlank pendant la descente naturelle

- TASK_ID A001 · OWNER Agent A · STATUS dépassement reproduit
- BASE_SHA f64c771675d5c885d96cb19ae07b5475c6ee4ffa
- HEAD_SHA d142c228614ade611bf958a173497ec4b9b04af7
- DEPENDENCIES archive side-probes 61f6893, SHA-256 ce560bb551ce1399de42474070382d1a421b43381ad9df67e7977d4c8f154687
- LAST_UPDATE_UTC 2026-11-25 07:21:11 UTC

TESTS_EXECUTED. Deux replays clavier C-BIOS MSX2 64K/openMSX 22.0 sur les deux ROM tracées archivées. Reprendre penguinland_natural_descent_replay.tcl et ajouter avant puts trois lectures mémoire D80Bh, DEC9h et DECAh. D80Ah/D80Bh donnent le compteur 16 bits des dépassements, DEC9h/DECAh le premier frame_count enregistré (_first_vblank_miss dans les deux maps). Aucun capteur ne modifie la RAM.

EVIDENCE. 700 lignes, traces identiques sur ASCII8/ASCII16, SHA-256 85b72c4670c49bbc0cc227c7f081632c3d68d50c79d7b44db77f2edc685719ca. Caméra 0→1 au premier échantillon non nul d'indice 429 (base zéro), premier changement de ligne PNT affichée à 447, dépassement visible à 460. Le premier frame_count enregistré est 308 (0134h). À l'échantillon 460, joueur au sol X190/Y128, caméra +16 px, deux lignes de caméra et aucune défaillance du scheduler dans la télémétrie. Le compteur reste à 1 en fin de replay.

NEXT_ACTION. Relever le coût par phase autour du frame_count 308 (transfert PNT, SAT et autres travaux de VBlank) sur le candidat de correction Codex. Cette mesure établit la chronologie échantillonnée, sans isoler l'opération responsable. Le contrôle SMS à la paroi reste dépendant de l'oracle B. Les replays Sony et la recompilation restent ouverts. H32 suspendu. Aucune Action.
