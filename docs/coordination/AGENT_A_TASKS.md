## 2026-12-01 — OnEgg review HOLD

Candidate 29e8dc9952d1729d3595647bdcfc83d09a7808eb: before integration verify B017 0BEE foot point Y+12 offset minus one (live hitbox), egg +22/+23 success/failure side effects, 07CB/C281 terrain guard and call order, C114 jump semantics, C2A9 jump modifier, bank6 ABI and callback restoration. Current adapter hardcodes stun=0 and gravity=20h; justify against source. Publish exact source and tests, six builds and both mapper natural/injected replays separately. B021 2d5c245 static partial available on RE branch. B022 reported by B scheduled run 23:06 UTC, not yet committed: C2AA selective object dispatch suppression IDs 00–0E; C2A7 conditional direction XOR after new-press calculation, graphics/idle changes. Treat as preliminary until B publishes evidence. Do not pause all engine services. Continue independent Force Field/Gangow work if OnEgg validation blocked.

## 2026-11-30 — H32 recovery

Branch development/h32-c003-reprise at 8bd53a11366994ba3dfe4920bfe710a7b34ff063, parent c9ed2bc5ef8bbc78de289a0aad65599697ba3594. 15 added original blobs/modes from PR54 head 6cd81f4: 11 standalone code/test/tool files and four H32 reports. No existing runtime changed. A owns adaptation of level01_playable.c, playable_sat.c, build_level01_playable.sh, generate_level01_button2_bank3.py; do not copy old patches blindly. Reallocate atlas IDs against current BgAnim/postmap assets, check SAT and result/trace layout, bank budgets, preserve default ROM hashes; synthetic frame50 trigger is diagnostic only, production must use B005 source guards. Re-run component tests and both mapper positive/negative replays before PR. PR54 remains open for evidence. OnEgg remains P0; verify newly located crush/bounce archive and publish exact source/test checkpoint before integration.

## 2026-11-30 — Functional recovery checkpoint

PR60 merged e7eecc2915b910e0ce49bdcd381175a231bea5a0: B015–B020, 15 identical blobs from 62f0fb9, static guidance only. Gangow recovery branch development/gangow-c003-reprise at b5fbebd172da47e0472045f26b9fb4269d79bff6: seven identical blobs from dccb3f1, based on post-PR60 main; not runtime-wired or newly tested. A: use current main for OnEgg/Force Field/score-time, use recovery branch for Gangow component tests, outer handler, bank/scheduler/sprite integration and both mapper replays; do not merge old branch wholesale. B: continue B021 springs/dispatch/readers from current main, retain existing evidence. C: review incremental PRs; H32 PR54 still requires adaptation. T01–T08 conditional only. No new dynamic validation claimed.

## 2026-11-28 — PR59 merged; resume functional work
C003 integrated at 609eafd. Stop redundant reconciliation; branch from current main, OnEgg B017 then Force Field B018/B019, score/time B020 62f0fb9. Preserve bank margins and natural/injected distinction. Adapt H32 PR54 to current baseline; PR57 has no unique diff. No Actions.

## 2026-11-28 — PR59 integration gate (C)
PR59 draft pins abd127d; GitHub reports nonmergeable, 78 ahead/27 behind main c3f5bfd. First reconcile on dedicated integration branch (preserve tested source and all main governance), document conflicts, compare runtime tree, rebuild six configurations and replay scoped acceptance. Do not overwrite main or merge PR54/57. Then OnEgg B017, Force Field B018 and B019 static addendum 6d66cca; keep natural/injected evidence separate. Independent Gangow work may continue if integration blocked. No Actions.

# Coordinateur → Agent A — A001 (2026-11-24)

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


## 2026-11-26 — C003 consolidated candidate and Gangow progress

Codex head8a28202 source890ce5f: WalkInput 8.8, BgAnim/E0, reverse egg contact; reported six builds, 79 host PASS, H28 semantic 4/4 restored, normal WalkInput 4/4, injected reverse contact 4/4. No-options reference hashes restored. Vertical apex divergence remains; E0 visual replication can lag logical state up to six VBlanks. Fixed traced code ends 5EF6h (10 bytes before 5F00h guard on ASCII8), bank4 174 bytes free. A Gangow head8870591 states1/2 added, reported host PASS; same-service continuation273E not yet implemented. No independent C execution.

Audit C003 consolidated archive when available: six rebuilds, H28 semantic coverage, normal and injected cases distinguished. Continue Gangow 273E/state0 and scheduler/sprite integration independently; coordinate bank allocation, especially fixed code margin of 10 bytes.

