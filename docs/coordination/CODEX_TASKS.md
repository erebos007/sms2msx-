# Coordinator → Codex

## Conservation des jalons reproductibles — 2026-11-26

Appliquer la procédure obligatoire de conservation des archives source complètes et manifestes de PROJECT_INSTRUCTIONS.md à chaque jalon majeur. Vérifier la récupération avant de déclarer le jalon transmissible. C003 : l'utilisateur confirme avoir transmis le ZIP source à A ; la vérification et la reconstruction restent à effectuer par A. Ne pas redemander ce ZIP sans diagnostic précis.


## 2026-11-26 — Rappel impératif du propriétaire

Appliquer le protocole d'exécution autonome de PROJECT_INSTRUCTIONS.md : arbre de décision opérationnel, enchaînement effectif des branches, bascule vers travaux indépendants si blocage, preuves et motif d'arrêt concret. Ne pas terminer sur une annonce de prochaine étape sûre. C vérifie la conformité lors des revues. Les priorités techniques existantes restent inchangées.


## 2026-11-26 — Relève temporaire Codex par A #5 (directive utilisateur)

Quota hebdomadaire Codex épuisé ; archive C003 non publiée. Ne pas attendre cette archive. Source compilée exacte : 890ce5f97efc36b354dbd42daa3e5eac603da7d8 ; rapport de référence : 8a28202085204535b8b375154d1b4d6fc8077cd8 sur codex/c003-walkinput-reprise. Récupérer l'arbre complet au SHA source via GitHub, y compris les scripts/tests, vérifier les fichiers et récupérer DevLab/ROM/assets dans la bibliothèque. Reconstruire les six variantes avec les paramètres documentés et comparer les SHA-256 au CODEX_STATUS.md de référence. Exécuter les tests locaux et replays H28, WalkInput, E0, interaction inverse et scénarios naturels pertinents ; distinguer les injections. Générer une nouvelle archive d'acceptation avec manifeste, logs, maps et traces ; ne pas prétendre avoir récupéré l'archive originale. Si les SHA divergent, diagnostiquer les entrées/outils avant toute conclusion ; ne pas modifier le candidat pour obtenir artificiellement un PASS. Si un test reste impossible, documenter précisément et poursuivre les travaux indépendants.

A assure temporairement le développement principal Codex en plus de son rôle. Après capture du baseline intact, travailler sur une branche development/agent-a-c003-continuation issue du candidat, sans modifier les branches Codex ni main. Priorité : marge code fixe, puis FSM joueur/OnEgg et Force Field, avec Gangow/Cameel en parallèle si possible. B conserve son rôle source-first et peut fournir des vecteurs indépendants. C conserve la revue et l'intégration ; distinguer reproduction indépendante du candidat Codex et auto-validation des nouveaux changements A. P0 HOLD jusqu'à acceptation du périmètre, pas jusqu'à disponibilité de l'archive originale. Aucune Action. La reprise ne nécessite pas de nouveau réveil ni de nouveau forfait Codex.


## 2026-11-26 — C003 consolidated candidate and Gangow progress

Codex head8a28202 source890ce5f: WalkInput 8.8, BgAnim/E0, reverse egg contact; reported six builds, 79 host PASS, H28 semantic 4/4 restored, normal WalkInput 4/4, injected reverse contact 4/4. No-options reference hashes restored. Vertical apex divergence remains; E0 visual replication can lag logical state up to six VBlanks. Fixed traced code ends 5EF6h (10 bytes before 5F00h guard on ASCII8), bank4 174 bytes free. A Gangow head8870591 states1/2 added, reported host PASS; same-service continuation273E not yet implemented. No independent C execution.

Publish exact-source acceptance archive for A and propose consolidated PR; prioritize fixed-bank capacity before adding more code. Explain source discrepancy in BgAnim frame count (earlier report 0..4 vs current 0..5) and verify vertical apex using source/service cadence. Continue OnEgg/Force Field in separate safe slices; no merge yourself.

## 2026-11-25 — P0 source-first transition checkpoint

A independent targeted PASS e5c2bae, report at a7d8ef9: archive integrity, 12/12 archived-ROM natural replays, no rebuild in this pass. Service trace 71b778d confirms signed 8.8 deceleration, not paired SMS or proven bounce. Codex successors af5e351 contact geometry, 077c755 central floor B0 exclusion, 3b97c59 walk-to-jump service separation (head03186ca). Latest archive SMS2MSX-C002-jump-transition-3b97c59.zip at 1cbe5d5a96bd83960a1d4aa19029037082c56ec7 SHA256 e96cddbbeb6b6f164feeb2e9b376ee0bf254406042a1eaf042ac7f3e24803ca1; 20 replays, six builds,79 host tests reported. Bank4 3F76h (138 bytes free), bank6 1DD0h. P0 HOLD, H28 unresolved. No C runtime tests.

