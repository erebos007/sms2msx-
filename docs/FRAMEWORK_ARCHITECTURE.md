# SMS2MSX framework architecture and extraction principles

## Mission

SMS2MSX is a reusable framework for porting Sega Master System games to MSX2. Penguin Land is the first real-world pilot and validation workload, not the architectural template that every future game must imitate.

The project has two simultaneous deliverables:

1. A faithful MSX2 port of each selected game.
2. A reusable framework that reduces the effort and risk of subsequent SMS-to-MSX2 ports.

Every investigation of Penguin Land should be evaluated against both deliverables.

## Architectural separation

Keep three layers explicit:

### 1. Game module / adapter

Owns facts and behavior specific to one game:
- game state machines and actor semantics;
- game-specific physics, collision rules and camera behavior;
- level maps, tile/character data, sprite definitions and animation scripts;
- original-ROM addresses, RAM layouts and extracted data;
- game-specific timing quirks and compatibility workarounds.

A game adapter may use framework services, but framework code must not acquire Penguin Land-specific assumptions.

### 2. SMS2MSX shared core

Owns reusable services and contracts, only when supported by more than one concrete requirement or by a clearly generic hardware/software abstraction:
- SMS memory map and cartridge banking models;
- input abstraction and controller sampling;
- frame scheduling, interrupt and timing services;
- generic tile, sprite, palette and animation management;
- collision/map-query primitives where their semantics can be parameterized;
- audio event/PSG abstraction;
- abstract video operations, command scheduling and resource management;
- diagnostics, profiling, trace capture and conformance tests.

Do not prematurely generalize a game-specific behavior. First document its observable contract, then decide whether it belongs in the adapter, core, or backend.

### 3. MSX2 hardware backend

Owns target-specific implementation:
- V9938 register/port access and VRAM banking;
- SCREEN mode constraints and address mapping;
- VDP command engine (including HMMM) and synchronization;
- MSX2 interrupt integration and machine-specific startup;
- capability detection or explicit machine profiles.

Keep CPU-stream and VDP-command rendering paths independent where their performance or correctness characteristics differ. The primary target remains MSX2 with 128 KiB VRAM; 64 KiB VRAM compatibility must not degrade the primary target.

## Scrolling design and research

See [V9938 scrolling contracts and qualification plan](FRAMEWORK_SCROLLING.md) for horizontal fine scrolling, CPU/VDP scheduling, R18/CE safety, border masking and overlay lifetime. This is a research/design note; no shared scrolling implementation is implied.

## Evidence-to-abstraction workflow

The [SMS2MSX porting skill](../skills/sms2msx-port/SKILL.md) turns this
workflow into integration recipes with entry points and validation criteria.
The [runtime input contract](FRAMEWORK_INPUTS.md) specifies how a game plugs
into the common Z80 loop and supplies source assets, timing and audio.

Use the original SMS Z80 code as the specification for every game behavior.
Use the supplied source and tables when available, with the corresponding SMS
ROM and traces to confirm control flow and timing. For each behavior:

1. **Locate:** record the source routine or label, callers, RAM fields, data tables, and branches.
2. **Trace:** replay deterministic inputs in the SMS build to confirm transitions, timing, fixed-point arithmetic and equality or wrap boundaries.
3. **Map:** identify which state and operations stay game-specific and which coordinate, input, video, audio or banking interfaces need an MSX2 adapter.
4. **Port:** preserve the source control flow and data semantics in Z80. Track supported branches and record unresolved behavior along with its source location.
5. **Compare:** run equivalent SMS/MSX2 scenarios at the relevant simulation ticks. Include boundary cases as well as a controller replay through the normal entry points.
6. **Optimize:** measure Z80 and V9938 costs on MSX2, change the measured bottleneck, and rerun the same comparisons.
7. **Generalize:** keep the source references, mapping, verification recipe, and results so a second port can reuse the method or adapter.

Penguin Land example. SMS Penguin_Air at 1018h uses Collide_PenguinPush
and the 0C88h interval rule against the rock. The MSX2 player uses a world
Y anchor and a left-edge X coordinate, so its adapter reconstructs the
source bounds and retains the signed 8.8 displacement on contact.
tests/openmsx/verify_penguinland_air_rock.py verifies directional probes,
touching edges, velocity cancellation and fractional carry on both mappers.
The controller replay additionally verifies completion with the resulting
landing position.

