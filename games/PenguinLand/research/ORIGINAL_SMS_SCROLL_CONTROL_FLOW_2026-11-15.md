# Penguin Land SMS — original scroll-control flow analysis

Date: 2026-11-15

## Scope and reproducibility

This pass traces the original Master System ROM's frame loop, input sampling, scroll dispatcher and the two scroll-update paths. It does not infer behavior from the MSX2 benchmark.

Input ROM:
- `Penguin Land (USA, Europe).sms`
- Size: 131,072 bytes (128 KiB)
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`

The byte stream was re-read from the working copy and the SHA-256 independently recomputed. Addresses below are Z80 CPU addresses in the original SMS ROM mapping. Disassembly excerpts were checked against the raw bytes; indexed `FD` instructions are decoded as IY operations.

## 1. Frame-loop ordering

The main loop at `00CFh` implements a frame handshake:

```asm
00CF  LD   A,01h
00D1  LD   (C112h),A
00D4  EI
00D5  LD   A,(C112h)
00D8  OR   A
00D9  JP   NZ,00D4h
00DC  LD   A,(C17Dh)
...
00EA  CALL 0131h
...
00F4  LD   A,(C110h)
00F7  RRCA
00F8  JP   C,026Ah
```

The interrupt-side service at `01EAh` checks `C112h`. When the main loop has set it, the ISR:
1. Reads `C15Bh` and writes it to SMS VDP register 9 through `04F0h`.
2. Calls the frame services at `025Ah`, `05F1h`, `06EFh` and `2B96h`.
3. Executes the remaining conditional services.
4. Clears `C112h` at `022Fh`.

The main loop therefore proceeds once the frame ISR has serviced the handshake, then calls `0131h` and dispatches the active game mode. The scroll update itself is not performed in the ISR: it is reached through `026Ah` after the handshake.

**Consequence:** each invocation of the scroll dispatcher corresponds to one main-loop frame iteration. The software scroll accumulator is advanced after the ISR has written R9; the updated R9 value is consequently written by the next frame ISR. This is a one-frame pipeline offset, not a different scroll cadence.

## 2. Input state: C113h

The input service at `06EFh` (when the relevant `C110h` mode bit does not suppress it) performs the following operations:

- `HL = C113h`; the old input byte is copied to `C115h`.
- Reads I/O port `DCh`.
- Executes `OR C0h` followed by `CPL`, converting the active-low controller inputs in bits 0–5 into active-high state bits.
- Stores the current state through `(HL)`, i.e. `C113h`.
- Computes newly asserted input bits and stores them at `C114h`.

The service later has a separate toggle operation on bits `0Ch`; it does not affect bit 1.

The SMS controller mapping assigns bit 1 of port `DCh` to **Down**. Since the routine inverts the active-low port value, `C113h & 02h` is true while Down is held.

**Finding:** `C113h` is the current controller-state byte, not a generic scroll-mode flag. Confidence: high.

## 3. Scroll dispatcher and state machine

The path is:

```
main loop 00F8h
  -> 026Ah, if C110h bit 0 selects this game mode
       -> 214Fh, only while C15Ah != 0
            -> 215Ch
                 C15Dh == 0  -> 22B9h  (camera-follow scroll, +2)
                 C15Dh == 1  -> 2178h  (initialize/reload scroll window)
                 otherwise   -> 21AAh  (input-driven stream, +1)
