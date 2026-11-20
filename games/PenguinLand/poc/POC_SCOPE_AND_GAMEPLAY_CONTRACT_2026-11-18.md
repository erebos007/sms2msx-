# Penguin Land MSX2 — first playable POC plan

Date: 2026-11-18

> **Implementation direction update — 2026-11-20:** The earlier SCREEN 5 bitmap/ring-buffer architecture in this planning note is superseded for the Penguin Land production renderer. The selected path is SCREEN 4 / GRAPHIC 3 (G3), full-screen 256×192 tile rendering. Penguin Land has no HUD; do not reserve rows or implement a fixed HUD/playfield split. Existing SCREEN 5 work remains useful as independent backend/benchmark research, not as the selected game renderer. The current G3 pipeline converts the 32×110 world map to a 3,520-byte PNT source and streams it through a 32×32 (256-line) ring. openMSX validation covers 688 one-pixel R#23 updates, 86 PNT row replacements and zero-error readback of the final ring. Sprite Mode 2 is validated at A000h/A800h/AA00h; the VDP applies R#23 scrolling to the sprite plane too, so world-space SAT coordinates remain fixed. A 16×16 test actor at world Y=40 appears at screen Y=120 after 688 pixels of scrolling. The four-section G3 layout remains experimental and pending one targeted Panasonic A1-WSX validation; no broad model campaign is planned. See `docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md` and `docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md`. Gameplay scope and reverse-engineering evidence below remain valid unless separately superseded.

## Goal

Deliver a genuinely playable Level 1 vertical slice on MSX2, using the original USA/Europe Master System ROM as the behavioral reference. This is not another VDP benchmark or a visual-only mock-up.

The first POC should boot directly into Round 01 gameplay (title/round-selection flow may be skipped initially), accept controller input, update the player and the secondary objective actor, collide against level geometry, support the game's core terrain interaction, and scroll the level. The provisional palette and some sprite details may remain imperfect.

## Evidence-backed starting point

### Level and background

- Level 1 source data is a 16×55 compact map: 440 bytes, eight bytes per band.
- The current offline reconstruction expands each compact cell into a 2×2 group of 8×8 name-table tiles, producing a 32×110 map (256×880 pixels). This is the working asset model, not yet a fully proven description of every runtime write: the original renderer's descriptor contains four words while the traced write helper publishes two words per call. Preserve that caveat and validate the second pair before treating the expansion as exact.
- The current V9938 asset pack contains 90 packed SCREEN 5 patterns (2,880 bytes) and the 32×110 reconstructed tilemap (7,040 bytes). Code-0 cells were selected pseudo-randomly for the offline pack; their runtime selection is not reproduced exactly yet.
- The current HMMM atlas is 6,144 bytes. Its 90 patterns are byte-identical to the compact pack after accounting for SCREEN 5's 128-byte scanline stride.
- The grouped-HMMM atlas permutation is experimental. It reduces the command count 1,794 → 1,524 (−15.05%) with host-side pixel equivalence, but the measured runtime still does not satisfy a 2-pixel-per-physical-VDP-frame contract.

### Player and secondary actor

- C400h is the player-controlled actor record. State 01h initializes it; state 02h dispatches to handler 0D05h, which processes controller-edge input from C114h.
- C440h is a separate actor record, initially 48 pixels to the right of the player. Its states 11h–14h include movement/collision processing and a collision test against C400h. Its likely role is the egg/objective, but this identity remains a high-confidence hypothesis rather than a proven label.
- Actor coordinates at offsets +5/+6 (Y) and +7/+8 (X) are 8.8 fixed-point. The sprite renderer consumes the integer bytes at +6 and +8.
- The player sprite descriptor currently decodes to eight 8×8 hardware sprites; the secondary actor's initial descriptor decodes to four.
- A prior Gearsystem probe observed horizontal response and coasting after Left/Right input, and a vertical response to Button 1. Exact acceleration, friction, jump arc and collision response are not yet pinned down.

