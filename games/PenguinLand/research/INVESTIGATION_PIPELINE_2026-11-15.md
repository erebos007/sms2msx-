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

B. Static byte/control-flow regression (61 assertions)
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
| B | Verify static code signatures and state graph | PASS | 61/61 assertions; mutation and truncated-input tests fail cleanly |
| C | Identify actor roles and scroll activation | INCONCLUSIVE | `C400h` is the player candidate; `C440h` is a distinct secondary actor tracked by the camera. Most likely the movable egg objective; visual confirmation pending |
| D | Execute original SMS ROM and capture frame state | BLOCKED | No SMS-capable emulator is installed in the current analysis container. openMSX is an MSX emulator and is not evidence for SMS runtime behavior |
| E | Validate MSX2 renderer and hardware profiles in openMSX | PASS | GitHub Actions Diagnostics #143, generic profile and Sony HB-F1, 2/4 px per frame |
| F | Validate on physical V9938 MSX2 | BLOCKED | Requires user hardware run; emulator timing must not be represented as hardware measurement |

## Automated static validator

Run locally with the original ROM supplied externally:

```sh
python3 tools/validate_penguinland_sms.py "/path/to/Penguin Land (USA, Europe).sms" --json build/penguinland_sms_static_validation.json
```

Exit codes:
- `0`: all checks pass;
- `1`: at least one invariant fails (or ROM identity mismatch).

The ROM is intentionally excluded from Git. The script checks the exact known SHA-256, Sega header, main-loop handshake, state-dispatch entries, actor handlers, scroll increments and queue lengths. Qualification so far: an independent checker reproduced all 61 assertions (61/61) and detected a one-byte mutation at 2237h through both the SHA-256 and down_scroll_increment checks. The committed validator CLI itself has not yet been run end-to-end.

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

Latest completed run: Diagnostics #143 (43728466652), both generic MSX2 and Sony HB-F1 jobs PASS. A newer Diagnostics #144 (43729212325) is in progress on commit c7b0737477b101e42f10be13c52dcdfd4092e7ac. The original SMS ROM is not included in Git, so its static validator is intentionally run against the external local ROM rather than silently using an absent or substituted file in CI.

## Journal/update rules

After each stage:
- append findings and confidence to the topic report / research journal;
- update `docs/SESSION_STATE.md` with current technical state;
- update `docs/PROJECT_STATUS.md` when the project-level status changes;
- update `NEXT_SESSION.md` with the exact next branch, commands, and blockers;
- record commit SHA, test run IDs, artifacts and any failed mutation tests.

Do not start renderer/gameplay integration until the original actor/camera contract is sufficiently established. Keep HMMM and CPU-stream renderers as independent tested backends.


## 2026-11-15 — latest checkpoint (supersedes earlier preliminary notes)

Static validator expanded to **61 PASS / 0 FAIL** on the original ROM; mutation at `2237h` gives `59 PASS / 2 FAIL`, exit code 1; truncated ROM gives `38 PASS / 23 FAIL`, exit code 1, without an exception.

Corrected actor model: `C400h` is the player/input candidate (initial Y/X `50h/88h`, state 2 handler `0D05h`); `C440h` is a distinct secondary actor (initial Y/X `50h/B8h`, states 11h–14h) whose Y coordinate `C446h` drives the camera threshold. The most likely identity is the movable egg objective pushed by the Penguin; high-confidence hypothesis pending visual/runtime confirmation.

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


## Parallel investigation update — 2026-11-15