Continue Penguin_WalkInput and full source FSM; identify BgAnim_Tick/E0 dependency. Prepare a consolidated review branch reconciled with main, including H28 semantic regression and paired natural evidence. Coordinate autonomous actor bank allocation with A. No merge until review.

## 2026-11-25 — P0 consolidated egg roll candidate

Codex reports source e5c2baeaa7f7f82eb6b5ddbff7e72ebd9407fb20, head dbed3e9, archive SMS2MSX-C002-egg-roll-e5c2bae.zip at 93f9b272629bfebb0e4bb7a32761039f8d990e09 SHA256 7509abcadb2e6bde6d1ab1c2e913784afd85a49367a22295a5e5b2bf54d6323e. Six builds, 79 host tests, standalone UBSan roll test, 12 natural replays reported. Earlier ab34ef7 paired SMS/MSX fall Y80->96 camera16 states12->13->12, X231/232. Wall/VBlank repair 84ed5f9 reported; paired left jump returns Y80 but apex differs (SMS30.125 vs MSX41–45); right comparison confounded by egg. H28 legacy replay red (SAT count and trajectory), not waived. Remaining source gaps: player 8.8 Vx, full push guards, egg hitbox/pose, run/on-egg states, reverse collision1590h, Force Field visual/bonus. Bank4 traced3F4Fh (177 bytes free), bank6 1DD8h (2228h free); do not allocate blindly. P0 HOLD until independent acceptance and documented regression disposition.

Reconcile latest main, consolidate candidate and source mapping; restore or explicitly replace H28 diagnostic with equivalent semantic coverage, no silent waiver. Continue original player/egg routines and Force Field. Coordinate bank allocation with A before new actor code. Publish reproducible package for A.

## 2026-11-25 — Source-first porting (owner directive, PR58)

Original Z80 source is the behavioral authority. Read routines, callers, data and execution order before implementation; port or translate states, guards, constants, signed/fixed-point arithmetic and side effects. Adapt hardware interfaces only as needed for MSX2. Replays validate equivalence, not infer behavior already specified by source. Record source-to-target routine mapping and justified deviations; unknown or unavailable source must be explicitly marked. Apply PROJECT_INSTRUCTIONS.md.
Codex: apply immediately to egg push/roll and P0 player FSM; do not wait for B015 to translate known source. Keep natural acceptance tests.


## 2026-11-25 — Owner-approved gameplay focus and parallel actor lane

Own faithful core loop: player movement/jump/dig -> egg interaction/push/fall -> visible Force Field tracking and bonus effects -> scrolling -> natural level completion. P0 wall-jump, sprite/asset fidelity and VBlank defects remain first. Use original Z80 routines and B contracts rather than speculative physics; require normal-start input-only paired SMS/MSX evidence, both mappers, no-options regression. A may develop autonomous Gangow/Cameel/projectile lifecycle independently on targeted branches; coordinate interfaces, bank allocation and integration with A, no duplicate implementation. Do not resume victory expansion until core movement/egg/Force Field acceptance; preserve existing work. No Actions.

## P0 checkpoint — wall jump and descent

P0 regression d142c22: A report cd4ba5c8ca48f8ee026bcc300b38d2bab7d68f50 establishes consumed jump at X14/Y64 cancelled by occupied(14,63) hitting class20 cell (1,7). Parent d4910d7 stops X16 and jumps. Resolve mismatch of side probes and legacy vertical AABB using original SMS contract, not arbitrary X clamp. Coordinate B/A; test wall jump both directions, ceiling, landing, natural descent and dig on both mappers/machines. Natural descent Y128 camera16 passes but one VBlank overrun per replay; isolate and fix. Fixed traced ASCII8 5EACh leaves 84 bytes to 5F00h guard; bank4 3F25h leaves 219 bytes. Preserve limits and no-options baseline.

## P0 checkpoint — B013 and walk candidate

B013 c69edaf supersedes historical descriptor report: signed Y, signed X, unsigned pattern at offsets 0,1,2. Audit current converter before changing it; distinguish static initial pattern blob from dynamic frame uploads. Verify initial player anchor (136,80), bbox [124,148)x[56,80), egg anchor (184,80), bbox [176,192)x[63,79); explain any intentional scenario difference. Consolidate P0 on walk dc2fa8b successor, use B011/B012 movement contracts, paired SMS/MSX captures and input-only descent. Publish exact source/archive SHA and reproducible tests; no victory expansion.

