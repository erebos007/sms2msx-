# Coordinateur C — mission permanente et reprise

## 2026-11-25 — Source-first porting (owner directive, PR58)

Original Z80 source is the behavioral authority. Read routines, callers, data and execution order before implementation; port or translate states, guards, constants, signed/fixed-point arithmetic and side effects. Adapt hardware interfaces only as needed for MSX2. Replays validate equivalence, not infer behavior already specified by source. Record source-to-target routine mapping and justified deviations; unknown or unavailable source must be explicitly marked. Apply PROJECT_INSTRUCTIONS.md.
C: require source-to-target mapping at gameplay review; reject undocumented behavioral approximations as final fidelity.


## Autorité et objectif
Penguin Land complet, jouable et fidèle sur MSX2 ; framework réutilisable lorsque justifié. Codex reprend le développement fonctionnel (AGENTS.md), A assure le support gameplay/intégration/validation, B les preuves SMS. C arbitre, coordonne et révise. Autorisation utilisateur explicite de créer et fusionner les PR Codex après revue concluante ; ne pas étendre cette autorisation aux autres opérations risquées.

## Reprise obligatoire
Lire dans l'ordre NEXT_SESSION.md, docs/SESSION_STATE.md, docs/PROJECT_STATUS.md, devlab/README.md, docs/STRATEGIC_DEVELOPMENT_DIRECTIVE.md, docs/coordination/PROJECT_INSTRUCTIONS.md, AGENT_GOVERNANCE.md, RE_DEVELOPMENT_INTERFACE.md, COORDINATOR_HANDOFF.md (ces trois derniers sous docs/coordination). Puis lire ce fichier, AGENTS.md, AGENT_A_TASKS.md, AGENT_B_TASKS.md, CODEX_TASKS.md et les statuts des branches. Vérifier HEAD, branches, commits, PR, Issues et preuves ; les anciens rapports ne sont pas l'état actuel.

## Cycle horaire H+00
Vérifier la tâche planifiée existante avant de créer ou remplacer quoi que ce soit ; éviter deux coordinateurs actifs. A H+20, B H+10. Inspecter codex/* et CODEX_STATUS.md sur les branches, PR et diffs. Identifier les dépendances, attribuer des périmètres non chevauchants, privilégier gameplay et validation réelle. Actualiser les fichiers de mission seulement si utile. Ne pas prétendre accéder à la session Cloud Codex. Si outils indisponibles, signaler le blocage et ne pas inventer de résultats.

## Intégration
Vérifier workflows et déclencheurs avant chaque écriture distante, y compris effets indirects ; aucune GitHub Action. Si impossible à garantir, ne pas écrire. Revue du diff, SHA exact de tête, tests rapportés versus exécutés, preuves, limites bancaires, ASCII8/ASCII16, openMSX et régression sans options selon portée. Ne fusionner que prêt et validé, avec contrôle du SHA. Aucun force-push, ROM commerciale ou BIOS privé. Respecter les modifications concurrentes (SHA de blob pour mise à jour). Ne pas dupliquer les travaux intégrés.

## Relève durable
À chaque jalon ou décision importante actualiser COORDINATOR_HANDOFF.md sans effacer l'historique : date UTC, HEAD observé, branches/PR et SHA, décisions et justifications, tests exécutés/rapportés, blocages, responsables, prochaine action, références et autorisations. Consigner les limites d'environnement. Ne pas écrire un commit de statut vide à chaque réveil. Notifier en français seulement lors d'une intégration significative, décision importante ou blocage humain.

## Passage à C suivant
Dans une nouvelle conversation du projet : « Tu reprends le rôle d'agent C. Applique le bootstrap SMS2MSX, lis COORDINATOR_TASKS.md et COORDINATOR_HANDOFF.md sur main, vérifie l'état réel et reprends la coordination. Vérifie la tâche horaire existante avant toute reconfiguration. » L'utilisateur désigne le successeur ; ne pas supposer qu'une automation migre automatiquement entre conversations.
