# Penguin Land — Cameel anti-idle cycle: cross-run analysis

**Date:** 2026-11-18  
**ROM:** Penguin Land (USA, Europe), 128 KiB  
**SHA-256:** `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`

## 1. Scope

Reconcile the static timer/actor analysis with Gearsystem runs 10 and 14. The specific questions are:

- What exactly causes the anti-idle counter to reload?
- Does the Cameel event merely reset the timer, or does the dropped brick cause an egg-loss/game-state transition?
- Which code paths write and consume the egg-associated horizontal-velocity word `C44F:C450`?

The original ROM was recovered from the project Library and checked locally. Size is 131,072 bytes and SHA-256 matches the registered ROM identity.

## 2. Static timer gate

At `29E7h`, the routine:

1. Reads `C450` and `C44F`.
2. ORs the two bytes; if nonzero, jumps to the reload routine at `2A7Ah`.
3. Reads `C741`; if nonzero, also jumps to `2A7Ah`.
4. Otherwise decrements the little-endian 16-bit counter at `C181:C182`.
5. When the counter reaches zero, initializes the actor records at `C740` and `C780`.

`2A7Ah` reloads `C181:C182` with `0800h`.

Consequences:

- The gate tests the egg-associated **horizontal velocity**, not a general controller-input flag.
- A nonzero velocity reloads the full delay; it does not merely pause the countdown.
- The presence of the Cameel actor (`C741 != 0`, actor type `34h`) also keeps the counter reloaded.
- Vertical velocity is not tested by this gate.
- Player movement can affect the timer indirectly if an interaction transfers horizontal momentum to the egg.

## 3. `C44F:C450` access map

The original ROM contains exactly seven occurrences of the `C44F` immediate address and one of `C450` in the byte scan. The five **direct absolute writer instructions** are:

| ROM offset | Bytes | Instruction | Initial interpretation |
|---:|---|---|---|
| `1052h` | `ED 53 4F C4` | `LD (C44F),DE` | Signed horizontal impulse; surrounding code selects `FE40h` or `01C0h` from relative X position |
| `1102h` | `ED 53 4F C4` | `LD (C44F),DE` | Writes `FF00h` or `0100h`; also writes the opposite signed value to the interacting actor's `IY+0F/+10` velocity fields and changes its dispatch byte to `05h` |
| `1122h` | `22 4F C4` | `LD (C44F),HL` | Copies `C2AC` into the egg velocity after the `0B9Ah` condition and `C2AE` counter path |
| `166Bh` | `22 4F C4` | `LD (C44F),HL` | Writes `0180h` or `FE80h` based on relative X; changes the interacting actor's dispatch byte to `14h` |
| `18E2h` | `22 4F C4` | `LD (C44F),HL` | Copies `IY+0F/+10` horizontal velocity to the egg after the collision helper |

Direct readers:

| ROM offset | Instruction | Effect |
|---:|---|---|
| `15C9h` | `LD DE,(C44F)` | Adds the egg-associated horizontal velocity to Overbite's X coordinate at `C407` |
| `29EEh` | `LD A,(C44F)` | Part of the anti-idle gate |
| `29EAh` | `LD A,(C450)` | Part of the anti-idle gate |

The generic horizontal integrator at `1B07h` reads `IY+0F` and `IY+10`, then updates the actor position at `IY+07/IY+08`. Since the egg actor is based at `C440`, these are precisely `C44F:C450` when `IY=C440`.

The vertical integrator at `1AF3h` uses `IY+0D/IY+0E` and updates `IY+05/IY+06`.

The byte scan found no additional **direct absolute** `C44F` or `C450` address references beyond those listed above. This is not yet a complete writer inventory: a separate opcode scan found many indexed stores to `(IY+0F/+10)` and `(IX+0F/+10)`. Some are confirmed or strong candidates for indirect writes to the egg velocity when the index register points to `C440`:

- `1491h` (`actor_c440_state_11_init`) clears `IY+0F/+10`.
- `14F0h` (`actor_c440_state_12_update`) has paths at `15BDh/15C0h` and `1624h/1627h` that clear indexed horizontal velocity fields.
- `13FCh` explicitly loads `IY=C440h` and conditionally clears or copies `IY+0F/+10` (`1410h/1413h`, `1429h/142Ch`).
- `1FD1h` explicitly loads `IY=C440h` and calls `1B38h`, which zero-fills the actor record; this necessarily clears `C44F:C450`.
- `31F8h` explicitly loads `IY=C440h` and initializes `IY+0F` to `4Eh` at `321Bh`.
- `1734h` (`actor_c440_state_14_update`) has a path that clears `IY+0F/+10` at `17BBh/17BEh`.

