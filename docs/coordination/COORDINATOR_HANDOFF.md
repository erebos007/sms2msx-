## 2026-11-30 — Functional recovery checkpoint

PR60 merged e7eecc2915b910e0ce49bdcd381175a231bea5a0: B015–B020, 15 identical blobs from 62f0fb9, static guidance only. Gangow recovery branch development/gangow-c003-reprise at b5fbebd172da47e0472045f26b9fb4269d79bff6: seven identical blobs from dccb3f1, based on post-PR60 main; not runtime-wired or newly tested. A: use current main for OnEgg/Force Field/score-time, use recovery branch for Gangow component tests, outer handler, bank/scheduler/sprite integration and both mapper replays; do not merge old branch wholesale. B: continue B021 springs/dispatch/readers from current main, retain existing evidence. C: review incremental PRs; H32 PR54 still requires adaptation. T01–T08 conditional only. No new dynamic validation claimed.

## 2026-11-28 — PR59 merged
609eafd968e20904186262cf9f900374256a1f9b verified on main; compare against abd127d shows only six coordination Markdown files changed. Scoped acceptance based on A reports, no new C builds. Five workflows manual-only checked both heads. HOLD integration lifted, full gameplay fidelity remains open. PR57 behind with zero unique files; PR54 diverged and needs adaptation. B020 62f0fb9 static guidance accepted. A resume functional slices from main. No Actions.

## 2026-11-28 — PR59 opened, integration HOLD
PR59 draft created from abd127d785269f27eb48a305fe248901e598200e against c3f5bfd. 78 ahead/27 behind, GitHub mergeable=false at creation. Five workflows manual-only verified on both heads. A bank6 report scoped PASS, 897 bytes gained, 11442 restored returns, persistent archives reported verified. C has not independently rerun tests. Reconcile on separate integration branch preserving main and tested runtime, review overlap PR54/57, rebuild/replay combined tree before merge. B019 6d66cca static guidance accepted; B continues readers/trajectory/springs. P0 full gameplay HOLD; no Actions.

# Relève opérationnelle — 2026-11-24

## 2026-11-26 — B016 terrain/collision handoff

B016 f627c740a0b9aa358377b225e5acb33ec34ddf8f accepted as static guidance, not dynamic acceptance. A reuse 0766/074B/04F9 and 0B8C/0C88/0C92/0CA9 contracts for Gangow/Cameel; preserve unsigned modulo and asymmetric interval endpoints, E0 side effects. INC DE in 074B does not change HL read by 04F9; verify source and distinguish raw SMS nameword semantics from MSX2 class lookup. B add focused boundary vectors (scroll carry/E0, interval equality/wrap, E0 gate) and proceed OnEgg/Force Field source contracts without duplicating A. Existing verifier PASS reported; new paths not dynamically tested. C003 ZIP supplied by owner; A verify and rebuild, no new commit yet. No merge; PR54/57 HOLD.


## Conservation des jalons reproductibles — 2026-11-26

Appliquer la procédure obligatoire de conservation des archives source complètes et manifestes de PROJECT_INSTRUCTIONS.md à chaque jalon majeur. Vérifier la récupération avant de déclarer le jalon transmissible. C003 : l'utilisateur confirme avoir transmis le ZIP source à A ; la vérification et la reconstruction restent à effectuer par A. Ne pas redemander ce ZIP sans diagnostic précis.


## 2026-11-26 — Rappel impératif du propriétaire

Appliquer le protocole d'exécution autonome de PROJECT_INSTRUCTIONS.md : arbre de décision opérationnel, enchaînement effectif des branches, bascule vers travaux indépendants si blocage, preuves et motif d'arrêt concret. Ne pas terminer sur une annonce de prochaine étape sûre. C vérifie la conformité lors des revues. Les priorités techniques existantes restent inchangées.


## 2026-11-26 — B015 continuation and state0 review