The Penguin Land egg contact separates the SMS ground push at 13EAh from
the airborne side contact at 110Bh. The ground path resolves the push or
bounce before integrating X. The airborne path checks for landing on the
egg first, then counts 16 consecutive side contacts and transfers the
latched signed impulse on the following tick. It clears the count on a
miss. tests/openmsx/verify_penguinland_egg_push.py covers both paths,
including interruption of contact and a direction-neutral final tick.

For Penguin Land's airborne wall push at 112Bh, retain the first side
probe's class and coordinates before applying gravity. After 16 qualifying
ticks, use that macrocell when attempting to allocate a sliding block.
For falling blocks, use the source's bottom-point Y and full horizontal
interval. A block can start a player hit during invincibility, while repeats
preserve the existing hit state. tests/openmsx/verify_penguinland_block_contacts.py
checks the counter, probe order, block allocation, and actor reactions.

The grounded wall push at SMS 0D5Ch uses the 32-tick run counter and
signed horizontal velocity. It shares destination and actor-slot checks
with the airborne push and preserves velocity on success. A falling block
uses the 64-tick 19DAh shake pattern and restores its original X at release.
The 89h cue is emitted when its fall state initializes, including cascades.

Gangow_Update takes the falling branch at 26DEh before checking moving
blocks or projectiles. For a supported Gangow, Gangow_CheckSlot uses the
active block's own hitbox and freezes the turn on same-height contact.
Gangow_HitByRock uses Gangow's pre-movement pose and leads with its
interval in Range_Overlap. Reversing the interval order swaps which
shared endpoint collides. The openMSX Gangow fixture exercises these
cases on both cartridge mappers.

The reverse egg contact at SMS 1590h compares the egg-led Y interval,
then probes eight pixels above the Penguin's feet. The MSX2 adapter
computes both with full world Y, then applies the 192-line viewport rule
to the terrain probe. Egg_Carried at 1742h uses a single wall probe,
continues after reversing VX, and can transfer motion to an airborne
Penguin. A blocked carried transfer stops the egg's VX only.
The openMSX reverse-contact fixture covers the 256-row alias and both
state-specific wall responses.

Egg_Fall at 1625h checks the egg's bottom point against the player box
with Collide_WithYOffset. Use full world Y for this overlap and
sign-extend the original 8.8 vertical velocity into the wide accumulator.
The 8Dh cue belongs to a successful catch or ordinary landing, whereas
the end-of-round landing at 171Eh has no such cue.
SlideBlock_Move at 1942h keeps the slider's 18-pixel hitbox when it becomes
a falling block. Directly falling blocks retain their 16-pixel hitbox.
The openMSX fall and Gangow fixtures exercise both contracts.

Penguin_Walk checks support before accepting jump or walking input.
Penguin_StartFall changes state and clears VY immediately, then returns.
Ground motion integrates X only. Penguin_Air uses the same side samples
to land, but has the additional animated center-tile guard at 11D2h.
Translate the 192-line viewport test into world coordinates before
reading the logical terrain plane. The openMSX player-floor fixture
covers the two dispatcher paths, edge departure, and rock support.

Penguin_Push probes one and thirteen pixels above the anchor before
moving horizontally. Penguin_Hit keeps its timer offscreen and uses
Object_Gravity when the foot probe is empty, including a stun delay and
the ascent velocity change on button release. The native facing bit
must be inverted for the source reaction pose; recovery resets screen
foot Y to zero and resumes the walking state. The hit replay exercises
the 256-tick recovery in and out of the viewport.

Bonus_Collect (SMS 4219h) tests the revealed bonus point against the
Penguin's body, then applies the timer, egg-marker or jump effect.
Bonus_FlyAway (42FEh) plays 8Eh on activation and grants the type-specific
score after 128 ticks. Preserve the source map's actor kind beside the
spawn position and retain the original sprite descriptor. Bonus_Special
(4266h) rises for 48 ticks, follows the 64-point table at 43A3h, and
then applies reverse controls. The actor scheduler pauses ordinary actors
during the sequence while the timer and bonus service continue.

## Static and dynamic reverse engineering — framework-wide method