### Terrain interaction

- Button 2 changes four adjacent name-table words forming the player's 2×2 tile footprint. This is consistent with a digging/interaction animation.
- A matched no-input VRAM control showed no corresponding changes.
- Terrain removal outside the player's footprint has not yet been demonstrated. The POC must not equate the animation with successful digging until a valid target interaction is observed.

### Camera and scrolling

- The original has two distinct scroll paths: camera-follow advances C15Bh by 2 pixels per main-loop frame when C15Dh=0 and the secondary actor Y is at least 51h; a separate Down-controlled path advances it by 1 pixel/frame when C15Dh=2.
- The SMS ring-buffer is 28 rows × 8 pixels, with a 192-pixel viewport and 16-pixel band updates.
- The MSX2 backend uses SCREEN 5, V9938 R#23, a 256-line circular page and streamed 16-pixel bands. The ring-buffer schedule has passed host-side pixel-equivalence tests; the complete game renderer is still under integration.

## POC architecture

Keep three boundaries explicit:

1. PenguinLand game adapter — actor state machines, input semantics, level rules, terrain interaction, egg/objective behavior, game-specific collision and transitions.
2. SMS2MSX core — fixed-point actor model, controller abstraction, collision queries, tile-map mutation events, animation state and deterministic frame scheduling. Promote only genuinely reusable behavior here.
3. MSX2/V9938 backend — SCREEN 4/G3 pattern/color tables, 32×32 PNT ring and 32×110 row streamer, R#23 scrolling, Sprite Mode 2 SAT composition and palette conversion. SCREEN 5/HMMM remains a separate backend experiment.

The game simulation must not depend on HMMM completion or on a particular renderer. It emits a frame snapshot / dirty-region events; the backend consumes those. This allows CPU-stream and grouped-HMMM renderers to be compared without changing gameplay logic.

## Implementation sequence

### P0 — finish source-behavior capture

- Record C400h–C47Fh actor structures and relevant C110h input/mode bytes at deterministic gameplay checkpoints.
- Measure Left/Right acceleration and coasting, Button 1 vertical motion through the full arc, and Button 2 effects.
- Use a matched no-input control and full relevant name-table snapshots.
- Identify at least one valid diggable tile and prove whether a map cell changes outside the player's 2×2 animation footprint.
- Correlate C440h state changes with its sprite descriptors and movement.

### P1 — first playable Level 1 slice

- Boot directly into Level 1 using the verified 32×110 map and source-derived background patterns.
- Implement player horizontal movement, vertical motion, fixed-point coordinates and collision against the level map using behavior recovered in P0.
- Implement the secondary actor as an independent entity, not derived from player coordinates.
- Implement the verified terrain interaction and tile mutation path.
- Add a basic objective/failure/reset loop.
- Keep the palette provisional; preserve source color indices and palette provenance for a later pass.

### P2 — camera and renderer integration

- Connect game-world coordinates to V9938 R#23; the 688-frame openMSX test confirms one-pixel scroll progression.
- Stream one 32-byte PNT row every 8 pixels into the 32×32 G3 ring. Advance R#23 first, then replace world row k+31 in slot (k+31)&31; blank-fill rows beyond the 110-row map.
- Keep actor SAT Y in world coordinates: R#23 also scrolls the sprite plane. Apply inverse R#23 compensation only to screen-fixed overlays.
- Protect VDP control-port sequences with DI/EI and perform row uploads in VBlank. The emulator probe confirms readback; physical timing margin still needs measurement.
- Keep the renderer frame-budgeted and independent from game simulation.

### P3 — fidelity and completeness

- Recover remaining actor/object states, special terrain, animation queues, landing projection indicator, level-end behavior and audio.
- Refine sprite composition and palette only after core mechanics are stable.
- Validate the same deterministic input replay against Gearsystem (SMS reference) and openMSX (MSX2 port).

## Acceptance criteria for the first POC

A build is not called playable until all of the following are demonstrated:

1. Boots into a controllable Level 1 scene on C-BIOS MSX2 and Sony HB-F1 profiles.
2. Left/Right, release/coasting and Button 1 vertical response behave consistently with the measured SMS reference.
3. The player cannot pass through solid level geometry; floor/platform contact is stable.
4. Button 2 produces the correct interaction and changes terrain only where the original does.
5. The secondary objective actor has independent motion, gravity/collision and player interaction.
6. Camera follows the correct actor/state and scrolls without exposing uninitialized bands.
7. Reset/restart returns to a deterministic initial gameplay state.

Until these gates pass, label the artifact POC / incomplete gameplay, not a port or a complete game.

## Immediate focused experiment

The JSON scenario at .github/poc/penguinland-player-physics-probe-v1.json records the original-ROM experiment. Its dedicated workflow is deliberately isolated from the broad ROM Build and Gearsystem MCP Lab workflows; it collects only the actor RAM, controller, sprite and relevant name-table evidence needed for P0. The private original ROM is staged and deleted in the runner and is not retained as an artifact.

## Gameplay rules to preserve in the POC (manual cross-check, 2026-11-18)

The USA/Europe Master System manual (SMS Power transcription) establishes:

- The objective is to guide the egg safely to the bottom of the maze. Overbite walks left/right, jumps, pushes the egg and pushes rocks; it cannot freely move vertically.
- The egg is pushed by contact. It can pass through cracked blocks and egg tubes; Overbite cannot pass through egg-only passages. Penguin tubes are traversed by Overbite with Button 2.
- The white safety-force-field indicator below the egg protects it when dropped only when it is on solid ground. The indicator follows the egg.
- Button 2 is context-sensitive: destroy an ice block selected by directional input, drop a rock, or pass through the appropriate tube.
- Gangow is a polar-bear-like brute: dangerous to Overbite and egg, described by the manual as not very intelligent or fast. It can be crushed by a rock (200 points).
- Cameel is a condor-like bird. It is triggered if the egg is left in one place too long and drops a brick onto it. The player can move the egg or jump into the brick to intercept it.
- Hidden block contents include score (100/200), clock/time extension, temporary egg shield, higher-jump spring and a ghost that reverses directional controls.
- The manual explicitly awards remaining time × 50; clock pickups become more common as time runs down. The manual does not explicitly say what happens when the level timer reaches zero. A secondary GameFAQs walkthrough describes approximately 99 seconds per level. Treat duration and zero-time consequence as unverified ROM behavior until measured.
- Egg safety, enemy movement, Cameel inactivity threshold, timer cadence, bonus activation/expiry and collision response are separate state machines/timers. Do not merge the level countdown with Cameel's egg-idle timer.

### Enemy/gameplay reverse-engineering requirements

1. Record Gangow position, direction, movement state and collision events across deterministic no-input and player/egg movement traces. Test whether its target is Overbite, the egg, or a simple vertical/adjacent heuristic; a secondary walkthrough says bears tend to seek the egg's level but are not strategic, which remains a hypothesis.
2. Measure Cameel's trigger from a stable egg position, then repeat while moving the egg. Record warning/flight/drop phases, dropped-brick trajectory and egg collision outcome.
3. Observe the level timer at fixed frame intervals, with and without clock pickups. Determine tick frequency, start value, pause semantics, zero-time consequence and remaining-time score calculation.
4. Test each bonus independently: spring jump impulse, shield duration/eligible falls, ghost control inversion duration and clock increment.

## Display mode decision: SCREEN 5 is provisional, not locked

The current renderer is SCREEN 5 (G4 bitmap mode) because existing runtime work uses a 256×212 4bpp framebuffer, HMMM atlas uploads, V9938 R#23 vertical scrolling and a 256-line circular bitmap ring. The HMMM/CPU-stream renderers are standalone; neither is integrated into gameplay.