B reports b397681 (273E) and 0585e3d (26FE, 074B, 289C, 2958) accepted as static implementation guidance, not dynamic equivalence. Use corrected instruction boundaries 2778/27CF = CALL initializer then JP283B; preserve unsigned wrapping, asymmetric probes, same-service continuation, alternating contact guard and E0 side effect. Existing verifier PASS reported, no new dynamic vectors. A can proceed with Gangow component without waiting for C003 archive or full build. B should deliver focused vectors for 273E branches, wrap/equality at 26FE, 074B E0 gate and 289C alternating contact; resolve 0766/04F9/0B8C dependencies from original source. A's C003 reconstruction remains primary, but if environment blocked, publish exact failing command and continue independent component work. C has not independently executed tests. PR54/57 remain HOLD; no new A C003 branch visible at this checkpoint.


## 2026-11-26 — Relève temporaire Codex par A #5 (directive utilisateur)

Quota hebdomadaire Codex épuisé ; archive C003 non publiée. Ne pas attendre cette archive. Source compilée exacte : 890ce5f97efc36b354dbd42daa3e5eac603da7d8 ; rapport de référence : 8a28202085204535b8b375154d1b4d6fc8077cd8 sur codex/c003-walkinput-reprise. Récupérer l'arbre complet au SHA source via GitHub, y compris les scripts/tests, vérifier les fichiers et récupérer DevLab/ROM/assets dans la bibliothèque. Reconstruire les six variantes avec les paramètres documentés et comparer les SHA-256 au CODEX_STATUS.md de référence. Exécuter les tests locaux et replays H28, WalkInput, E0, interaction inverse et scénarios naturels pertinents ; distinguer les injections. Générer une nouvelle archive d'acceptation avec manifeste, logs, maps et traces ; ne pas prétendre avoir récupéré l'archive originale. Si les SHA divergent, diagnostiquer les entrées/outils avant toute conclusion ; ne pas modifier le candidat pour obtenir artificiellement un PASS. Si un test reste impossible, documenter précisément et poursuivre les travaux indépendants.

A assure temporairement le développement principal Codex en plus de son rôle. Après capture du baseline intact, travailler sur une branche development/agent-a-c003-continuation issue du candidat, sans modifier les branches Codex ni main. Priorité : marge code fixe, puis FSM joueur/OnEgg et Force Field, avec Gangow/Cameel en parallèle si possible. B conserve son rôle source-first et peut fournir des vecteurs indépendants. C conserve la revue et l'intégration ; distinguer reproduction indépendante du candidat Codex et auto-validation des nouveaux changements A. P0 HOLD jusqu'à acceptation du périmètre, pas jusqu'à disponibilité de l'archive originale. Aucune Action. La reprise ne nécessite pas de nouveau réveil ni de nouveau forfait Codex.


## 2026-11-26 — Relève A #5

A #5 opérationnel selon confirmation utilisateur. Nouvelle règle permanente : recherche obligatoire dans la bibliothèque ChatGPT et récupération vérifiée des ressources avant tout blocage de disponibilité ; voir PROJECT_INSTRUCTIONS.md et NEXT_SESSION.md. La disponibilité effective des fichiers reste à vérifier par chaque instance. Aucun changement des tâches planifiées par C.


## 2026-11-26 — C003 consolidated candidate and Gangow progress

Codex head8a28202 source890ce5f: WalkInput 8.8, BgAnim/E0, reverse egg contact; reported six builds, 79 host PASS, H28 semantic 4/4 restored, normal WalkInput 4/4, injected reverse contact 4/4. No-options reference hashes restored. Vertical apex divergence remains; E0 visual replication can lag logical state up to six VBlanks. Fixed traced code ends 5EF6h (10 bytes before 5F00h guard on ASCII8), bank4 174 bytes free. A Gangow head8870591 states1/2 added, reported host PASS; same-service continuation273E not yet implemented. No independent C execution.

C003 H28 reported restored; independent acceptance and consolidated review pending. P0 HOLD remains; PR54/57 unchanged. Gangow states1/2 progress accepted for continued component work, not ROM acceptance.

## 2026-11-25 — Gangow timed component review