Static and dynamic analysis are complementary, mandatory parts of the SMS2MSX investigation and validation workflow. This applies to every SMS game port, not only the Penguin Land pilot.

- **Static analysis** recovers program structure and candidate semantics: ROM layout, Z80 control/data flow, routines, tables, RAM variables, banking, hardware access and likely invariants. It is broad, repeatable and useful before execution, but inferred behavior must remain labelled until validated.
- **Dynamic analysis** observes actual execution under controlled inputs: frame-by-frame state, CPU/VDP activity, memory changes, sprite output, timing, collisions and state transitions. It establishes which static paths execute and exposes context-dependent behavior, but a trace covers only the scenarios exercised.
- **Visual/gameplay observation** supplies externally visible behavior and test oracles. It must be correlated with internal state rather than treated as a substitute for it.

Use a closed investigative loop, not two independent phases:

1. **Form candidates statically:** identify routines, state variables, dispatch tables, hardware writes and competing explanations.
2. **Design a discriminating scenario:** choose controller inputs, initial/save state, frame duration, breakpoints, watches and trace filters that distinguish those explanations.
3. **Execute dynamically:** replay the scenario deterministically; capture inputs, frame numbers, relevant RAM, CPU/VDP traces, sprite state and screenshots as appropriate.
4. **Correlate:** map observed events back to ROM addresses, symbols, RAM fields and static control-flow paths. Reject or revise hypotheses that do not match.
5. **Refine static analysis:** follow newly discovered callers, writers, consumers and exceptional branches; update the behavior contract.
6. **Turn the scenario into a regression test:** retain the input macro, setup state, observation points and expected invariants so the result can be replayed after implementation changes.
7. **Port and compare:** run equivalent scenarios against the MSX2 implementation and compare observable behavior, allowing documented hardware-specific differences and tolerances.

### Shared SMS runtime laboratory

Gearsystem is the preferred reference SMS execution/debugging environment for the whole SMS2MSX framework. It is not a Penguin Land-specific tool. Use it as the common dynamic laboratory for every supported source game, with game-specific symbol files, probes, scenario scripts and interpretation kept under that game's module.

The Gearsystem MCP interface provides controller injection and macros, frame stepping, save states, Z80 status, memory and VRAM inspection, breakpoints, trace logging, sprite inspection, screenshots and video capture. The emulator is a reference execution instrument, not part of the SMS2MSX runtime and not a replacement for static ROM analysis.

Keep the investigation tooling layered:
- shared, game-independent scenario execution, frame/input recording, capture orchestration and result normalization belong in shared tools when their reuse is demonstrated;
- ROM symbols, RAM maps, breakpoints, actor interpretation and expected behavior belong to the individual game module;
- emulator-specific control remains isolated behind the Gearsystem integration so another debugger/emulator can be added without contaminating game adapters.

Every dynamic claim must record the exact ROM identity (hash), emulator/version, initial state, input sequence and frame timing, instrumentation configuration, and captured outputs. Never infer that an untested branch is impossible merely because it did not appear in one scenario. Static-only conclusions and dynamic observations must remain distinguishable in reports.

## Current case study: Penguin Land projection bar

The egg and its projection bar are a concrete example of why the separation matters.

Observed visual contract:
- during ordinary egg movement, egg-to-bar vertical separation remains approximately constant;
- during a fall, that separation changes;
- after landing, the bar moves vertically to restore the usual separation.

This behavior is game-specific until proven otherwise. The implementation may use a sprite, SAT entry, tile/VDP overlay, transient render effect, or another mechanism; this is not established yet.

Investigation must produce two outputs:
- **Penguin Land adapter specification:** exact state transitions, motion law, blink cadence, coordinate relationship and landing behavior;
- **framework assessment:** whether the underlying mechanism reveals a reusable primitive such as a state-driven indicator, independently animated overlay, projected-position marker, or generic sprite/effect scheduler.

Do not implement a generic "landing projection" feature merely because this one game has a bar. First recover the actual behavior and then identify the smallest reusable primitive, if one exists.

## Reusable contracts recovered from the Level 1 port