```

The relevant dispatcher at `215Ch` is explicit:

```asm
215C  LD   A,(C15Dh)
215F  OR   A
2160  JP   Z,22B9h
2163  DEC  A
2164  JP   Z,2178h
2167  JP   21AAh
```

`C15Ah` is the gate that diverts the ordinary game-mode update into this scroll service. When it is zero, `026Ah` runs the normal gameplay update. It is set by several game routines (including `16ACh` and `1711h`) and by the transition test in `0131h`.

The initialization path at `2178h` configures the SMS VDP, loads the initial 13 map bands, then clears `C15Ah`, `C15Bh` and `C15Dh`. Level initialization at `2017h–2024h` sets `C15Ch=0Ch`, `C15Dh=1`, `C15Ah=1` and `C110h=1`, so the first dispatcher visit takes this initialization path.

## 4. Normal camera-follow path: 2 pixels per frame

When `C15Dh=0`, the dispatcher enters `22B9h`:

```asm
22B9  LD   A,(C446h)
22BC  CP   51h
22BE  JR   C,230Fh
22C0  CALL 2317h
22C3  LD   A,(C15Bh)
22C6  ADD  A,02h
22C8  LD   (C15Bh),A
22CB  CP   E0h
...
22D4  AND  0Fh
22D6  RET  NZ
22D7  CALL 23CFh
...
```

If `C446h < 51h`, the routine falls through to `230Fh`, which clears `C15Ah` and `C15Dh`, stopping this scroll episode. At or above the threshold, it calls `2317h`, advances `C15Bh` by two, wraps at `E0h` (224), and schedules a new 16-pixel map band whenever the low nibble becomes zero.

### What 2317h does

`2317h` initializes `IY=C400h`, `B=13h` and `DE=0040h`, then walks 19 object records at 64-byte intervals. For each record:
- skips it if byte `IY+1` is zero;
- skips it if byte `IY+0` equals 2;
- subtracts 2 from byte `IY+6`;
- if that subtraction borrows, calls `2348h`, which clears the rest of the object record;
- if the resulting `IY+6` is below `C8h`, clears byte `IY+31h`.

The coordinate helpers at `1B00h` and `1B07h` load 16-bit coordinate pairs from offsets `+5/+6` and `+7/+8`; the movement helper adds the velocity pair at `+15/+16` to the latter. Thus `IY+6` is the integer/high byte of the first coordinate pair, and decrementing it by 2 shifts the object's vertical position by two pixels while retaining the fractional byte at `IY+5`.

`C446h` is `C440h+6`, the integer/high byte of the Y coordinate in the second 64-byte actor record. The state-dispatch table at `1B5Ch` is indexed by `2*state`: `C400h` starts in state `01h` (handler `0CC0h`, which advances it to state `02h`); state `02h` is handled at `0D05h`, where controller-edge bits in `C114h` are processed. This makes `C400h` the strong player-controlled-actor candidate. `C440h` starts in state `11h` (handler `1491h`), then progresses through states `12h` (`14F0h`), `13h` (`162Bh`) and `14h` (`1734h`). The state-13 handler explicitly checks collision against `C400h`, proving that `C440h` is a distinct secondary actor/object, not the player record. The camera scroll logic nevertheless gates on `C446h`, so it tracks this secondary object's vertical position. Its exact gameplay identity (egg, hazard or another object) is not yet proven.

**Finding:** the normal camera-follow path advances the software scroll position by **2 pixels on every main-loop frame** while `C15Ah` is active and the secondary actor record's Y integer byte is at least `51h`. Confidence: high for cadence, arithmetic and the fact that the tracked record is `C440h`; low for the exact semantic identity of that secondary object.

## 5. Alternate input-driven path: 1 pixel per frame

When `C15Dh` is neither 0 nor 1, `21AAh` is selected. On its first entry (`C167h=0`), it:
- returns if `C113h=0`;
- stops if `C15Ch >= 37h` (55 bands);
- initializes the VDP write destination;
- records the current band index in `C168h`;
- preloads 13 compressed bands from `DA00h`;
- sets `C167h=1`.

On subsequent calls, `21AAh` jumps to `2237h`. That routine is gated specifically by Down:

```asm
2237  LD   A,(C113h)
223A  AND  02h
223C  RET  Z
223D  LD   A,(C15Bh)
2240  ADD  A,01h
2242  LD   (C15Bh),A
...
224E  AND  0Fh
2250  RET  NZ
2251  CALL 23CFh
...
```

It advances `C15Bh` by **1 pixel per main-loop frame while Down is held**, wraps at `E0h`, and schedules another 16-pixel band every 16 pixels. At the 55-band terminal condition, `2276h` sets `C15Dh=1`, restores `C15Ch` from `C168h`, and clears `C167h/`C168h; the next dispatch therefore returns to the `2178h` initialization path.

The condition that selects this alternate state is in `0131h`: when `C110h=1`, `C15Ah=0`, `C17Ch=0`, and the first four 4-byte records at `C186h`, `C18Ah`, `C18Eh` and `C192h` are empty, it sets `C15Ah=1` and `C15Dh=2`. The loop uses `B=04h`; it does not inspect a fifth record. Separate routines at `353Bh` and `3581h` traverse five records at a 4-byte stride, establishing a fifth slot at `C196h`.

The five-slot structure is a timed VRAM/tile-animation queue, not a general callback table. `353Bh` inserts an animation tag (`86h` initially), a timer byte and a 16-bit VDP destination address. `3581h` is called from the frame ISR at `0228h`; it services all five records, decrements the timer, advances the animation tag, selects a four-byte pattern row through the lookup table at `0A30h`, and calls `238Dh` to write those bytes to the VDP data port at the recorded destination. The reason `0131h` excludes the fifth, IRQ-serviced slot is unresolved. Consequently, the condition proves only that the first four animation records are empty; it does not prove the entire five-slot queue is empty. A level-completion/transition interpretation remains a hypothesis, not a confirmed semantic label.

**Finding:** the +1 path is a distinct, input-driven transition/scroll mode; it must not be conflated with normal camera-follow scrolling. Confidence: high for the branch and cadence, medium for the inferred transition semantics.

## 6. Implications for the MSX2 port

1. The original gameplay camera-follow cadence is now established as 2 px per frame at the software-state level. This matches the CPU-stream benchmark's 2 px/frame target, but that match is an independent result, not proof of end-to-end fidelity.
2. Preserve the separate +1 px/frame Down-controlled mode if the corresponding end-of-level/transition behavior is part of the port. It is not a fallback or a slower setting of the normal camera path.
3. Model `C15Ah` and `C15Dh` as explicit game-state gates rather than embedding their behavior in the renderer.
4. Keep the original one-frame relationship in mind: the main-loop update changes `C15Bh` after the ISR has written R9, so the displayed scroll register is updated on the following frame.
5. `C400h` is the strong player-controlled-actor candidate; `C440h` is a distinct secondary object whose state machine is `11h -> 12h -> 13h -> 14h`. The camera tracks `C440h`'s Y coordinate. Its exact game identity and the conditions governing the `16ACh/1711h` activation branches remain follow-up work. The `C186h` queue predicate discrepancy is described below.
6. This is static ROM control-flow evidence. It does not establish the exact visual timing of every transition, nor does it validate physical MSX2/V9938 timing.

## Next trace targets

- Identify the exact gameplay object represented by `C440h` (sprite/tile identity and behavior), and trace its creation and state-machine transitions. Keep `C400h` as the player candidate unless further evidence disproves it.
- Trace the state-13 branches leading to `16ACh` and `1711h`; distinguish the collision-triggered path (`C298h=1`) from the other transition path (`C298h=0`).
- Decode the five-slot IRQ-serviced VRAM-animation queue at `C186h`, its `0A30h` animation-pattern lookup table and pointer targets; explain why `0131h` tests only the first four entries while `353Bh/3581h` traverse five, then establish the semantic meaning of the `C15Dh=2` transition.
- Build a frame-level state trace in an SMS emulator if possible, to correlate the static control flow with actual gameplay and input.


## 7. Actor-dispatch correction and automated static regression — 2026-11-15

A first pass of the new ROM validator exposed an off-by-two-state interpretation in the manual reading of the dispatch table. The dispatch routine at `0B44h–0B54h` indexes the table at `1B5Ch` by `2 * (IY+1)`; therefore the table entry for state `11h` is at `1B7Eh`.

Correct mapping, independently checked against the ROM bytes:

| Actor record | State | Handler | Observed role |
|---|---:|---:|---|
| `C400h` | `01h` | `0CC0h` | Initializes actor into state `02h` |
| `C400h` | `02h` | `0D05h` | Active gameplay/input handler; reads `C114h` |
| `C440h` | `11h` | `1491h` | Initializes secondary actor into state `12h` |
| `C440h` | `12h` | `14F0h` | Movement/collision processing |
| `C440h` | `13h` | `162Bh` | Collision/environment handler; tests against `C400h` |
| `C440h` | `14h` | `1734h` | Further collision/movement handler |

The earlier claim that `C440h` was a likely player record is withdrawn. The stronger current interpretation is that `C400h` is the player-controlled actor and `C440h` is a distinct secondary object whose Y coordinate drives the camera threshold. Its exact identity is not yet proven.

The state-13 handler contains both scroll activation sites: `16ACh` sets `C15Ah=1/C298h=1`; the branch at `1711h` sets `C15Ah=1/C298h=0`. The branch at `16FFh` returns the secondary actor to state `12h` (not state `14h`).

A dependency-free static validator was added at `tools/validate_penguinland_sms.py`. It accepts the original ROM as an external path (the copyrighted ROM is not committed), verifies its size/SHA/header and checks 47 byte-level/control-flow invariants, including actor dispatch, the two scroll paths and the four-versus-five-slot animation queue.

Local validation on the supplied ROM:
- ROM size: 131,072 bytes
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`
- Static checks: **61 PASS / 0 FAIL**
- Mutation test: a deliberately corrupted scroll-path byte produced **FAIL** (59 PASS / 2 FAIL) and exit code 1, confirming detection of ROM identity and instruction-signature regressions.

