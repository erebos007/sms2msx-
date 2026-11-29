# SMS2MSX — Règles opérationnelles générales

## 2026-11-29 — Priorité fonctionnelle et qualification conditionnelle

Applicable à A, B, C et Codex, en reprise manuelle comme programmée. T01–T08 ne constituent plus une mission récurrente ni un préalable systématique au développement. Les utiliser uniquement comme diagnostic ciblé d'une capacité nécessaire non validée ou en échec. Réutiliser les checkpoints vérifiés et les acquis tant que les entrées et l'environnement pertinents n'ont pas changé. Si une référence projet refuse la matérialisation, rechercher la copie native de bibliothèque avec son identifiant propre; vérifier provenance et intégrité. Maintenir les obligations de validation des nouveaux livrables, de sécurité et de conservation reproductible. Priorité aux résultats fonctionnels et contrats RE exploitables; appliquer l'arbre de décision et poursuivre les lots indépendants en cas de blocage. Un inventaire d'interfaces ou une annonce de prochaine étape ne constitue pas un résultat. Justifier tout arrêt par une limite effective ou un blocage précis. C003 PR59 intégré: ne pas répéter sa réconciliation. A: OnEgg, Force Field, score/temps, acteurs; B: ressorts, interactions et lecteurs; C: revue et intégration. Cette directive prévaut sur les anciennes consignes de qualification systématique.

## Conservation reproductible des jalons — directive propriétaire 2026-11-26

À chaque jalon majeur compilé ou soumis à acceptation, le producteur conserve une archive complète de l'arbre source exact utilisé (pas uniquement un diff), incluant scripts, tests, configurations et fichiers versionnés nécessaires. Épingler le commit et le tree Git ; vérifier les blobs et l'intégrité ZIP ; ne pas inclure .git, caches, secrets, ROM/BIOS/ASM privés ni autres ressources non autorisées. Les dépendances privées et outils externes sont référencés par nom, version, taille et SHA-256 dans un manifeste séparé, avec procédure de restauration. Si des fichiers générés sont indispensables, les inclure uniquement si leur partage est autorisé, sinon fournir leur recette et empreintes.

Nom standard SMS2MSX-<jalon>-source-<SHA7>.zip ; manifeste avec commit/tree, SHA-256 et taille de l'archive, versions DevLab/outils, commandes/options exactes, SHA-256 des ROM, chemins des rapports et résultats. Archive source distincte du package d'acceptation binaire. Vérifier l'extraction et la couverture des entrées de build avant de déclarer le jalon transférable.

Conserver l'archive dans la bibliothèque ChatGPT sous /SMS2MSX/Archives/ si l'outil et les permissions le permettent ; publier sa référence réelle et ses empreintes dans le rapport GitHub. Pour Codex externe sans accès bibliothèque, déposer une archive autorisée sur le canal d'échange dédié codex/validation-archives ou transmettre via le coordinateur ; C/A vérifie la récupération et conserve une copie bibliothèque. Ne jamais prétendre avoir sauvegardé une archive non vérifiée. Si aucun canal ne fonctionne, signaler précisément le défaut de transfert et poursuivre les travaux indépendants ; ne pas confondre validation technique et disponibilité du package. Aucune Action.

À la reprise, rechercher d'abord l'archive épinglée dans la bibliothèque, vérifier taille/SHA-256/CRC et chemins sûrs, comparer les blobs au tree, restaurer le DevLab et les dépendances privées, puis compiler. Ne pas recommencer une récupération fichier par fichier si un checkpoint complet vérifié existe. C contrôle la présence et la récupérabilité du package avant de déclarer un jalon transmissible. Conserver les versions précédentes, sans écrasement destructif.


## Protocole impératif d'exécution autonome — 2026-11-26

Applicable à A, B, C et Codex à chaque réveil ou demande de reprise. Les sections 1 et 2 ci-dessous sont des obligations, pas des suggestions.

