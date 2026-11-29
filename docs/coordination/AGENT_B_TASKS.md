## 2026-11-30 — Functional recovery checkpoint

PR60 merged e7eecc2915b910e0ce49bdcd381175a231bea5a0: B015–B020, 15 identical blobs from 62f0fb9, static guidance only. Gangow recovery branch development/gangow-c003-reprise at b5fbebd172da47e0472045f26b9fb4269d79bff6: seven identical blobs from dccb3f1, based on post-PR60 main; not runtime-wired or newly tested. A: use current main for OnEgg/Force Field/score-time, use recovery branch for Gangow component tests, outer handler, bank/scheduler/sprite integration and both mapper replays; do not merge old branch wholesale. B: continue B021 springs/dispatch/readers from current main, retain existing evidence. C: review incremental PRs; H32 PR54 still requires adaptation. T01–T08 conditional only. No new dynamic validation claimed.

## 2026-11-28 — B020 accepted as static guidance
62f0fb9492d6e16e6c5739d123a4f883697e009f: time C11C, BCD score C116, trajectory43A3, jump modifier0E62. Cadence and spring identity unverified. Continue spring dispatch/egg interactions and indirect flag readers. C003 merged PR59. No Actions.

## 2026-11-28 — B019 handoff (C)
B019 semantic addendum 6d66ccab74840437187187aa84cad216e5572698 accepted as static guidance, not CPU/emulator equivalence. A may consume documented init/collect/phase contracts. B next resolve score/time/flag readers, trajectory 43A3 and spring interactions; publish exact source contracts and discriminant tests. Continue ASM analysis if ROM materialization fails. No Actions.

# Coordinateur → Agent B — B001 (2026-11-24)

## 2026-11-26 — B016 terrain/collision handoff

B016 f627c740a0b9aa358377b225e5acb33ec34ddf8f accepted as static guidance, not dynamic acceptance. A reuse 0766/074B/04F9 and 0B8C/0C88/0C92/0CA9 contracts for Gangow/Cameel; preserve unsigned modulo and asymmetric interval endpoints, E0 side effects. INC DE in 074B does not change HL read by 04F9; verify source and distinguish raw SMS nameword semantics from MSX2 class lookup. B add focused boundary vectors (scroll carry/E0, interval equality/wrap, E0 gate) and proceed OnEgg/Force Field source contracts without duplicating A. Existing verifier PASS reported; new paths not dynamically tested. C003 ZIP supplied by owner; A verify and rebuild, no new commit yet. No merge; PR54/57 HOLD.


## Conservation des jalons reproductibles — 2026-11-26

Appliquer la procédure obligatoire de conservation des archives source complètes et manifestes de PROJECT_INSTRUCTIONS.md à chaque jalon majeur. Vérifier la récupération avant de déclarer le jalon transmissible. C003 : l'utilisateur confirme avoir transmis le ZIP source à A ; la vérification et la reconstruction restent à effectuer par A. Ne pas redemander ce ZIP sans diagnostic précis.


## 2026-11-26 — Rappel impératif du propriétaire

Appliquer le protocole d'exécution autonome de PROJECT_INSTRUCTIONS.md : arbre de décision opérationnel, enchaînement effectif des branches, bascule vers travaux indépendants si blocage, preuves et motif d'arrêt concret. Ne pas terminer sur une annonce de prochaine étape sûre. C vérifie la conformité lors des revues. Les priorités techniques existantes restent inchangées.


## 2026-11-26 — B015 continuation and state0 review

B reports b397681 (273E) and 0585e3d (26FE, 074B, 289C, 2958) accepted as static implementation guidance, not dynamic equivalence. Use corrected instruction boundaries 2778/27CF = CALL initializer then JP283B; preserve unsigned wrapping, asymmetric probes, same-service continuation, alternating contact guard and E0 side effect. Existing verifier PASS reported, no new dynamic vectors. A can proceed with Gangow component without waiting for C003 archive or full build. B should deliver focused vectors for 273E branches, wrap/equality at 26FE, 074B E0 gate and 289C alternating contact; resolve 0766/04F9/0B8C dependencies from original source. A's C003 reconstruction remains primary, but if environment blocked, publish exact failing command and continue independent component work. C has not independently executed tests. PR54/57 remain HOLD; no new A C003 branch visible at this checkpoint.


## 2026-11-25 — Gangow timed component review