Other indexed stores still require pointer-flow analysis to determine whether `IX/IY` is `C440` at the point of write. Therefore, the five direct absolute stores are complete as a direct-reference list, but the full set of indirect writers is **not yet closed**. A write watchpoint on `C44F` (and, if needed, `C450`) with CPU trace is the most discriminating next static/dynamic bridge. The semantic interpretation of direct writers 3–5 also remains partly provisional; their instruction-level effects are certain.

## 4. Brick-to-egg collision path

The dropped-brick handler starts at `2AB9h`:

- It operates on actor record `C780` (dispatch/type byte `C781=35h`).
- It tests collision against the player and then against the egg actor at `C440`.
- After the egg-collision test succeeds, it writes `80h` to `C110` at `2AFDh`.

This is a direct static link between the dropped-brick collision path and the game-state signal observed in the Gearsystem reports.

The Cameel actor is initialized at `C740` with dispatch/type byte `C741=34h` and handled by `2A81h`. The brick is initialized at `C780` with dispatch/type byte `C781=35h` and handled by `2AB9h`.

## 5. Dynamic evidence

### Run 10 — stationary egg, long idle

Artifact: `gearsystem-run10.zip`  
SHA-256: `3d7a7b10699dd7c27112098234c89b53ce1b12a7f31c7bab1b1d430d82bd3c`

| Time | `C110` | `C119` | `C181:C182` | `C741` | Observation |
|---:|---:|---:|---:|---:|---|
| Baseline | `01` | `03` | `07F1` | `00` | Normal gameplay |
| 60 s | `01` | `02` | `0532` | `00` | One egg-count decrement already occurred |
| 65 s | `01` | `02` | `0406` | `00` | Countdown continues |
| 70 s | `01` | `02` | `02DA` | `00` | Countdown continues |
| 75 s | `01` | `02` | `01AE` | `00` | Countdown continues |
| 80 s | `01` | `02` | `0082` | `00` | Countdown close to expiry |
| 85 s | `01` | `02` | `0800` | `34` | Cameel actor active |
| 90 s | `80` | `02` | `0800` | `34` | Brick/egg collision signal; Cameel actor still active |
| 120 s | `01` | `01` | `0273` | `00` | Gameplay resumed; second egg-count decrement recorded |

Screenshots show no Cameel at 60 seconds, Cameel overhead at 85/90 seconds, and normal gameplay again at 120 seconds.

### Run 14 — controlled egg push

Artifact: `gearsystem-run14.zip`  
SHA-256: `4e5812eb14e9d683116bceec175f9dde5fa1d23ea0c57ae89067cf48f0aa7a7d`

A 60-frame Right hold moved the egg from fixed-point X `C447:C448 = B800h` (184.0 px) to `CB00h` (203.0 px) and left `C44F:C450 = 00D0h` (+0.8125 px/frame) immediately after the intervention. No further input was sent. The egg then drifted to `D9D0h` (217.8125 px) by the +20 s sample and remained there through +40 s; its horizontal velocity was zero at +20 s.

| Time after intervention | `C110` | `C119` | `C181:C182` | `C741` | Observation |
|---:|---:|---:|---:|---:|---|
| 20 s | `01` | `03` | `0374` | `00` | Countdown running |
| 25 s | `01` | `03` | `0248` | `00` | Exactly 300 decrements since prior sample |
| 30 s | `01` | `03` | `011C` | `00` | Exactly 300 decrements since prior sample |
| 35 s | `01` | `03` | `0800` | `34` | Cameel and brick actors active |
| 40 s | `80` | `03` | `0800` | `34` | Brick/egg collision signal |
| 45 s | `02` | `02` | `0000` | `00` | Egg count changed; death/transition screen captured |
| 50 s | `01` | `02` | `0788` | `00` | Gameplay resumed |
| 55 s | `01` | `02` | `065C` | `00` | Countdown running |
| 60 s | `01` | `02` | `0530` | `00` | Countdown running |

