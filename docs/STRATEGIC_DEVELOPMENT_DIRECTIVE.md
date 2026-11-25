# SMS2MSX — Directive stratégique de développement

## 2026-11-25 — Source-first porting (owner directive, PR58)

Original Z80 source is the behavioral authority. Read routines, callers, data and execution order before implementation; port or translate states, guards, constants, signed/fixed-point arithmetic and side effects. Adapt hardware interfaces only as needed for MSX2. Replays validate equivalence, not infer behavior already specified by source. Record source-to-target routine mapping and justified deviations; unknown or unavailable source must be explicitly marked. Apply PROJECT_INSTRUCTIONS.md.

## Priorité au portage jouable de Penguin Land et à la livraison du projet

**Date : 21 novembre 2026**  
**Dépôt de référence :** `erebos007/sms2msx-` — branche `main`  
**Objectif :** accélérer la livraison d'un Penguin Land complet et jouable sur MSX2, tout en capitalisant sur les composants réutilisables du framework SMS2MSX.

---

## 1. Nouvelle orientation stratégique

Le projet SMS2MSX a atteint un niveau de maturité technique suffisant pour engager prioritairement le développement du gameplay authentique de Penguin Land.

Les travaux précédents ont permis de construire et de valider une infrastructure comprenant notamment :

- Le backend graphique SCREEN 4/G3 sur V9938.
- Le scrolling vertical et le streaming PNT.
- La gestion d'un WORLD mutable.
- Les transactions VRAM fractionnées, leur invalidation et leur récupération.
- La récupération sélective des slots PNT.
- La gestion des sprites MSX2 Sprite Mode 2.
- Les configurations MegaROM ASCII8 et ASCII16.
- Les stratégies de transfert `OTIR` et `OUTI×8`.
- Un environnement DevLab reproductible.
- Des tests automatisés et des contrôles indépendants de la VRAM.

Ces acquis doivent être conservés.

**La priorité n'est désormais plus de perfectionner indéfiniment le moteur graphique, mais de produire un jeu fonctionnel à partir de ce moteur.**

Le framework SMS2MSX reste un objectif stratégique. Cependant, ses développements doivent être motivés par les besoins concrets de Penguin Land ou par des fonctionnalités clairement réutilisables dans de futurs portages.

### Principe directeur

> Chaque cycle de développement doit contribuer directement à une fonctionnalité jouable, à la résolution d'un blocage démontré ou à une amélioration mesurable de la qualité du livrable.

Ne pas confondre sophistication technique et progression du projet.

---

## 2. Reprise obligatoire de l'environnement

Avant toute intervention :

1. Consulter le dépôt GitHub `erebos007/sms2msx-`, branche `main`.
2. Lire impérativement, dans cet ordre :
   - `NEXT_SESSION.md`
   - `docs/SESSION_STATE.md`
   - `docs/PROJECT_STATUS.md`
   - `devlab/README.md`
3. Consulter les rapports techniques et les documents de reverse engineering correspondant aux travaux envisagés.
4. Reconstituer l'environnement de développement en réutilisant le DevLab existant.
5. Vérifier les fichiers, ressources, ROM et outils réellement disponibles.
6. Identifier les dernières validations et les travaux restant à accomplir.

Le dépôt GitHub `main` constitue la référence pour l'état du code.

Ne jamais écraser des travaux récents avec une archive locale antérieure.

### Contraintes impératives

- **Ne déclencher aucune GitHub Action.**
- Les workflows doivent rester exclusivement manuels.
- Compiler et tester localement autant que possible.
- Committer normalement les modifications validées sur `main`.
- Ne pas réinstaller ou reconstruire les outils déjà disponibles.
- Ne pas répéter les expérimentations documentées sans justification.
- Conserver les protocoles, résultats et empreintes SHA-256.
- Mettre à jour les documents de suivi et de reprise après chaque jalon significatif.
- Préserver les ressources privées et ne pas committer les ROM SMS originales, BIOS ou captures utilisateur non autorisées.

---

