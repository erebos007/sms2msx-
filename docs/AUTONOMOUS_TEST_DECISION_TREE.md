# Autonomous test decision tree

GitHub `main` is the durable source of truth. Contact the owner only for an irreversible/product decision, missing private input, physical hardware access, or an unresolvable blocker.

## Default loop
1. Read `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, relevant research notes and latest CI.
2. Confirm `main` HEAD and in-flight workflows. Avoid pushes during relevant runs unless a correctness fix is necessary.
3. Form one falsifiable question per experiment; prefer read-only observation and matched controls.
4. Add reproducible scenarios/analyzers. Keep original ROMs private and out of CI artifacts.
5. Batch related changes into one commit on `main`; no branches/PRs unless requested.
6. Let ROM Build, Toolchain CI, Gearsystem and openMSX finish. A superseded/cancelled run is not a failure.
7. Inspect raw artifacts, not just workflow conclusions.
8. Classify failures: infrastructure/toolchain, scenario/API, product-code, or invalid assertion. Repair the relevant layer.
9. For ambiguity, add the smallest discriminating experiment. Never convert missing evidence into PASS.
10. Update status, session state, research, analyzers/tests and handoff in one batch.
11. Repeat until validated or a genuine owner decision/physical test is required.
12. Do not stop after an intermediate success or report a proposed next step as if it were completed. Execute the next branch autonomously; continue through analysis, controlled follow-up, documentation, commit and regression CI until a terminal condition is reached.
13. For user-supplied recordings/projects, inspect the exact source files before interpreting visuals. Decode the associated input/event track using the pinned core schema; correlate movie frame indices, video offsets, input transitions and observed screen changes. Never infer that an action occurred merely because a visual change resembles it. Preserve source hashes and frame ranges.
14. If a recording contains the needed action, derive a deterministic replay from its input track and create a matched control with the same complete history and baseline, differing only in the target action. If it does not contain the action, request only the missing targeted capture.
15. When a format or tool contract is unknown, inspect the pinned source/configuration and existing project parsers before inventing a decoder.

## Autonomous continuation is mandatory
The decision tree is an execution policy, not merely a planning aid. At every checkpoint, choose the next branch from the observed result and execute it without asking the owner for approval. Keep looping until the question is answered, a reproducible failure is isolated, or a genuine owner-dependent/physical blocker is reached. Chat updates are reserved for materially significant checkpoints or terminal blockers.

## Gearsystem rules
- Confirm version and ROM identity/hash; validate memory-area IDs from metadata.
- Pair input-triggered changes with a no-input control at identical frame counts and identical baseline. For a captured TAS event, replay the same input prefix in both runs; omit only the target input in the control.
- Compare full VRAM byte arrays. A name-table change is not automatically terrain destruction: decode base/layout, map changed cells, correlate with player position and inspect pattern IDs. A compact 2x2 pattern change at the player's footprint is likely tile-based player animation.
- For CPU gates, set write watchpoints from reset. Capture PC/register state and bounded disassembly (max range 0x2000); a watchpoint reports PC after the access.
- Do not patch RAM to force a branch until semantics are understood. Forced writes must be isolated, explicitly labelled diagnostics and never production behavior.

## openMSX rules
- For visual VDP changes, produce a screenshot artifact from a running graphical ROM, not a post-test blanked display. Inspect the screenshot before reporting it; a black/blank screenshot is not visual evidence. Preserve the exact machine profile, ROM hash and capture point.
- Normative emulator: openMSX 22.0.
- Run generic `C-BIOS_MSX2_64K` and Sony HB-F1 when relevant.
- Distinguish emulator evidence from physical hardware testing.
- For VDP work retain command counts, registers, VRAM readbacks and hashes; screenshots corroborate but do not replace measurements.

## Evidence labels
- **PASS**: explicit assertion and raw evidence pass.
- **PARTIAL**: behavior observed, key semantic claim unproven.
- **INCONCLUSIVE**: measurement/control/state correlation insufficient.
- **FAIL**: reproducible product defect or assertion failure.
- **INFRA FAILURE**: environment/harness prevented a valid test.

Every conclusion states observation, inference, confidence and falsifier.

## Owner interruption
Do not ask permission for reversible engineering choices, test sequencing, tool fixes, routine commits or reruns. No progress narration/per-commit updates. Report only meaningful milestones, owner-dependent decisions, physical/user input requirements or unresolvable blockers. Keep chat concise; put detail in repository files and include screenshots for meaningful visual milestones.


## 5. Compute and GitHub Actions budget policy

GitHub Actions is a validation environment, not the default development workstation. Preserve the monthly Actions-minute budget by doing as much work as practical in the local ChatGPT sandbox before dispatching remote jobs.

Before adding or triggering a workflow, classify the proposed work:

1. **Sandbox-first:** source inspection, static analysis, binary/ROM parsing, asset extraction, host-side models, report generation, unit tests, script linting, and deterministic data comparisons. Run these locally whenever the required tools and inputs are available.
2. **Local emulator-first:** run openMSX, Gearsystem, or other emulators in the sandbox when the pinned executable, dependencies, BIOS and ROM inputs are available. Reuse existing built ROM artifacts rather than rebuilding when only runtime behavior is under test.
3. **Actions-required:** reserve GitHub Actions for checks that materially benefit from a clean reproducible runner, pinned toolchain installation, private repository secrets, cross-job artifact handoff, or hardware/profile matrix coverage that is not available locally.
4. **Batching:** combine independent tests that share setup and machine profile into one workflow invocation. Avoid one workflow per hypothesis or small code change.
5. **Trigger discipline:** documentation-only and analysis-only changes must not trigger emulator/build workflows. Review path filters before committing changes that might trigger Actions.
6. **No redundant reruns:** do not rerun a successful expensive suite merely to reconfirm unchanged code or data. Reuse prior evidence by commit/hash and run only the smallest discriminating test after a change.
7. **Preflight:** estimate the runner matrix and expected runtime before dispatch. Prefer a single generic-profile run for early development; add Sony HB-F1 or other compatibility profiles only when the tested behavior is relevant to that profile. Run the full matrix at meaningful integration milestones.
8. **Artifact inspection:** download and inspect existing artifacts before considering a rerun. A workflow PASS does not establish that screenshots, traces or measurement outputs are semantically valid.
9. **Budget reporting:** track the number and purpose of Actions runs initiated during the session. If local execution is blocked by a missing dependency, first investigate cached archives, existing artifacts and available sandbox installation paths; do not immediately move the work to Actions.
10. **Network fallback:** if a sandbox download fails, distinguish DNS, transport, URL/access-policy and checksum failures. Ask the owner for an IP address only when a genuine DNS-resolution failure is established and an IP-based retrieval path is viable.

The owner explicitly asked to retain GitHub Actions while rationalizing usage. Do not disable CI wholesale; move exploratory iteration local and keep remote CI for high-value reproducibility and compatibility validation.