- Re-ran independent byte-level verification against the mounted 128 KiB ROM: **61/61 PASS**, SHA-256 unchanged (4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310). A mutation of byte 0x2237 was detected by two independent invariants: ROM SHA-256 and the down_scroll_increment signature. This is not yet an invocation of the committed Python CLI; its end-to-end execution remains pending.
- Re-inspected openMSX Diagnostics #143 (43728466652) at job and log level: generic MSX2 and Sony HB-F1 both PASS. CPU-stream at 2 and 4 px/frame had zero VBlank deadline misses and zero pixel-byte mismatches on both profiles. Diagnostics #144 (43729212325) is in progress on commit c7b0737477b101e42f10be13c52dcdfd4092e7ac; its outcome is pending.
- Queue structure refinement: each C186h..C199h record is four bytes [animation tag, timer, VDP destination low, VDP destination high]. 353Bh checks existing destination matches across five slots; 355Bh allocates the first free slot among five; 3581h services all five. The transition predicate at 0152h still scans only four. When the active-scroll ISR branch is taken (0242h), it jumps to deferred map transfer and bypasses the 3581h service call at 0228h, so pending animation records are not advanced during that branch. Whether the fifth slot is deliberately exempted from transition gating or this is an edge-case defect remains INCONCLUSIVE pending runtime test.
- Gearsystem 3.9.25 MCP documentation was inspected directly. It confirms --mcp-http (loopback endpoint http://127.0.0.1:7777/mcp), --mcp-stdio, --headless, and debugger operations including load_media, debug_step_frame, set_breakpoint, read_memory, get_disassembly and get_trace_log. No executable is installed/connected here; the SMS runtime trace remains BLOCKED on execution/connection. Do not substitute openMSX.


## Functional interpretation update — 2026-11-15

The most coherent current actor model is now:
- `C400h` = Penguin / player-controlled actor. Its state-2 handler `0D05h` processes controller-edge input (`C114h`).
- `C440h` = likely movable egg objective pushed by the Penguin through the level. This is a high-confidence functional hypothesis, not yet a visually/runtime-proven fact.

Independent supporting observations:
1. The initial actor coordinates are `C400h` Y/X = `50h/88h` and `C440h` Y/X = `50h/B8h`: same Y and a 48-pixel horizontal separation, consistent with the egg starting to the right of the Penguin.
2. The `C440h` state-13 handler (`162Bh`) checks collision against `C400h`, consistent with an object being pushed/interacting with the player.
3. The camera threshold reads `C446h`, the Y coordinate of `C440h`. Following the egg is consistent with a level objective whose movement drives vertical progress.
4. The actor animation descriptors differ: `C400h` references descriptor data at `1452h` (first descriptor: 8 sprites); `C440h` references `1843h` (first descriptor: 4 sprites), with a separate state-20 form using two 2-sprite descriptors. This supports distinct visual entities but does not alone identify the egg.

Use this model in future reasoning and the provisional MSX2 actor/camera contract, but retain a validation gate: correlate the descriptor/pattern indices with the egg graphics or inspect live sprites in Gearsystem. Until then, describe `C440h` as “probable egg/objective actor”, not a confirmed egg.

## openMSX Diagnostics #142 — completed

Run `43723347273` completed successfully on commit `addbc285f5c96bcd70e8d77a7019a97d37733592`. Both generic MSX2 (64 KiB RAM / 128 KiB VRAM) and Sony HB-F1 jobs passed. CPU-stream scroll benchmark passed at 2 px/frame (334 frames) and 4 px/frame (167 frames), with zero VBlank deadline misses and zero pixel-byte mismatches on both profiles. The HMMM and VRAM, page-3 RAM/stack, and vertical-scroll tests also passed. This remains openMSX validation, not physical V9938 timing or SMS-ROM runtime execution.


## Coordinate-axis correction — 2026-11-15

The axis mapping is now established from the renderer/VDP upload path: IY+6 feeds the one-byte C300h buffer, transferred to VDP 3F00h (SMS sprite Y table); IY+8 feeds the X field in C360h, transferred to 3F80h (sprite X/pattern table). Thus +6=Y, +8=X, not the reverse.

Initial actor origins: Penguin C400h Y/X=50h/88h; probable egg C440h Y/X=50h/B8h. Same Y, 48 px apart horizontally. Camera anchor C446h is the egg Y coordinate. C400h descriptor base 1452h has 8 sprites in its first frame; C440h descriptor base 1843h has 4. The egg identification is high-confidence but still awaits visual sprite-pattern confirmation.

Static validator target is now 61 assertions, including renderer/VDP axis mapping, descriptor pointers/counts and safe out-of-range word reads. The original ROM is external and remains uncommitted.


## Validator and CI checkpoint — 2026-11-15

The updated validator source from main was executed locally against the exact external 128 KiB ROM (SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310): **61 PASS / 0 FAIL**, exit code 0.

Negative qualification:
- Mutating byte 0x2237: **59 PASS / 2 FAIL**, exit code 1. The expected failures are rom_sha256 and down_scroll_increment.
- Truncating the ROM at 0x1B66: **38 PASS / 23 FAIL**, exit code 1, with no exception or IndexError. The safe word reader returns OUT_OF_RANGE for unavailable dispatch words.

The 7 added assertions cover the VDP sprite-table transfer, renderer coordinate sources, player/egg-candidate descriptor pointers and first-frame sprite counts. The corrected coordinate mapping is +6=Y, +8=X.

openMSX Diagnostics #143 (run 43728466652) completed PASS on both generic MSX2 and Sony HB-F1. CPU-stream at 2 px/frame (334 frames) and 4 px/frame (167 frames) had zero VBlank deadline misses and zero pixel-byte mismatches on both profiles. Artifacts: Sony 14167786425; generic 14167921249. ROM Build #143 (43729126430) also passed. Diagnostics #144 (43729212325) is currently in progress on commit c7b0737477b101e42f10be13c52dcdfd4092e7ac.


## Initial sprite descriptor decode — 2026-11-15

Added tools/dump_penguinland_sprite_descriptors.py and report games/PenguinLand/research/SPRITE_DESCRIPTOR_ANALYSIS_2026-11-15.md. The tool parses the exact frame-0 descriptor stream and emits the OAM X/Y/pattern values produced by renderer 0694h.

Results: Penguin C400h uses 8 sprites with initial bounds X=140..154, Y=56..80. Egg candidate C440h uses 4 sprites with bounds X=196..207, Y=63..79. Actor origins are Y/X=50h/88h and Y/X=50h/B8h, respectively: 48 px horizontal separation. The camera anchor C446h is the egg candidate's Y coordinate.

This materially strengthens the identification of C440h as the egg objective. Pattern IDs and OAM positions are statically decoded; pixel-accurate visual confirmation still requires Gearsystem runtime inspection. Do not claim a live SMS trace.


## Final static qualification update — 2026-11-15

The validator now includes an explicit startup VDP register-1 assertion at ROM offset 00C4h. R1=E0h selects unzoomed 8x8 sprites; this confirms the dimensions used in the frame-0 OAM bounding boxes.

Final validator revision: **61 PASS / 0 FAIL**, exit code 0, against the exact 128 KiB ROM (SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310). Negative tests: mutation at 2237h gives **59 PASS / 2 FAIL**, exit 1 (ROM SHA and Down-scroll signature); truncation at 1B66h gives **38 PASS / 23 FAIL**, exit 1, no exception. Dispatch reads outside the truncated file are reported as OUT_OF_RANGE.

OAM bounds are half-open: Penguin [140,155) × [56,80), 15×24; egg candidate [196,207) × [63,79), 11×16. These are descriptor-derived hardware sprite bounds, not a pixel-art capture.


## C440h alternate sprite-state evidence and validator update — 2026-11-15

The C440h state machine selects several distinct sprite descriptor sets: initial state 12h uses base 1843h (4 sprites); state 20h selects base 1858h (2 sprites); states 22h and 24h select base 1AE4h (4 sprites). These transitions are explicit in ROM at 179Eh, 186Ah and 196Ah. The existence of multiple visual states strengthens the egg/objective interpretation, but assigning semantics such as impact or breakage is still speculative until the sprites are visually identified or traced at runtime.

Validator now has **61 PASS / 0 FAIL** on the original ROM, exit 0. Mutation at 2237h gives **59 PASS / 2 FAIL**, exit 1. Truncation at 1B66h gives **38 PASS / 23 FAIL**, exit 1 without exception; the four unavailable actor-dispatch words are explicitly reported OUT_OF_RANGE. The additional six checks cover the alternate C440h descriptor selections and frame counts.


## Visual gameplay evidence — user clip, 2026-11-15

Inspected user-supplied gameplay clip VID_20261115_163533.mp4 (15.47 s, 1280x720, ~30 fps). This provides direct visual corroboration of the functional actor model and reveals a separate fall/landing indicator:

- The cyan/blue Penguin is visibly distinct from the pale round egg. Their positions diverge during play; the Penguin can be above or beside the egg. Do not derive egg coordinates from player coordinates.
- The egg moves/falls independently under gravity and interacts with platforms/blocks.
- A thin, pale horizontal marker intermittently appears substantially below the egg, aligned with its horizontal position and near a lower receiving surface (clearest in the latter part of the clip, around 8–14 s). It blinks/disappears between observations. This is consistent with a vertical fall-projection / predicted landing-position indicator.
- Treat the marker as a third gameplay/rendering element, distinct from both Penguin and egg. Its implementation is not yet established: it could be a sprite, a tile/VDP overlay, or another transient render effect. Do not assign it a RAM actor record until the ROM trace or graphics path proves that.

This visual evidence strengthens the interpretation of C400h as the Penguin and C440h as the egg/objective actor. It does not by itself prove that C440h is the egg, nor identify the marker's code path. Next static/runtime investigation: locate marker graphics/pattern references and search for a render routine that uses egg X with a separately computed landing Y; inspect sprite SAT writes and tile/VDP update paths while the egg falls. Gearsystem runtime trace remains required for definitive correlation.

## Updated visual contract: projection bar — second user clip, 2026-11-15

The second user clip (`VID_20261115_164756.mp4`, 8.60 s) and user clarification establish a more precise behavior than the first clip:
- Normal egg movement: egg-to-bar vertical separation stays approximately constant.
- Egg falling: separation is allowed to vary.
- Egg landing: bar moves vertically to restore the normal separation.

Treat the bar as a distinct visual subsystem with a state-dependent vertical rule. Do not model it as a permanently fixed offset or a static world-space landing coordinate. Implementation remains unresolved (dedicated actor vs SAT/sprite effect vs tile/VDP overlay vs computed transient effect).

Next tests: frame-by-frame egg/bar Y tracking; calculate relative distance and velocity in each phase; check X tracking and blink cadence; correlate marker graphics/VRAM/SAT writes with egg state and impact in Gearsystem. Distinguish fixed-speed return from easing.

Earlier first-clip notes describing a marker near a lower receiving surface remain valid as visual observations, but their simple “landing projection” interpretation is superseded by this state-dependent motion contract.

## Framework extraction track (standing parallel workstream)

Do not treat this investigation as Penguin Land-only reverse engineering. For each recovered mechanism, produce two classifications: (1) Penguin Land adapter requirement and (2) possible reusable SMS2MSX framework service. Keep the game adapter, shared core and MSX2/V9938 backend separate. A reusable abstraction must not contain game-specific actor IDs, RAM addresses, state numbers or assumptions, and must be backed by a behavior contract and deterministic test. See [framework architecture principles](../../../docs/FRAMEWORK_ARCHITECTURE.md).

For the projection bar, first recover the precise game behavior; only then assess whether a generic state-driven indicator, independently animated overlay, or effect scheduler is justified. These are candidate abstractions, not established requirements.