## 3. Objectif immédiat : premier vertical slice jouable

Le prochain livrable majeur doit être une ROM présentant une séquence authentique et interactive de Penguin Land.

Cette séquence doit progressivement intégrer :

1. Le décor réel du niveau 1.
2. Un pingouin contrôlable.
3. Les déplacements et animations du personnage.
4. Les collisions avec le décor.
5. Les interactions et la destruction des briques.
6. La physique et les déplacements de l'œuf.
7. Les interactions joueur/œuf/environnement.
8. Au moins un comportement représentatif de Cameel.
9. La gestion simultanée du scrolling, des sprites et des mutations WORLD.
10. Les premiers effets sonores.

Le vertical slice doit utiliser les composants du moteur existant.

Il ne doit pas constituer un prototype indépendant qui nécessiterait ensuite une réécriture pour être intégré.

### Critère de réussite

Une ROM dans laquelle le joueur peut effectuer une courte séquence représentative du gameplay original, avec des interactions authentiques entre le pingouin, les briques, l'œuf et Cameel.

**Un diagnostic graphique, même parfaitement validé, ne constitue plus à lui seul un livrable suffisant.**

---

## 4. Plan d'exécution prioritaire

### Phase A — Clôture ciblée du problème PNT

Le dernier jalon a validé la récupération sélective des slots PNT, notamment lors du recyclage d'un slot physique.

Il reste à déterminer si un transfert partiellement effectué peut produire un artefact visible avant récupération.

Travaux demandés :

- Capturer l'état VRAM avant l'interruption et la réparation.
- Déterminer si les données partiellement écrites peuvent être affichées dans la zone visible.
- Identifier la solution sûre la plus simple.
- Évaluer si un ordonnancement hors zone visible suffit.
- N'envisager un shadow buffer ou une architecture plus complexe que si les observations le justifient.
- Vérifier la non-régression.

**Critère d'arrêt :** disposer d'une politique suffisamment robuste pour commencer le gameplay, sans risque connu de corruption durable ou d'incohérence critique.

Un défaut visuel mineur, temporaire et non bloquant peut être documenté et différé s'il n'affecte ni la logique ni l'intégrité du jeu.

Ne pas consacrer de nouvelles sessions entières à des optimisations marginales du VDP sans bénéfice démontré.

### Phase B — Pingouin contrôlable

Implémenter :

- Lecture des contrôles.
- Coordonnées monde et écran.
- Déplacements.
- États du personnage.
- Animations.
- Collisions avec le décor.
- Synchronisation avec le scrolling.

Utiliser les données et observations issues du jeu SMS pour établir les comportements.

Ne pas inventer arbitrairement les vitesses, accélérations ou transitions lorsque celles-ci peuvent être déterminées expérimentalement.

**Livrable obligatoire :** une ROM permettant de contrôler réellement le pingouin dans le décor du niveau 1.

Cette ROM doit être fournie pour validation visuelle et fonctionnelle.

### Phase C — Briques et mécanique de l'œuf

Implémenter :

- Les interactions avec les briques.
- Les modifications du WORLD.
- La destruction ou transformation des éléments concernés.
- La gravité de l'œuf.
- Les collisions de l'œuf avec le décor.
- Les interactions entre le joueur et l'œuf.
- Les événements élémentaires de perte et de progression.

Les modifications du WORLD doivent exploiter le scheduler PNT existant.

**Livrable obligatoire :** une ROM présentant une véritable séquence de puzzle jouable.

### Phase D — Cameel et comportements ennemis

Exploiter prioritairement le reverse engineering déjà effectué.

Les structures RAM, flux d'événements, états et transitions identifiés doivent être réutilisés.

Pour chaque comportement :

1. Identifier les faits établis.
2. Définir les hypothèses encore ouvertes.
3. Construire un scénario discriminant si nécessaire.
4. Implémenter le comportement.
5. Comparer avec le jeu SMS original.
6. Corriger les divergences significatives.

Les captures Chimera existantes doivent être exploitées avant de demander de nouvelles captures.