B015 a63ed49: five movement and five animation model vectors reported PASS, helper opcodes inspected, states1/2/4/5 documented. A003 head24bb6ad on development/agent-a-gangow-timed-20261125: C reviewed gangow_timed.c/.h and test; states4/5 and entry2 match documented byte countdown/animation ordering. Targeted component acceptance, not runtime acceptance. A reports GCC C99 UBSan PASS; C did not rerun. No ROM build or emulator yet.

Reviewed A003 and B015 timed states; no merge until coherent actor integration and acceptance. PR54/57 unchanged. No Actions.

## 2026-11-25 — B015 actor delivery reviewed by C

B015 8274c55 accepted as partial static implementation guidance, not full equivalence: Cameel/brick spawn, target snapshot, release/cull/collision order; Gangow six-state dispatch; 50 rounds/777 placements. Reported 10 signatures and 8 modeled vectors PASS, not independently rerun by C. Addendum 3fe0a24 provisional: 1AF3/1B07 modular 8.8 addition, conditional double Y integration of brick; five proposed vectors not executed. Reports on research/penguinland-b015-actor-contracts-20261125, issue3.

B015 reviewed and routed to A/B; no runtime acceptance or merge. PR54/57 remain held under P0.

## 2026-11-25 — P0 source-first transition checkpoint

A independent targeted PASS e5c2bae, report at a7d8ef9: archive integrity, 12/12 archived-ROM natural replays, no rebuild in this pass. Service trace 71b778d confirms signed 8.8 deceleration, not paired SMS or proven bounce. Codex successors af5e351 contact geometry, 077c755 central floor B0 exclusion, 3b97c59 walk-to-jump service separation (head03186ca). Latest archive SMS2MSX-C002-jump-transition-3b97c59.zip at 1cbe5d5a96bd83960a1d4aa19029037082c56ec7 SHA256 e96cddbbeb6b6f164feeb2e9b376ee0bf254406042a1eaf042ac7f3e24803ca1; 20 replays, six builds,79 host tests reported. Bank4 3F76h (138 bytes free), bank6 1DD0h. P0 HOLD, H28 unresolved. No C runtime tests.

A latest head71b778d, PR54 remains draft; no autonomous actor implementation newly verified. C prioritizes consolidated acceptance over repeated intermediate audits, preserves parallel actor lane.

## 2026-11-25 — P0 consolidated egg roll candidate

Codex reports source e5c2baeaa7f7f82eb6b5ddbff7e72ebd9407fb20, head dbed3e9, archive SMS2MSX-C002-egg-roll-e5c2bae.zip at 93f9b272629bfebb0e4bb7a32761039f8d990e09 SHA256 7509abcadb2e6bde6d1ab1c2e913784afd85a49367a22295a5e5b2bf54d6323e. Six builds, 79 host tests, standalone UBSan roll test, 12 natural replays reported. Earlier ab34ef7 paired SMS/MSX fall Y80->96 camera16 states12->13->12, X231/232. Wall/VBlank repair 84ed5f9 reported; paired left jump returns Y80 but apex differs (SMS30.125 vs MSX41–45); right comparison confounded by egg. H28 legacy replay red (SAT count and trajectory), not waived. Remaining source gaps: player 8.8 Vx, full push guards, egg hitbox/pose, run/on-egg states, reverse collision1590h, Force Field visual/bonus. Bank4 traced3F4Fh (177 bytes free), bank6 1DD8h (2228h free); do not allocate blindly. P0 HOLD until independent acceptance and documented regression disposition.

C read reported evidence only; no independent runtime test or merge. Candidate diverged from main; require consolidated reviewed PR after reconciliation.

## 2026-11-25 — Source-first porting (owner directive, PR58)

Original Z80 source is the behavioral authority. Read routines, callers, data and execution order before implementation; port or translate states, guards, constants, signed/fixed-point arithmetic and side effects. Adapt hardware interfaces only as needed for MSX2. Replays validate equivalence, not infer behavior already specified by source. Record source-to-target routine mapping and justified deviations; unknown or unavailable source must be explicitly marked. Apply PROJECT_INSTRUCTIONS.md.
## 2026-11-25 — Current checkpoint (supersedes historical entries below)

