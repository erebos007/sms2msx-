# SMS2MSX — Penguin Land research journal (2026-11-15)

## Session goal

Resume original SMS ROM reverse engineering, automate repeatable checks, run the existing MSX2 regression matrix, and maintain durable handoff state.

## Source ROM

- File: `Penguin Land (USA, Europe).sms`
- Size: 131,072 bytes
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`
- Sega header at `7FF0h`: `TMR SEGA`
- ROM is retained outside Git; the repo contains only the validator and findings.

## Findings verified this session

1. The main frame handshake and scroll dispatcher remain as previously documented.
2. Normal scroll state `C15Dh=0` increments `C15Bh` by 2 per main-loop frame when `C446h >= 51h`.
3. Alternate scroll state `C15Dh=2` increments `C15Bh` by 1 per main-loop frame only while `C113h & 02h` (Down) is set.
4. Actor state dispatch uses the word table at `1B5Ch`, indexed by twice the state byte.
5. `C400h` starts in state `01h` -> handler `0CC0h` -> state `02h`; handler `0D05h` processes controller-edge state in `C114h`. It is the player-controlled actor candidate.
6. `C440h` starts in state `11h` -> `1491h` -> state `12h`; then handlers `14F0h`, `162Bh`, `1734h` cover states `12h`–`14h`. State `13h` checks collision against `C400h`, so it is a distinct secondary actor/object.
7. The camera gate reads `C446h`, i.e. the secondary actor's Y integer byte. The exact identity of this actor remains unproven; do not call it the player or assume it is an egg without sprite/asset evidence.
8. State-13 branch at `16ACh` sets `C15Ah=1/C298h=1`; branch at `1711h` sets `C15Ah=1/C298h=0`. The branch at `16FFh` changes the actor state to `12h`.
9. The `C186h` structure is a five-slot timed VRAM/tile-animation queue. The frame ISR service at `3581h` processes five entries; the transition gate at `0131h` checks only the first four. The fifth-slot exclusion remains unexplained.

## Automated tests

Added `tools/validate_penguinland_sms.py`, a dependency-free byte-level validator. It checks ROM identity and 61 assertions spanning main loop, actor dispatch, scroll paths and animation queue structure.

- All 52 byte-signature assertions, 6 dispatch-table entries and 3 ROM identity/header assertions were independently checked against the original ROM: **61 PASS / 0 FAIL**.
- A deliberate mutation of the Down-scroll opcode was detected by the independent checker. The Python validator is committed, but its complete CLI execution has not yet been run as a single process in this environment.
- No SMS emulator is currently installed in the analysis container; therefore no live SMS frame trace is claimed.

## Existing MSX2 runtime regression

GitHub Actions openMSX Diagnostics #135 (run `43717347199`) was inspected at job and log level:
- generic MSX2 reference profile: PASS;
- Sony HB-F1 profile: PASS;
- CPU-stream 2 px/frame: 334 frames, 0 VBlank misses, 0 pixel-byte mismatches;
- CPU-stream 4 px/frame: 167 frames, 0 VBlank misses, 0 pixel-byte mismatches;
- HMMM scrolling benchmark and SCREEN 5/VRAM regressions: PASS.

These are openMSX results, not physical V9938 timing measurements and not execution of the SMS ROM.

## Next actions

1. Find/install a scriptable SMS emulator (prefer a debugger or Lua/remote scripting interface).
2. Capture the specified per-frame memory/PC trace for cold boot, no-input, directional movement, Down-scroll and both state-13 branches.
3. Decode the five queue records and prove why the transition gate excludes slot 5.
4. Decode the graphics/tile identity of the `C440h` object to establish its semantic role.
5. Only then write the original-to-MSx2 game/camera adapter contract.

See `INVESTIGATION_PIPELINE_2026-11-15.md` for PASS/FAIL/INCONCLUSIVE/BLOCKED routing.


## 2026-11-15 — latest checkpoint (supersedes earlier preliminary notes)

Static validator expanded to **61 PASS / 0 FAIL** on the original ROM; mutation at `2237h` gives `59 PASS / 2 FAIL`, exit code 1; truncated ROM gives `38 PASS / 23 FAIL`, exit code 1, without an exception.

Corrected actor model: `C400h` is the player/input candidate (initial Y/X `50h/88h`, state 2 handler `0D05h`); `C440h` is a distinct secondary actor (initial Y/X `50h/B8h`, states 11h–14h) whose Y coordinate `C446h` drives the camera threshold. The most likely identity is the movable egg objective pushed by the Penguin; high-confidence hypothesis pending visual/runtime confirmation.

Queue/ISR: tile collision at `1550h` queues VRAM animation via `C2A2h/C2A3h`; main-loop service `3528h` inserts it. When `C15Ah` is active, ISR takes `0242h -> 2289h -> 022Eh`, skipping `3581h`; the five-slot animation queue freezes. Transition gate `0131h` checks only four entries. Fifth-slot-only behavior needs dynamic validation.

Diagnostics #135 (`43717347199`) passed on generic MSX2 and Sony HB-F1. CPU-stream 2/4 px/frame passed both with zero VBlank misses and pixel mismatches. Generic 55-band test compared 112,640 bytes with zero mismatches. Artifacts: generic `14163107687`, Sony `14163560103`.

Gearsystem is the selected SMS runtime instrument; symbol file `games/PenguinLand/research/penguinland_sms.sym`. The current container has no Gearsystem binary and no outbound DNS; no live SMS trace is claimed. Keep the ROM outside Git.


## Diagnostics #135

Run `43717347199`: generic and Sony jobs PASS. CPU-stream 2/4 px/frame passed both; zero VBlank misses and pixel mismatches. HMMM 0.5/1 px/frame passed; 1.25/1.5/2 failed as expected. Generic 55-band test: 3,520 commands, 112,640 bytes compared, zero mismatches, zero missed VBlanks. Artifacts: `14163107687` generic, `14163560103` Sony.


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

The earlier labels for actor coordinates were reversed. The render path proves the correct mapping: 0694h writes IY+6-derived values to C300h; routine 05F3h transfers C300h to VDP address 3F00h (SMS sprite Y table). The same renderer writes IY+8-derived values and pattern bytes to C360h, transferred to 3F80h (sprite X/pattern table). Therefore +6=Y, +8=X.

Initial origins: C400h Penguin Y/X=50h/88h; C440h probable egg Y/X=50h/B8h. Same Y, 48 pixels horizontal separation. C446h is the egg Y coordinate tracked by the camera. Confidence in the egg interpretation is high but still awaiting direct sprite-pattern visual confirmation.

Descriptor evidence: C400h points to 1452h, first frame count 8; C440h points to 1843h, first frame count 4. Distinct sprite descriptors support separate entities.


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

## Updated interpretation of the projection bar — second user clip, 2026-11-15

Source: user clip `VID_20261115_164756.mp4` (8.60 s, 1280×720, ~30 fps), plus the user's explicit description of the observed behavior.

**Observed / user-confirmed behavior**
- During ordinary egg movement, the vertical separation between the egg and the horizontal projection bar remains approximately constant.
- The separation changes during the egg's fall; the egg and bar therefore do not behave as a single rigidly offset visual.
- After the egg lands, the bar moves vertically until the usual separation is restored.
- The bar is therefore dynamically animated/positioned relative to the egg and its motion state. It is not adequately modeled as a permanently fixed offset, nor should it yet be modeled as a static world-space landing coordinate.

**Interpretation (not yet proven by ROM code)**
- The bar is a distinct visual element with at least a separate vertical positioning rule or animation state.
- The landing transition likely triggers a vertical return/repositioning behavior. Whether this is easing/interpolation, a fixed-speed animation, a state transition, or a collision/ground-reference update is unknown.
- Keep the visual contract separate from implementation: do not assume a dedicated RAM actor, sprite SAT entry, tile overlay, or a particular physics formula until static ROM analysis or Gearsystem tracing identifies the mechanism.

**Next discriminating tests**
1. Track egg Y and bar Y frame-by-frame through normal movement, onset of fall, sustained fall, impact, and post-impact return.
2. Compare the relative distance (d=Y_{bar}-Y_{egg}) and its per-frame delta in each phase.
3. Determine whether bar X always follows egg X, and whether its blink cadence is independent of the vertical return.
4. In ROM analysis/runtime trace, correlate candidate marker pattern/SAT or tile writes with the egg state and landing event.
5. Distinguish constant-speed return from eased return by measuring per-frame displacement after impact.

Confidence: high for the described visual behavior; low for any specific implementation mechanism. This supersedes the earlier tentative description of the bar as simply a marker fixed near a lower receiving surface.

## Framework extraction note — 2026-11-15

The project owner clarified the strategic objective: SMS2MSX must serve both as the framework for the Penguin Land MSX2 port and as a reusable engine/framework to make future Master System-to-MSX2 ports easier. Penguin Land is the pilot case and source of concrete requirements, not the universal architecture.

For each investigation, maintain two outputs: a game-specific behavior/adapter contract and an assessment of reusable framework capabilities. Classify responsibilities as game adapter, shared SMS2MSX core, or MSX2/V9938 backend. Avoid premature abstraction: a behavior observed in Penguin Land is not automatically a generic framework feature. See [FRAMEWORK_ARCHITECTURE.md](../../../docs/FRAMEWORK_ARCHITECTURE.md).

The projection bar is a useful example: recover its exact Penguin Land state/motion/rendering behavior, then independently assess whether a generic indicator/overlay/effect primitive is warranted. “Landing projection” is a description of the visible behavior, not yet a framework requirement.