The timer difference at +20 seconds is consistent with the counter being held at `0800h` for 36 frames after the intervention, then decrementing for the remaining 1,164 frames: `0800h - 0374h = 1,164`, versus 1,200 elapsed frames. This matches the observed additional 14.8125-pixel egg drift from X=203.0 to X=217.8125 before its velocity reaches zero. The exact settling frame is inferred from the counter, not directly sampled.

## 6. Timing inference and confidence

For run 10:

- Initial counter `07F1h` corresponds to 2,033 decrements, or approximately 33.88 seconds at one decrement per frame.
- At 60 seconds, `0532h` remains. If the timer was reloaded to `0800h` after the first egg-loss/respawn sequence, the last reload occurred approximately 48.03 seconds after the baseline.
- At 60 seconds, `0532h` implies the next expiry at approximately 82.17 seconds.
- At 120 seconds, `0273h` implies a last reload approximately 96.32 seconds after baseline.

The second cycle is directly corroborated by Cameel actor type `34h` at 85/90 seconds and `C110=80h` at 90 seconds. The first cycle is inferred from the counter and the `C119` change already present at 60 seconds.

**Conclusion:** the most likely sequence is a first Cameel attack and egg loss between approximately 33.88 and 48.03 seconds, followed by another attack beginning around 82.17 seconds and a second egg loss/respawn sequence ending around 96.32 seconds. The apparent spawn-to-spawn interval is approximately 48.28 seconds.

Confidence:

- High: static timer gate, five direct writers, direct readers, actor initialization and brick-to-egg collision write.
- High: run 14 dynamically correlates Cameel/brick activity, `C110=80h`, egg-count change and the death/transition screen.
- Medium-high: run 10 contains an earlier unobserved Cameel/egg-loss cycle before the 60-second sample.
- Unresolved: exact first-cycle spawn, brick impact and respawn frames; the dense run 15 probe is designed to capture them.

## 7. Next experiment

Gearsystem run 15 (`penguinland-cameel-first-cycle-probe-v1`) samples the globals block `C100h-C1FFh` and actor pool `C400h-C9FFh` every 60 frames from 30 to 55 seconds, with screenshots every two seconds and no input after Round 01 starts.

The key discriminators are:

1. `C741=34h` and `C781=35h` appearing after the counter reaches zero.
2. `C110` transitioning to `80h` on brick/egg collision.
3. `C119` changing after the loss sequence.
4. The time at which the counter is reinitialized and normal gameplay resumes.

No further experiment should be run until run 15 is inspected.

## 8. Run 15 — first cycle captured directly

Scenario: `penguinland-cameel-first-cycle-probe-v1`  
Artifact: `penguinland-gameplay-probe-15.zip` (artifact ID `14476771681`)  
Artifact SHA-256: `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`  
Execution: completed successfully; 100 scenario steps, 77 tool calls, 3,965 emulated frames, 14 screenshots. ROM SHA-256 was verified by the runner.

The dense one-second samples resolve the first cycle:

| Time | Counter | `C741` | `C781` | `C110` | `C119` | Interpretation |
|---:|---:|---:|---:|---:|---:|---|
| 30 s | `00E9` | `00` | `00` | `01` | 3 | Normal idle countdown |
| 31 s | `00AD` | `00` | `00` | `01` | 3 | Countdown |
| 32 s | `0071` | `00` | `00` | `01` | 3 | Countdown |
| 33 s | `0035` | `00` | `00` | `01` | 3 | 53 ticks remain |
| 34 s | `0800` | `34` | `35` | `01` | 3 | Cameel and brick spawned; timer held at reload value |
| 38 s | `0800` | `34` | `35` | `01` | 3 | Attack still active |
| 39 s | `0800` | `34` | `35` | `80` | 3 | Brick/egg collision signal asserted |
| 42 s | `0800` | `34` | `35` | `80` | 3 | Collision/death sequence continues |
| 43 s | `0000` | `00` | `00` | `02` | 2 | Actors cleared; egg count decremented; transition begins |
| 44–47 s | `0000` | `00` | `00` | `02` | 2 | Score/transition interval |
| 48 s | `0800` | `00` | `00` | `01` | 2 | Gameplay state reinitialized; timer reloads |
| 49 s | `07C6` | `00` | `00` | `01` | 2 | Egg actor record recreated |
| 50 s | `078A` | `00` | `00` | `01` | 2 | Normal gameplay resumed |

