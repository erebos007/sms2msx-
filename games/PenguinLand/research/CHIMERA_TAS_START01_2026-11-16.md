# Chimera TAS capture — Penguin Land START01 (2026-11-16)

## Scope

First user-supplied Chimera TAS project and companion MP4 for the Penguin Land (USA, Europe) Master System ROM. Purpose: validate the capture workflow and establish a frame-indexed startup reference. This is an exploratory capture, not yet a CI regression.

## Artifacts and integrity

| Artifact | Size | SHA-256 |
|---|---:|---|
| `penguin-land-usa-europe_START01.chimeraProject` | 1,832 bytes | `b8b3853efa04e4a172cb6e17f3fd62f1f54d79df53df31c79715f6d98d23ab92` |
| `Penguin Land (USA, Europe).mp4` | 604,632 bytes | `56897e502b18d36302cd064b3b3ef58c2841ccd7beefcf81b97edaf725b4a087` |

The Chimera project is a ZIP container with `project.json` and `input.input`. The ROM binary is not embedded; the project refers to `penguin-land-usa-europe.sms`.

## Project metadata

- Chimera project ID: `0eb9b179f4dbf663`
- Project title: `penguin-land-usa-europe`
- Core: Gearsystem
- Core version/commit: `fbd5a45f9737955bfceb209f56d8d33408698a18`
- Core SHA-1 field: `C1FEB5574E52DA9BF575CBE461D4F05D9CA78650`
- System: SMS
- BIOS: disabled
- Region/timing/mapper: auto
- ROM slot: `cart_sms`
- ROM filename recorded: `penguin-land-usa-europe.sms`
- ROM SHA-1 recorded by project: `8762239C339A084DFB8443CC38515301476BDE28`
- Rerecord count: 0

The project metadata is the source for the above values. The ROM itself was not supplied as a separate file in this capture.

## Video properties

- Resolution: 256×192
- Frame rate: 59.9227434 fps
- Frame count: 1496
- Duration: approximately 24.9655 s

## Frame-indexed visual observations

These are visual observations from sampled frames, not internal game-state assertions:

| Video frame | Approx. time | Visible state |
|---:|---:|---|
| 0 | 0.000 s | Black |
| 135 | 2.253 s | Penguin Land title/menu; menu options visible |
| 271–815 | 4.52–13.60 s | Title/menu remains visible in sampled checkpoints |
| 951 | 15.87 s | Grey transition/status screen with Penguin and score/egg/round fields |
| 1087 | 18.13 s | Grey status screen; “GAME START” visible |
| 1223 | 20.41 s | First level gameplay visible |
| 1359–1495 | 22.69–24.97 s | Gameplay remains visible |

The sampled video supports that the movie reaches the first level. It does not by itself prove the exact frame on which player control becomes active.

## TAS input stream observations

- `input.input` contains 1497 rows, one more than the MP4 frame count. Investigate Chimera's frame-zero/final-row convention before aligning blindly.
- There are 32 distinct serialized rows and 37 row transitions.
- Three short pulses are visible in the same player-1 button field:
  - frames 686–697: 12 frames
  - frames 809–820: 12 frames
  - frames 1165–1172: 8 frames
- The compact six-character button mask appears as `....1.` during these pulses.
- Do **not** yet label this field Button 1 or Button 2. Confirm the input column ordering and bit-to-control mapping against Chimera's Gearsystem core declaration / exported movie semantics first.
- Other varying numeric fields near the start/end appear to be analog/pointer-related data; their meaning has not been established and should not be interpreted as player movement without checking the core's input schema.

## Interpretation and confidence

- **High confidence:** project and MP4 are valid readable artifacts; video is ~25 s and shows title/menu, transition/status screen and first-level gameplay.
- **High confidence:** project uses Gearsystem, SMS, and no boot BIOS.
- **High confidence:** three pulses occur in one serialized P1 button field at the frame ranges above.
- **Not yet established:** semantic identity of that button field; exact menu transition frame; exact gameplay-control handoff frame; whether the first 1497th input row is frame 1496 or a terminal/current-frame record.

## Next technical actions

1. Inspect Gearsystem core input declarations and Chimera movie format to decode `....1.` and establish the input row/frame convention.
2. Build a converter from Chimera `.input` movie data to SMS2MSX scenario JSON, preserving exact per-frame inputs and source metadata.
3. Replay the startup scenario in the canonical Gearsystem GitHub Actions MCP lab and capture checkpoints around title → round select → transition → gameplay.
4. Follow with isolated short movies: movement/jump; digging; egg motion/collision; enemy interaction; level completion.
5. Retain project/movie and MP4 together. Movie is authoritative for frame inputs; MP4 is visual corroboration.

## Formal input format decode and START01 correlation — 2026-11-16

