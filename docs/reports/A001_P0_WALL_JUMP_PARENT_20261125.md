# A001 — Contrôle du parent du changement de sondes latérales

- TASK_ID A001 · OWNER Agent A · STATUS première divergence isolée sur MSX2
- BASE_SHA main c471c408d962c957de08dd68f993d92bfb7f9112
- HEAD_SHA testé d4910d7fa53164f3cdc349b4813082c4d371449b
- DEPENDENCIES archive foot-probes commit 61f6893f1f33ddb45c8415210a315f47ba7975a1, SHA-256 0538798baa874c5b92722156d8e3d1cc3535500fec49cd82fff6047bbda80643
- LAST_UPDATE_UTC 2026-11-25 06:18:52 UTC

Le parent direct de d142c228614ade611bf958a173497ec4b9b04af7, 4c5a78cbb1101489a1eb45dc06cd901d423d285e, ne modifie que docs/coordination/CODEX_STATUS.md par rapport à d4910d7. Les ROM archivées d4910d7 représentent donc le même source exécutable, sans reconstruction du commit documentaire.

TESTS_EXECUTED. SHA-256, CRC, chemins, doublons, liens symboliques et manifeste exhaustif (36 entrées). Deux replays clavier du rapport A001_P0_WALL_JUMP_20261125.md sous openMSX 22.0 + C-BIOS_MSX2_64K, ROM tracées, SDL offscreen. 650 échantillons par mapper. Résultats ASCII8 et ASCII16 concordants.

EVIDENCE. Avant les sondes latérales, arrêt X16 à Y64, saut avec Espace 1,25 s jusqu'à Y13. Après d142c22, arrêt X14 à Y64, même pression maintenue sans départ. Après dégagement et Espace 0,6 s, les deux révisions sautent (X24/Y24 et X26/Y27). La première différence physique mise en évidence est la position de butée, avant la demande de saut. SHA-256 des traces parent ASCII8 6d6dc966084f358583ac44baa2d71d291575b009940ce91b4fccb3c334b8b655, ASCII16 58f2243c67130a61795fc91c0531d472576c2f5dd06743530d47c503e811a579.

NEXT_ACTION. Relever la sonde de tête lors de l'impulsion aux abscisses comparées et vérifier le comportement de référence SMS à la même paroi. L'hypothèse d'une interaction entre la butée et la collision verticale reste à vérifier. Sans nouveau build ni test Sony dans cette passe. H32 suspendu. Aucune Action.