PR53 and PR56 merged (0b20073, 3973bc1); egg fall/contact and scroll prototype integrated, not full gameplay acceptance. PR57 loss/lives/timer independently audited by A (6 identical ROM builds, 16 replays; forced/injected loss coverage), held pending P0. PR54 H32 component scaffold held for player-dependent integration. User reported wrong sprites, missing assets and inverted movement on 2929ea9. A established wall-jump regression on d142c22 and reproduced one VBlank overrun on both mappers; B014 source probes documented, B015 natural validation pending. No complete faithful playable level certified. Codex owns core gameplay repairs, A independent acceptance plus autonomous actors, B source contracts and validation, C integration/matrix. PR58 merged 05fc73e: source-first mandatory. See current coordination task files and COORDINATOR_HANDOFF.md; historical statuses below are not current. No Actions.


## 2026-11-25 — Owner-approved parallel development and acceptance plan

Owner approved core gameplay focus plus independent actor lane. Codex owns player/egg/Force Field/terrain/scroll; A owns independent acceptance and autonomous actor slices (Gangow then Cameel/projectiles, order adjustable to evidence); B owns source-backed actor inventory and incremental contracts plus P0 oracle; C owns dependency/implementation/validation matrix and integration. H32 player-dependent integration remains held, autonomous actor work is not held. Maintain per-actor evidence, implementation, test and dependency status; unknown is not absent. Build reusable level loader/data conversion after core rules, inventory level-specific actors before estimating remaining levels. Require natural paired SMS/MSX playability before accepting P0; synthetic tests alone insufficient. PR57 independent audit PASS does not waive P0 freeze. No Actions.

## P0 checkpoint — wall jump and descent

P0 d142c22 natural input descent Y128 camera16 reported 4/4, one VBlank overrun each. A independent wall-jump regression root cause cd4ba5c: side probes permit X14, legacy vertical AABB cancels jump. SMS behavior not yet established. Codex owns repair, B oracle, A independent acceptance. HOLD.

## P0 checkpoint — B013 and walk candidate

P0 walk dc2fa8b reports 79 host tests, six builds, four animation and four dig replays. B013 c69edaf corrects historical descriptor indexing; current converter not yet shown affected. A audit and Codex consolidated candidate requested. No full acceptance or merge.

## P0 checkpoint — player terrain 4f625db

P0 first correction reported by Codex source 4f625db, branch head 394dc58: old IDs1–4 class20 passable, IDs25–36/82–85 class00 blocked; new mutable class mask E0 and start anchor. 79 host, six builds, eight before/after input-only replays reported. A independent audit requested. Sprite art, descent/camera, natural digging regression and SMS comparison pending. No merge, no coordinator tests. No Actions.

## URGENT P0 — user ROM test 2026-11-24

User reports on SMS2MSX-C002-postmap-stream-2929ea9.zip: missing assets, incorrect penguin sprite, controlled sprite can move ONLY inside walls instead of outside walls on platforms. Observed by user, not yet reproduced by coordinator. Supersedes conflicting feature priorities below. User tested SMS2MSX-C002-postmap-stream-2929ea9.zip and reports player moves only inside walls, wrong penguin sprite and missing assets. P0 functional acceptance failure, cause unknown. Freeze new feature integration until player movement and visual baseline repaired and independently validated. Existing synthetic tests do not certify playability. Require natural input-only replay and paired visual evidence; no destructive rollback. No Actions.

## Binary archive exchange — validated 2026-11-24 16:28 UTC