Command:

```sh
python3 tools/validate_penguinland_sms.py "/path/to/Penguin Land (USA, Europe).sms" --json build/penguinland_sms_static_validation.json
```

The validator is local-only because the original copyrighted ROM is not stored in the repository. The existing GitHub Actions ROM Build -> openMSX Diagnostics chain remains the automated MSX2 runtime regression path.


## 2026-11-15 — latest checkpoint (supersedes earlier preliminary notes)

Static validator expanded to **61 PASS / 0 FAIL** on the original ROM; mutation at `2237h` gives **59 PASS / 2 FAIL**, exit code 1.

Corrected actor model: `C400h` is the player/input candidate (initial Y/X `50h/88h`, state 2 handler `0D05h`); `C440h` is a distinct secondary actor (initial Y/X `50h/B8h`, states 11h–14h) whose Y coordinate `C446h` drives the camera threshold. The most likely identity is the movable egg objective pushed by the Penguin; high-confidence hypothesis pending visual/runtime confirmation.

Queue/ISR: tile collision at `1550h` queues VRAM animation via `C2A2h/C2A3h`; main-loop service `3528h` inserts it. When `C15Ah` is active, ISR takes `0242h -> 2289h -> 022Eh`, skipping `3581h`; the five-slot animation queue freezes. Transition gate `0131h` checks only four entries. Fifth-slot-only behavior needs dynamic validation.