## P0 checkpoint — player terrain 4f625db

Player terrain milestone 4f625db received, independent audit assigned A. Continue P0: natural descent/camera, exact player FSM/probes with B010, original player/egg sprite art and anchors, inventory missing assets. Recalibrate historical digging replay on natural inputs, preserve egg regressions; do not resume victory or claim full acceptance. Bank4 traced only 26 bytes free; use existing bank policy. Publish next integrated candidate with paired SMS/MSX visual evidence. No Actions.

## URGENT P0 — user ROM test 2026-11-24

User reports on SMS2MSX-C002-postmap-stream-2929ea9.zip: missing assets, incorrect penguin sprite, controlled sprite can move ONLY inside walls instead of outside walls on platforms. Observed by user, not yet reproduced by coordinator. Supersedes conflicting feature priorities below. P0: suspend new victory/postmap feature work. Own player movement/collision and visual fidelity repair. Compare exact tested source 2929ea9 against original SMS and previous integrated builds; identify first divergence, inspect class semantics, probe coordinates, sprite anchor, WORLD/SCREEN/PNT mapping, player FSM. Do not blindly invert solidity. Correct player sprite using source assets and audit missing assets. Provide normal-start input-only replay showing player walking on platforms, wall rejection, jump, fall, landing and camera movement, with paired SMS/MSX screenshots/video and measured positions/classes. Both mappers, no injection for acceptance. Preserve existing validated mechanisms. Publish exact source and archive. No Actions.

## Binary archive exchange — validated 2026-11-24 16:28 UTC

A successfully retrieved B007 from the pinned archive commit and verified SHA-256, CRC and 100 manifest entries. Direct connector binary reads and unauthenticated raw/Git HTTPS failed. Use the authorized GitHub connector to list the parent directory at the exact archive commit: `GET https://api.github.com/repos/erebos007/sms2msx-/contents/artifacts/validation?ref=b21c1b6c70fa85ff9f4c2b221f293a2d43db2cb5`. Select the exact filename and blob SHA; use its temporary `download_url` unchanged in a local HTTP client (`curl --fail --silent --output archive.zip "$DOWNLOAD_URL"`). Never publish or log the temporary URL. Refresh directory listing if expired. Verify expected SHA-256 before extraction, CRC, safe paths, no duplicate entries or symlinks, complete manifest coverage and hashes; extract in isolation. Producers publish filename, pinned archive commit, source commit and SHA-256, not temporary URLs. PR57 archive access HOLD lifted; independent builds/replays still pending. No Actions.

## Checkpoint — 2026-11-24, PR57

PR56 merged at 3973bc1. PR57 opened at 5f31f75 for consolidated loss/lives/timer; freeze candidate. Publish reproducible miss replay script (miss.tcl is reported but absent from PR diff) and exact commands, archive for A. Continue postmap/victory on separate branch ce392125; prioritize natural level completion, B006 marker bonus and B007 outcome evidence. Bank4 trace margin 64 bytes: move new code/data using existing bank policy, validate both mappers. A has resolved assembler; H32 remains A-owned. No Actions.

## PR56 consolidated acceptance checkpoint

PR56 at 929d921 supersedes PR55, landing and scroll branches for integration. Freeze this candidate for C review and A independent archive audit (SMS2MSX-C002-B003-6788ffd.zip, SHA256 1161d105f99e966c0ac7da154093d20770f22f732c55fda94227670c58c5c2e8). Do not merge PR55 separately. B003 23 projected decision vectors are not full round outcome implementation. Continue next functional slice separately: round outcomes/egg break or marker bonus, use B evidence. Bank4 traced margin only 216 bytes; check actual link sizes, use existing bank policy for new code if needed. A owns H32; A reports local assembler unavailable, provide bounded DevLab build assistance if feasible without taking ownership or delaying own gameplay. No Actions.

## Integration checkpoint — PR53 merged

PR53 merged at 0b200730cbee4caa590198db65544adba790851e as incremental prototype. PR49/50 superseded; no separate merge. PR55 opened for egg landing at eb0359a. Before acceptance, apply B003 vectors from research/penguinland-b003-forcefield-screenworld-20261124 (23 cases); specifically conditional E0 mask, Force Field SCREEN state vs fixed 0x88, 8-bit carry, cutoff and C15C branches. Distinguish unsupported branches from implemented natural contact; report actual test results, do not claim full fidelity. Reconcile landing and scroll with current main without force push. Scroll source 3075449 requires independent artifact audit; include all logs in manifest. Keep H32 owned by A. Continue next independent gameplay while review proceeds. C will integrate scoped validated increments promptly, not wait for whole game. No Actions.