Ne pas exiger la compréhension exhaustive de tous les ennemis avant d'intégrer Cameel.

**Livrable obligatoire :** une ROM où Cameel interagit réellement avec le joueur, l'œuf ou l'environnement selon les règles du jeu original.

### Phase E — Audio et performances réelles

Intégrer les premiers effets sonores, puis mesurer le coût cumulé des différents sous-systèmes :

- Rendu graphique.
- Streaming VRAM.
- Sprites et animations.
- Déplacements.
- Collisions.
- IA.
- PSG.
- Gestion des banques ROM.

Mesurer les situations chargées et les pires cas, pas uniquement les performances moyennes.

Distinguer :

- Temps CPU consommé.
- Temps disponible dans la frame.
- Charge des transferts VRAM.
- Dépassements de budget.
- Frames réellement perdues.
- Anomalies de cohérence visuelle.

Ne pas assimiler automatiquement un contrôle S#2.VR négatif à une frame perdue.

**Optimiser uniquement les goulets d'étranglement démontrés par les mesures.**

Conserver `OTIR` comme solution de repli tant que `OUTI×8` n'a pas fait l'objet d'une validation matérielle ciblée.

### Phase F — Portage complet

Une fois le vertical slice validé :

- Étendre les mécanismes de gameplay.
- Compléter les comportements ennemis.
- Porter les niveaux et leurs ressources.
- Intégrer les événements et transitions.
- Implémenter les conditions de victoire et de défaite.
- Ajouter les musiques et effets sonores.
- Vérifier les contraintes ROM/RAM/VRAM.
- Contrôler la fidélité des comportements.
- Stabiliser les performances.

**Livrable final :** Penguin Land complet et jouable sur la configuration MSX2 de référence.

---

## 5. Règle de progression : priorité aux livrables fonctionnels

Cette règle est désormais centrale.

### Chaque jalon fonctionnel doit produire une ROM testable

Exemples :

- Jalon 1 : pingouin contrôlable.
- Jalon 2 : pingouin avec collisions.
- Jalon 3 : briques interactives.
- Jalon 4 : œuf fonctionnel.
- Jalon 5 : Cameel fonctionnel.
- Jalon 6 : gameplay combiné.
- Jalon 7 : audio intégré.
- Jalon 8 : niveau complet.

Chaque ROM doit être accompagnée de ses résultats de validation et de son empreinte SHA-256.

Il doit être possible de constater concrètement la progression du jeu.

### Limitation des cycles exclusivement techniques

**Après deux jalons successifs consacrés exclusivement à l'infrastructure, aux diagnostics ou aux optimisations, le jalon suivant doit obligatoirement démontrer une nouvelle capacité fonctionnelle.**

Exception : un blocage technique critique, explicitement démontré, empêche de poursuivre le gameplay.

Dans ce cas :

- Identifier précisément le blocage.
- Démontrer son impact.
- Définir le correctif minimal.
- Valider ce correctif.
- Reprendre immédiatement le développement fonctionnel.

Ne pas transformer une anomalie mineure en chantier architectural disproportionné.

### Gestion des défauts non bloquants

Une ROM fonctionnelle présentant un défaut visuel mineur et documenté peut constituer un livrable intermédiaire acceptable.

En revanche, les problèmes de corruption mémoire, d'intégrité du WORLD, de progression incorrecte ou de comportement instable ne doivent pas être ignorés.

La priorité est de produire des versions jouables de plus en plus complètes, sans compromettre les fondations techniques.

---

## 6. Architecture et framework SMS2MSX

Préserver la séparation entre :

- Logique de gameplay.
- Gestion du WORLD.
- Physique et collisions.
- Gestion des acteurs et sprites.
- Audio.
- Ordonnanceur.
- Backend graphique.
- Accès matériel et gestion des banques ROM.

Éviter les dépendances directes inutiles entre logique de jeu et registres VDP.

Les composants génériques doivent pouvoir être réutilisés pour d'autres portages SMS vers MSX2.

Cependant :