| Contract | Implementation and evidence | Promotion check |
|---|---|---|
| World edits and scrolling | A logical terrain plane feeds actor probes. A separate visual plane feeds the pattern name table. Queue an edit against the committed camera row and carry an absolute world coordinate through a ring wrap. The VDP scheduler acknowledges an edit after its transfer completes. See [terrain mutation](../games/PenguinLand/runtime/terrain_mutation_world.c), [frame scheduler](../games/PenguinLand/runtime/pnt_frame_scheduler.c) and [C0 live queue](../games/PenguinLand/runtime/terrain_c0_live.c). | Run a second adapter or a synthetic map that edits a macrocell during a ring wrap. Compare collision results and VRAM bytes at each commit. |
| Mode 2 sprite residency | A ROM catalogue stores each 16×16 mask once. The VRAM cache protects slots referenced by both the displayed SAT and the SAT under preparation. A Mode 2 SAT can reference 32 sprites, so the union fits in 64 mask slots. Per-line colors are tracked independently from mask identity. See [pattern cache](../games/PenguinLand/runtime/sprite_pattern_cache.c) and [SAT preparation](../games/PenguinLand/runtime/playable_sat.c), introduced in `265edc9`. | The [host test](../tests/test_sprite_pattern_cache.c) exercises two disjoint 32-mask SATs. Add visible-mask and palette verification under the V9938. A caller that can defer or abort SAT publication needs an explicit commit step for the cache. |
| VBlank transfer budget | Prepare data and perform banked calls before the transfer. Start on a fresh status-0 edge and measure status 2 after the upload. The prepared page burst uses groups of eight `OUTI` instructions for the aligned portion and a byte tail. See [VDP bursts](../src/backend/msx2/vdp_burst.c), `1d5f5d2`, `1fceaab` and `908c56c`. | Measure transfer duration under each target machine profile and verify PNT, SAT and color output with the largest intended burst. The current openMSX results cover C-BIOS MSX2 64K and Sony HB-F1. |
| VDP initialization | BIOS mode selection establishes the display mode. The game then resets the control latch and writes the palette and table registers with interrupts masked. A startup replay showed correct VRAM contents with BIOS-default table registers on one BIOS/mapper combination. | Read back the live table registers after boot and capture the screen at acceptance checkpoints. Apply both checks to every BIOS and mapper pair. |
| Bank capacity and mapper parity | Check the actual binary size of every bank before accepting a ROM. An earlier build produced a 128 KiB ROM even though a bank payload exceeded 16 KiB. Check the fixed-code end separately and run the same controller scenario on ASCII8 and ASCII16. See [playable build](../tools/mapper/build_level01_playable.sh) and [mapper profiles](architecture/ADR_001_MAPPER_PROFILES_PER_GAME.md). | Preserve the bank report and mapper pair with each game build. Exercise a banked call and its return while an actor causes a world update. |
| RAM ownership and telemetry | Reserve the observation buffer as a linker symbol. Resolve its address from the map for each ROM. The fixed diagnostic window at `D800h` overwrote collision cells in macro rows 38 and 39, which a short replay missed. The build now checks the two terrain planes, telemetry interval and space for the stack. See [playable build](../tools/mapper/build_level01_playable.sh). | Validate section and explicit address ranges for every build profile. Read back distant world rows near section boundaries during a cold-start replay. |
| Replay clocks and provenance | Drive input transitions from completed gameplay services and record the emulated video clock separately. Validate state, VRAM and score with exact ROM hashes. An injected terminal setup isolates the ending logic. A controller-only replay carries the full-level acceptance claim. See [native actor replays](../tests/openmsx/validate_penguinland_level01_actors.py) and [local evidence](reports/LOCAL_LEVEL01_ACTORS_ENDING_20261208.md). | Share ROM and symbol loading, emulator process control and evidence output when a second game supplies its own scenarios. Keep actor expectations in that game's tests. |

Keep the SMS terrain meanings, mobile actor pools, egg physics, sprite descriptor tables and scoring rules in the Penguin Land adapter. The reusable parts are the representations, scheduling rules, VRAM transfers and test harness. CPU profiling at the `553d685` checkpoint shows that preparing the frame costs considerably more emulated time than the VBlank upload. Track gameplay services per second as a separate measurement alongside transfer overruns when assessing reuse.