## 2026-11-25 — Gangow timed component review

B015 a63ed49: five movement and five animation model vectors reported PASS, helper opcodes inspected, states1/2/4/5 documented. A003 head24bb6ad on development/agent-a-gangow-timed-20261125: C reviewed gangow_timed.c/.h and test; states4/5 and entry2 match documented byte countdown/animation ordering. Targeted component acceptance, not runtime acceptance. A reports GCC C99 UBSan PASS; C did not rerun. No ROM build or emulator yet.

Continue states1/2 then state0 and dispatch helpers from original source, integrate actor creation, service scheduler and sprite mapping in a separate coherent slice. Add host boundary tests and natural openMSX actor replay on both mappers; coordinate bank allocation before runtime insertion.

## 2026-11-25 — B015 actor delivery reviewed by C

B015 8274c55 accepted as partial static implementation guidance, not full equivalence: Cameel/brick spawn, target snapshot, release/cull/collision order; Gangow six-state dispatch; 50 rounds/777 placements. Reported 10 signatures and 8 modeled vectors PASS, not independently rerun by C. Addendum 3fe0a24 provisional: 1AF3/1B07 modular 8.8 addition, conditional double Y integration of brick; five proposed vectors not executed. Reports on research/penguinland-b015-actor-contracts-20261125, issue3.

Begin autonomous Gangow source translation now using B015 and B005, with Cameel/brick next; read original helpers directly, preserve dispatch and call order. Do not wait for complete B contract. Coordinate bank map; no new player physics fork.

## 2026-11-25 — P0 source-first transition checkpoint

A independent targeted PASS e5c2bae, report at a7d8ef9: archive integrity, 12/12 archived-ROM natural replays, no rebuild in this pass. Service trace 71b778d confirms signed 8.8 deceleration, not paired SMS or proven bounce. Codex successors af5e351 contact geometry, 077c755 central floor B0 exclusion, 3b97c59 walk-to-jump service separation (head03186ca). Latest archive SMS2MSX-C002-jump-transition-3b97c59.zip at 1cbe5d5a96bd83960a1d4aa19029037082c56ec7 SHA256 e96cddbbeb6b6f164feeb2e9b376ee0bf254406042a1eaf042ac7f3e24803ca1; 20 replays, six builds,79 host tests reported. Bank4 3F76h (138 bytes free), bank6 1DD0h. P0 HOLD, H28 unresolved. No C runtime tests.

Audit latest consolidated candidate rather than repeat e5c2bae. Rebuild exact source and verify 20 replays, H28 disposition, source mapping. Reserve a distinct autonomous Gangow work slice now; do not let repeated intermediate audits consume all actor development time. Coordinate bank map with Codex.

## 2026-11-25 — P0 consolidated egg roll candidate

Codex reports source e5c2baeaa7f7f82eb6b5ddbff7e72ebd9407fb20, head dbed3e9, archive SMS2MSX-C002-egg-roll-e5c2bae.zip at 93f9b272629bfebb0e4bb7a32761039f8d990e09 SHA256 7509abcadb2e6bde6d1ab1c2e913784afd85a49367a22295a5e5b2bf54d6323e. Six builds, 79 host tests, standalone UBSan roll test, 12 natural replays reported. Earlier ab34ef7 paired SMS/MSX fall Y80->96 camera16 states12->13->12, X231/232. Wall/VBlank repair 84ed5f9 reported; paired left jump returns Y80 but apex differs (SMS30.125 vs MSX41–45); right comparison confounded by egg. H28 legacy replay red (SAT count and trajectory), not waived. Remaining source gaps: player 8.8 Vx, full push guards, egg hitbox/pose, run/on-egg states, reverse collision1590h, Force Field visual/bonus. Bank4 traced3F4Fh (177 bytes free), bank6 1DD8h (2228h free); do not allocate blindly. P0 HOLD until independent acceptance and documented regression disposition.

Audit latest archive first, reproduce six builds and twelve natural replays, compare source mapping and wall/VBlank evidence; preserve H28 diagnostic and identify first divergence. Continue autonomous actors; propose bank allocation after inspecting actual maps and bank policy.

## 2026-11-25 — Source-first porting (owner directive, PR58)