This section supersedes the earlier provisional statement that the button pulses could not yet be named.

### Chimera format: verified from source

Inspected at Chimera commit \`c98a356509ca690496751b66ba7910495e410a16\`:
- [docs/project.md](https://github.com/ToolAssisted-run/chimera/blob/c98a356509ca690496751b66ba7910495e410a16/docs/project.md)
- [movie_entry.cpp](https://github.com/ToolAssisted-run/chimera/blob/c98a356509ca690496751b66ba7910495e410a16/source/engine/source/movie_entry.cpp)
- [movie_entry.hpp](https://github.com/ToolAssisted-run/chimera/blob/c98a356509ca690496751b66ba7910495e410a16/source/engine/source/movie_entry.hpp)
- [control_names.hpp](https://github.com/ToolAssisted-run/chimera/blob/c98a356509ca690496751b66ba7910495e410a16/source/engine/source/control_names.hpp)

The project is a ZIP containing \`project.json\` and \`input.input\`. \`project.json -> inputs.columns\` lists serialized groups (console, then players). \`input.input\` has one row per movie frame, starting at frame 0. Within a group, axes precede buttons in declaration order. An axis is a signed decimal integer followed by a comma; padding spaces are permitted. A button is one byte: \`.\` means released, any other byte means pressed. The mnemonic byte is display-only, not a semantic button identifier.

Crucially, the exact core declaration is required to distinguish axes from buttons. The project column names alone do not mark their types. The new inspector therefore consumes the matching core \`waterbox.config\`; it does not guess axis counts from punctuation.

### Exact core mapping

The movie pins [ToolAssisted-run/chimera-core-gearsystem](https://github.com/ToolAssisted-run/chimera-core-gearsystem/commit/fbd5a45f9737955bfceb209f56d8d33408698a18) at commit \`fbd5a45f9737955bfceb209f56d8d33408698a18\`. This is the Chimera core package repository commit, not an upstream Gearsystem commit. That package pins its upstream Gearsystem submodule at \`40b8eebab53007c976eb29755b1ef7925140c37f\`.

Primary sources:
- [waterbox.config](https://github.com/ToolAssisted-run/chimera-core-gearsystem/blob/fbd5a45f9737955bfceb209f56d8d33408698a18/waterbox/waterbox.config)
- [waterbox/cinterface.cpp](https://github.com/ToolAssisted-run/chimera-core-gearsystem/blob/fbd5a45f9737955bfceb209f56d8d33408698a18/waterbox/cinterface.cpp)
- [Gearsystem definitions.h](https://github.com/drhelius/Gearsystem/blob/40b8eebab53007c976eb29755b1ef7925140c37f/src/definitions.h)
- [Gearsystem Input.h](https://github.com/drhelius/Gearsystem/blob/40b8eebab53007c976eb29755b1ef7925140c37f/src/Input.h)

For SMS, P1's six button columns are Up, Down, Left, Right, Button 1, Button 2. The serialized P1 suffix \`....1.\` therefore means **P1 Button 1** (fifth of six), not Button 2. The adapter maps button offsets +0..+5 to \`Key_Up\`, \`Key_Down\`, \`Key_Left\`, \`Key_Right\`, \`Key_1\`, \`Key_2\`. Gearsystem defines \`Key_1=0x10\`, \`Key_2=0x20\`; the SMS controller port is active-low. This resolves the semantic mapping from the exact pinned core.

### START01 event decode

The 1,497 input rows (frame indexes 0..1496) contain only these digital transitions:

| Frame | Control | Transition |
|---:|---|---|
| 686 | P1 Button 1 | Press |
| 698 | P1 Button 1 | Release |
| 809 | P1 Button 1 | Press |
| 821 | P1 Button 1 | Release |
| 1165 | P1 Button 1 | Press |
| 1173 | P1 Button 1 | Release |

Held intervals: 686–697 (12 frames), 809–820 (12 frames), 1165–1172 (8 frames). No direction, Button 2, console button or P2 button is active in these intervals.

### Analog columns

The seven SMS axes have range 0..65535 and neutral 32768:
- Phaser X/Y are absolute screen coordinates, clamped and scaled to screen width/height.
- Paddle is an absolute knob position, scaled to Gearsystem's 0..256 coordinate.
- Sports Pad X/Y are velocity-like values: \`(value - 32768) / 4096\`; 32768 means stationary, endpoints mean up to 8 counts/frame.

START01 has \`port1=pad\`, \`port2=pad\`. Thus Phaser, Paddle and Sports Pad handlers are inactive for this run. P1 Phaser X/Paddle vary 970..9021; Phaser Y varies 0..65421; Sports Pad axes remain 32768. Preserve these raw columns in a converter, but do not interpret them as Penguin movement or active analog controls.

### Video alignment and discrepancy

The MP4 has 1,496 frames (0..1495), one fewer than the 1,497 input rows. On overlapping indexes, video frame 685 shows the menu cursor on EDITOR; frame 686 shows ROUND SELECT 01 at the first Button 1 press. Frame 808 still shows ROUND SELECT 01; frame 809 begins the blue transition with the second press. The third press begins at 1165 inside the transition/intro interval; the first sampled gameplay frame is 1222. The exact control-handoff frame is not established. The final input row 1496 has no video counterpart.

The decoded movie presses Button 1 at the menu transition, whereas the earlier user-provided gameplay note assigned Round Select to Button 2. Retain this conflict. Do not relabel the serialized event. Resolve with an isolated Button 1/Button 2 A/B replay on the same core.

### Parser and validation

Added \`tools/chimera_input_inspect.py\`, which parses the project against the matching core configuration, validates the record/group widths, preserves axis metadata and emits zero-based digital transitions. Four standard-library unit tests pass, including comma-mnemonic handling. No START01 scenario was run in Gearsystem in this pass; this parser is not yet a movie-to-scenario converter or gameplay regression.

## Chimera → Gearsystem conversion (2026-11-16)

The generic converter \`tools/chimera_to_gearsystem.py\` now compiles the decoded movie into the shared Gearsystem scenario schema. It consumes the exact core config, maps SMS P1/P2 directions and Buttons 1/2 to \`controller_macro\`, preserves every raw analog sample in a companion sidecar, and rejects active console controls or analog devices that the current MCP API cannot faithfully express.

START01 output: \`games/PenguinLand/scenarios/start01-chimera-replay.json\`.
- 20 steps, including seven screenshot checkpoints around the three pulses and after the last input frame.
- Total scheduled frame advancement: 1,497, covering movie rows 0..1496.
- Button 1 intervals remain 686–697, 809–820 and 1165–1172.
- The generated profile's frame-zero convention assumes \`debug_reset\` is immediately before movie frame 0. This is not yet verified; compare the actual Gearsystem frame counter and captures.

The four compiler tests plus four parser tests pass locally (8/8). The registered Penguin Land profile now points to this replay. No Gearsystem CI replay or gameplay assertion has yet been completed.

The scenario runner distinguishes \`execution_completed\` from gameplay validation and reports \`gameplay_validation=not_evaluated\` unless a future assertion layer is implemented. This prevents a successful MCP command sequence from being misreported as gameplay correctness.

## Gearsystem CI replay and visual frame correlation (2026-11-16)

START01 replayed in Gearsystem 3.9.25 through GitHub Actions. Run [43874542797](https://github.com/erebos007/sms2msx-/actions/runs/43874542797) succeeded; ROM SHA-256 verified; all 20 steps completed; 1,497 frames advanced; seven PNGs uploaded. Report status is \`execution_completed\`, with \`gameplay_validation=not_evaluated\` and no assertions.

Visual comparison shows a capture at boundary N displays the preceding rendered frame N-1. Checkpoints match: boundary 686→video685 (GAME START), 698→697 (ROUND SELECT), 809→808 (ROUND SELECT), 821→820 (black), 1165→1164 (gameplay), 1173→1172 (black). Final boundary1497 has no MP4 counterpart because the movie contains one extra terminal input row. This supports frame-zero scheduling, not gameplay correctness.

Artifact: \`gearsystem-mcp-43874542797-1\`, ID \`14228544429\`.

The artifact exposed a hash-reporting bug: screenshots were written but the hash list was empty because list append was used on a set. Follow-up runner fix uses set.add and records frame-boundary/video-frame metadata.

### Final screenshot-integrity verification — CI run 43875730113 (2026-11-16)

Run https://github.com/erebos007/sms2msx-/actions/runs/43875730113 completed successfully after the screenshot-report fixes. Artifact \`gearsystem-mcp-43875730113-1\`, ID \`14229636683\`.

- Scenario status: \`execution_completed\`; gameplay validation: \`not_evaluated\`; assertions: none.
- 1,497 emulated frames advanced; all 20 scenario steps completed; seven PNG checkpoints uploaded.
- The report contains seven SHA-256 entries, one per screenshot, and all seven were independently recomputed from the downloaded PNGs: exact match.
- One hash is duplicated because the captures at boundaries 698 and 809 show the same stable ROUND SELECT 01 screen. The duplicate is retained, not deduplicated.
- Capture metadata is correct: boundaries 686/698/809/821/1165/1173/1497; matching MP4 frames 685/697/808/820/1164/1172 and no counterpart for the terminal capture.

This closes the CI artifact-integrity issue. It does not turn the replay into a gameplay correctness test.

