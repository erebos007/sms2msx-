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

B. Static byte/control-flow regression (47 assertions)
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
| B | Verify static code signatures and state graph | PASS | 47/47 assertions; mutation test correctly fails |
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


## 2026-11-15 — latest checkpoint (supersedes earlier preliminary notes)

Static validator expanded to **47 PASS / 0 FAIL** on the original ROM; mutation at `223Fh` gives **45 PASS / 2 FAIL**, exit code 1.

Corrected actor model: `C400h` is the player/input candidate (initial X/Y `50h/88h`, state 2 handler `0D05h`); `C440h` is a distinct secondary actor (initial X/Y `50h/B8h`, states 11h–14h) whose Y coordinate `C446h` drives the camera threshold. Exact identity remains unknown.

Queue/ISR: tile collision at `1550h` queues VRAM animation via `C2A2h/C2A3h`; main-loop service `3528h` inserts it. When `C15Ah` is active, ISR takes `0242h -> 2289h -> 022Eh`, skipping `3581h`; the five-slot animation queue freezes. Transition gate `0131h` checks only four entries. Fifth-slot-only behavior needs dynamic validation.

Diagnostics #135 (`43717347199`) passed on generic MSX2 and Sony HB-F1. CPU-stream 2/4 px/frame passed both with zero VBlank misses and pixel mismatches. Generic 55-band test compared 112,640 bytes with zero mismatches. Artifacts: generic `14163107687`, Sony `14163560103`.

Gearsystem is the selected SMS runtime instrument; symbol file `games/PenguinLand/research/penguinland_sms.sym`. The current container has no Gearsystem binary and no outbound DNS; no live SMS trace is claimed. Keep the ROM outside Git.


### Runtime trace setup

Use the Gearsystem MCP debugger: https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md. Load `games/PenguinLand/research/penguinland_sms.sym`; break at `0131h`, `0205h`, `0228h`, `16ACh`, `1711h`, `2237h`, `22B9h`. Capture `C112h/C110h/C15Ah/C15Bh/C15Ch/C15Dh/C113h/C114h`, both actor records and all five queue entries. Stage D remains BLOCKED until Gearsystem can run with the external ROM.


## Gearsystem emulator/debugger discovery — 2026-11-15

A suitable SMS runtime debugger has been identified: Gearsystem 3.9.25 (drhelius/Gearsystem). The project provides a headless mode and an embedded MCP server with Z80 execution control, breakpoints, memory reads, disassembly, trace logging, controller input, save states and screenshots. This is a substantially better fit than trying to infer runtime behavior from static ROM analysis alone.

Relevant upstream references:
- https://github.com/drhelius/Gearsystem
- https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md
- Release: https://github.com/drhelius/Gearsystem/releases/tag/3.9.25

The MCP server supports headless HTTP (loopback default 127.0.0.1:7777/mcp) or STDIO. For a remote/CI environment, headless HTTP is appropriate; for the current assistant environment, however, Gearsystem MCP tools are not directly exposed and the analysis container cannot resolve external hosts to download the release. Therefore the runtime-trace stage is now identified but BLOCKED on emulator execution/connection, not blocked on choosing an emulator.

Do not claim an SMS runtime trace until the emulator has actually loaded this exact ROM and memory/PC traces have been captured. Once Gearsystem is available, use the frame-trace requirements above and automate the cold-boot, idle, directional movement, Down-scroll and state-13 branch scenarios.