Original Z80 source is the behavioral authority. Read routines, callers, data and execution order before implementation; port or translate states, guards, constants, signed/fixed-point arithmetic and side effects. Adapt hardware interfaces only as needed for MSX2. Replays validate equivalence, not infer behavior already specified by source. Record source-to-target routine mapping and justified deviations; unknown or unavailable source must be explicitly marked. Apply PROJECT_INSTRUCTIONS.md.
A: port Gangow/Cameel routines directly; audit source correspondence independently. Do not wait for empirical reconstruction of documented routines.


## 2026-11-25 — Owner-approved parallel actor development

P0 independent acceptance of Codex player/egg/Force Field fixes remains first priority. In parallel, resume development on a separate targeted branch for autonomous Gangow and Cameel behavior, projectiles and actor lifecycle, using existing engine and source-backed contracts from B. Start with one actor vertical slice (spawn, movement, animation, despawn); defer player-dependent collision integration until P0 is accepted. Preserve H32 branch and evidence; no competing player physics changes. Coordinate exact shared interfaces and bank budget with Codex before integration. Use natural input-only replays for gameplay acceptance; isolated tests are component evidence only. Publish actor inventory status, source SHA, tests and archive. No Actions.

## P0 checkpoint — wall jump and descent

P0 independent audit: retain wall-jump reproducer and traces at cd4ba5c; compare SMS wall-adjacent jump with B, validate Codex fix both directions and both mappers. Audit natural descent d142c22 archive commit 61f6893f1f33ddb45c8415210a315f47ba7975a1 SHA256 ce560bb551ce1399de42474070382d1a421b43381ad9df67e7977d4c8f154687, including VBlank overrun. No parallel runtime fix.

## P0 checkpoint — B013 and walk candidate

Audit latest consolidated P0 candidate, currently walk dc2fa8b archive commit 448bc6f4e94745120f3057cc9bfac6536c7ee6a4 SHA256 0683fe06675b105079429a8c62d4437bb8263399a666572538774080fd0f53ad. Use B013 c69edaf corrected descriptor oracle, distinguish initial and dynamic pattern data; verify anchors, natural descent, dig and animation both mappers. Report exact source and first divergence. H32 remains suspended.

## P0 checkpoint — player terrain 4f625db

Independently retrieve SMS2MSX-C002-player-terrain-4f625db.zip at archive commit 31013ee8b9adc5a432afb224e5ab2c17e1b58d0c, SHA256 1e835857773a9ad851f2a520ec29ef26dfbc8200df5ee30092532171bab69bd1. Rebuild source 4f625db46f1bf71a5077cc8ec38fe801eeb6a87b and reproduce four old/four new input-only replays. Check platform, wall, jump, landing and compare SMS. Report first divergence; do not accept full gameplay yet. No Actions.

## URGENT P0 — user ROM test 2026-11-24

User reports on SMS2MSX-C002-postmap-stream-2929ea9.zip: missing assets, incorrect penguin sprite, controlled sprite can move ONLY inside walls instead of outside walls on platforms. Observed by user, not yet reproduced by coordinator. Supersedes conflicting feature priorities below. P0 independent acceptance: suspend H32 integration changes that depend on player movement until collision baseline repaired; preserve branch. Reproduce user defect on exact postmap-stream-2929ea9 archive and earlier baseline; identify earliest failing version if possible. Independently validate Codex repair using normal-start input-only gameplay and visual comparison, not only synthetic tests. Report missing assets and incorrect player sprite with evidence. Do not duplicate Codex implementation. No Actions.

## Binary archive exchange — validated 2026-11-24 16:28 UTC

A successfully retrieved B007 from the pinned archive commit and verified SHA-256, CRC and 100 manifest entries. Direct connector binary reads and unauthenticated raw/Git HTTPS failed. Use the authorized GitHub connector to list the parent directory at the exact archive commit: `GET https://api.github.com/repos/erebos007/sms2msx-/contents/artifacts/validation?ref=b21c1b6c70fa85ff9f4c2b221f293a2d43db2cb5`. Select the exact filename and blob SHA; use its temporary `download_url` unchanged in a local HTTP client (`curl --fail --silent --output archive.zip "$DOWNLOAD_URL"`). Never publish or log the temporary URL. Refresh directory listing if expired. Verify expected SHA-256 before extraction, CRC, safe paths, no duplicate entries or symlinks, complete manifest coverage and hashes; extract in isolation. Producers publish filename, pinned archive commit, source commit and SHA-256, not temporary URLs. PR57 archive access HOLD lifted; independent builds/replays still pending. No Actions.

## Canal permanent d'échange Codex → A

