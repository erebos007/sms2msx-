# SMS2MSX — Gouvernance multi-agents

**Référence :** `erebos007/sms2msx-`, branche `main`.  
**Statut :** intégré à `main` par la [PR #5](https://github.com/erebos007/sms2msx-/pull/5) ; évolutions par revue ciblée.  
**Objectif stratégique :** framework réutilisable de portage SMS→MSX2 ; Penguin Land est le premier portage de validation.

## Rôles et périmètres

| Rôle | Responsabilité | Livrable |
|---|---|---|
| **A — Développement MSX2** | Moteur, intégration, gameplay, tests, ROM et mesures | ROM testables, code, rapports et SHA-256 |
| **B — Reverse engineering SMS** | Désassemblage, RAM/ROM, gameplay original, formats, extracteurs | Fiches vérifiées, outils, commits et PR ciblées |
| **Coordinateur** | Priorités, dépendances, arbitrages, qualité, continuité | Plan de jalons, décisions, relève et revue des PR |
| **Utilisateur** | Décisions stratégiques, autorisations requises, validation sur matériel | Arbitrages et acceptation |

L'agent doit identifier son rôle à chaque reprise. Une session ne s'attribue pas spontanément le rôle d'un autre agent.

## Branches et intégration

- `main` est la source de vérité du code **intégré**, non des travaux en cours.
- B travaille sur `research/penguinland-sms-re`.
- A conserve son périmètre de développement ; sa stratégie de branchement doit être confirmée avant de lui imposer une nouvelle branche.
- Les documents globaux sont modifiés par l'intégrateur désigné, après coordination ; ne pas écraser les contributions concurrentes.
- Commits atomiques, références aux Issues, PR courtes et limitées à un résultat cohérent.
- Ne pas fusionner automatiquement la branche B entière ; examiner la PR, les preuves, les changements et les risques.
- A peut consulter des découvertes B non fusionnées si le commit exact et le caractère provisoire sont indiqués.
- Pas de `push --force` sur l'historique partagé, pas de GitHub Action sans autorisation appropriée.
- Les opérations distantes significatives, fusions et publications restent soumises aux règles d'autorisation applicables.

## Propriété documentaire

| Document | Responsable de contenu | Règle |
|---|---|---|
| `PROJECT_INSTRUCTIONS.md` | Coordinateur | Stable, modification revue |
| `AGENT_GOVERNANCE.md` | Coordinateur | Stable, modification revue |
| `RE_DEVELOPMENT_INTERFACE.md` | B (preuves), A (besoins), coordinateur (arbitrage) | Interface vivante ; PR pour synchroniser avec main |
| `COORDINATOR_HANDOFF.md` | Coordinateur | Mise à jour aux jalons et décisions |
| `NEXT_SESSION.md`, `SESSION_STATE.md`, `PROJECT_STATUS.md` | Intégrateur désigné | Consolider les états, ne pas perdre l'historique |
| Rapports RE et scripts RE | B | Branche RE, PR ciblées |
| Runtime, tests et rapports MSX2 | A | Ne pas modifier depuis B sans accord |

## Contrat A ↔ B

1. A exprime ses besoins bloquants en Issue : scénario, comportement SMS attendu, fidélité nécessaire, entrée/test, urgence.
2. B répond par une fiche : banque/adresse, constantes, structures, pseudocode, preuves statiques/dynamiques, confiance, inconnues, commit.
3. B publie au fil de l'eau et ouvre une PR lorsqu'un lot cohérent est vérifié ; le désassemblage complet n'est pas un préalable.
4. A privilégie les spécifications fusionnées ; les hypothèses restent explicitement provisoires.
5. Le coordinateur arbitre les conflits de priorité et vérifie les écarts SMS/MSX2.

**Référence de suivi :** `docs/coordination/RE_DEVELOPMENT_INTERFACE.md`. Ne pas recréer une seconde interface parallèle ; la version H01/H02 de B a été intégrée par la [PR #2](https://github.com/erebos007/sms2msx-/pull/2).

## Critères de revue

Pour chaque livraison : portée, preuve, reproduction, SHA-256 pertinents, tests exécutés et non exécutés, risques, dépendances, effet sur le portage Penguin Land et éventuelle réutilisabilité framework.

Le coordinateur ne déclare pas une ROM fidèle au SMS sur la seule base d'un test openMSX : comparer les comportements originaux et les cas limites.

## Escalade et décisions

Une divergence sur les faits se tranche par protocole discriminant et preuve. Une divergence de priorité se tranche par le coordinateur. Une opération nécessitant autorisation explicite se soumet à l'utilisateur. Toute décision importante est inscrite dans `COORDINATOR_HANDOFF.md` et liée aux Issues/PR pertinentes.

## Relève

Chaque session lit le bootstrap, les documents de coordination, ses branches et ses rapports. Le coordinateur consulte A et B, compare leurs derniers jalons et maintient un état **factuel et daté**, avec commits et décisions, sans prétendre superviser les sessions en temps réel.