On C-BIOS MSX2 64K with ASCII8, 50 stationary gameplay services took 5.84 emulated seconds at that checkpoint. A separate experimental build with the compiler speed options took 5.11 seconds. The experiment establishes the size of that compiler-only gain. Its gameplay timing and mapper parity need their own replay matrix before changing the build profile.

The aerial animation adds a second byte to the software palette index. Extended poses use a ROM catalogue indexed by mask and palette independently. The final SAT still contains the hardware pattern number and a zero reserved byte. Check selected masks and all 16 color bytes per slot in VRAM as the pose changes, alongside the service counters that drive animation. See the [aerial replay](../tests/openmsx/penguinland_level01_air_replay.tcl).

Profile CPU preparation, the wait for VBlank and the actual transfer separately. In the Level 1 dig candidate on C-BIOS MSX2 64K with ASCII8, 32 stationary services gave medians of 33.48 ms for sprite construction, pattern residency and color preparation, and 3.58 ms for VDP transfer. A direct Z80 world-class lookup saved 1.16 ms in the egg service; both variants still took approximately 83.45 ms per gameplay service in this scene. The gain did not cross a VBlank boundary on the median frame. Use a scene-specific cycle breakdown together with cadence and VDP overrun measurements when comparing changes.

A controller replay should observe enemy positions and the player's action state before deciding when to move. The SMS Gangow direction uses the Z80 refresh register on spawn. Mapper code changes can therefore change the trajectory even when the enemy code is identical. Record the actor and egg positions on a route failure and retain the independent mechanic tests so the cause can be isolated.

The second Penguin Land round reuses the first round's SCREEN 4 atlas. Its cartridge record is 440 bytes, expanded at round setup into the existing visual and collision planes. The controller replay verifies the transition from the ending, the new collision plane's CRC, and preservation of score and lives on both mappers. The snow variation uses a deterministic selection from the source tiles. The second round's object states 36h, 38h, 39h and 3Bh still need runtime support.

The original SMS Round 1 decrements the Cameel timer once per completed gameplay update while the egg is stationary. Gearsystem measured 240 decrements in 240 video frames after the normal startup sequence. The MSX round-transition build completed 50 gameplay updates in 240 video frames (4.005 seconds) on C-BIOS MSX2 64K with either ASCII mapper. The 66.8 ms median for individual MSX updates corresponds to about 15 updates per second, while that longer sampled interval averages 12.5 updates per second.

The Z80 migration should keep gameplay timing and the video transaction observable at each step. The current sprite path builds six-byte descriptors in RAM for most actors and then converts them into the SAT. Direct packing replaces these descriptors with staged SAT entries and independent color and mask IDs. Pattern residency and publication during VBlank remain necessary. Game rules belong in the adapter, and asset generators and verification tools run on the host.

The Level 1 sprite optimizer advances the source actor and SAT pointers during packing. The cache uses two bits per slot for displayed and staged references, so a Z80 shift promotes the staged set after the final allocation. This preserves first-free allocation, protects masks in the current SAT and avoids a C array lookup and branch for each promotion. The stationary benchmark measured in emulated time improved from 8.46–8.61 to 9.79–9.82 gameplay services per second across both mappers and BIOS profiles. The 64-slot host test verifies the equivalent C shift and four cold-start victory replays exercise the Z80 implementation.

The logical mask catalogue and the 64 physical VRAM slots have different limits. Applying the existing conversion to the additional idle, walk, air and dig poses would expand the Level 1 catalogue from 245 to 371 unique masks, beyond the current byte IDs. The SAT can keep its physical slot format. Work on larger catalogues should budget the cost of resolving wider logical IDs separately from VBlank transfers.

A local openMSX profile of 32 stationary services on the optimized ASCII8 ROM measured 100.14 ms per service at the median. CPU preparation accounted for 83.07 ms, including 48.05 ms for sprite construction, the mask cache and color preparation. The VDP upload itself took 3.58 ms and waiting for the next VBlank took 12.03 ms. At 60 Hz the full service has 16.67 ms available. Retain the grouped OUTI transfer and profile sprite preparation, simulation and presentation independently. A zero VBlank overrun counter verifies the upload window after preparation, so it cannot detect the video frames elapsed during preparation. The trace and map-derived probe are retained in the local `validation-locale/vdp-framerate` evidence folder.