B015 a63ed49: five movement and five animation model vectors reported PASS, helper opcodes inspected, states1/2/4/5 documented. A003 head24bb6ad on development/agent-a-gangow-timed-20261125: C reviewed gangow_timed.c/.h and test; states4/5 and entry2 match documented byte countdown/animation ordering. Targeted component acceptance, not runtime acceptance. A reports GCC C99 UBSan PASS; C did not rerun. No ROM build or emulator yet.

B015 helper addendum accepted as static evidence. Complete 26FE and terrain helper dependencies, entry guards and placement semantics; prioritize A's actual missing inputs, not duplicate timed component tests.

## 2026-11-25 — B015 actor delivery reviewed by C

B015 8274c55 accepted as partial static implementation guidance, not full equivalence: Cameel/brick spawn, target snapshot, release/cull/collision order; Gangow six-state dispatch; 50 rounds/777 placements. Reported 10 signatures and 8 modeled vectors PASS, not independently rerun by C. Addendum 3fe0a24 provisional: 1AF3/1B07 modular 8.8 addition, conditional double Y integration of brick; five proposed vectors not executed. Reports on research/penguinland-b015-actor-contracts-20261125, issue3.

Verify helper opcodes and five addendum vectors, complete Gangow substate/helper dependencies incrementally. Preserve distinction between static and dynamic evidence; no redundant wall replay where Codex already covers it.

## 2026-11-25 — P0 consolidated egg roll candidate

Codex reports source e5c2baeaa7f7f82eb6b5ddbff7e72ebd9407fb20, head dbed3e9, archive SMS2MSX-C002-egg-roll-e5c2bae.zip at 93f9b272629bfebb0e4bb7a32761039f8d990e09 SHA256 7509abcadb2e6bde6d1ab1c2e913784afd85a49367a22295a5e5b2bf54d6323e. Six builds, 79 host tests, standalone UBSan roll test, 12 natural replays reported. Earlier ab34ef7 paired SMS/MSX fall Y80->96 camera16 states12->13->12, X231/232. Wall/VBlank repair 84ed5f9 reported; paired left jump returns Y80 but apex differs (SMS30.125 vs MSX41–45); right comparison confounded by egg. H28 legacy replay red (SAT count and trajectory), not waived. Remaining source gaps: player 8.8 Vx, full push guards, egg hitbox/pose, run/on-egg states, reverse collision1590h, Force Field visual/bonus. Bank4 traced3F4Fh (177 bytes free), bank6 1DD8h (2228h free); do not allocate blindly. P0 HOLD until independent acceptance and documented regression disposition.

Reuse Codex paired wall and natural fall replays; do not duplicate B015 captures already covered. Focus source-derived player service cadence/apex discrepancy, remaining egg push guards and actor contracts. Validate only unresolved cases.

## 2026-11-25 — Source-first porting (owner directive, PR58)

Original Z80 source is the behavioral authority. Read routines, callers, data and execution order before implementation; port or translate states, guards, constants, signed/fixed-point arithmetic and side effects. Adapt hardware interfaces only as needed for MSX2. Replays validate equivalence, not infer behavior already specified by source. Record source-to-target routine mapping and justified deviations; unknown or unavailable source must be explicitly marked. Apply PROJECT_INSTRUCTIONS.md.
B: B015 is validation of source-derived behavior, not a prerequisite to porting known routines. Prioritize routine inventory, call/data dependencies and hardware adaptation contracts; dynamic investigation only for unknowns or discrepancies.


## B015 — P0 natural SMS wall-jump oracle (2026-11-25)

B014 static probes and integration vectors received; do not repeat them. Capture natural SMS input-only wall-adjacent jumps in both directions, with open-space control, release/held jump, ceiling and landing where feasible. Record consumed input, state, anchor SCREEN/WORLD, scroll, 8.8 velocity, head X±5/Y−16 and side X±6 probes and effective classes, first divergence against A/Codex traces. Preserve original frame/service distinction. If emulator or fixture unavailable, publish exact blocker and continue source-backed Gangow actor contract for A. Send incremental results to A and Codex. No runtime edits or Actions.

## 2026-11-25 — Owner-approved actor contracts

P0 natural SMS player/egg/Force Field oracle remains urgent. In parallel with A's autonomous actor development, produce an exhaustive actor/interactive-object inventory from original dispatch tables, level placement/spawn data and source routines, reusing existing RE. Prioritize Gangow, Cameel, dropped bricks, springs, bonuses and hidden objects. For each provide init, FSM, fixed-point physics, probes, animation descriptors, lifecycle, interactions, score/audio and level dependencies; distinguish static proof, dynamic evidence and unknowns. Deliver incremental contracts to A without waiting for full inventory. Use dynamic RE to resolve ambiguities and validate, not duplicate source analysis. No runtime changes or Actions.

