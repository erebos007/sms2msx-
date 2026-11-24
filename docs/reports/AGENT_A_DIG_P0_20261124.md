# Agent A — Creusement de la plateforme de départ · 2026-11-24

- TASK_ID A-P0-PLAYER · OWNER Agent A · STATUS PASS local du creusement et de la descente, acceptation visuelle ouverte.
- BASE_SHA main `d1b6a9643c47e435272d28f6d753271fcb4cd571` · HEAD_SHA testé `cc136aac2ed7ec43e24ea64ba71b6057cdf108f2`.
- DEPENDENCIES DevLab précompilé, source SMS privée locale. Snapshot précédent mis à jour avec les six fichiers opérationnels du delta GitHub et blobs vérifiés. Pas de comparaison binaire au ZIP distribué.
- TESTS_EXECUTED `SMS2MSX_B2_LIVE=1 SMS2MSX_EGG_PLAYABLE=1 sh tools/mapper/build_level01_playable.sh` pour ASCII8 et ASCII16. openMSX C-BIOS MSX2 64K, deux replays par mapper avec `tests/openmsx/penguinland_dig_platform_replay.tcl`. Le contrôle retire uniquement les deux événements Ctrl. Démarrage standard et entrées clavier, 350 échantillons par replay.
- EVIDENCE à X112, le cas Ctrl passe de Y64 à Y80 et termine au sol, valeurs PNT VRAM 814Eh/816Eh de 1/3 à 25/27 après les étapes intermédiaires. Le contrôle termine à X112/Y64, PNT 1/3 sur toute la fenêtre. Résultat identique pour les deux mappers, aucune erreur du scheduler observée. Caméra à 0. CODE fixe 5D73h / 5D54h, banque 4 CODE+RODATA 3928h en ASCII8.
- SHA-256 ROM ASCII8 `12ed6568a1f9013fc72a7ee47ddd3cc24d2342c02cc5d5082b17d90f128f1ee6`, ASCII16 `a617ed8ed387cc78bd52a1ecfb11705de4a0126b76f6ef4675357f451faf886b`.
- NEXT_ACTION tester une descente avec défilement et comparer les acteurs à la SMS. Le sprite provisoire reste dans le source. H32 en attente du socle joueur.
- LAST_UPDATE_UTC 2026-11-24. Cinq workflows manuels vérifiés sur main et la branche Agent A. Aucun binaire publié.