At every checkpoint through the active attack, the egg's horizontal velocity `C44F:C450` remained zero and its fixed-point X coordinate remained `B800h` (184.0 px). Thus the reload at 34 seconds is explained by `C741=34h`, not egg motion. At 39 seconds `C110=80h` appears while both actors remain active. At 43 seconds both actor records are cleared and `C119` changes from 3 to 2. The screenshot at 44 seconds displays `EGG 02`; gameplay resumes around 48–50 seconds.

The exact first-cycle sequence is now directly supported:

1. Counter expires between the 33 s and 34 s samples (initial value `07F1h`, nominal expiry about 33.88 s).
2. Cameel `34h` and brick `35h` are initialized by 34 s.
3. Brick/egg collision occurs between the 38 s and 39 s samples (`C110=80h`).
4. Egg-loss transition is visible by 43 s (`C119: 3 -> 2`, `C110=02h`).
5. The gameplay state and timer are reinitialized at 48 s; the egg actor is recreated by 49 s.

This confirms that the approximately 48-second reload inferred from run 10 is the **respawn/restart point after an egg loss**, not simply the end of Cameel's animation.

## 9. Consolidated timing model

Run 15 measures the first spawn at approximately 33.88 s and the restart at approximately 48 s. Run 10's later counter samples predict the next spawn at approximately 82.17 s. The difference is about 48.28 s, consistent with the first cycle:

- approximately 14.15 s from spawn through collision, egg-loss transition and restart;
- approximately 34.13 s of fresh idle countdown after restart.

Run 10 independently corroborates the second attack: `C741=34h` at 85/90 s, `C110=80h` at 90 s, then `C119=1` and normal gameplay by 120 s. The second restart is inferred around 96.32 s from the counter value at 120 s.

The timer's operational model is therefore:

```text
if egg_horizontal_velocity != 0:
    reload 0x0800
elif Cameel_actor_type != 0:
    reload 0x0800
else:
    decrement counter

if counter == 0:
    spawn Cameel + dropped brick

if dropped_brick_collides_with_egg:
    C110 = 0x80
    run egg-loss / restart sequence
```

The pseudocode is a behavioral summary, not a source-level reconstruction of the complete game-state transition routine.

## 10. Remaining work: indexed writer closure

The direct absolute reference map is complete, but the complete set of writers is not. A ROM scan found numerous indexed stores to `(IY+0F/+10)` and `(IX+0F/+10)`. Some are confirmed paths into the egg record (`C440`), including the state 11 initializer, state 12 update, state 13 collision, state 14 update, the actor-record zero-fill at `1FD1h -> 1B38h`, and the initializer at `31F8h -> 321Bh`. Other indexed stores need pointer-flow resolution.

The next discriminating experiment should install a write watchpoint on `C44F` (and optionally `C450`) with CPU instruction trace enabled. Exercise the egg's startup, left/right push, collision and restart paths, and collect the PC/instruction at each write. This will distinguish genuine `C440` writes from generic actor writes where `IX/IY` points elsewhere.

The first-cycle baseline probe is complete; do not repeat it. The next objective is the indexed writer/watchpoint map.

### Timing refinement: two-frame post-respawn gate

Run 15 has `C181:C182=0800h` at 48 s and `07C6h` at 49 s. The difference is 58 decrements over 60 elapsed frames, so two frames were not counted. The ROM initializer at `31F8h` loads `IY=C440h` and writes `4Eh` to `IY+0F` at `321Bh`, i.e. it initializes a nonzero low-byte horizontal velocity on the egg record. Since the anti-idle gate tests `C44F:C450`, this initial velocity is a plausible explanation for the two-frame hold. The value is zero by the 49 s sample.

If the two frames are indeed gated by this initial velocity, the next expiry is predicted at:

`48.0 s + 2/60 s + 2048/60 s = 82.1667 s`

That matches the second spawn time inferred independently from run 10 (`82.17 s`). This is a strong, internally consistent hypothesis, but the exact two frames have not yet been sampled; the C44F write-watchpoint run should confirm whether the `321Bh` initialization is followed by a zeroing write.