## P0 checkpoint — wall jump and descent

P0 targeted oracle: determine original SMS wall-adjacent jump behavior and exact vertical/head probes and state guards, especially class20 and side probe X±6. A established MSX2 regression d142c22 X14/Y64 occupied(14,63) cell(1,7), parent X16 jumps. Provide discriminating natural SMS replay or source-backed vectors; distinguish observed from inferred. Avoid duplicating runtime changes.

## URGENT P0 — user ROM test 2026-11-24

User reports on SMS2MSX-C002-postmap-stream-2929ea9.zip: missing assets, incorrect penguin sprite, controlled sprite can move ONLY inside walls instead of outside walls on platforms. Observed by user, not yet reproduced by coordinator. Supersedes conflicting feature priorities below. P0 RE support: establish original player movement/collision contract for walking on platforms, wall blocking, jump/fall/landing, exact probe positions, class masks and sprite anchor; reuse existing RE first. Provide discriminating natural replay checkpoints and sprite descriptor/pattern mapping for player. Prioritize this over victory/postmap research. No Actions.

## Binary archive exchange — validated 2026-11-24 16:28 UTC

A successfully retrieved B007 from the pinned archive commit and verified SHA-256, CRC and 100 manifest entries. Direct connector binary reads and unauthenticated raw/Git HTTPS failed. Use the authorized GitHub connector to list the parent directory at the exact archive commit: `GET https://api.github.com/repos/erebos007/sms2msx-/contents/artifacts/validation?ref=b21c1b6c70fa85ff9f4c2b221f293a2d43db2cb5`. Select the exact filename and blob SHA; use its temporary `download_url` unchanged in a local HTTP client (`curl --fail --silent --output archive.zip "$DOWNLOAD_URL"`). Never publish or log the temporary URL. Refresh directory listing if expired. Verify expected SHA-256 before extraction, CRC, safe paths, no duplicate entries or symlinks, complete manifest coverage and hashes; extract in isolation. Producers publish filename, pinned archive commit, source commit and SHA-256, not temporary URLs. PR57 archive access HOLD lifted; independent builds/replays still pending. No Actions.

## Checkpoint — 2026-11-24, PR57

B005/B006/B007 received. Prioritize victory/postmap sequence oracle: map row 3Dh, scroll cadence, end state and transition, discriminating positive/negative vectors. Coordinate with Codex; no duplication of existing evidence. H32 support on first measured divergence from A.

Mission active : reverse engineering ciblé sur les blocages gameplay de A et Codex. Codex reprend le développement fonctionnel selon AGENTS.md ; B reste propriétaire des preuves SMS. Créer dans ta conversation une tâche récurrente horaire à H+10 si disponible.

À chaque réveil lire le bootstrap prescrit, ce fichier, CODEX_TASKS.md, les statuts, Issues et PR récents. Travailler sur research/penguinland-sms-re ou branche RE ciblée ; ne pas modifier le runtime MSX2. Priorité aux divergences concrètes H23/H24/H28, sortie état œuf 13h, collisions et mutations terrain nécessaires au niveau 1 complet. Vérifier les preuves déjà intégrées H31/H32 et autres avant toute investigation ; ne pas répéter les analyses. Répondre aux besoins A/Codex via RE_DEVELOPMENT_INTERFACE.md et Issues existantes. Fournir adresses, constantes, pseudocode, gardes, traces reproductibles et vecteurs de test ; distinguer frame, tick et service_index. Réutiliser DevLab, Gearsystem, Chimera et ressources privées disponibles. RE exploratoire seulement après blocages concrets.

À chaque jalon publier sur ta branche un état daté avec TASK_ID, OWNER, STATUS, BASE_SHA, HEAD_SHA (ou commit testé), DEPENDENCIES, TESTS_EXECUTED, EVIDENCE, NEXT_ACTION, LAST_UPDATE_UTC. Distinguer preuves statiques, dynamiques, hypothèses et confiance ; indiquer les tests non exécutés. PR ciblées selon gouvernance. Vérifier tous les déclencheurs avant toute écriture distante ; aucune Action même indirecte, aucune ROM commerciale ni BIOS privé. En cas de doute ne pas écrire. Continuer un travail indépendant si bloqué. Ne notifier l'utilisateur que pour jalon significatif ou intervention indispensable. Ne pas supposer que la tâche planifiée dispose des ressources privées.