Diagnostics #135 (`43717347199`) passed on generic MSX2 and Sony HB-F1. CPU-stream 2/4 px/frame passed both with zero VBlank misses and pixel mismatches. Generic 55-band test compared 112,640 bytes with zero mismatches. Artifacts: generic `14163107687`, Sony `14163560103`.

Gearsystem is the selected SMS runtime instrument; symbol file `games/PenguinLand/research/penguinland_sms.sym`. The current container has no Gearsystem binary and no outbound DNS; no live SMS trace is claimed. Keep the ROM outside Git.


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


## Coordinate-axis correction and sprite descriptor evidence — 2026-11-15

A prior interpretation labelled actor offsets +6 and +8 as X/Y. This was reversed. The sprite renderer and its VDP transfer routine prove the axis mapping:

- Routine 0694h builds the one-byte-per-sprite buffer at C300h from IY+6 plus the descriptor's first offset byte.
- It builds two-byte-per-sprite entries at C360h using IY+8 plus the descriptor's third byte, followed by the pattern byte.
- Routine 05F3h transfers C300h to VDP control address 7F00h and C360h to 7F80h. In SMS Mode 4 these are the sprite Y-coordinate table (3F00h) and X/pattern table (3F80h) respectively.

Therefore IY+6 is Y and IY+8 is X. Initial actor origins are:

| Actor | Y (+6) | X (+8) |
|---|---:|---:|
| C400h — Penguin | 50h | 88h |
| C440h — probable egg | 50h | B8h |

They begin at the same Y, with C440h 48 pixels to the right of C400h. C446h is the egg's Y coordinate, so the camera follows its vertical progress. This is consistent with the game objective of pushing the egg through the level.

The sprite descriptor setup also differs: C400h points to descriptor base 1452h, whose first frame contains 8 sprites; C440h points to 1843h, whose first frame contains 4 sprites. This supports distinct sprite entities but is not by itself a visual identification of the egg. Confidence in C440h = egg objective is high, pending extraction/visual confirmation of the corresponding sprite patterns.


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