A successfully retrieved B007 from the pinned archive commit and verified SHA-256, CRC and 100 manifest entries. Direct connector binary reads and unauthenticated raw/Git HTTPS failed. Use the authorized GitHub connector to list the parent directory at the exact archive commit: `GET https://api.github.com/repos/erebos007/sms2msx-/contents/artifacts/validation?ref=b21c1b6c70fa85ff9f4c2b221f293a2d43db2cb5`. Select the exact filename and blob SHA; use its temporary `download_url` unchanged in a local HTTP client (`curl --fail --silent --output archive.zip "$DOWNLOAD_URL"`). Never publish or log the temporary URL. Refresh directory listing if expired. Verify expected SHA-256 before extraction, CRC, safe paths, no duplicate entries or symlinks, complete manifest coverage and hashes; extract in isolation. Producers publish filename, pinned archive commit, source commit and SHA-256, not temporary URLs. PR57 archive access HOLD lifted; independent builds/replays still pending. No Actions.

## Checkpoint — 2026-11-24, PR57

Current checkpoint: PR53 merged 0b20073; PR56 merged 3973bc1 after A independently reproduced six ROMs, twelve replays and 23 B003 decisions. PR57 draft at 5f31f75, loss/lives/timer pending review and A audit; postmap branch ce392125 ongoing. PR54 head 440f18d H32 synthetic demo validated, natural gameplay pending. Five workflows manual only checked before PR57 creation. No C-local emulator tests. Next: PR57 audit/review, victory and H32.

Lire impérativement [COORDINATOR_TASKS.md](COORDINATOR_TASKS.md) après le bootstrap. Ce bloc actualise le rapport historique ci-dessous.

- HEAD observé avant ce checkpoint : `bb46c291c1e38ecc3027dee82c1d28fb5a7dbc1f` (protocole de succession).
- A001 et B001 publiées sur main ; utilisateur confirme transmission. Activation effective des réveils à vérifier, ne pas créer de doublons. C H+00, B H+10, A H+20.
- Codex reprend le développement fonctionnel ; C001 active. A support intégration/validation et lots non revendiqués ; B RE ciblé.
- Dernière lecture PR ouvertes : #49 tête `29ae9b0758870db1ca9d39ca49e9fdfba42ced13`, #50 tête `f1530f055b0db5dda186cb86b06f3e983518cd1a`. Revalider les SHA, diffs et statuts. Ne pas fusionner sur la base de ce seul checkpoint. PR51/52 intégrées selon C001.
- Aucun test gameplay indépendant exécuté lors de la mise en place des directives. C001 exige builds complets ASCII8/ASCII16, limites bancaires, replays openMSX, régression sans options. Résultats Codex à distinguer des tests de C.
- Cinq workflows lus au HEAD `3ef66635d623de369537e09ee4fc96732d2e1622` : exclusivement workflow_dispatch. Aucun déclenchement demandé. Refaire le contrôle avant toute écriture.
- Prochaine action : revue C001 et PR49/50, arbitrer les périmètres A/B/Codex, vérifier les tâches planifiées et mettre à jour ce checkpoint aux jalons utiles.
- Autorisation utilisateur : création/fusion des PR Codex après revue concluante et contrôle SHA ; aucune Action même indirecte. Aucun accès direct à la session Cloud Codex.

---

# SMS2MSX — Relève du coordinateur

**Date du constat :** 2026-11-21, après intégration des PR #5 et #2. **Source :** documents de `main`, PR #5/#2 et Issues #3/#4.  
**Statut :** instantané de coordination, à actualiser lors de la prochaine revue. Ne pas considérer les statuts ci-dessous comme une surveillance en temps réel.

## Mission

**Stratégique :** framework réutilisable de conversion/portage Sega Master System vers MSX2.  
**Opérationnelle :** Penguin Land, premier cas d'application ; livrer un jeu complet, jouable et fidèle en réutilisant les composants génériques justifiés.

## Organisation

