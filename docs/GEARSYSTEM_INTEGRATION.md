# Gearsystem integration

## Role in SMS2MSX

Gearsystem is the shared reference execution and debugging environment for **all Sega Master System game ports**. It is not a Penguin Land-only tool and is not part of the MSX2 runtime.

Static reverse engineering and dynamic execution are complementary and must be iterated together:

1. Static analysis identifies candidate code, data, state variables and control-flow hypotheses.
2. A game-specific deterministic scenario is designed to distinguish competing hypotheses.
3. Gearsystem executes the original SMS ROM with frame-based controller input.
4. Runtime observations (memory, Z80 state, sprites, VDP, traces and captures) are correlated with static addresses and symbols.
5. The resulting behavior contract and scenario become regression material.
6. The original SMS behavior is compared with the MSX2 port, with hardware-specific tolerances documented.

The shared integration owns emulator installation, process/MCP lifecycle, deterministic input scheduling, frame stepping, evidence collection and metadata. Game modules own ROM-specific symbols, RAM maps, breakpoints, probes and expected behavior.

## Pinned runtime

- Gearsystem: 3.9.25
- Platform artifact: Ubuntu 24.04 x86-64 desktop build
- Official release: https://github.com/drhelius/Gearsystem/releases/tag/3.9.25
- Archive: `Gearsystem-3.9.25-desktop-ubuntu24.04-x64.zip`
- SHA-256: `a9c28d2d556c94d653fff5adb289268490595e623f3fb6dd1b2b991fb885afe6`
- Installation: `sh environment/install-gearsystem.sh`
- Executable: `.tools/gearsystem-3.9.25/gearsystem`

The installer downloads the official release archive, verifies SHA-256 and installs the executable into the checkout-local tool directory. CI caches this directory independently of z88dk and openMSX.

## MCP interface

Gearsystem embeds an MCP server. For an agent-controlled local session, launch:

```sh
.tools/gearsystem-3.9.25/gearsystem --mcp-stdio
```

For a headless service endpoint:

```sh
.tools/gearsystem-3.9.25/gearsystem --mcp-http --headless --portable --mcp-http-port 7777
```

The default HTTP endpoint is `http://127.0.0.1:7777/mcp`. Keep it bound to loopback unless bearer-token authentication is configured. Use a distinct port and portable directory for each independent emulator instance.

Relevant MCP tools include:

- Media/state: `load_media`, `get_media_info`, `debug_reset`, save/load state.
- Player input: `controller_button`, `controller_macro`, `get_input_state`.
- Time control: `debug_pause`, `debug_continue`, `debug_step_frame` (use synchronous frame stepping for dependent observations).
- Inspection: `read_memory`, `get_z80_status`, `get_disassembly`, `list_sprites`, `get_vdp_registers`, `get_vdp_status`.
- Evidence: `set_trace_log`, `get_trace_log`, `get_screenshot`, video recording.

Controller macros are ordered commands (`tap`, `press`, `release`, `wait`) with explicit frame counts. This is the preferred way to reproduce player input. Avoid wall-clock sleeps as a substitute for emulated frame counts.

## Reproducibility record

Every retained dynamic test result must record:

- Game and ROM SHA-256 (never assume a ROM is present in CI; copyrighted/user-supplied ROMs are not committed).
- Gearsystem version and platform artifact.
- Initial reset/save-state identity and any setup writes.
- Exact ordered input macro, player number and frame counts.
- Breakpoints, watches, trace filters and symbol-file hash.
- Frame numbers and outputs: memory/register snapshots, traces, sprite/VDP observations and captures.
- The scenario/test harness revision.

A run without these fields is exploratory evidence, not a fully reproducible regression.

## GitHub Actions

The pinned binary is installed and cached in the Linux CI jobs via `environment/install-gearsystem.sh`. The cache key includes the Gearsystem version. Do not rebuild SDL3 or Gearsystem from source on every runner when the official pinned Ubuntu artifact is available.

The current CI installation/version check proves that the runtime is present and executable. It does not, by itself, prove that a particular game's ROM was loaded or that gameplay input was exercised. A dynamic game regression must additionally provide its ROM as an authorized CI input and execute a recorded scenario through MCP.

## Evidence boundary

Gearsystem is the reference SMS emulator. openMSX remains the MSX2/V9938 execution environment. Emulator results are not physical hardware results.