The Z80 SAT packer reduced the preparation time for sprites, cache and colors from 48.05 to 36.79 ms at the median. The full stationary service fell from 100.14 to 83.45 ms, with 3.58 ms still spent uploading to the VDP. This packer preserves the game adapter's sprite priority, the visible interval of -15 to 191, and the D8h terminator rule. An adapter with a different viewport or linear sprite coordinates needs its own packing policy. The remaining work is to reduce the cost of expanding game actors into sprite layers and of simulating them. The stationary profile gives 11.38 ms for Gangow, 8.67 ms for the egg and 6.31 ms for player logic.

A separate experiment skipped calls to Gangow's update for inactive slots. It freed 1.87 ms of CPU preparation and still took 83.45 ms per service at the median. The spare time went into waiting for the same VBlank. Keep this distinction when judging micro-optimizations.

The sprite color preparation can return immediately when the staged and displayed color lists have the same size and contents. Reset invalidates the comparison, and SAT packing and mask resolution still run. At rest, the combined sprite interval fell from 36.79 to 32.37 ms. The full route took 317.18 instead of 328.74 emulated seconds on C-BIOS ASCII8, a reduction of 11.56 seconds. A separate atlas audit found that the proposed poses also extend the palette catalogue from 195 to 300 entries, so both logical ID ranges need attention.

## Framework quality gates

A component is not considered part of the shared framework solely because it was useful for Penguin Land. Before promoting it:
- its API must not expose Penguin Land RAM addresses, actor IDs, tile IDs or state numbers;
- game-specific policy must be supplied through data, callbacks or an adapter;
- timing and resource costs must be measurable on the MSX2/V9938 target;
- it must have a deterministic test or a documented conformance scenario;
- its limitations and hardware assumptions must be explicit.

## Long-term success criteria

The framework should make a second and third SMS game cheaper to port by reusing stable infrastructure while allowing very different game architectures and rendering strategies. The goal is not a universal emulator of the Master System, nor a one-size-fits-all game engine: it is a practical porting framework that preserves each game's behavior while exploiting MSX2 hardware effectively.

## Game-specific boot and menu navigation — scenario contract

A game scenario must not assume that reset or ROM load places the game in a playable state. Each title has its own boot sequence, title screen, attract/demo behavior, menu topology, confirmation semantics, and new-game/continue/level-selection flow. These are game-specific and must be modelled explicitly; do not encode Penguin Land's startup sequence in shared infrastructure.

### Porting state transitions from SMS assembly

1. Trace the state dispatcher and the code that writes each state. Record
   the source labels, entry actions, exit conditions, and which work runs
   once per VBlank. Track input edges separately from held input.
2. Keep persistent state outside per-round reset buffers. Identify when the
   source carries the score, changes lives, updates its record and advances
   the round. Render the HUD from those live values and reuse source glyphs.
3. Extract each screen's tiles, name table, palette and sprite descriptors
   from the verified ROM. Make the target scene establish its own VDP page,
   scroll and palette on entry, including when it comes from gameplay.
4. Measure the interval between equivalent events. A source state byte may
   change before its screen is visible. Compare the first visible motion or
   the first accepted input through the equivalent exit event.
5. Verify representative transitions in two ways. Use real inputs for a
   cold start and a complete route. For rare branches, inject just the exit
   event and verify the resulting state, carried values and fresh input
   handling. Qualify breakpoints on mapped code so the firmware at the
   same CPU address cannot trigger the probe.

Penguin Land uses `RoundIntro_Run`, `RoundIntro_Steps`, `HUD_Draw`
and `RoundWait_Run` to distinguish cold start, victory, retry and game
over. Entry uses the source 256-VBlank timer and the button edge that can
end it early. The message remains for 64 VBlanks, or 128 at game over.
Victory goes through the animated waiting scene. Retry keeps the round,
returns directly to play after its presentation and carries the current
score and reduced lives. The distinct campaign finale is a separate
source state.


Separate every scenario into named phases, as applicable:
1. **Cold start / reset** — load ROM, reset and establish a known initial state.
2. **Boot and initialization** — advance emulated frames while observing startup.
3. **Title / attract screen** — identify the current screen and whether it is interactive.
4. **Menu navigation** — issue game-specific button actions and frame waits; selection and confirmation may require distinct inputs.
5. **New-game setup** — choose mode, player count, level, difficulty or other options where present.
6. **Gameplay-ready verification** — establish that gameplay has actually begun before running gameplay assertions.
7. **Gameplay scenario** — execute the intended player behavior and collect observations.

