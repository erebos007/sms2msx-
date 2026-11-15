# Penguin Land investigation pipeline and decision gates

Date: 2026-11-15
Repository: `erebos007/sms2msx-`

## Objective

Run reverse-engineering and port-validation work as a gated pipeline. Every stage records evidence and has explicit PASS / FAIL / INCONCLUSIVE / BLOCKED behavior. A failed check must not silently advance or overwrite previously validated findings.

## Pipeline

```text
A. ROM identity / provenance
   | PASS -> B
   | FAIL -> stop; reacquire/identify ROM, do not trust address analysis

B. Static byte/control-flow regression (37 assertions)
   | PASS -> C
   | FAIL -> isolate failing signature, inspect bytes/disassembly, repair validator or finding

C. Actor/state graph reconstruction
   | PASS -> D
   | INCONCLUSIVE -> continue static data/asset analysis; keep semantic label provisional

D. SMS runtime trace (frame-level instrumentation)
   | PASS -> E
   | FAIL -> compare runtime trace with static branch model; resolve divergence
   | BLOCKED -> select/install a scriptable SMS emulator; do not substitute openMSX

E. MSX2 implementation/renderer regression
   | PASS -> preserve validated runtime and proceed to next feature
   | FAIL -> inspect failing job/profile/log, fix narrowly, rerun failed tests and full matrix

F. Physical MSX2 validation
   | PASS -> hardware timing claim may be made for tested machine
   | BLOCKED -> retain openMSX-only qualification
```

## Stage definitions and current state

| Stage | Purpose | Current result | Evidence / next action |
|---|---|---|---|
| A | Identify source ROM | PASS | 128 KiB; SHA-256 recorded in the report |
| B | Verify static code signatures and state graph | PASS | 37/37 assertions; mutation test correctly fails |
| C | Identify actor roles and scroll activation | INCONCLUSIVE | `C400h` is the player candidate; `C440h` is a distinct secondary actor tracked by the camera. Exact object identity remains unknown |
| D | Execute original SMS ROM and capture frame state | BLOCKED | No SMS-capable emulator is installed in the current analysis container. openMSX is an MSX emulator and is not evidence for SMS runtime behavior |
| E | Validate MSX2 renderer and hardware profiles in openMSX | PASS | GitHub Actions Diagnostics #134, generic profile and Sony HB-F1, 2/4 px per frame |
| F | Validate on physical V9938 MSX2 | BLOCKED | Requires user hardware run; emulator timing must not be represented as hardware measurement |

## Automated static validator

Run locally with the original ROM supplied externally:

```sh
python3 tools/validate_penguinland_sms.py "/path/to/Penguin Land (USA, Europe).sms" --json build/penguinland_sms_static_validation.json
```

Exit codes:
- `0`: all checks pass;
- `1`: at least one invariant fails (or ROM identity mismatch).

The ROM is intentionally excluded from Git. The script checks the exact known SHA-256, Sega header, main-loop handshake, state-dispatch entries, actor handlers, scroll increments and queue lengths. The mutation test is part of local validator qualification.

## SMS runtime-trace requirements

When an SMS-capable emulator with scripting/debugger support is available, capture once per frame:

- PC at main-loop handshake and scroll dispatcher;
- `C112h`, `C110h`, `C15Ah`, `C15Bh`, `C15Ch`, `C15Dh`;
- controller state `C113h` and edge state `C114h`;
- actor state bytes `C401h` and `C441h`;
- coordinates `C406h/C408h` and `C446h/C448h`;
- five queue records `C186h..C199h` (five records × four bytes).

Required scenarios:
1. cold boot through level initialization;
2. no input for at least 120 frames;
3. directional movement without Down;
4. Down held across a scroll-band boundary;
5. trigger the state-13 collision branch and record `C298h`;
6. trigger the alternate state-13 branch and record `C298h`;
7. queue occupancy in slots 1–5, especially slot 5 alone, to test why `0131h` ignores it.

The runtime trace must verify the one-frame R9 pipeline, 2 px/frame normal path, 1 px/frame Down path and exact activation/deactivation conditions. Do not infer these from the MSX2 benchmark.

## CI policy

The existing GitHub Actions chain is the MSX2 regression pipeline:

1. ROM Build compiles test ROMs;
2. openMSX Diagnostics starts only after a successful ROM Build;
3. both generic MSX2 and Sony HB-F1 profiles run their diagnostic matrix;
4. artifacts and logs are published for review.

Latest inspected run: Diagnostics #134, run `43715217695`, both jobs PASS. The original SMS ROM is not included in Git, so its static validator is intentionally run against the external local ROM rather than silently using an absent or substituted file in CI.

## Journal/update rules

After each stage:
- append findings and confidence to the topic report / research journal;
- update `docs/SESSION_STATE.md` with current technical state;
- update `docs/PROJECT_STATUS.md` when the project-level status changes;
- update `NEXT_SESSION.md` with the exact next branch, commands, and blockers;
- record commit SHA, test run IDs, artifacts and any failed mutation tests.

Do not start renderer/gameplay integration until the original actor/camera contract is sufficiently established. Keep HMMM and CPU-stream renderers as independent tested backends.