SCREEN 4 (G3) is a credible alternative because the world is a grid of discrete cells. The V9938 guide specifies 256×192 pixels, 16 colours from the 512-colour palette, 16 KiB per screen, 768 pattern IDs (256 per vertical third), a shared 32×24 name table, separate pattern and colour tables per third, and sprite mode 2. R#23 is the V9938 vertical-offset register and is described as setting the first displayed line in the 256-line virtual screen; the guide's example is in G1, so exact G3 scrolling/name-table wrap behavior still needs a direct test. SCREEN 4 may make static terrain and cell mutation cheaper/simpler, but its three independent pattern/colour banks and name-table layout constrain how a 32×110 world is streamed. The existing SCREEN 5 HMMM atlas cannot be reused unchanged: its bitmap addressing and command path are G4-specific. No performance or fidelity comparison has established a winner.

Do not rewrite the existing SCREEN 5 backend now. Implement game logic behind a renderer-neutral interface (world cells, actors, dirty cells/regions, camera position). Then build a small controlled SCREEN 4 prototype of the same gameplay slice and compare it with SCREEN 5 for:
- per-cell mutation cost and animation flexibility;
- sprite/actor composition and flicker/scanline limits;
- vertical scrolling and tile streaming cost;
- VRAM footprint and working-set pressure;
- CPU time and VDP command utilization on both C-BIOS MSX2 and Sony HB-F1.

Decision gate: retain SCREEN 5 only if it wins on measured end-to-end gameplay performance/fidelity or if SCREEN 4's pattern constraints prove materially limiting. Keep both backends possible until that experiment is complete.

## First original-ROM dynamic evidence — Gearsystem run #44201233877

ROM staging and execution succeeded; the exact USA/Europe ROM SHA-256 was verified as 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. Scenario executed 2,908 emulated frames and captured the actual Round 01 screen. Artifact: `penguinland-gameplay-probe-2`.

### Player movement

- Player actor is C400h. X is the 8.8 fixed-point word at offsets +7/+8; Y is the 8.8 word at +5/+6.
- Horizontal baseline X=8850h. After 30 frames holding Right, X=9E80h; after 30 frames released, X=A600h. This confirms continued displacement after release (coasting). Exact acceleration/friction curve still needs per-frame sampling.
- Button 1 baseline Y=5000h; after 4 frames Y=4940h; after 30 frames Y=4C80h; after 60 frames Y=5000h. This confirms a jump-like vertical arc returning to the initial height. The bytes at +13/+14 also change during this arc and are a candidate vertical-velocity field, not yet formally decoded.

### Button 2 / terrain mutation

- Actor state byte C401h changes from 02h to 04h during Button 2.
- The 1,792-byte name-table snapshot changes at exactly four words (2×2 cells): byte offsets 668–671 and 732–735 relative to 3800h. Their pattern indices progress from 04h–07h to 1Ch–1Fh after four frames, then 24h–27h while held, and 34h–37h after release.
- Matched no-input control: zero name-table byte changes over 64 frames.
- This is now positive evidence of input-triggered, persistent 2×2 name-table mutation, not merely a sprite-only animation. It is consistent with the documented block-destruction/dig action. The exact target-cell selection and semantic meaning of the final tile IDs still need visual/pattern-table correlation; do not generalize this to all terrain types yet.

### Other visible actors

- C440h remains a separate actor record and is visually consistent with the egg/objective.
- OAM group patterns 44h–47h (four 8×8 sprites) moved from X=217–225 to X=187–195 over the 60-frame Right/coast sequence, while the egg remained at X=176–184. This is an independently moving 16×16 object/actor candidate. It could be Gangow, a moving rock/block or another level object; the sprite appearance and actor-pool correlation are not yet sufficient to identify it.
- Additional OAM groups at X≈112 and Y≈125–185 remain unclassified. The next idle probe reads a larger actor pool and global RAM to correlate them.

### Timer

The initial gameplay screenshot visibly shows TIME 99. This establishes the displayed starting value in this Round 01 capture, not yet its tick cadence or zero-time consequence. The next scenario leaves the egg and player idle for 30 seconds while sampling global RAM, actor records and OAM to identify the countdown and Cameel's idle trigger.

