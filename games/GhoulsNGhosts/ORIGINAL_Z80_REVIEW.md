# Ghouls'n Ghosts — Registre de revue différée du Z80 SMS original

Directive propriétaire du 2026-12-16. Ce registre est maintenu pendant le portage et revu à la fin du développement. Le code SMS original reste l'autorité comportementale. Une anomalie supposée ou une amélioration possible ne constitue pas une autorisation de modifier sa logique.

## Règles

- Consigner les erreurs présumées, anomalies reproduites sur SMS, cas limites et corrections ou optimisations envisagées du code original, sans attendre leur qualification complète.
- Identifier la version et le SHA-256 de la ROM, la banque, l'adresse, la routine et les appels concernés lorsque connus. Distinguer faits, hypothèses, inférences, confiance et preuve reproductible.
- Distinguer défaut original, particularité intentionnelle, opportunité d'optimisation et régression introduite par le portage. Une divergence MSX2 seule ne démontre pas un défaut SMS.
- Préserver les états, transitions, constantes, ordre d'exécution et effets de bord originaux pendant le portage. Les adaptations matérielles indispensables sont documentées séparément.
- Ne pas corriger le comportement original dans le port courant sur la seule base de ce registre. Reporter les propositions à l'arbitrage final du propriétaire. Les optimisations strictement équivalentes restent soumises aux tests habituels du projet.
- Mettre à jour et committer ce registre avec chaque lot qui apporte une observation pertinente, même si celle-ci est ensuite infirmée. Conserver l'historique des décisions et des preuves. Ne pas publier de ROM ni de listings privés.

## Registre

| ID | Version / banque / adresse / routine | Catégorie | Observation et preuve | Hypothèse / confiance | Impact | Proposition différée | Statut |
|---|---|---|---|---|---|---|---|
| — | — | — | Aucune anomalie du code SMS original qualifiée à l'ouverture du registre. | — | — | — | — |

Statuts : SUSPECTÉ, REPRODUIT SMS, INFIRMÉ, À ARBITRER, CONSERVÉ, CORRECTION APPROUVÉE, CORRIGÉ ET VALIDÉ.

## Triage initial (GNG-07)

- Couleurs Arthur sans armure / âgé : problème étudié dans les convertisseurs du port (pose.py, wide.py), pas un défaut Z80 SMS établi.
- Animation de charge : divergence potentielle dans la chaîne de rendu MSX2 ; aucune preuve d'erreur dans la sélection de poses originale. Ne pas modifier le gameplay SMS.
- Palette des sorts 77/80 : régression du portage traitée dans GNG-06R ; hors registre des défauts originaux.

## Revue finale

Pour chaque entrée non infirmée, reproduire sur SMS et MSX2, évaluer l'intérêt de préserver la fidélité ou de corriger, présenter le coût et les risques, obtenir l'arbitrage du propriétaire, puis implémenter les seules modifications approuvées dans un lot distinct. Documenter les tests avant/après et les commits associés. Par défaut conserver le comportement original.