- A : développement MSX2, moteur, intégration, ROM, tests.
- B : RE SMS, branche `research/penguinland-sms-re`.
- Coordinateur : arbitrage, qualité, dépendances, décisions et transmission.
- `main` : référence intégrée ; branche B : recherche non nécessairement fusionnée.
- Références : `PROJECT_INSTRUCTIONS.md`, `AGENT_GOVERNANCE.md`, `RE_DEVELOPMENT_INTERFACE.md` (intégrée à `main` par PR #2).

## Dernier état technique rapporté dans main

**A — préversion interactive niveau 1 :** deux ROM MegaROM 128 KiB, ASCII8 et ASCII16, rapportées testées sous openMSX 22.0 avec déplacement, saut, atterrissage et scrolling. Les sources de build local ont été reconstruites depuis des archives : **compilation strictement identique au HEAD GitHub main non démontrée**. Collisions/physique provisoires ; silhouette temporaire ; pas encore de destruction de briques, œuf, Cameel, audio ni fin de niveau.

SHA-256 rapportés :
- ASCII8 : `f17d692caa1a5cf6a30b6fcfaf16d03dd8fc539b6f6b9379f23a359549c3d02e`
- ASCII16 : `d1d8e4f370bc5334ed71c25a68f62f1e7f6b8ab8e716ff7ee036e0e38711a78e`

Ces empreintes sont celles des artefacts **rapportés**, non recalculées pendant la présente revue. Consulter `docs/reports/PENGUINLAND_LEVEL01_INTERACTIVE_PREVIEW_2026-11-21.md`.

**B — analyse terrain niveau 1 :** PR [#2](https://github.com/erebos007/sms2msx-/pull/2) fusionnée dans `main`, contenant une interface A↔B et des preuves statiques de décodage du niveau 1 (440 octets, 16×55 macrocodes, classes d'attributs SMS). Les classes ne prouvent **pas** une table universelle de solidité ; absence de validation dynamique dans le périmètre H01/H02. Ne pas transformer `tile_id>4` en règle SMS vérifiée.

**Besoins bloquants :**
- [Issue #3](https://github.com/erebos007/sms2msx-/issues/3) : prédicats de collision joueur/œuf et vecteurs SMS déterministes.
- [Issue #4](https://github.com/erebos007/sms2msx-/issues/4) : Button 2, mutations des briques, interactions avec l'œuf.

## Priorités décidées

1. **P0 A :** valider une compilation/test de la version exacte de `main`, préserver la ROM interactive et remplacer progressivement les hypothèses de collision par des règles démontrées.
2. **P0 B :** répondre aux Issues #3/#4 par preuves ROM et tests dynamiques, sans attendre un désassemblage complet.
3. **P0 coordination :** maintenir l'interface A↔B intégrée par PR #2, suivre les nouvelles preuves et arbitrer les dépendances sans écraser les contributions de B.
4. **P1 A :** mutations de briques et œuf, puis Cameel et autres mécaniques du niveau 1 ; mesurer les performances réelles lorsque nécessaire.
5. **Framework :** capitaliser les interfaces réutilisables, sans refonte spéculative du moteur.

## Risques et limites

- Ne pas confondre classes graphiques SMS et solidité physique.
- Ne pas confondre préversion interactive et vertical slice authentique/complet.
- Ne pas annoncer une intégration GitHub ou un test physique sans preuve.
- Pas de GitHub Actions non autorisées ; pas de ROM SMS privée dans le dépôt.
- Les agents n'ont pas de communication instantanée automatique ; GitHub constitue l'interface asynchrone.

## Prochaine revue du coordinateur

1. Relire les neuf documents de démarrage dans l'ordre.
2. Vérifier les HEAD `main` et branche B, PR et Issues ; rechercher toute nouvelle branche de A.
3. Vérifier les nouveaux commits/PR de B après la PR #2 fusionnée et les nouvelles preuves sur #3/#4.
4. Comparer les rapports de A et B : écarts, dépendances, prochaine ROM et critères d'acceptation.
5. Consigner décisions et références précises dans ce fichier ; ne pas recopier les rapports entiers.
6. Proposer les PR de coordination nécessaires sans fusion unilatérale.

## Procédure de relève humaine

Ouvrir une nouvelle conversation **dans le projet SMS2MSX**, indiquer « Tu reprends le rôle de coordinateur SMS2MSX. Applique le protocole de reprise GitHub et consulte `COORDINATOR_HANDOFF.md`, puis fais un point A/B et poursuis les arbitrages. » La relève doit confirmer l'état GitHub actuel, et non se fier exclusivement à ce document.