## 11. Run 16 — C44F write-watchpoint results

Scenario: `penguinland-c44f-write-watchpoint-v1`  
Workflow run: `44409786751`, run number 16  
Artifact: `14477630644`  
Artifact SHA-256: `f41019d818d0895f2f34a62aa1d914423dfe4374594b122271e0ac8f16875d2c`  
Execution: completed successfully; 16 scenario steps, 77 tool calls, 635 emulated frames.

The write-only watchpoint on `C44F` works and exposes the active index registers and the instruction trace. It caught three distinct code locations:

| Hit | PC of writing instruction | Instruction | Registers at hit | Interpretation |
|---:|---:|---|---|---|
| 1 | `1B3Fh` | `LD (HL),A` | `IY=C440h`, `HL=C44Fh`, `A=00h` | Bulk zero-fill of the egg actor record through `1B38h` |
| 2 | `14C6h` | `LD (IY+0F),A` | `IY=C440h`, `A=00h` | State-11 initializer clears horizontal velocity |
| 3–7 | `183Fh` | `LD (IY+0F),L` | `IY=C440h`, `IX=C400h`, `DE=0000h`, `HL=0000h` | Per-frame indexed velocity update writes the unchanged zero value back |

The trace around `183Fh` is:

```text
1835  LD H,(IY+10)
1838  LD L,(IY+0F)
183B  ADD HL,DE
183C  LD (IY+10),H
183F  LD (IY+0F),L
```

In the captured frames `DE=0`, so this routine performs a no-op read/add/write of the current velocity. The memory watchpoint fires even though the value remains zero. This explains why all Right/Left interaction attempts in run 16 stopped at `183Fh` before the intended collision/impulse path could execute. Those input attempts are therefore **inconclusive** and must not be interpreted as proof that Right/Left cannot move the egg.

Confirmed indirect writers so far:

- `1B3Fh`: writes `C44F` via `HL=C44F` while `IY=C440` (actor-record clear).
- `14C6h`: writes `C44F` via `IY+0F` while `IY=C440` (state-11 initialization).
- `183Fh`: writes `C44F` via `IY+0F` while `IY=C440` (per-frame velocity update; no-op in this capture).

### Next experiment: execution breakpoints, not memory watchpoints

The memory watchpoint is too broad because `183Fh` writes every frame. Replace it with execution breakpoints at the five direct absolute writer PCs:

- `1052h`
- `1102h`
- `1122h`
- `166Bh`
- `18E2h`

Gearsystem supports multiple execution breakpoints and `list_breakpoints`; use those to verify installation. Execute breakpoints stop at the writer instruction itself and avoid the per-frame `183Fh` write noise. Reproduce the run-14 controlled Right push and test Left as a separate interaction. Capture PC, registers, trace and the `C440` actor record at each hit. Do not repeat the run-16 C44F memory-watchpoint sequence.

## 12. Run 18 — direct execute-breakpoint tests

Scenario: `penguinland-c44f-execute-breakpoints-v1`, version 2  
Workflow run: `44412268557`, run number 18  
Artifact: `14478770276`  
Artifact SHA-256: `70c0f85afe337f7677e3800dead42cdd1024e282276cce91db9ae200d3d1f251`  
Execution: completed successfully; 35 scenario steps, 77 tool calls, 2465 emulated frames.

The scenario saved the 30-second Round 01 baseline and restored it before each candidate. All five execution breakpoints were installed and verified with `list_breakpoints`, then removed after their respective test. None was reached:

| Candidate PC | Test | Reached |
|---|---|---|
| `1052h` | Right input | No |
| `1102h` | Left input | No |
| `1122h` | No input / Cameel cycle | No |
| `166Bh` | No input / Cameel cycle | No |
| `18E2h` | Right input | No |

Despite no candidate breakpoint hit, the actor records prove that Right input moved both sampled actors from X=`B800h` (184.0 px) to X=`D880h` (216.5 px). The Left test from the same baseline left them at X=`B800h`. At the end of each 4-second input test the horizontal velocity had returned to zero. The two no-input tests (12-second windows from the 30-second baseline) showed the Cameel and brick records active, but none of the five candidate PCs executed.

