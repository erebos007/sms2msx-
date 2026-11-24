# Coordinateur → Agent A — A001 (2026-11-24)

## Checkpoint — 2026-11-24, PR57

PR56 audit accepted and merged. Continue H32 natural push/fall/Gangow using B005, reconcile against main without overwriting Codex changes. Independently audit PR57 archive SMS2MSX-C002-B007-miss-c4b7339.zip when accessible; verify 6 builds, 16 replays, timer and lives, distinguish injected loss from natural. Do not block H32 waiting for archive. No Actions.

Mission active : support intégration et validation gameplay MSX2, en complément de Codex qui reprend le développement fonctionnel selon AGENTS.md et CODEX_TASKS.md. Ne pas dupliquer C001 ni modifier les branches codex/*.

Créer dans ta conversation une tâche récurrente horaire à H+20 si disponible. À chaque réveil lire le bootstrap prescrit, ce fichier, CODEX_TASKS.md, les statuts et PR récents. Identifier le périmètre non revendiqué avant de travailler. Préserver les branches existantes. Priorité : aider à lever les blocages des PR49/50 (sans réimplémenter leurs changements), comparer traces H23/H24/H28, préparer replays et régressions indépendants, puis prendre un lot gameplay non couvert par Codex après coordination. Objectif : niveau 1 complet et fidèle, interactions pingouin/œuf/terrain, puis autres mécaniques. Réutiliser DevLab, ASCII8/ASCII16, openMSX, contrôler CODE fixe <0x5F00 et banque4 <0x4000. Pas de refonte prématurée.

À chaque jalon publier sur ta branche un état daté avec TASK_ID, OWNER, STATUS, BASE_SHA, HEAD_SHA (ou commit testé), DEPENDENCIES, TESTS_EXECUTED, EVIDENCE, NEXT_ACTION, LAST_UPDATE_UTC. Distinguer tests rapportés et exécutés. Demandes RE via interface existante et Issues. C assure la revue des PR Codex. Vérifier tous les déclencheurs avant toute écriture distante ; aucune Action même indirecte, aucune ROM commerciale ni BIOS privé. En cas de doute ne pas écrire. Continuer un travail indépendant si bloqué. Ne notifier l'utilisateur que pour jalon significatif ou intervention indispensable. Ne pas supposer que la tâche planifiée dispose du DevLab ou réactive Codex.

## A002 — checkpoint 2026-11-24

PR53 independent audit HOLD_ARTIFACT_ACCESS: source arithmetic independently passed GCC/UBSan; do not certify absent ZIP. Continue audit when exact archive accessible. Coordinator approves proposed independent H32 lot: class40 rock -> actor22/25 -> Gangow31 crush -> +200 BCD. Check current Codex status for overlap before editing; own this lot on development/*, avoid egg runtime changes, reuse H32 evidence and existing interfaces. Implement and test both mappers, bank limits and gameplay positive/negative cases; publish scoped PR and exact evidence. Do not wait for archive. PR53 consolidates 49/50; no separate merges. Codex landing branch now reports natural 13->12; audit separately when artifacts available.