## Per-game boot flows and visual feedback

**Do not assume a ROM is gameplay-ready after load or reset.** Startup is game-specific. Some titles require waiting for initialization, pressing Start, navigating title/menu screens, selecting New Game, choosing a level/difficulty, and confirming the selection. Others may enter attract mode or have different controller semantics.

Represent the startup procedure in each game's own scenario/boot adapter. The shared harness must provide only reusable operations and orchestration:
- load/reset and frame-based execution;
- ordered button macros with explicit emulated frame durations;
- screenshot/video capture;
- CPU, memory, sprite and VDP inspection;
- phase timeouts and structured event/evidence logging.

Model startup as an observe → classify → act → observe state machine, not just a hard-coded list of button presses and wall-clock delays. Each transition needs a success predicate and timeout. A screenshot or internal state observation must confirm the transition before the next phase begins. If classification is ambiguous, preserve the evidence and stop safely.

### Visual evidence

Gearsystem MCP exposes `get_screenshot` (PNG) and AVI video recording. The screenshot result is image content that a vision-capable assistant can inspect; it is not limited to a textual description. The integration should save the original PNG bytes as an artifact and include the emulated frame number and preceding inputs in its metadata. Video is useful for reviewing boot/menu transitions, while deterministic screenshot checkpoints are preferable for reproducible tests.

Visual classification should be reported with confidence and corroborated with internal state whenever practical. A sent Start press is not proof that a menu was dismissed; a highlighted New Game entry is not proof that it was confirmed; and a gameplay-looking screen is not proof that control has passed to the player. The game-specific adapter must define how it verifies each phase.

Recommended phase vocabulary (omit phases that a title does not have):
`reset` → `boot` → `title` / `attract` → `menu_navigation` → `new_game_setup` → `gameplay_ready` → `gameplay`.

The shared framework must not contain game-specific menu paths, button sequences, screen templates or state predicates.



## GitHub Actions is the canonical Gearsystem runtime

All Gearsystem execution for SMS2MSX is performed in GitHub Actions. Do not make the project's normal workflow depend on a developer-local MCP process or a ChatGPT-session-local server connection.

- Dedicated workflow: `.github/workflows/gearsystem-mcp-lab.yml`.
- Shared MCP smoke harness: `tools/gearsystem-mcp-smoke.py`.
- The workflow installs the pinned Gearsystem release, starts its embedded MCP stdio server as a child process, initializes MCP, discovers tools, advances a frame, requests a screenshot, and uploads the raw evidence bundle.
- Artifacts are named `gearsystem-mcp-<run_id>-<attempt>` and retained for 30 days.
- Trigger manually from GitHub Actions → Gearsystem MCP Lab → Run workflow, or through matching pushes to main.

GitHub Actions runners are ephemeral. The MCP server is not a persistent endpoint for later ChatGPT sessions. Cross-session continuity comes from checked-in scenario definitions and downloadable artifacts. A generic scenario runner will execute complete experiments inside each CI job and publish deterministic evidence.

The current smoke harness uses the original redistributable synthetic fixture by default. It validates MCP initialization, ROM loading, reset, synchronous frame stepping, controller macros, input-to-RAM effects, trace observation and PNG extraction. It is not yet a Penguin Land gameplay test: real games must be loaded through the manifest and exercised only by versioned game-specific scenarios. Do not equate the synthetic fixture's black screenshot with successful game rendering.


### First CI execution findings — 2026-11-15

The first three Gearsystem MCP Lab runs reached the installer but failed before MCP startup. The archive download and SHA-256 verification succeeded; extraction did not find the binary because the installer assumed Unix executable mode bits were preserved in the ZIP. The installer now searches for the executable by case-insensitive filename and applies executable permissions after copying it. The corrected workflow run must be observed before treating installation as validated.


### SDL3 runtime dependency on Ubuntu 24.04

Gearsystem 3.9.25's Ubuntu desktop binary dynamically links against `libSDL3.so.0`. Ubuntu Noble does not provide the SDL3 runtime package in its standard package index, so the binary cannot be launched on a stock runner without an additional SDL3 runtime. Gearsystem's own upstream Ubuntu 24.04 build workflow builds SDL3 from source.