The game module owns this phase sequence and its decision logic. The shared harness owns generic primitives: frame advancement, button macros, screenshot capture, state inspection, timeout handling, and evidence logging.

Do not rely exclusively on fixed delays for menu navigation. Use an observe → classify → act → observe loop. Screenshots are a first-class observation channel; correlate visual evidence with memory/CPU/VDP evidence when possible. A phase transition should have an explicit success predicate (visual, memory, execution, or a documented combination) and a bounded timeout/failure path. If the screen cannot be classified confidently, stop and retain the screenshot rather than blindly sending more inputs.

A game-specific boot script may therefore be a small state machine rather than a flat macro. Keep its decisions and screen signatures in the game module; keep image acquisition and generic input/frame APIs in shared tooling. Record every action and observation with the emulated frame number.

## Visual observation and capture

The agent/researcher must be able to inspect Gearsystem screenshots as actual image content, not merely filenames or textual metadata. The MCP `get_screenshot` tool returns a PNG image payload; the harness should preserve that payload as an image artifact and, where supported, expose it to a vision-capable analysis step. Gearsystem also supports AVI recording, which is useful for reviewing transitions and extracting frame sequences, but single-frame screenshots at known emulated frame numbers are preferable for deterministic checkpoints.

Visual interpretation is evidence with uncertainty, not ground truth about internal implementation. Record:
- screenshot artifact and frame number;
- observed screen classification and confidence;
- visible UI text/highlight/selection/player state where legible;
- the input immediately preceding the observation;
- corroborating internal observations, if available.

Never infer that a menu selection succeeded solely because an input was sent. Verify the resulting screen/state before proceeding.


### Replaying SN76489 audio on AY-3-8910

Capture the original audio driver at one tick per source interrupt, starting
from its initialized state for each request. Preserve the command number and
identify loop boundaries by matching repeated port writes over a whole phrase.
The PenguinLand builder accepts those local traces through
SMS2MSX_PSG_CAPTURE and SMS2MSX_PSG_EFFECT_CAPTURE. The converter emits
banked register deltas for music and short period/volume frames for effects.
Service the decoder from the BIOS VBlank hook, once per display interrupt.
Do not acknowledge vertical blank in the presentation loop. Save and restore
the mapper's raw page inside the hook without invoking the foreground banking
stack. Keep the music shadow advancing while an effect owns channel C, then restore that
channel from the shadow. SN tone C and noise share an AY channel in this
implementation, so the resulting mix approximates the original.

In V9938 sprite mode 2, the eight-sprite scanline limit applies across the
screen regardless of X. A seven-sprite HUD can cut an actor on the opposite
side. SCREEN 5 blit draws the HUD with transparent LMMM from the SMS glyphs,
including the original white strokes and black outlines. The label starts
at (176, 184), and the digits start at X=216 and X=224. Each hidden page
restores its last HUD rectangle from the clean ring before placing actors.
Both the restore and glyph blits split at the 256-row wrap. Clip sprite
component bands after applying the actor anchor.

The bitmap terrain atlas preserves the SMS color indices from the actual
round-start graphics in bank 5, including horizontal flips and mutation
tiles. Post-map tiles keep their original four planes and orientation.
Reuse the existing compact IDs to keep the map, collision, and terrain
mutation paths aligned with the SCREEN 4 build. For bitmap terrain animation, derive the macrocell destinations from the
map, prepack the six SMS phases in the pose atlas, and HMMM the visible
rows onto the hidden page before drawing the player. Keep the clean ring
as the source for restores and recomposite the animation each presentation.

V9938 sprite mode 2 reserves raw SAT Y=D8h as an end marker. With vertical
scroll, this world coordinate can land inside the viewport. The SAT builder
moves such an entry one row toward a transparent edge, then shifts the mask
and the per-row colors in the opposite direction. Masks with neither edge
transparent keep their last row in an extra sprite when a SAT entry is free.
Shifted masks have their own cache keys and use the same residency rules as
ordinary masks. The 32-entry SAT and eight-sprites-per-line limits still apply.