**Ne pas développer de fonctionnalités génériques hypothétiques au détriment du portage actuel.**

Conserver les possibilités techniques déjà acquises, notamment les différentes stratégies de transfert VDP et les backends SCREEN 4/G3 et SCREEN 5.

Limiter les variantes expérimentales actives.

Distinguer clairement :

1. Configuration de production.
2. Solutions de repli.
3. Diagnostics et expérimentations.

Les macros de diagnostic ne doivent pas complexifier inutilement le runtime final.

### Configuration matérielle de référence

- MSX2.
- V9938.
- 128 Kio de VRAM.
- SCREEN 4/G3 pour Penguin Land.
- MegaROM selon la stratégie retenue après validation.

La compatibilité avec 64 Kio de VRAM reste secondaire et ne doit pas bloquer la livraison initiale.

Ne pas entreprendre de campagne exhaustive de validation sur tous les modèles MSX2.

---

## 7. Stratégie de tests

Maintenir deux catégories distinctes.

### Tests techniques

- Compilation locale.
- Tests unitaires.
- Contrôle indépendant de la VRAM.
- Vérification des transactions PNT.
- Contrôle des révisions WORLD.
- Vérification des sprites.
- Mesures CPU et VBlank.
- Tests de non-régression.

### Tests fonctionnels

- Déplacements du pingouin.
- Collisions.
- Interactions avec les briques.
- Physique de l'œuf.
- Comportement de Cameel.
- Progression du niveau.
- Conditions de perte et de victoire.
- Comparaison avec le gameplay SMS.

Utiliser des séquences d'entrées reproductibles et des captures vidéo synchronisées lorsque cela apporte une information utile.

### Principe de validation

Le nombre de tests PASS ne suffit pas à démontrer la progression du jeu.

Une séquence combinant joueur, œuf, briques, ennemi, scrolling et audio apporte davantage d'informations sur la viabilité du moteur que plusieurs benchmarks synthétiques isolés.

Prévoir une validation matérielle ciblée sur Panasonic A1-WSX lorsque le vertical slice sera suffisamment stable.

---

## 8. Arbre de décision opérationnel

Pour chaque difficulté rencontrée :

**Question 1 — Le problème bloque-t-il le prochain livrable jouable ?**

- Non : documenter et différer, sauf risque critique.
- Oui : poursuivre l'investigation.

**Question 2 — Existe-t-il une solution simple et sûre ?**

- Oui : l'implémenter et la tester.
- Non : comparer les alternatives avec leurs coûts et risques.

**Question 3 — L'optimisation répond-elle à un problème mesuré ?**

- Oui : définir un benchmark discriminant.
- Non : ne pas optimiser prématurément.

**Question 4 — Les critères du jalon sont-ils satisfaits ?**

- Oui : produire la ROM, documenter, committer et poursuivre.
- Non : identifier précisément l'écart et le corriger.

**Question 5 — Deux jalons purement techniques viennent-ils de se succéder ?**

- Oui : le prochain jalon doit être fonctionnel, sauf blocage critique démontré.
- Non : poursuivre selon les priorités.

Les agents doivent appliquer cet arbre de décision de manière autonome.

Ne pas demander de validation intermédiaire lorsque la prochaine opération est sûre, réversible et techniquement justifiée.

---

## 9. Gestion des jalons et des livrables

Chaque jalon significatif doit comporter :

1. Un objectif explicite.
2. Des critères de réussite.
3. Les modifications effectuées.
4. Les tests exécutés.
5. Les résultats observés.
6. Une ROM testable lorsqu'il s'agit d'un jalon fonctionnel.
7. Les empreintes SHA-256 des artefacts.
8. Les limitations restantes.
9. Le commit GitHub correspondant.
10. La prochaine étape.

Les documents suivants doivent rester synchronisés :

- `NEXT_SESSION.md`
- `docs/SESSION_STATE.md`
- `docs/PROJECT_STATUS.md`
- Les rapports techniques concernés.

Les archives de reprise doivent permettre à une nouvelle session de poursuivre immédiatement le travail, sans reconstruire inutilement l'environnement ou répéter les expérimentations.