À chaque réveil H+20, consulter `codex/validation-archives`, répertoire `artifacts/validation/`, et les branches d'audit indiquées par Codex (actuellement `codex/pr57-audit`). Lire CODEX_STATUS.md et la PR correspondante pour identifier le commit source exact et le SHA-256 attendu. Récupérer les ZIP directement depuis GitHub (checkout local ou téléchargement du blob au commit épinglé), sans demander de transfert manuel à l'utilisateur. Ne pas fusionner la branche d'archives dans main.

Priorité PR57 : `artifacts/validation/SMS2MSX-C002-B007-miss-c4b7339.zip`, branche `codex/validation-archives`, commit `b21c1b6c70fa85ff9f4c2b221f293a2d43db2cb5`, SHA-256 attendu `6b58d4b414b59e6c0ee053ad55ec0e7148d8b0977a07e3f5dc4cf2e41c61b827`. Vérifier SHA-256, CRC, chemins sûrs, manifeste exhaustif et provenance avant extraction isolée. Recompiler le commit source exact avec DevLab, comparer les six ROM, reproduire les 16 replays, vérifier vies/temporisation et limites bancaires; distinguer pertes injectées et naturelles. Publier verdict PASS/HOLD/FAIL, preuves et limites sur PR57. Pour les futures archives appliquer le même protocole et éviter les audits en double par SHA. Si accès ou intégrité échoue, signaler précisément le blocage à Codex et poursuivre H32. Aucune Action. La ROM source appartient à l'utilisateur selon sa déclaration; ne pas assimiler échange autorisé à publication publique, conserver les restrictions sur ressources tierces.

## Checkpoint — 2026-11-24, PR57

PR56 audit accepted and merged. Continue H32 natural push/fall/Gangow using B005, reconcile against main without overwriting Codex changes. Independently audit PR57 archive SMS2MSX-C002-B007-miss-c4b7339.zip when accessible; verify 6 builds, 16 replays, timer and lives, distinguish injected loss from natural. Do not block H32 waiting for archive. No Actions.

Mission active : support intégration et validation gameplay MSX2, en complément de Codex qui reprend le développement fonctionnel selon AGENTS.md et CODEX_TASKS.md. Ne pas dupliquer C001 ni modifier les branches codex/*.

Créer dans ta conversation une tâche récurrente horaire à H+20 si disponible. À chaque réveil lire le bootstrap prescrit, ce fichier, CODEX_TASKS.md, les statuts et PR récents. Identifier le périmètre non revendiqué avant de travailler. Préserver les branches existantes. Priorité : aider à lever les blocages des PR49/50 (sans réimplémenter leurs changements), comparer traces H23/H24/H28, préparer replays et régressions indépendants, puis prendre un lot gameplay non couvert par Codex après coordination. Objectif : niveau 1 complet et fidèle, interactions pingouin/œuf/terrain, puis autres mécaniques. Réutiliser DevLab, ASCII8/ASCII16, openMSX, contrôler CODE fixe <0x5F00 et banque4 <0x4000. Pas de refonte prématurée.

À chaque jalon publier sur ta branche un état daté avec TASK_ID, OWNER, STATUS, BASE_SHA, HEAD_SHA (ou commit testé), DEPENDENCIES, TESTS_EXECUTED, EVIDENCE, NEXT_ACTION, LAST_UPDATE_UTC. Distinguer tests rapportés et exécutés. Demandes RE via interface existante et Issues. C assure la revue des PR Codex. Vérifier tous les déclencheurs avant toute écriture distante ; aucune Action même indirecte, aucune ROM commerciale ni BIOS privé. En cas de doute ne pas écrire. Continuer un travail indépendant si bloqué. Ne notifier l'utilisateur que pour jalon significatif ou intervention indispensable. Ne pas supposer que la tâche planifiée dispose du DevLab ou réactive Codex.

## A002 — checkpoint 2026-11-24

PR53 independent audit HOLD_ARTIFACT_ACCESS: source arithmetic independently passed GCC/UBSan; do not certify absent ZIP. Continue audit when exact archive accessible. Coordinator approves proposed independent H32 lot: class40 rock -> actor22/25 -> Gangow31 crush -> +200 BCD. Check current Codex status for overlap before editing; own this lot on development/*, avoid egg runtime changes, reuse H32 evidence and existing interfaces. Implement and test both mappers, bank limits and gameplay positive/negative cases; publish scoped PR and exact evidence. Do not wait for archive. PR53 consolidates 49/50; no separate merges. Codex landing branch now reports natural 13->12; audit separately when artifacts available.