## Idle probe — first timer and moving-actor observations (Gearsystem run #44201706657)

The original USA/Europe ROM staged with SHA-256 verification. The idle scenario executed 2,465 frames and sampled 1 KiB of CPU RAM from C100h through C4FFh at baseline, +300, +600, +1200 and +1800 frames.

### Countdown candidate

- Round 01 screen starts with a visible TIME field whose leftmost digit is 9.
- RAM word at C11Ch (little-endian C11C:C11D) changes:
  - baseline: E4 63 = 63E4h
  - +300 frames: 8C 61 = 618Ch
  - +600 frames: 34 5F = 5F34h
  - +1200 frames: 84 5A = 5A84h
  - +1800 frames: D4 55 = 55D4h
- This is an exact decrement of 2 per emulated frame in that 16-bit word. Its high byte begins at 63h (=99 decimal) and falls to 55h (=85 decimal) after 1,800 frames. The screen's leading timer digit changes from 9 to 8 by the final sample.
- Strong candidate for the level countdown/subsecond accumulator, but its semantic role and conversion to wall-clock seconds are not yet confirmed by code trace. It does not support the secondary claim of a 99-second real-time limit without further analysis. The manual's remaining-time score formula is not enough to infer the timer's physical duration.

### Egg and idle hazard

- C440h egg record remains byte-identical across the 30-second idle window, including Y=5000h and X=B800h: the egg is stationary in this controlled trace.
- No Cameel bird/drop sequence is visible by 1,800 frames (30 seconds) in this Round 01 setup. This only bounds the trigger as later than the observed interval for this starting state; it does not establish that Cameel is absent or never triggered.
- The four-sprite OAM group patterns 44h–47h moves left from X=217–225 to X=181–189 over 30 seconds, while the egg remains fixed. It is therefore a moving world actor/object independent of the egg. Its identity (Gangow versus moving rock/other object) is unresolved.
- C480h is a populated actor record with Y=8000h and X=B800h, but it does not yet correlate unambiguously with the moving OAM group. The current RAM read ends at C4FFh; the remaining actor/object pool must be sampled before assigning identities.

Next probe: read the complete actor/object pool beginning at C400h, keep the egg stationary for a longer interval, and capture OAM at 30/60 seconds. Then correlate the moving actor record and Cameel trigger. Timer code references around C11Ch must be found in the original ROM disassembly before converting its tick rate to seconds or implementing expiry.

### Expanded actor-pool baseline