SMS2MSX now follows that upstream approach:
- SDL3 version: 3.4.20
- Source tag: `release-3.4.20`
- Pinned source commit: `f00dc919ca35b9756316e86c4777392de442f9b2`
- Installer: `environment/install-sdl3.sh`
- CI composite action: `.github/actions/setup-gearsystem/action.yml`
- Install prefix: `.tools/sdl3-3.4.20/`
- Runtime search path: exported through `LD_LIBRARY_PATH` in the Actions job.

All Gearsystem-enabled workflows use the shared composite action so SDL3 and Gearsystem are provisioned consistently. The first runner failure after fixing ZIP executable discovery exposed the missing SDL3 dependency; the new composite setup addresses it. Await a successful Actions run before treating the setup as validated.


### Verified Actions runtime and MCP handshake — 2026-11-15

Run `43746135615` established the following on a clean Ubuntu 24.04 runner:
- SDL3 3.4.20 built and installed successfully.
- Gearsystem 3.9.25 executable started and returned its version.
- Embedded MCP `initialize` succeeded.
- `tools/list` succeeded and returned 77 tools, including load_media, controller_macro, debug_step_frame and get_screenshot.

The initial no-ROM experiment correctly failed when requesting frame stepping with `No media loaded`; screenshot also returned the same error. This confirms that a ROM is required even for screenshot capture.

A small original synthetic SMS ROM has now been added at `tests/gearsystem/generate_smoke_rom.py`. It is a 32 KiB ROM with a Sega header and a tiny Z80 loop that samples controller port $DC and stores the value at RAM $C000. It contains no copyrighted game content. The smoke harness now generates and loads this ROM, resets, advances frames, sends a deterministic controller macro and requests a screenshot. The next run must confirm successful ROM loading and valid PNG extraction before the MCP smoke test is considered passed.


## Multi-game ROM registry and CI staging

ROM selection is data-driven through `tests/gearsystem/rom_manifest.json`. The generic workflow accepts a `game_id` and stages the selected input into the ephemeral runner's `$RUNNER_TEMP`:

- `synthetic`: generated from the original, redistributable fixture source in `tests/gearsystem/generate_smoke_rom.py`.
- `penguinland`: reserved for the authorized USA/Europe ROM as a private GitHub Release asset.

The private Release contract is:
- Release tag: `sms-roms`.
- Asset: `penguinland-us-europe.sms`.
- Expected size: 131072 bytes.
- Expected SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

Publish the authorized ROM as that asset in the repository's private `sms-roms` Release before selecting `game_id=penguinland`. The registry currently marks this asset as pending; the workflow will fail clearly rather than silently substituting another ROM. The workflow uses its scoped `GITHUB_TOKEN`/ `GH_TOKEN` to download private Release assets, verifies size and SHA-256, and passes only the staged path and metadata to the generic harness. The ROM is deleted after execution and is never committed or uploaded as an Actions artifact.

To register another game, add a manifest entry with its stable `game_id`, variant, Release tag, asset name, exact size and SHA-256. Add game-specific symbols, RAM maps, probes and scenario definitions under `games/<GameName>/`; do not add game-specific hashes or state predicates to the shared harness.

The current MCP harness performs generic load/reset/frame-step/screenshot checks for any selected ROM. Its exploratory controller macro is deliberately restricted to the synthetic fixture. A real game must not receive arbitrary Start/directional input: player input and startup/menu transitions belong in that game's versioned scenario profile, with each transition observed and verified before the next action.

## openMSX PNG evidence

The generic MSX2 profile boot captures a raw PNG at `build/screenshots/msx2-reference-boot.png`. The Penguin Land scroll benchmark scripts also capture raw PNGs at the end of their deterministic runs. Workflows must upload `build/screenshots/` alongside logs and machine-readable result blocks. The images are evidence for visual inspection; passing binary assertions remains a separate functional criterion.


### Verified synthetic controller-to-RAM test — 2026-11-15

Run `43754177930` on commit `65d7ba7b` passed the strengthened harness. This is the first verified end-to-end player-input test, not merely a successful MCP call:

- Gearsystem 3.9.25 loaded the original 32 KiB synthetic SMS fixture.
- The harness discovered the RAM area dynamically through `list_memory_areas` (it did not hardcode Gearsystem's area ID).
- It held player 1 Right for 5 frames, observed `get_input_state` reporting `right`, and read `$F7` from SMS controller port `$DC` in the trace and from the fixture's RAM byte at `$C000`.
- After release and 2 frames, RAM returned to `$FF`.
- It held player 1 Button 1 for 5 frames, observed the pressed state, and read `$EF` from `$DC` and `$C000`.
- After release and 2 frames, RAM returned to `$FF`.
- Both held-state traces contained 100 port reads with the expected active-low value.
- The harness also captured Z80 status, VDP registers, memory areas and screenshots. Identical PNG payloads are deduplicated in the artifact while each capture stage remains recorded.

The asserted input-to-RAM checks are now part of the synthetic smoke test. This demonstrates the complete path: CI macro → Gearsystem controller state → emulated Z80 `IN A,($DC)` → WRAM write at `$C000` → MCP trace/memory observation.

**Scope limit:** the fixture does not initialize the SMS VDP, so its PNG is a valid decoded capture but not a meaningful rendered game screen. The run validates screenshot transport/extraction, not visual rendering. The ROM is synthetic, not Penguin Land; real-game startup and gameplay still require game-specific scenarios.


Toolchain CI run `43754178109` also passed after the synthetic ROM staging step was added to `.github/workflows/toolchain-ci.yml`. The Gearsystem provisioning and smoke check are therefore exercised both by the dedicated Gearsystem MCP Lab and by the general pinned-toolchain workflow.


## Reusable scenario runner — current implementation (2026-11-16)

The dedicated MCP lab now has a JSON-driven shared scenario executor at `tools/gearsystem-mcp-scenario.py`. It owns MCP process lifecycle, tool discovery, ROM loading, reset, frame stepping, controller macros, observations, PNG extraction and a JSON evidence report. Current step types are `reset`, `wait_frames`, `macro`, `observe` and `capture`.

The executor is deliberately sequential at this stage. It does not yet provide a generic screen classifier, predicate evaluator, branching state machine or automatic `not_confirmed` verdict. Do not describe it as a complete gameplay test engine yet.

Game-specific scenario definitions live under `games/<GameName>/scenarios/`. The workflow push path filters include these scenario paths so changing a game profile can trigger the Gearsystem lab without changing shared code.

### Current Penguin Land probe

The current exploratory scenario resets and boots the title screen independently before testing each of seven controller inputs (up/down/left/right/1/2/start), capturing the baseline and each resulting screen. Its purpose is to determine menu input semantics, not to assert gameplay.

Earlier real-ROM evidence showed that tapping Button 1 while `GAME START` was selected changed the visible selection to `ROUND SELECT 01`; this did not establish that a game started. The earlier run's `get_trace_log` was disabled and empty. Do not infer more than the captures support.

The isolated seven-input scenario still requires a completed Actions run and visual inspection of all captures before its findings can be promoted to verified game behavior.

## Chimera TAS capture workflow — 2026-11-16

Chimera + the official Gearsystem core is now an additional **interactive TAS capture and input-forensics tool** for the SMS reference side. It complements (does not replace) the canonical Gearsystem MCP runtime in GitHub Actions. Use Chimera to capture human gameplay with frame-exact inputs; use CI Gearsystem to replay controlled scenarios and collect machine-readable observations.

Important operational detail: when a Chimera project/movie is open, enable TAStudio **Mode enregistrement** to allow live inputs while the emulation is running or frame-advancing. With it disabled, the session behaves as movie playback; frontend hotkeys may still work, which can misleadingly suggest that game input mapping is broken. The user's keyboard mapping (arrows, X, Z) was already present; enabling recording mode resolved the issue.

First Penguin Land startup capture received on 2026-11-16. See `games/PenguinLand/research/CHIMERA_TAS_START01_2026-11-16.md` for file hashes, project/core/ROM metadata, video timing, observed input pulses and visual checkpoints. Do not infer the exact Button 1/Button 2 identity from the compact `input.input` symbols until their column ordering has been checked against the core's input declaration.

Recommended capture policy: short, deterministic, single-purpose movies rather than long, mixed gameplay recordings. Retain both the Chimera project/movie (authoritative frame inputs) and a video (visual interpretation). Convert TAS input streams to versioned scenario definitions; do not manually transcribe timings from MP4.

## Chimera TAS interchange — formal input decode (2026-11-16)

Chimera movies are a source-evidence format for the shared Gearsystem scenario workflow, not yet executable scenarios.

The official format/parser sources are [Chimera project.md](https://github.com/ToolAssisted-run/chimera/blob/c98a356509ca690496751b66ba7910495e410a16/docs/project.md), [movie_entry.cpp](https://github.com/ToolAssisted-run/chimera/blob/c98a356509ca690496751b66ba7910495e410a16/source/engine/source/movie_entry.cpp), and [movie_entry.hpp](https://github.com/ToolAssisted-run/chimera/blob/c98a356509ca690496751b66ba7910495e410a16/source/engine/source/movie_entry.hpp). A movie has one input row per zero-based frame. Each group serializes axes first (signed decimal, comma-terminated), then one-byte button fields. \`.\` is released; any other byte is pressed. Mnemonics are not semantic IDs.

Use the matching core \`waterbox.config\` to distinguish axes and buttons. \`project.json -> inputs.columns\` alone does not encode these types. The new \`tools/chimera_input_inspect.py\` therefore requires \`--core-config\`, preserves raw analog fields and validates the schema instead of guessing.

START01 pins [chimera-core-gearsystem](https://github.com/ToolAssisted-run/chimera-core-gearsystem/commit/fbd5a45f9737955bfceb209f56d8d33408698a18), with Gearsystem submodule \`40b8eebab53007c976eb29755b1ef7925140c37f\`. Its three P1 pulses decode to **Button 1**: 686 press / 698 release; 809 / 821; 1165 / 1173. The adapter maps Button 1 to Gearsystem \`Key_1\`/SMS bit \`0x10\`, Button 2 to \`Key_2\`/\`0x20\`. This conflicts with the earlier stated Button 2 Round Select behavior; retain the discrepancy for an isolated A/B replay.

Project \`port1=pad\`, \`port2=pad\`: Phaser/Paddle/Sports Pad axes are declared but inactive for this run. Keep their raw values; do not convert them to player directions. The MP4 has 1,496 frames (0..1495), the movie 1,497 rows (0..1496). Frames 685→686 and 808→809 visually support same-index alignment. The last input row has no video counterpart; the third press precedes the first sampled gameplay image at frame 1222. Details: [START01 report](../games/PenguinLand/research/CHIMERA_TAS_START01_2026-11-16.md).

Next:
1. Build a generic converter driven by the exact core schema, preserving every frame, overlapping buttons, raw axes and the final row.
2. Map held intervals to press/wait/release commands using explicit frame counts.
3. Run Button 1/Button 2 A/B on the same pinned core.
4. Replay START01 in Gearsystem with authorized ROM input and assert separate gameplay checkpoints.

Keep infrastructure readiness, scenario execution and gameplay correctness as separate validation levels.

## Chimera → Gearsystem scenario compiler (2026-11-16)

The generic compiler is \`tools/chimera_to_gearsystem.py\`. It consumes a Chimera project and the exact matching core \`waterbox.config\`, then emits:
- a Gearsystem scenario JSON compatible with \`tools/gearsystem-mcp-scenario.py\`;
- an analog sidecar JSON preserving every axis sample and the axis declarations.

Example:
\`\`\`sh
python3 tools/chimera_to_gearsystem.py capture.chimeraProject \\
  --core-config path/to/waterbox.config --game-id penguinland \\
  --scenario-id penguinland-capture-replay \\
  --output games/PenguinLand/scenarios/capture-replay.json
\`\`\`

The compiler currently supports SMS digital pad inputs (P1/P2 directions and buttons 1/2). It rejects active console controls and active analog devices because Gearsystem's current \`controller_macro\` MCP tool cannot faithfully represent them. Analog data is retained in the sidecar even when inactive for the selected pad configuration. Do not drop or reinterpret it.

It compiles each frame-indexed transition to a deterministic sequence of frame waits, captures and press/release macro calls. The terminal input row is consumed. The generated START01 profile has 20 steps and advances exactly 1,497 emulated frames. Its intended event indexes are 686, 698, 809, 821, 1165 and 1173. The reset-to-frame-zero convention remains an explicit assumption pending a real Gearsystem replay/frame-counter check.

The scenario runner now reports \`execution_completed\` or \`execution_failed\`, and sets \`gameplay_validation=not_evaluated\` with an empty \`assertions\` list. A successful runner exit means only that the requested MCP operations completed; it is not a gameplay PASS.

START01 replay profile: [start01-chimera-replay.json](../games/PenguinLand/scenarios/start01-chimera-replay.json). The Penguin Land ROM is staged from the private \`sms-roms\` Release asset and remains absent from Git and workflow artifacts.

### START01 Gearsystem replay — CI run 43874542797 (2026-11-16)

- Run https://github.com/erebos007/sms2msx-/actions/runs/43874542797 completed successfully: Gearsystem provisioning, private ROM staging/hash verification, MCP smoke test, 20-step START01 scenario, artifact upload and ROM cleanup all succeeded.
- Runtime: Gearsystem 3.9.25; 77 MCP tools. Scenario report: \`execution_completed\`, \`gameplay_validation=not_evaluated\`, \`assertions=[]\`; 1,497 frames advanced and seven PNG checkpoints saved.
- Visual review: boundary 686 ↔ MP4 685 (GAME START); 698 ↔ 697 (ROUND SELECT 01); 809 ↔ 808 (ROUND SELECT 01); 821 ↔ 820 (black transition); 1165 ↔ 1164 (gameplay scene); 1173 ↔ 1172 (black transition). Final boundary 1497 has no MP4 counterpart.
- This supports the reset-to-frame-zero scheduling convention and input timing. It remains execution/visual correlation, not a gameplay correctness assertion.
- Artifact \`gearsystem-mcp-43874542797-1\`, ID \`14228544429\`.

Artifact review found the screenshots were saved but SHA-256 collection was empty because the runner called \`append\` on a set. The follow-up fix uses set insertion and records frame-boundary/video-frame metadata in capture reports.

### Final screenshot-integrity verification — CI run 43875730113 (2026-11-16)

Run https://github.com/erebos007/sms2msx-/actions/runs/43875730113 completed successfully after the screenshot-report fixes. Artifact \`gearsystem-mcp-43875730113-1\`, ID \`14229636683\`.

- Scenario status: \`execution_completed\`; gameplay validation: \`not_evaluated\`; assertions: none.
- 1,497 emulated frames advanced; all 20 scenario steps completed; seven PNG checkpoints uploaded.
- The report contains seven SHA-256 entries, one per screenshot, and all seven were independently recomputed from the downloaded PNGs: exact match.
- One hash is duplicated because the captures at boundaries 698 and 809 show the same stable ROUND SELECT 01 screen. The duplicate is retained, not deduplicated.
- Capture metadata is correct: boundaries 686/698/809/821/1165/1173/1497; matching MP4 frames 685/697/808/820/1164/1172 and no counterpart for the terminal capture.

This closes the CI artifact-integrity issue. It does not turn the replay into a gameplay correctness test.

## Multiple scenario profiles per registered game (2026-11-16)

The Gearsystem MCP Lab now accepts \`scenario_profiles[]\` in each ROM manifest entry and executes every listed scenario in its own artifact subdirectory. The legacy singular \`scenario_profile\` remains a fallback. Paths are restricted to \`games/*/scenarios/*.json\`.

Penguin Land currently registers:
1. \`start01-chimera-replay.json\` — frame-indexed replay of the Chimera TAS.
2. \`round-select-input-probe.json\` — isolated directional/Button 1/Button 2 input matrix from a reproducible Round Select state.

This allows the default START01 replay and the Button 1/Button 2 A/B probe to run in the same CI job without temporarily mutating the manifest. Both reports remain execution-only unless explicit behavioral assertions are added.



### Multi-scenario manifest propagation correction — 2026-11-16

The workflow reads `scenario_profiles[]` from the staged ROM metadata. A successful run
(`43876356247`) exposed that `tools/stage_gearsystem_rom.py` copied only the legacy
singular `scenario_profile`, silently dropping the plural list. The workflow consequently
ran START01 only even though the manifest registered both START01 and the Round Select
input probe.

The staging script now preserves `scenario_profiles[]` as well as the singular field
(commit `b30e3b4526800228f19c6f367140fa7db50e90ef`). The fix is not considered validated
until a post-fix Actions artifact contains separate report directories for every registered
scenario. A green job without checking those directories is insufficient.

## Multi-scenario staging fix — verified 2026-11-16

The Gearsystem MCP Lab now supports the registered `scenario_profiles[]`
array alongside the legacy singular `scenario_profile` field.

- `tools/stage_gearsystem_rom.py` preserves both fields.
- `.github/workflows/gearsystem-mcp-lab.yml` validates each scenario path and
  writes each report into a separate artifact subdirectory.
- The push-triggered Actions runs are now discoverable through the generic
  GitHub REST workflow-runs endpoint, even though the specialized
  `fetch_commit_workflow_runs` wrapper is PR-oriented.

Verified multi-scenario run:
[Gearsystem MCP Lab #43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057)
completed successfully on commit `f5245d5e`. Artifact
`gearsystem-mcp-43976353057-1` contains six distinct scenario directories:
START01, Round Select input, Round Select confirmation, gameplay button
controls, gameplay direction and palette/mapper trace. Every report says
`execution_completed`, `gameplay_validation=not_evaluated`, and
`assertions=[]`. This verifies staging and scenario execution, not gameplay.

The gameplay direction probe shows Left/Right movement and a small post-release
drift. These are visual observations, not assertion-backed validation.

### ROM-derived VDP asset integrity gate — 2026-11-16

For the registered Penguin Land ROM, the Gearsystem MCP Lab now runs
`tools/extract/penguinland_initial_vdp.py` immediately after staging and
SHA-256-verifying the private ROM. The extractor rechecks the ROM identity,
recreates the initial VRAM/CRAM source slices, and compares their lengths,
hashes, name-table statistics and partial-VRAM digest with
`games/PenguinLand/assets/initial_vdp_extraction_manifest.json`.

Only the JSON provenance manifest is copied into the Actions artifact under
`gearsystem-mcp/initial-vdp-extraction/manifest.json`; extracted copyrighted
binary slices and the original ROM are removed from the runner staging area
and are not uploaded.

Thirteen new host-side unit tests run in `tools/validate-toolchain.sh`: five initial-VDP extractor tests, four HMMM atlas packer tests and four Gearsystem palette-trace analyzer tests. Five existing HMMM-band generator tests also run (18 total).
This adds a deterministic static extraction/integrity gate; it does not
replace dynamic Gearsystem tracing of runtime VRAM/CRAM uploads, nor does it
validate game behavior.

The expected manifest includes six byte-exact CRAM upload tables and the
96-byte indexed CRAM triplet table. Gearsystem mapper traces confirm that the
4000h–7FFFh window remained on 8 KiB segments 002/003 (Sega 16 KiB bank 1)
through observed startup and level entry. The 45E2h source is located at
physical offset 045E2h in that bank. Its exact 4573h call and CRAM upload have
not yet been observed.

The nine host-side unit tests run in the ROM Build workflow through
`tools/validate-toolchain.sh`; the Gearsystem MCP Lab is a separate workflow
that performs the hash-pinned ROM extraction check and dynamic scenario runs.
Inspect both workflows independently. A green ROM Build does not prove
Gearsystem scenario execution, and completed Gearsystem scenarios do not
replace the host-side test suite.


## Scenario runner: asynchronous breakpoints and timed controller input — 2026-11-17

The shared scenario runner `tools/gearsystem-mcp-scenario.py` now supports a bounded run-to-breakpoint operation:

- `continue_until_breakpoint` issues `debug_continue` and polls `debug_get_status` asynchronously until the expected breakpoint is reached or the configured poll/time bound expires.
- The runner verifies the reported PC and, when specified, register conditions such as HL; optional step-over can follow a confirmed hit.
- Controller `press`/`release` actions can be scheduled while the emulator is running and the status poll loop is active. This is required for experiments that must begin at reset and reproduce timed inputs without pausing execution between frame windows.
- A breakpoint probe must include a known control breakpoint in the same run. A target miss is meaningful only if the control breakpoint demonstrates that breakpoint installation and status polling are functioning.
- A timeout is a negative observation for that exact scenario/window, not proof that the target code is unreachable.

For Penguin Land, the 2026-11-17 v4 call-site probe targeted PC=4573h and used PC=00D8h as a control. The control was reached on the first poll; 4573h was not reached during 118 polls (12 s). This proves the breakpoint/poll mechanism worked in that run, but not that the palette call site is globally unreachable. Static gating analysis is documented in `games/PenguinLand/research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md`.

The next experiment should install the 4573h breakpoint before reset, run continuously from reset, and schedule timed controller press/release actions during polling. Do not repeat the same Round 01 frame-stepped probe. Also enumerate memory areas and identify the CPU RAM region before reading C10Eh/C1B2h/C1B3h; do not write those variables.