### Communication

Privilégier les comptes rendus synthétiques.

Pour chaque jalon, indiquer clairement :

- Ce qui fonctionne réellement.
- Ce qui reste synthétique.
- Ce qui a été validé en émulation.
- Ce qui a été validé sur matériel.
- Ce qui reste à implémenter.
- Le prochain livrable attendu.

Ne pas présenter un diagnostic réussi comme une fonctionnalité de gameplay achevée.

---

## 10. Autonomie opérationnelle

Les agents de développement doivent travailler de manière autonome et itérative.

Ils sont autorisés à :

- Analyser le code et les ressources.
- Réaliser des expérimentations locales.
- Compiler et tester.
- Corriger les anomalies.
- Développer les fonctionnalités.
- Effectuer les commits ordinaires des jalons validés.
- Mettre à jour la documentation.
- Poursuivre automatiquement vers le jalon suivant.

Une intervention humaine n'est nécessaire qu'en cas de :

- Décision fonctionnelle impossible à déduire des sources.
- Risque matériel ou opération destructive.
- Dépense ou consommation importante de ressources.
- Publication externe significative.
- Validation nécessitant l'équipement physique de l'utilisateur.
- Blocage ne pouvant être résolu raisonnablement de manière autonome.

Ne pas interrompre le travail simplement pour demander l'autorisation de poursuivre une étape déjà planifiée.

---

## 11. Indicateurs de progression

Suivre désormais cinq indicateurs principaux :

| Indicateur | Objectif |
|---|---|
| Fonctionnalités jouables | Augmentation régulière |
| Fidélité au jeu SMS | Écarts identifiés et corrigés |
| Performance réelle | Budget frame maîtrisé |
| Stabilité | Absence de défaut bloquant |
| Niveaux terminables | Progression jusqu'au jeu complet |

Les optimisations techniques ne constituent pas un objectif autonome.

Elles doivent améliorer directement l'un de ces indicateurs ou préserver une capacité nécessaire au framework.

---

## 12. Instruction immédiate et priorités absolues

À la reprise de la session :

**Priorité 1 :** terminer rapidement le diagnostic de visibilité des écritures PNT partielles et retenir une solution sûre, sans refonte disproportionnée.

**Priorité 2 :** intégrer un pingouin contrôlable avec déplacements, animations et collisions dans le niveau 1.

**Priorité 3 :** produire une ROM fonctionnelle et la fournir pour validation.

**Priorité 4 :** intégrer les briques et la mécanique de l'œuf.

**Priorité 5 :** intégrer Cameel et commencer les mesures de performance avec gameplay réel.

Ne pas démarrer de nouvelle campagne générale d'optimisation du VDP.

Ne pas entreprendre de généralisation du framework qui ne soit pas nécessaire au livrable en cours.

Ne pas attendre une validation humaine entre les étapes lorsque les résultats permettent de poursuivre en sécurité.

### Objectif de la prochaine séquence de développement

**Obtenir une ROM de Penguin Land dans laquelle le pingouin peut être contrôlé réellement dans le décor du niveau 1, avec collisions fonctionnelles.**

Cette ROM doit être construite à partir du moteur existant et constituer la première étape d'une progression continue vers le jeu complet.

---

## 13. Définition du succès

Le succès du projet ne sera pas mesuré par le nombre de benchmarks, de rapports techniques ou de variantes d'optimisation.

Il sera mesuré par la capacité à produire :

1. Une première ROM interactive.
2. Une première séquence de puzzle fonctionnelle.
3. Un premier niveau complet et terminable.
4. Un jeu Penguin Land complet et stable.
5. Un framework SMS2MSX documenté et réutilisable.

**Directive finale : privilégier systématiquement le chemin le plus court techniquement sûr vers le prochain livrable jouable.**

Le moteur graphique a suffisamment progressé pour servir de fondation au gameplay. Il est maintenant temps de démontrer que le jeu fonctionne sur cette fondation.

**Passez à l'exécution.**