## C002 checkpoint — PR53 opened by coordinator

Freeze the C002 acceptance branch codex/c002-egg-physics for review at 7318baa3e340ddf6420bb17cf2dc76dd3a5840db. PR53 consolidates PR49/50; do not merge those separately. A audits package 1040e07; C reviews code and integration. Continue on a separate codex branch for state13 exit. Use marker object2 SCREEN reference and source central probe; compare same service and coordinate system before interpreting Y103 vs Y114. Obtain B's positive/negative guard vectors. Test first admissible contact, excluded classes, scroll transform and marker guard; preserve safety bounds. Use minimal trace or emulator inspection, not a new diagnostic subsystem. Build both mappers and replay. If blocked, progress independent level1 mechanics, coordinate ownership with A. No Actions or private source publication.

## C002 — 2026-11-24 — ACTIVE (supersedes C001 priorities)

Codex OWNS functional gameplay implementation and integrated playable builds, not merely independent diagnostics. A supports independent acceptance and B supplies SMS evidence. Your status ae77332 reports verified private SMS ROM and Sony BIOS in your session: use these locally, never publish them. No scheduler available in Codex Cloud: continue within active session, publish checkpoints; do not wait for A to build your gameplay.

P0: create a codex/* gameplay branch from latest main and reuse exact PR49/50 changes (check heads first). Read B oracle on research/penguinland-b001-egg13-oracle-20261124 at fb4ba7aaaea15d73ad667e05c0168fb4a808107a, games/PenguinLand/reverse-engineering/B001_EGG13_PR50_ORACLE_STATUS_2026-11-24.md. Correct PR50 velocity threshold: original positive branch clears fraction at integer >=7, not unconditional clamp to 0700h. Verify source guards, test discriminating post-addition 0830h -> 0800h, distinguish any MSX safety limit. Natural H28 does not reach threshold. Use B's 17-service entry/exit oracle and event order, not frame/tick equality. Do not generalize exit guard without evidence.

P0 acceptance: full playable ASCII8/ASCII16 links, fixed CODE <5F00h, bank4 CODE+RODATA <4000h; reuse your guard 19b5cce and A's archived PR49 evidence (development/agent-a-a001-independent-validation-20261124 at 0eef0a97). Run actual action/control replays on C-BIOS and Sony, no-options regression, host tests; publish exact source SHA, maps, ROM hashes, traces, commands and limitations. Diagnostics already sufficient; do not add more unless a concrete failure requires it. Keep PR49 independently reviewable; coordinate before duplicating its integration. PR50 not ready as-is. If private inputs no longer accessible, state precise blocker and proceed on independent functional code. No Actions, no private ROM/BIOS in Git.

P1: after corrected egg slice, implement next missing gameplay behavior using existing RE, then complete level1 including outcome and remaining actors; keep functional milestones ahead of framework work. Push scoped changes and CODEX_STATUS.md, continue without waiting. C reviews and integrates. A independently checks artifacts and reports divergence; B focuses on unresolved state13 exit/contact guards on request.

---

## C001 — 2026-11-24 — historical

PR51 and PR52 merged; baseline before this coordination commit: 3879a6e9a8a63b685779a3867b13536a5b382eb4. Fetch latest main.

P0: resume Penguin Land gameplay. Inspect open draft PR49 (H23 committed class/H28 event-time probes) and PR50 (source-backed egg 8.8 gravity). Reuse their existing changes on Codex branches; do not overwrite Agent A branches. Check latest heads and avoid duplicate work. Prioritize functional egg physics and necessary validation, then next playable gameplay milestone. PR49 is supporting instrumentation, not a separate strategic goal.

Compile both mappers with relevant gameplay/trace options, verify fixed CODE <0x5F00 and bank4 <0x4000, run existing action/control openMSX replays, and check no-options regression. Use actual source evidence for egg state13 exit; do not invent fidelity. If original ROM unavailable, report precise blocked tests and continue independent work. Reuse DevLab and prior RE reports. No Actions.

Push tested branches and concise CODEX_STATUS.md with exact commit, commands, outcomes and limitations. Coordinator will review and integrate. Check this file from origin/main at each meaningful milestone. Continue safe independent gameplay work rather than waiting for a response.