A partial long-idle run (#44202308734) successfully read 1,536 bytes from C400h–C9FFh before its 1,800-frame wait exceeded the runner's per-call frame maximum. This is a runner parameter limit, not an emulation failure. The baseline shows a 0x40-byte record stride with slot identifiers 00h–15h. Populated records were present at C400h, C440h, C480h, C580h, C5C0h, C600h, C8C0h, C900h and C940h. C4C0h–C540h and several intermediate slots were inactive/zeroed. Only C400h (player) and C440h (egg) are currently identified. Preserve the remaining records as unclassified until their coordinates/state fields are correlated with OAM and controlled events.

The v1 long-idle scenario failed because a single wait_frames request of 1,800 exceeded the runner maximum. v2 splits each 30-second interval into two 900-frame waits and retains the same 1,536-byte actor-pool capture.

### Manual precision corrections

The manual's narrative is three lost Penguin Eggs to be rescued and returned to the spaceship; the first vertical slice implements one Round 01 egg/objective, not the entire three-egg campaign. There are 50 built-in rounds.

- Overbite rolls an egg left/right by pushing it, and can gently land on it and push it if there is room. The egg descends through cracked blocks and Egg Tubes.
- Only light-blue ice blocks are breakable. Light-gold stone blocks cannot be broken or moved, although some move back and forth or disappear/reappear. Cracked blocks are egg-passable but Overbite-inaccessible.
- A Penguin Tube is traversed by Overbite by standing on it and pressing Button 2. An Egg Tube requires the egg to be placed on top, Overbite on the adjacent block, then Button 2.
- Rocks can be pushed if there is no other rock adjacent. Hanging blocks can also be dislodged by pecking from an adjacent block or jumping into them from below.
- Gangow knocks Overbite down when Overbite gets too close; once Overbite is out of the way, Gangow can crush the egg. This is more precise than saying it simply seeks the egg.
- The manual does not specify a numeric fall-height threshold for breaking an egg. Any previously mentioned “three-cell” threshold is not accepted as established; derive the break condition from ROM traces and controlled drops.
- The manual says not to stop too long or Cameel swoops in, but gives no exact idle threshold. That threshold must be measured.

## Extended idle observation — actor correlation to 60 seconds (Gearsystem run #44202557132)

The frame-chunked v2 scenario succeeded: 4,265 emulated frames, full actor pool C400h–C9FFh at baseline, 30 s and 60 s, plus OAM and global RAM. ROM SHA-256 was verified.

### Actor-to-OAM correlation

The 0x40-byte actor records now correlate with three visible independent groups:

- C600h record (slot 08h) has Y=192 throughout and X=120 → 140 → 142 at 0/30/60 s. Its OAM group is patterns 128h–135h, a 24×24 pale creature at X≈108–124 → 128–144 → 130–146. This is a strong candidate for Gangow (medium-high confidence): the sprite is bear-like, and its slow horizontal movement brings it toward Overbite's stationary X≈136. The precise AI target and collision/attack transition still need a controlled player-proximity test.
- C580h record (slot 06h) has Y=144 and X=224 → 188 → 168. Its OAM group patterns 44h–47h is a 16×16 dark-gold object moving left. This is more consistent with a moving rock/object than Gangow; exact object type remains unconfirmed.
- C5C0h record (slot 07h) has X=120 and Y=158 → 137 → 130. Its OAM group patterns 36h–43h is a vertical gold block/structure whose visible sprite footprint shortens as it moves. This is consistent with the manual's moving stone-block behavior; exact state/animation mapping remains to be verified.

C440h (egg) stays at X=B8h,Y=50h in all three samples; Overbite at C400h stays at X=88h,Y=50h. This gives a controlled stationary egg/player baseline while Gangow and moving level objects continue their own state updates.

### Level timer and clock behavior

- The displayed TIME field is 99 at baseline, approximately 85 after 30 seconds, and 94 after 60 seconds (the screenshot's right-edge digits are partially clipped but the visible value is consistent with RAM).
- C11Ch:C11Dh matches the displayed high-byte value at the sampled points: 63E4h initially (99), 55D4h at 30 s (85), 5E66h at 60 s (94). The word changes by -2 per emulated frame over the first 30-second interval, then is reset/adjusted upward during the next interval.
- The increase 85 → 94 is consistent with a time-extension/clock event or timer reinitialization; the cause is not identified. Do not implement a monotonic countdown from these samples alone. C11Ch is a subcounter candidate and C11Dh the displayed remaining-time value candidate (high confidence for display correlation, medium confidence for exact semantics).
- No Cameel sprite/drop event is observed by 60 seconds with the egg left stationary from the start. This only establishes that the trigger is later than this interval or gated by another condition; it does not establish that Cameel is absent.

Next: trace writes to C11Ch/C11Dh with a Gearsystem write watchpoint; test Gangow with Overbite moved near/far while holding egg fixed; extend egg-idle observation beyond 60 seconds and identify the first Cameel warning/drop phase.

## Timer writer identified — Gearsystem write-watchpoint run #44203051667

A write watchpoint on C11Dh stopped at PC=2BB2h immediately after the instruction at 2BAFh. The trace establishes the normal countdown path:

- 2B96: read C110h; decrement it; return while nonzero (frame/prescaler gate).
- 2B9B: read C8C2h; if zero, branch to 2BE5h (separate inactive/zero-gate path).
- 2BA2–2BA7: read C11Ch:C11Dh and return if the 16-bit value is zero.
- 2BA8–2BAF: reload HL from C11Ch, load DE=FFFEh, ADD HL,DE, then store HL back to C11Ch. This is an exact subtraction of 2 from the 16-bit word.
- The watchpoint fires on the high-byte write caused by the 16-bit store. Samples show C11C:C11D = 63E2h before the first decrement, then 63E0h; the next update stores 63DEh.

Therefore C11Ch:C11Dh is confirmed as a 16-bit countdown accumulator, decremented by 2 per update when the C110h gate expires and C8C2h is nonzero. C11Dh is strongly correlated with the displayed TIME value (99/85/94 in the idle captures). One visible TIME unit corresponds to 256 accumulator counts, i.e. 128 update calls at 2 counts/call. With one update per emulated frame, that is 128 frames per displayed unit, not one second per unit. The earlier secondary claim of a 99-second real-time limit is therefore not supported; on a 60 Hz profile, 99 units would nominally be about 211 seconds before extensions, subject to verifying the actual region/frame rate and timer initialization.

The routine returns when the 16-bit timer reaches zero; the game-over/expiry consequence is not yet established. The code at 2BE5h is still to be disassembled. The 85→94 rise observed between 30 and 60 seconds requires a separate writer/clock-event explanation; do not assume the counter is purely monotonic.

## Gangow horizontal-targeting control — Gearsystem run #44203154946

The C600h/Gangow candidate was tested in two matched Round 01 starts:
- Right-position trial: Overbite X=156, egg X=184; after 15 seconds C600h X=118.5.
- Left-position trial: Overbite X=116, egg X=184; after 15 seconds C600h X=118.5.
- Both trials began with C600h X=120. The C600h actor therefore followed the same small leftward movement in both cases, despite a 40-pixel difference in Overbite's horizontal position. The egg remained stationary in both trials.

This rejects the simple hypothesis that the actor continuously tracks Overbite's horizontal coordinate at long range. It is more consistent with a patrol/periodic movement or a state machine whose target changes only at proximity/vertical thresholds. It does not disprove Gangow's documented close-range attack. Next test must bring Overbite into the same vertical region or trigger a close-proximity condition and observe the knockdown/attack states.


## Gearsystem timer/Cameel follow-up — runs #44203266457 and #44203677497

Both previously pending probes have now been inspected; both GitHub Actions runs completed successfully and their artifacts are retained (30-day workflow-artifact retention at upload time):
- Timer disassembly: run #44203266457, artifact `penguinland-gameplay-probe-8`, artifact ID 14382308074, 5,079 bytes.
- Extended stationary-egg probe: run #44203677497, artifact `penguinland-gameplay-probe-9`, artifact ID 14382378333, 40,446 bytes. Gearsystem 3.9.25; 7,865 emulated frames total.

### Cameel appearance window

The extended probe begins active Round 01 with Overbite and the egg stationary, then advances in 900-frame (15-second at the scenario's nominal 60 Hz) chunks. It captures screenshots and RAM/OAM at baseline, 60, 90 and 120 seconds of active idle time.

- Baseline and 60-second screenshot: no obvious Cameel bird; actor records C740h and C780h remain inactive/zero apart from their slot IDs.
- 90-second screenshot: a bird-like flying sprite is visibly present in the upper part of the level. The 90-second actor-pool snapshot shows two newly populated records, slots 0Dh (C740h) and 0Eh (C780h), absent from the baseline/60-second snapshots. These are **Cameel/associated-object candidates**, not yet semantically proven by code tracing.
- 120-second screenshot: the same bird is not obvious in the captured frame; C740h/C780h are inactive again in the 120-second actor-pool snapshot. This may represent a completed flight/attack cycle, despawn, or another transient state; one snapshot cannot distinguish these.
- Therefore the first observed Cameel-like event is bounded by the 60- and 90-second captures in this run. The exact trigger frame is unknown because no intermediate captures were taken. Do not claim a precise 90-second threshold.
- The visible TIME at the 90-second screenshot is approximately 81, while the level timer accumulator C11C:C11D is 51F2h (high byte 51h = 81). The bird event is not level-time expiry. At 120 seconds TIME is approximately 88 (C11D=58h), again showing a timer extension/adjustment during the idle scenario; the writer/source of this increase remains unidentified.

The probe's status is `execution_completed`, but `gameplay_validation` is `not_evaluated` and assertions are empty. Treat the screenshot/RAM observations as exploratory evidence, not an assertion-backed pass. Screenshots are included in artifact 14382378333; their hashes are in report.json.

### Timer disassembly qualification

Run #44203266457 disassembles 2B90h–2C30h. The normal countdown path at 2B96h–2BAFh subtracts 2 from C11Ch:C11Dh when the C110h gate expires and C8C2h is nonzero. If the 16-bit timer word is already zero, the code returns at 2BA7h. The branch at 2BE5h is reached when **C8C2h is zero**, not when the timer word reaches zero; it initializes/rearms actor-related records/pointers and writes 6400h to C11Ch:C11Dh. Do not describe 2BE5h as the timer-expiry/game-over handler. The actual zero-time consequence remains unresolved and must be traced through other readers/consumers or observed in Chimera.

### Next controlled experiment

Use Chimera to compare a stationary egg against an egg moved periodically while keeping Overbite's position and all other inputs controlled. Capture exact frame ranges for each movement and annotate Cameel's first appearance, any brick release, impact and egg destruction. This distinguishes a timer measured from round start from a timer reset by egg movement. If practical, use a movement schedule that changes only the egg position by a small amount and returns it to a comparable resting position; do not move Overbite or trigger other hazards. Then design a Gearsystem watchpoint/probe around the newly active C740h/C780h records and their writers/consumers.


## Cameel idle-window refinement — Gearsystem run #44298059623 (2026-11-18)

The v2 stationary-egg probe completed successfully on Gearsystem 3.9.25. Commit: `c014a7c857782664d030aee53778d75d9e9c9713`. Artifact: `penguinland-gameplay-probe-10`, ID `14425122208` (83,667 bytes). ROM SHA-256 was verified against the expected USA/Europe image. Scenario report: `execution_completed`, `gameplay_validation=not_evaluated`, `assertions=[]`.

The probe added 5-second checkpoints between 60 and 90 seconds while leaving Overbite and the egg untouched:
- At 80 seconds, screenshot 6 shows no Cameel-like bird; actor slots C740h/C780h are inactive (slot IDs only).
- At 85 seconds, screenshot 7 visibly shows the bird-like flying sprite in the upper part of the level. The complete actor-pool snapshot now has populated records at C740h (slot 0Dh) and C780h (slot 0Eh), whereas both were inactive at 80 seconds.
- At 90 seconds, screenshot 8 still shows the flying bird and both records remain populated, with some fields changed from the 85-second snapshot.
- At 120 seconds, screenshot 9 and the actor-pool snapshot show the transient records inactive again.

**Updated bound:** in this exact deterministic Gearsystem run, the first sampled Cameel-like visual/actor activity is absent at 80 seconds and present at 85 seconds. This narrows the sampled appearance interval to (80 s, 85 s], nominally 300 frames. It does not identify the exact creation frame or prove that C740h/C780h are exclusively Cameel rather than Cameel plus a dropped-brick/associated actor. The screenshots and snapshots are exploratory evidence, not assertion-backed gameplay validation.

This still does not establish whether the trigger is measured from round start or since the egg last moved: the experiment kept the egg stationary throughout. Next discriminate those hypotheses with a matched Chimera capture in which the egg is moved slightly at a controlled time while Overbite remains otherwise stationary; annotate first bird appearance, brick release, impact and egg loss. Then use the newly bounded 80–85-second window to capture a denser Gearsystem trace or watchpoint on the writers of C740h/C780h.