Interpretation: the five direct absolute stores are not the path used by these controlled movement/idle scenarios. Since run 16 proved that `183Fh` writes the egg record's low velocity byte every frame, the actual movement is likely driven through an indexed velocity update or another indirect store. The run-18 trace snapshots were taken only at the end of multi-second windows; the 1M-entry trace ring had advanced well beyond the initial push, so the exact nonzero acceleration input was not retained in the last-500-entry slices.

The run-18 Right input was wall-clock timed (1 second), not a deterministic 60-frame macro. Its result establishes movement but is not a frame-accurate reproduction of run 14.

### Next experiment — frame-sampled trace during the 60-frame push

Scenario `.github/poc/penguinland-c44f-right-push-trace-sampling-v1.json` (run 19) repeats the run-14 controlled Right push using an explicit 60 emulated frames. It samples the C400/C440 actor records and the last 1000 CPU instructions every 10 frames, then releases Right and advances the 36-frame coast. Inspect the `183Bh ADD HL,DE` / `183Fh LD (IY+0F),L` sequence and the value of DE while `IY=C440h`. This should identify whether the generic indexed update applies the push acceleration and capture the caller that supplies it.

## 13. Run 19 — exact 60-frame Right push with trace sampling

Scenario: `penguinland-c44f-right-push-trace-sampling-v1`  
Workflow run: `44413018815`, run number 19  
Artifact: `14478396210`  
Artifact SHA-256: `e67f9a4979148a12518fee9c9d6e25d2356f2bb0db82f2911fb3f9ee2ddbe002`  
Execution: completed successfully; 25 scenario steps, 77 tool calls, 2561 emulated frames.

The exact 60-frame Right hold reproduced the run-14 motion profile:

| Right-held frames | X fixed-point | X (px) | C44F:C450 | Velocity (px/frame) |
|---:|---:|---:|---:|---:|
| 10 | `B800h` | 184.0 | `0000h` | 0 |
| 20 | `B800h` | 184.0 | `0000h` | 0 |
| 30 | `B800h` | 184.0 | `0000h` | 0 |
| 40 | `B800h` | 184.0 | `0000h` | 0 |
| 50 | `C100h` | 193.0 | `0110h` | +1.0625 |
| 60 | `CB00h` | 203.0 | `00D0h` | +0.8125 |
| 36-frame coast | `D9E0h` | 217.875 | `FFF0h` | -0.0625 |

The egg does not begin moving until between frames 40 and 50. This reproduces the run-14 result closely: X=203 px after the 60-frame input and approximately 217.8 px after the coast. The small final difference (0.0625 px / one 8.8 LSB) is within one fixed-point step and should not be treated as a behavioral discrepancy.

The trace samples at each 10-frame boundary returned the last 1000 instructions, but these entries contained only the VBlank/interrupt polling loop at `00D4h–00D9h`. The trace log records about 66,000 instructions per 10-frame segment; the game update and velocity integration occur earlier in that interval. Thus the actor data is valid, but the selected trace window was too short and too late to expose the update routine.

### Next experiment — retrieve the trace window preceding each sample

Run 20 should repeat the same deterministic input, but at frames 50 and 60 retrieve 1000-instruction trace chunks covering the preceding 10,000 instructions (`start=-10000` through `-1000`). The 1M-entry trace ring has not overrun at those points. Search the chunks for `183Bh ADD HL,DE` and `183Fh LD (IY+0F),L`, with `IY=C440h`, and record DE. This should expose the nonzero acceleration input and its caller without another memory watchpoint.

## 14. Run 21 — indexed writer and consumer chain identified

Scenario: `penguinland-c44f-right-push-trace-sampling-v1`, version 2  
Workflow run: `44413681880`, run number 21  
Artifact: `14479186204`  
Artifact SHA-256: `b6126387a7077c06d55f6e4aa9f341484327a8f0b364fb8040dff07766da31b1`  
Execution: completed successfully; 40 scenario steps, 77 tool calls, 2561 emulated frames. The 21 trace chunks (1000 instructions each) covered the preceding 7000 instructions at frames 50, 60 and after the 36-frame coast.

### Confirmed player-to-egg writer

The trace at frames 50 and 60 shows the collision/transfer routine at `1400h` executing with `IY=C440h`. It calls `07E5h`, tests the result with `AND E0h`, and takes the velocity-copy branch (`141Eh–142Ch`). That branch reads the player's horizontal velocity from `C410:C40F` and writes it into the egg record:

- `1429h: LD (IY+10h),H` — high byte to `C450h`.
- `142Ch: LD (IY+0Fh),L` — low byte to `C44Fh`.

The trace records `HL=0100h`, `IY=C440h` at both stores. Thus, while the collision/transfer condition permits movement, the egg's horizontal velocity is refreshed from the player's velocity. This is a continuous transfer during contact, not a one-shot impulse. The alternate branch (`140Fh–1419h`) clears both the egg velocity and player velocity; its precise collision-bit semantics remain to be documented.

This explains why the five direct absolute-store breakpoints in run 18 were irrelevant to the controlled push. The active path uses indexed stores.

### Confirmed velocity consumers and modifiers

1. **Position integration, `0A6Eh–0A81h`:** reads `C44F:C450`, adds the signed 8.8 velocity to the egg X coordinate at `C447:C448`, then writes the new position.
2. **Magnitude friction, `1802h–181Bh`:** if velocity is positive, adds `FFF0h` (−1/16); if negative, adds `0010h` (+1/16); zero remains zero. There is no clamp at zero, so a small residual can cross to `−1/16`, matching run 19's final `FFF0h` velocity.
3. **Phase correction, `181Ch–1842h`:** selects a signed delta from the table at `1852h`: `0000h`, `FFE0h` (−1/8), or `0020h` (+1/8). The selection is based on `((C28D+2) & 0Fh)`: values below 4 select zero, 4–9 select −1/8, and 10–15 select +1/8. The update is written back through `IY+10h/IY+0Fh` at `183Ch/183Fh`.
4. **Movement/animation phase, `17E1h–17F8h`:** adds the egg velocity to the 16-bit accumulator `C28C:C28D`; its high byte drives the egg animation field at `IY+20h` and is also used by the phase-correction table. This is a movement-phase accumulator, not the Cameel idle timer.

The run-19 values are now explained by the combined transfer, friction and phase-correction path. The player velocity is copied as `0100h`; friction changes it to `00F0h`; the phase table then produces `0110h` or `00D0h` depending on the current phase.

### Other observed and unconfirmed writers

Runtime-confirmed writers to the egg velocity field are now:

- `1B3Fh` — actor-record bulk clear during initialization.
- `14C6h` — state-11 initialization clears the low byte.
- `1429h/142Ch` — collision-conditioned player-to-egg velocity transfer.
- `1815h/1818h` — magnitude-friction update.
- `183Ch/183Fh` — phase-correction update.

Static scanning finds additional indexed stores to `IY+0Fh/IY+10h` in other routines. They are not yet classified by runtime state and should not be presented as active push-path writers without further evidence.

### Startup velocity and timer-gate hypothesis

The initialization code around `31D0h–321Fh` sets `IY=C400h` and writes `4Eh` to the player's `+0Fh`, then sets `IY=C440h` and writes `4Eh` to the egg's `+0Fh`. Assuming the high byte was cleared by the preceding record initialization, this is an initial horizontal velocity of `004Eh` (0.3046875 px/frame). This is a concrete source for the nonzero startup velocity noted in run 15. Its exact contribution to the two gated timer frames is not yet proven; the friction and phase-correction routines must be considered together.

### DevLab frame-bound correction

The repository's `devlab/validate-local.sh` requires every active scenario `wait_frames` request to be at most 900 frames (stricter than the MCP schema ceiling of 1000). The two scenarios introduced during this investigation were updated to version 3 and split the 1800-frame baseline into `900 + 900`. The modified files pass the 900-frame check; `.gitignore` also contains the required `/.tools/`, `/build/`, and `/environment/cache/` entries. The full `validate-local.sh` could not be run in this container because the private repository checkout and its local DevLab worktree are not mounted; no replacement toolchain was installed. Run 22 validates the corrected scenario through the existing Gearsystem MCP runtime.

### Next objective

The principal player-push writer and its velocity consumers are mapped. Next, resolve the two-frame startup timer gate by measuring `C181:C182` and `C44F:C450` at frame-level immediately after the active-gameplay start, and inspect the exact initialization/zeroing sequence. Separately, decode the `07E5h` collision-query return bits to explain the `AND E0h` branch. Do not repeat the five direct absolute writer breakpoint tests or the C44F memory watchpoint.