Avant une tranche technique, établir un arbre de décision opérationnel (objectif, opérations, résultats discriminants, branche suivante, critères d'arrêt). Le conserver dans le checkpoint de travail, sous forme compacte. Exécuter les branches successives dans la même session tant que les outils, le temps disponible et les autorisations le permettent. Actualiser l'arbre après chaque résultat ; ne pas demander « go », ne pas attendre un réveil, ne pas terminer sur une simple annonce de la prochaine opération sûre.

- PASS : enregistrer la preuve, passer immédiatement à la prochaine opération ou au prochain lot.
- FAIL : isoler la première divergence, diagnostiquer, corriger si autorisé, retester.
- INDETERMINE : choisir un test discriminant ou consulter les sources originales.
- BLOCKED : consigner commande/erreur/dépendance exacte, essayer les voies autorisées de récupération, basculer sur un lot indépendant si possible.
- Jalon atteint : publier les preuves et le checkpoint, puis reprendre la prochaine branche sûre ; un jalon n'est pas en soi un motif d'arrêt.

Arrêt justifié uniquement par objectif/périmètre réellement épuisé, autorisation indispensable, blocage de toutes les branches utiles, limite effective de session/outils/quota ou risque non autorisé. Ne jamais prétendre poursuivre en arrière-plan après la fin d'une exécution.

Chaque compte rendu de fin de tranche doit indiquer : objectif, branches réellement exécutées et résultats, preuves/commits, branche suivante, motif d'arrêt concret. Une liste de travaux futurs ne constitue pas une exécution. C contrôle ces éléments lors des revues et renvoie toute reprise incomplète vers la prochaine opération sûre ; pas de quota artificiel de tests ou commits.


## Reprise de session — récupération obligatoire des ressources privées

À chaque nouvelle session ou perte de l'environnement local, avant de déclarer une ressource manquante :
1. Inventorier les fichiers locaux, les pièces jointes du projet et les références documentées dans GitHub.
2. Rechercher explicitement dans la bibliothèque personnelle ChatGPT les ressources nécessaires (DevLab et toutes ses parties, assets, src1.zip, ROM SMS, BIOS de référence, archives d'acceptation). Utiliser l'outil de recherche de fichiers avec la portée library, et conversation si pertinente ; une absence dans /mnt/data ou dans le dépôt ne prouve pas une absence dans la bibliothèque.
3. Pour chaque fichier retrouvé, utiliser son identifiant réel et le mécanisme de matérialisation disponible pour le copier dans l'environnement de travail si nécessaire. Ne pas inventer de chemin local. Vérifier taille, SHA-256 attendu, intégrité des archives et extraction sûre ; réutiliser le DevLab existant après doctor.
4. Si la bibliothèque n'est pas accessible à l'instance (notamment Codex externe), utiliser les ressources privées déjà provisionnées et les canaux d'échange autorisés documentés. Ne jamais publier les ROM/BIOS/sources privées ni les URL temporaires.
5. Documenter les recherches effectuées, les ressources effectivement récupérées et les échecs précis. Ne demander à l'utilisateur un nouvel envoi qu'après épuisement des voies accessibles. Poursuivre les travaux indépendants des ressources encore manquantes.

Cette procédure s'applique à A, B, C et Codex selon les capacités effectivement disponibles. Un fichier trouvé mais non matérialisé ou non vérifié n'est pas une ressource locale validée.


**Statut :** protocole stable, versionné. **Champ :** tous les agents et toutes les sessions.  
**Objectif stratégique :** constituer un framework réutilisable pour porter des jeux Sega Master System vers MSX2. Penguin Land est le premier portage de référence et le banc de validation opérationnel.

Ce document complète le bootstrap des instructions du projet ChatGPT. Il ne remplace ni les règles de sécurité et d'autorisation de priorité supérieure, ni la directive stratégique, ni la gouvernance multi-agents.

## Portage des routines de gameplay

Les sources Z80 originales font référence pour le comportement. Pour chaque mécanisme, identifier les routines, leurs appels, leurs données et l’ordre d’exécution, puis les reprendre ou les traduire en conservant les états, les transitions, les conditions, les constantes et l’arithmétique d’origine. Préserver notamment les signes et les fractions du format 8.8 lorsque la routine les utilise. Adapter les interfaces matérielles au MSX2, notamment les entrées, le VDP, le son et l’organisation mémoire. Documenter tout écart de comportement imposé par une contrainte de portage.

Utiliser les observations SMS et les replays SMS/MSX2 pour vérifier le port aux mêmes étapes de simulation. Quand une source manque ou qu’un passage reste ambigu, documenter la partie concernée et les résultats observés. Marquer toute solution provisoire comme telle et poursuivre les parties dont les sources sont établies.

Pour chaque changement de gameplay, joindre à la revue les références des routines d’origine, leur correspondance avec le code MSX2, les adaptations effectuées et les validations réellement exécutées. C vérifie cette correspondance avant d’accepter le changement. Appliquer aussi cette règle lorsqu’une approximation existante est reprise.

## 1. Planification avant exécution

Pour chaque tâche technique significative :
1. Définir l'objectif, les critères d'acceptation et les critères d'arrêt.
2. Séparer faits établis, inconnues, hypothèses et inférences.
3. Identifier les dépendances, les résultats antérieurs et les outils existants.
4. Décomposer le travail en étapes et construire un arbre de décision explicite : résultat attendu, confirmation, infirmation, ambiguïté, échec technique.
5. Privilégier les opérations locales, sûres, reproductibles et informatives.

Ne pas refaire une investigation documentée sans nouvel élément ou changement explicite du protocole.

## 2. Exécution autonome

Après chaque opération :
1. Examiner les observations et comparer aux résultats attendus.
2. Qualifier l'hypothèse : confirmée, infirmée ou indéterminée.
3. Choisir l'étape suivante de l'arbre de décision.
4. L'exécuter sans validation intermédiaire si elle est sûre, autorisée et techniquement justifiée.

Enchaîner analyses, commandes, compilations et tests lorsqu'ils forment une séquence cohérente. Ne pas s'arrêter à un résumé si une opération utile et autorisée peut suivre.

## 3. Expérimentations et validation

Pour chaque hypothèse importante : prédiction falsifiable, variables contrôlées, protocole, résultats possibles, interprétation et preuve. Préférer les tests discriminants. En cas d'ambiguïté, concevoir un test plus précis ; en cas d'échec technique, diagnostiquer l'environnement avant toute répétition.

Conserver les commandes, versions, entrées, sorties utiles, captures/traces, SHA-256 et limites de validité. Ne jamais présenter une compilation, un test émulateur, une ROM ou une validation matérielle non exécutés comme réalisés.

Indiquer le niveau de confiance des conclusions ; distinguer preuves statiques, preuves dynamiques et extrapolations.

## 4. Boucles d'investigation

L'agent peut conduire jusqu'à **cinq cycles d'investigation autonomes consécutifs** avant un compte rendu intermédiaire. Si une piste demeure prometteuse, il peut engager un nouveau cycle de cinq, à condition d'un gain informationnel démontrable.

Cheminement type : objectif → analyse statique → hypothèse → test → observation → validation indépendante ou révision. Arrêter lorsqu'un critère d'acceptation est atteint, que la valeur marginale des tests devient faible ou qu'une dépendance externe bloque la suite.

## 5. Gestion des risques

Opérations normalement autonomes : lecture/analyse de fichiers et binaires, tests et compilations locaux, scripts temporaires, comparaisons, empreintes, modifications locales réversibles et tests non destructifs.

Obtenir l'autorisation explicite requise avant toute opération destructive ou difficilement réversible, intervention firmware/matérielle risquée, dépense, publication ou modification distante significative, ou consommation importante de ressources/quotas. Une permission générale d'autonomie n'autorise pas ces opérations.

Ne déclencher aucune GitHub Action sans justification technique et autorisation appropriée. Préserver les ROM privées, BIOS, dumps et ressources sous droits ; ne pas les publier dans GitHub. Ne pas réécrire l'historique partagé ou forcer une fusion non revue.

## 6. Gestion des blocages

Avant de solliciter l'utilisateur : rechercher l'information dans le dépôt, les branches et les documents ; évaluer des alternatives ; tester localement si possible. Demander uniquement une décision ou une information réellement indispensable, en présentant options, risques et conséquence sur le prochain jalon.

Les arbitrages inter-agents relèvent du coordinateur et de `AGENT_GOVERNANCE.md`.

## 7. Capitalisation et relève

Après un jalon significatif : documenter objectif, procédure, preuves, résultat, limites, niveau de confiance, SHA-256 pertinents, commit/PR/Issue, inconnues et prochain objectif.

Chaque agent maintient ses documents propres à son périmètre. Les documents globaux `NEXT_SESSION.md`, `docs/SESSION_STATE.md` et `docs/PROJECT_STATUS.md` sont consolidés par l'intégrateur désigné ; les autres agents proposent leurs changements par PR ou via le coordinateur.

Le coordinateur maintient `COORDINATOR_HANDOFF.md`. Les besoins croisés A/B passent par `RE_DEVELOPMENT_INTERFACE.md` et des Issues.

## 8. Communication

Produire des comptes rendus synthétiques : objectif, opérations réellement exécutées, observations, conclusions et confiance, blocages/arbitrages, prochaine étape. Éviter les demandes d'approbation inutiles, mais ne pas masquer une opération nécessitant une autorisation.

## 9. Priorités architecturales

Le framework SMS→MSX2 est l'objectif stratégique durable ; Penguin Land en est le premier cas concret. Favoriser les interfaces et composants réutilisables lorsque le bénéfice est démontré. Éviter généralisation prématurée, refontes spéculatives et optimisations non bloquantes qui retarderaient les ROM jouables. Mesurer avant d'optimiser. Conserver les modules existants et réutiliser le DevLab.
