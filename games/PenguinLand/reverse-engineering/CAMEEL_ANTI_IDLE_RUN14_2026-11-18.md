# Cameel anti-idle investigation — Gearsystem run #14 (2026-11-18)

## Provenance

- Workflow run: [#14](https://github.com/erebos007/sms2msx-/actions/runs/44311786150)
- Run ID: `44311786150`; job ID: `134827502225` (completed successfully).
- Source commit: `7b5610a41da56e7d645f7a9ab3a390e6be89601f`.
- Scenario: `.github/poc/penguinland-cameel-single-egg-push-probe-v1.json`, scenario ID `penguinland-cameel-single-egg-push-probe-v3`, version 3.
- Artifact: `penguinland-gameplay-probe-14`, artifact ID `14430778419`, SHA-256 `4e5812eb14e9d683116bceec175f9dde5fa1d23ea0c57ae89067cf48f0aa7a7d` (retention expiry reported as 2026-12-18).
- ROM: USA/Europe Penguin Land, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, verified by staging step.
- Gearsystem: 3.9.25. Report status `execution_completed`; `gameplay_validation=not_evaluated`; `assertions=[]`. This is exploratory evidence, not an assertion-backed gameplay test.

## Protocol actually executed

The deterministic Round 01 startup is followed by 1,800 frames (nominal 30 s at 60 Hz) with no input. Overbite and the egg are sampled. Right is then held for 60 frames (nominal 1 s) and released. The complete actor pool is sampled immediately, then at +20, +25, +30, +35, +40, +45, +50, +55 and +60 seconds after release. Screenshots are captured at the same checkpoints. All individual `debug_step_frame` requests are at most 900 frames.

The runner reports 6,125 emulated frames stepped. The scenario's nominal elapsed times use 60 frames/s; treat seconds as nominal Gearsystem-frame conversions, not a measured wall-clock rate.

## Direct observations

### Egg movement — intervention is valid

Actor record `C440h` (slot 01h) is the egg candidate. Its X coordinate is represented by the fractional/integer bytes at record offsets +7/+8 in the current actor-layout interpretation; the raw bytes are preserved below.

| Checkpoint | C440 raw bytes +5..+8 | Interpreted X | Interpreted Y |
|---|---|---:|---:|
| Initial active gameplay | `00 50 00 B8` | 184.0 | 80.0 |
| Before intervention (~30 s) | `00 50 00 B8` | 184.0 | 80.0 |
| Immediately after Right 60f | `00 50 00 CB` | 203.0 | 80.0 |
| +20 s after release | `00 50 D0 D9` | 217.8125 | 80.0 |
| +25 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +30 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +35 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +40 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +45 s | record inactive / cleared | — | — |

The immediate X change 184 → 203 validates physical egg movement. The egg continues to roll to X≈217.8125 by the +20 s sample, then remains unchanged through +40 s. Because there are no intermediate egg snapshots between release and +20 s, the exact last-motion frame is unknown; do not claim that the egg stopped immediately after the 60-frame input.

Overbite (`C400h`) moved from X=136 to X=188 during the same intervention. This is a confound: player movement and egg movement were changed together.

### Cameel / associated actor activity

The candidate records `C740h` (slot 0Dh) and `C780h` (slot 0Eh) are inactive at +30 s after release. Both are populated at +35 s and remain populated at +40 s. They are inactive again at +45 s, when the round has restarted and the screenshot displays `EGG 02`.

At +35 s, the two records begin with:

- `C740h`: `0D 34 01 97 2C 00 10 00 EE 04 0C 01 04 00 00 60 FF ...`
- `C780h`: `0E 35 01 9F 2C 00 18 00 EE 00 00 00 00 40 00 60 FF ...`

The screenshot at +35 s shows the flying sprite at the right edge of the upper playfield; at +40 s the flying sprite has traversed toward the left. The matching record pair is also populated in the stationary baseline at 85/90 s. The dispatch table and actor handlers below establish C740h as Cameel and C780h as the dropped-brick actor.

At +45 s the round has restarted and the visible egg count is 02. This is temporally consistent with the known Cameel egg-destruction mechanic and the user-provided Chimera observation; this probe alone does not isolate the exact impact frame or prove the precise causal collision.

## Comparison with stationary-egg baseline

The stationary probe #10 (`44298059623`, artifact `14425122208`) sampled the same deterministic Round 01 with no input:

- C740h/C780h inactive at 80 s.
- Both populated and the flying sprite visible at 85 s and 90 s.
- Both inactive at 120 s.

Run #14:

- Egg moved during the Right intervention after 30 s of stationary play.
- C740h/C780h inactive at +30 s after release, populated by +35 s.
- Since the 60-frame intervention itself takes nominally 1 s, this brackets the first sampled activity at approximately (61 s, 66 s] after active gameplay began, compared with (80 s, 85 s] in the stationary baseline.

The RAM-only comparison initially appeared inconsistent with a simple absolute-age timer. The static ROM analysis below resolves this: the relevant timer is explicitly reloaded by an egg horizontal velocity/push word, not measured from round start. Overbite also moved during the intervention, but the code gate is attached to the C440 egg actor's C44F:C450 field.


## Static ROM disassembly — anti-idle mechanism identified

The user-provided USA/Europe ROM has SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, matching the exact ROM staged by run #14. The byte-level verifier `tools/analyze_cameel_timer_static.py` passes ten exact code-range checks; its output is `games/PenguinLand/reverse-engineering/cameel_timer_static_validation_2026-11-18.json`.

The main gameplay loop at `026Ah` (`game_mode_dispatch`) calls `0B1Ch` (`actor_round_robin_dispatch`) and then calls `29E7h` at `0274h` on every loop iteration.\n\nThe routine begins at `29E7h` (bank 00):

```asm
29E7  LD HL,($C181)       ; 16-bit little-endian anti-idle counter
29EA  LD A,($C450)
29ED  LD C,A
29EE  LD A,($C44F)
29F1  OR C
29F2  JP NZ,$2A7A         ; nonzero C44F:C450 => reload counter
29F5  LD A,($C741)
29F8  OR A
29F9  JP NZ,$2A7A         ; Cameel actor already active => reload
29FC  DEC HL
29FD  LD ($C181),HL
2A00  LD A,H
2A01  OR L
2A02  RET NZ
2A03  LD IY,$C740         ; initialize actor type 34h
...
2A39  LD IY,$C780         ; initialize actor type 35h
...
2A7A  LD HL,$0800
2A7D  LD ($C181),HL
2A80  RET
```

Static semantics:

- Counter: `C181:C182`, 16-bit little-endian.
- Reload value: `0800h` = 2,048 frames (34.13 s at 60 Hz; 40.96 s at 50 Hz).
- Decrement: one per routine invocation while `C44F:C450 == 0` and `C741 == 0`.
- Reload: whenever the egg horizontal velocity/push word `C44F:C450` (actor offsets +0Fh/+10h) is nonzero, or the C740 actor state byte `C741` is nonzero. Generic X movement at 1B07h consumes +0Fh/+10h; separate vertical velocity +0Dh/+0Eh is consumed by 1AF3h and is not tested by this timer.
- Expiry: initialize C740h/C780h with actor type bytes 34h/35h.


### Actor dispatch and brick-drop path

The dispatch table is at `1B5Ch`; `actor_state_dispatch` (`0B44h`) indexes it by the actor type byte and jumps through the resulting 16-bit handler pointer. The table entries at `1BC4h` are `81 2A B9 2A`, proving:

- C740 type `34h` → handler `2A81h` (Cameel update).
- C780 type `35h` → handler `2AB9h` (dropped-brick update).

The handler logic establishes their roles:

- `2A81h` moves/animates C740 using `1B1Bh` and `1B07h`. It performs a collision/position test via `0C88h`; on the qualifying result it sets `C770h` (C740+30h) and `C7B0h` (C780+30h) to 1. Thus Cameel activates the associated object's drop state.
- `2AB9h` updates C780. While `C7B0h` is zero it follows the horizontal movement path; once C7B0h is set it calls `1AF3h` for vertical movement, compares its Y against egg actor `C440h`, then dispatches collision handling against C440h. The terminal collision path writes `80h` to `C110h`, consistent with the egg-hit / round-loss transition seen in run #14.

The static verifier checks the actor dispatch table and both actor-handler byte ranges in addition to the timer and actor initialization code. This establishes C740 as Cameel and C780 as the dropped-brick actor, not merely anonymous transient actors.


C44F:C450 is the egg actor's horizontal velocity/push word at offsets +0Fh/+10h. Generic X movement at 1B07h reads these fields and adds them to X at +07h/+08h. The separate vertical velocity at +0Dh/+0Eh is consumed by 1AF3h to update Y at +05h/+06h. The timer checks horizontal velocity only; vertical-only motion is not part of this gate. Direct references: 1052h/1102h/1122h/166Bh/18E2h write C44F:C450; 15C9h reads it and adds it to Overbite X. X integrator 1B07h consumes +0Fh/+10h; Y integrator 1AF3h consumes +0Dh/+0Eh.

### Dynamic correlation from existing artifacts

The Gearsystem reports show C181:C182 decreasing by exactly 300 over each 300-frame interval in the observed windows, consistent with one decrement per emulated frame:

| Run/checkpoint | C181:C182 | Interpretation |
|---|---:|---|
| Stationary #10, 60 s | `0532h` | 1,330 frames remain |
| Stationary #10, 65 s | `0406h` | 1,030 remain |
| Stationary #10, 70 s | `02DAh` | 730 remain |
| Stationary #10, 75 s | `01AEh` | 430 remain |
| Stationary #10, 80 s | `0082h` | 130 remain |
| Stationary #10, 85 s | `0800h`, C740 active | counter expired; actor active and counter reloaded |
| Push #14, +20 s | `0374h` | 884 remain |
| Push #14, +25 s | `0248h` | 584 remain |
| Push #14, +30 s | `011Ch` | 284 remain |
| Push #14, +35 s | `0800h`, C740 active | counter expired; actor active and counter reloaded |

In run #14, `0800h - 0374h = 1164` frames had elapsed since the last reload by the +20 s checkpoint. That checkpoint is 1,200 frames after release, so the motion gate cleared about 36 frames (0.6 s) after release, assuming one decrement per frame and reload while C44F:C450 is nonzero. At +30 s, 284 counts remained, predicting expiry about 4.73 s later; the actor pair is active by +35 s.

For stationary run #10, the initial active-gameplay sample has C181:C182=07F1h and C741=0; absent any intervening reload gate, that would expire after 2,033 frames (~33.9 s at 60 Hz). The +60 s counter value implies 718 frames (11.97 s) since the last reload; the +80 s value implies 1,918 frames (31.97 s) since that same reload. The inferred last reload is around 48.03 s. The counter then reaches zero about 130 frames (2.17 s) after the +80 s sample, consistent with C740/C780 active at +85 s.

The interval from the initial sample to +60 s is not instrumented densely enough to explain the intervening reload around 48.03 s. Two code-consistent explanations remain: (a) C44F:C450 became nonzero and reloaded the timer, or (b) an earlier Cameel actor spawned after the initial ~33.9 s countdown and kept C741 nonzero until around 48 s. The baseline probe has no actor snapshots between 0 and 60 s, so it may have missed an earlier Cameel flight. Do not claim that +85 s is necessarily the first Cameel spawn in that run; it is only the first sampled activation.

This static and dynamic evidence confirms a resettable horizontal-inactivity delay. The earlier apparent discrepancy between a 61–66 s movement-run event and an 80–85 s stationary-run event is explained by the timer being reloaded by the egg horizontal velocity/push field, rather than running as a fixed timer from round start.


## Interpretation / confidence

- **High confidence:** the intervention physically moved the egg; C440h changed from X=184 to X=203 and then rolled to ≈217.8125.
- **High confidence:** the C740h/C780h actor pair transitions from inactive to populated between the +30 s and +35 s samples; the screenshots show a flying object in the corresponding interval.
- **Very high confidence:** C740 is Cameel (type 34h → handler 2A81h). **Very high confidence:** C780 is the dropped-brick actor (type 35h → handler 2AB9h; its handler uses C7B0h to begin vertical motion and checks collision against C440h).
- **High confidence:** the movement-run event is sampled substantially earlier in active-round time than the stationary-run event.
- **Very high confidence:** the underlying trigger semantics are a resettable horizontal-inactivity counter gated by C44F:C450 and C741, directly visible in ROM and correlated with RAM snapshots. The caller at 0274h and the 300-count/300-frame deltas establish one decrement per gameplay frame in the sampled windows.

## Next work — no new Actions run until local analysis is exhausted

1. Inspect the complete local repository and all already-downloaded reports before another Gearsystem run. The user supplied `sms2msx--main.zip`; use this local snapshot as the working tree and verify it matches run #14's scenario v3/commit before editing.
2. Trace the code that allocates/updates actor records C740h/C780h. Search the ROM disassembly/symbols and existing Gearsystem traces first. Do not assume C8C2h or C11Ch is the Cameel anti-idle timer; the previously disassembled 2B96h routine is a separate countdown path and its 2BE5h branch is entered when C8C2h is zero, not when the countdown reaches zero.
3. Design a discriminating control for the confound: move Overbite without touching the egg, then compare with a verified egg push. Ideally keep final Overbite position/proximity comparable. If the trigger follows egg movement only, the egg-idle model gains support; if it follows player movement/proximity, revise the model.
4. If another emulator experiment is required, sample C440h more densely during the first 20 s after release to identify the last egg-motion frame, and sample C740h/C780h at 1–2 s intervals around the observed 61–66 s active-age window. Reuse the same deterministic startup and cap each `debug_step_frame` call at 900 frames.
5. Only after local scenario/report validation, launch one consolidated GitHub Actions run. Do not spend Actions minutes on JSON/script fixes that can be checked locally.

## Evidence files / screenshots

The authoritative screenshots and raw `report.json` are in GitHub Actions artifact `14430778419`. Locally, the extracted artifact was inspected at `/mnt/data/probe14/` during this session. Key screenshots: `screenshot-5.png` (+30 s, no candidate pair), `screenshot-6.png` (+35 s, pair/flying sprite), `screenshot-7.png` (+40 s, flight continues), `screenshot-8.png` (+45 s, round restart / EGG 02). Do not rely on sandbox paths in future sessions; retrieve the artifact by ID while it is retained.


## Follow-up update — 2026-11-18: first cycle and collision path confirmed

This section supersedes the earlier "no new Actions run" next-work list above. The local ROM and prior artifacts were re-examined, then a dense first-cycle Gearsystem probe was run.

### Confirmed code/data-flow findings

- The anti-idle gate at `29E7h` reloads `C181:C182=0800h` if either egg horizontal velocity `C44F:C450` is nonzero or Cameel dispatch/type byte `C741` is nonzero. Otherwise it decrements the counter.
- The five direct absolute writer opcodes are at `1052h`, `1102h`, `1122h`, `166Bh`, and `18E2h`. Direct reads are at `15C9h`, `29EAh` (C450), and `29EEh` (C44F). The two first writer offsets are corrected from the earlier one-byte alignment estimate.
- This is not yet the complete writer inventory: indexed stores through `IX/IY+0F/+10` exist. A dynamic C44F write watchpoint is required to identify which of those execute with the pointer set to C440.
- Brick handler `2AB9h` checks collision against egg actor `C440`, then writes `80h` to `C110` at `2AFDh`.

### Run 15 result

Run 15 (workflow run `44406865257`, artifact `14476771681`, SHA-256 `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`) captured the first cycle at one-second intervals:

- 33 s: counter `0035h`.
- 34 s: Cameel `C741=34h`, brick `C781=35h`, counter `0800h`.
- 39 s: `C110=80h`, while both actors remain active.
- 43 s: both actor records cleared, `C119` changes 3 -> 2, `C110=02h`.
- 44–47 s: score/transition interval.
- 48 s: gameplay state and counter reinitialized; egg record recreated by 49 s.

Thus the earlier ~48 s counter reload is the respawn/restart point after egg loss, not merely Cameel finishing its flight. Run 10's second event is consistent with a second spawn around 82.17 s, collision signal at 90 s, and a second egg-count decrement by 120 s.

### Current next step

A targeted write-only watchpoint scenario, `.github/poc/penguinland-c44f-write-watchpoint-v1.json`, has been added. It installs a write watchpoint on `C44F`, captures the Z80 status and last 500 instructions at each hit, and exercises startup plus controlled Right/Left interactions. Workflow run 16 (`44409786751`) is in progress. Do not repeat the long-idle or first-cycle baseline probes.

Full cross-run analysis: `CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`.


### Run 16 — write-watchpoint result and revised next step

Run 16 completed successfully: workflow run `44409786751`, artifact `14477630644`, SHA-256 `f41019d818d0895f2f34a62aa1d914423dfe4374594b122271e0ac8f16875d2c`. The write-only watchpoint on `C44F` was effective and captured:

- `1B3Fh: LD (HL),A`, with `IY=C440h` and `HL=C44Fh`: bulk zero-fill of the egg actor record through `1B38h`.
- `14C6h: LD (IY+0F),A`, with `IY=C440h` and `A=00h`: state-11 initialization clears horizontal velocity.
- `183Fh: LD (IY+0F),L`, with `IY=C440h`, `IX=C400h`, `DE=0000h`, `HL=0000h`: generic per-frame velocity update writes the unchanged zero value back.

The last instruction is executed repeatedly even when velocity is unchanged, so the memory watchpoint stops before the intended Right/Left interaction can occur. Those input attempts are inconclusive; do not infer that controller movement cannot move the egg. The memory watchpoint should not be repeated as-is.

### Next objective — execute breakpoints on direct writer PCs

Use Gearsystem execution breakpoints (not C44F memory-write watchpoints) at the five direct absolute writer instructions: `1052h`, `1102h`, `1122h`, `166Bh`, and `18E2h`. Gearsystem MCP supports multiple execution breakpoints, `list_breakpoints`, and `remove_breakpoint`; verify that the intended breakpoints are installed. Reproduce the run-14 Right push and test Left separately. At each hit capture PC, Z80 registers, instruction trace, and the `C440` actor record. This should bypass the noisy per-frame `183Fh` write.
