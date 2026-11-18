# Cameel anti-idle investigation — decision tree (2026-11-18)

## LATEST UPDATE — code-level mechanism confirmed (2026-11-18)

The earlier RAM-only ambiguity is superseded by direct ROM analysis. The main game-mode loop at 026Ah calls 29E7h at 0274h after actor round-robin dispatch at 0B1Ch. Routine 29E7h uses C181:C182 as a 16-bit counter; it reloads to 0800h whenever egg horizontal velocity C44F:C450 is nonzero or C741 is nonzero. The timer does not test the separate vertical velocity C44D:C44E. Otherwise it decrements the counter and, at zero, initializes C740/C780. The actor dispatch table maps type 34h to 2A81h (Cameel update) and type 35h to 2AB9h (dropped-brick update). Handler 2A81h sets C7B0h to trigger the drop; handler 2AB9h applies vertical movement and checks collision against egg C440h, writing 80h to C110h on the terminal collision path.

The timer reload is 2,048 frames (34.13 s at 60 Hz). Run #14's C181 values (0374h →0248h →011Ch →0800h) decrease by 300 per 300 frames and predict expiry between +30 and +35 s, matching the observed actor activation. The egg-associated C44F:C450 field is nonzero immediately after the push and zero by +20 s; counter arithmetic places its return to zero at about +0.6 s after release, subject to the observed one-count-per-frame cadence.

Static verifier: `tools/analyze_cameel_timer_static.py`; output: `games/PenguinLand/reverse-engineering/cameel_timer_static_validation_2026-11-18.json`. Full evidence: `CAMEEL_ANTI_IDLE_RUN14_2026-11-18.md`.

**Current conclusion:** this is a resettable egg horizontal-inactivity delay, not a fixed round-age threshold. No further Actions run is needed to establish the core timer/actor mechanism. Remaining work is to map all C44F:C450 writers/consumers, explain the baseline reload around 48.03 s, and inspect secondary Cameel/brick states.

---

## Current evidence (read first)

### Stationary baseline — run #10

- Workflow run: `44298059623`; artifact `penguinland-gameplay-probe-10`, ID `14425122208`.
- With no input, C740h/C780h were inactive at 80 s and populated at 85/90 s; the flying sprite was visible at 85/90 s. They were inactive at 120 s.
- First sampled activity: `(80 s, 85 s]` after active gameplay began, nominally at 60 frames/s.

### Verified egg-push intervention — run #14

- Workflow run: `44311786150`; artifact `penguinland-gameplay-probe-14`, ID `14430778419`; source commit `7b5610a41da56e7d645f7a9ab3a390e6be89601f`.
- Scenario v3 holds Right for 60 frames after 30 s of stationary play, then observes to +60 s after release.
- Egg actor C440h moves from X=184 to X=203 immediately after input, then to X≈217.8125 by +20 s; it remains there through +40 s. **The intervention is valid.** Exact last-motion time is unknown because no snapshots were taken between release and +20 s.
- C740h/C780h are inactive at +30 s after release, populated at +35 s and +40 s, and inactive after the round restart at +45 s. The screenshot sequence shows the flying object; at +45 s the round has restarted and `EGG 02` is displayed.
- Including the 30 s pre-intervention idle and nominal 1 s input, first sampled C740h/C780h activity is bounded at approximately `(61 s, 66 s]` after active gameplay began.

### Interpretation

The movement run's event occurs roughly 14–24 s earlier than the stationary baseline. This argues against a single fixed absolute-round-age threshold at 80–85 s explaining both observations. It does **not** prove a simple egg-idle timer reset: the egg's last-motion frame is unknown, Overbite moved from X=136 to X=188 at the same time, and player position/proximity/collision state changed with egg position.

C740h and C780h are strongly correlated with the Cameel flight and an associated actor (same pair in baseline and intervention, plus matching screenshots), but exact individual identities are still provisional until their allocation/update code is traced. The reports are exploratory: `gameplay_validation=not_evaluated`, no assertions.

Full run #14 analysis: [CAMEEL_ANTI_IDLE_RUN14_2026-11-18.md](CAMEEL_ANTI_IDLE_RUN14_2026-11-18.md).

## Decision tree for the next investigation

```text
START
  |
  v
Can we identify the writer/allocator for C740h/C780h from existing code/traces?
  |-- YES --> Trace the state transition and identify the condition/timer.
  |           Correlate its inputs with C440h, C400h and relevant globals.
  |
  `-- NO --> Add narrowly scoped execution/RAM instrumentation only after
             validating it locally; do not launch a broad new probe.
              |
              v
       Can a control separate egg movement from player movement/proximity?
              |
       +------+-------------------------------+
       |                                      |
       v                                      v
   Egg moved, player                    Player moved, egg remains
   position controlled                  stationary (control)
       |                                      |
       v                                      v
   Compare first C740/C780             Does Cameel still appear early?
   activation vs last egg motion       |-- YES --> player/proximity/state gate
       |                               `-- NO --> egg movement remains candidate
       v
   If onset follows last egg movement across repeated trials,
   support a resettable egg-position inactivity timer.
```

## Next reverse-engineering step

1. Inspect existing ROM symbols, disassembly traces, and all downloaded run artifacts locally. The user supplied a full repository ZIP; use it rather than spending GitHub Actions minutes on source inspection.
2. Identify writes/allocations to C740h/C780h and readers of C440h or the relevant actor state. Do not assume C8C2h/C11Ch is the Cameel anti-idle timer: the known 2B96h routine is a countdown service; its 2BE5h branch is reached when C8C2h is zero, not when the countdown reaches zero.
3. Design the player-only control and egg-only intervention. Keep the same startup, ROM hash, frame-rate assumptions and actor-pool snapshots.
4. If a Gearsystem run remains necessary, use 1–2 s sampling around the 61–66 s window and dense egg snapshots during the first 20 s after release. Each `debug_step_frame` call must remain <=900 frames.
5. Only launch one consolidated run after scenario JSON and analysis scripts pass local validation.

## Interpretation constraints

- A controller command is not proof of egg movement; compare C440h coordinates.
- C740h/C780h are created by the anti-idle routine and dispatch to the Cameel and dropped-brick handlers; trace secondary states rather than re-questioning their core roles.
- Separate active-round elapsed time, time since last egg-coordinate change, player movement, and proximity/collision state.
- A 5 s sampling interval only bounds first actor activity to a 5-second interval; do not report an exact trigger frame.
- Keep the game countdown routine (2B96h) separate from Cameel's anti-idle behavior unless a direct data/code dependency is demonstrated.


## 2026-11-18 continuation — Cameel first attack and egg-loss cycle resolved

**ROM:** `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

**Local environment caveat:** the current runtime did not contain a local Git checkout or DevLab. Materializing the Library repository ZIP was denied by the Files backend, and `git clone` could not resolve GitHub from the container. The original ROM and Gearsystem run artifacts were recovered locally and verified. Dynamic tests ran on the existing GitHub Gearsystem workflow. Do not claim the local DevLab was reconstructed.

### Completed work

- Recovered and hash-verified the original 128 KiB ROM.
- Re-extracted and re-analysed run 10 and run 14 artifacts.
- Reproduced the direct absolute `C44F/C450` reference scan locally. It found exactly seven `C44F` operand occurrences and one `C450` occurrence.
- Direct absolute writers: `1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`.
- Direct readers: `15C9h`, `29EAh` (`C450`), `29EEh` (`C44F`). The generic horizontal integrator at `1B07h` reads `IY+0F/+10`.
- Important qualification: the five absolute stores are not the complete writer inventory. Indexed stores through `IX/IY+0F/+10` also exist; some confirmed egg-record paths are documented in `CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`. Pointer-flow closure remains open.
- Static analysis confirms the anti-idle gate at `29E7h`: nonzero egg horizontal velocity `C44F:C450` OR nonzero Cameel dispatch/type byte `C741` reloads `C181:C182` to `0800h`; otherwise the counter decrements. Vertical velocity and direct controller input are not tested.
- The brick handler at `2AB9h` tests collision with egg actor `C440` and writes `80h` to `C110` at `2AFDh`.

### Run 15 — first cycle directly observed

- Scenario: `.github/poc/penguinland-cameel-first-cycle-probe-v1.json`.
- Workflow run: `44406865257`, run number 15.
- Artifact: `14476771681`; SHA-256 `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`.
- Completed successfully: 100 scenario steps, 77 tool calls, 3965 emulated frames, 14 screenshots.

Measured sequence:
1. At 33 s, counter is `0035h`; between 33 and 34 s it expires.
2. At 34 s, Cameel type `34h` (`C741`) and brick type `35h` (`C781`) are active; timer is held at `0800h`.
3. Between 38 and 39 s, `C110` becomes `80h`: brick/egg collision path.
4. At 43 s, actors are cleared, `C119` changes 3 -> 2, and `C110=02h`; the loss/transition sequence is underway.
5. At 44–47 s the score/transition screen is visible. At 48 s gameplay state and timer are reinitialized; the egg actor is recreated by 49 s and gameplay is active by 50 s.

This directly confirms the first Cameel attack and egg-loss cycle. The ~48.3 s spawn-to-spawn interval in run 10 is the attack + loss transition + respawn (~14.15 s), followed by a fresh ~34.13 s idle countdown. Run 10's second event is corroborated by Cameel at 85/90 s, `C110=80h` at 90 s, and the second `C119` decrement by 120 s.

Run 14 independently confirms that the timer gate is based on egg horizontal velocity: after a 60-frame Right push, `C44F:C450=00D0h`; the egg drifts from fixed-point X `B800h` to `CB00h`, then `D9D0h`, and stops. The counter starts decrementing after the velocity tail ends.

### Next objective — close the indexed writer map

Do not repeat the long-idle or first-cycle baseline probe. The next experiment should install a write watchpoint on `C44F` (optionally also `C450`) with CPU instruction trace enabled. Capture PC/instruction traces during egg initialization, controlled Right/Left pushes, and collision/restart paths. This is needed to distinguish actual writes to `C440+0F/+10` from generic indexed stores where `IX/IY` points at another actor.

Full evidence and timing tables: `games/PenguinLand/reverse-engineering/CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`.


### Timing refinement pending watchpoint confirmation

Run 15 shows `C181:C182=0800h` at 48 s and `07C6h` at 49 s: 58 decrements across 60 frames, i.e. two frames were gated. ROM code at `31F8h` initializes `IY=C440h` and writes `4Eh` to `IY+0F` at `321Bh`. This nonzero initial egg velocity is a plausible explanation for the two-frame hold. It predicts the next expiry at `48 + 2/60 + 2048/60 = 82.1667 s`, matching run 10's independently inferred second spawn at ~82.17 s. Treat the cause as medium-confidence until the C44F write-watchpoint trace confirms the initialization/zeroing sequence.


### Run 16 — write-watchpoint result and revised next step

Run 16 completed successfully: workflow run `44409786751`, artifact `14477630644`, SHA-256 `f41019d818d0895f2f34a62aa1d914423dfe4374594b122271e0ac8f16875d2c`. The write-only watchpoint on `C44F` was effective and captured:

- `1B3Fh: LD (HL),A`, with `IY=C440h` and `HL=C44Fh`: bulk zero-fill of the egg actor record through `1B38h`.
- `14C6h: LD (IY+0F),A`, with `IY=C440h` and `A=00h`: state-11 initialization clears horizontal velocity.
- `183Fh: LD (IY+0F),L`, with `IY=C440h`, `IX=C400h`, `DE=0000h`, `HL=0000h`: generic per-frame velocity update writes the unchanged zero value back.

The last instruction is executed repeatedly even when velocity is unchanged, so the memory watchpoint stops before the intended Right/Left interaction can occur. Those input attempts are inconclusive; do not infer that controller movement cannot move the egg. The memory watchpoint should not be repeated as-is.

### Next objective — execute breakpoints on direct writer PCs

Use Gearsystem execution breakpoints (not C44F memory-write watchpoints) at the five direct absolute writer instructions: `1052h`, `1102h`, `1122h`, `166Bh`, and `18E2h`. Gearsystem MCP supports multiple execution breakpoints, `list_breakpoints`, and `remove_breakpoint`; verify that the intended breakpoints are installed. Reproduce the run-14 Right push and test Left separately. At each hit capture PC, Z80 registers, instruction trace, and the `C440` actor record. This should bypass the noisy per-frame `183Fh` write.


### Run 17 — targeted execution-breakpoint probe queued

Scenario `.github/poc/penguinland-c44f-execute-breakpoints-v1.json` is committed. Workflow run `44412047347` (run number 17) is queued. It saves the 30-second Round 01 baseline in Gearsystem save-state slot 1, then tests the five direct writer PCs (`1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`) one at a time with execution breakpoints, restoring the same baseline between tests. This avoids the repeated no-op store at `183Fh` that made the memory watchpoint unusable for controlled input. At each hit, capture Z80 registers, trace and actor pool.


### Run 17 — harness validation failure; corrected in version 2

Run 17 (`44412047347`) failed before the emulator experiment: Gearsystem MCP rejects `debug_step_frame.frames > 1000`. The scenario requested one 1800-frame wait to reach the 30-second baseline. No breakpoint or gameplay result was produced. The scenario is now version 2 and splits that wait into 1000 + 800 frames, preserving the exact total. Run 18 (`44412268557`) is in progress. This is a harness-limit correction, not a ROM/game failure.


### Run 18 — direct writer breakpoints did not execute

Run 18 completed successfully: workflow run `44412268557`, artifact `14478770276`, SHA-256 `70c0f85afe337f7677e3800dead42cdd1024e282276cce91db9ae200d3d1f251`. The five direct absolute writer PCs (`1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`) were installed and verified, but none was reached in its test window. This is not evidence that Right/Left do not move the egg: the Right tests moved the C440/C480 actor X coordinates from `B800h` (184.0 px) to `D880h` (216.5 px), while the Left test left them at `B800h`. Velocity was zero by the end of the multi-second observation window. Cameel and brick actor records were active in the no-input windows.

The trace slices were captured too late (after multi-second windows) and did not retain the initial push; the 1M-entry trace ring had advanced. The direct absolute stores are therefore not the observed path for this movement. The likely path is an indexed update, with `183Fh` already confirmed as a per-frame writer.

### Run 19 — frame-sampled Right-push trace

Scenario `.github/poc/penguinland-c44f-right-push-trace-sampling-v1.json` has been added. Workflow run `44413018815` (run number 19) is queued. It reproduces an exact 60-emulated-frame Right hold from the run-14 baseline, samples the actor records and last 1000 CPU instructions every 10 frames, then releases Right and advances the 36-frame coast. Inspect `183Bh ADD HL,DE` and `183Fh LD (IY+0F),L` with `IY=C440h`; the value of DE should reveal the acceleration applied to the egg velocity.


### Run 19 — frame-sampled Right push reproduced

Run 19 completed successfully: workflow run `44413018815`, artifact `14478396210`, SHA-256 `e67f9a4979148a12518fee9c9d6e25d2356f2bb0db82f2911fb3f9ee2ddbe002`. An exact 60-frame Right hold reproduced the run-14 displacement: X=184 px through frame 40, X=193 px / VX=+1.0625 at frame 50, X=203 px / VX=+0.8125 at frame 60, then X=217.875 px / VX=-0.0625 after the 36-frame coast. The motion profile is consistent with the earlier run 14 to within one 8.8 fixed-point LSB.

The last 1000 trace entries at each sample contained only the VBlank/interrupt polling loop at `00D4h–00D9h`; about 66,000 instructions are logged per 10 frames, so the game update is earlier in the trace window. Actor measurements are valid, but the instruction trace window was too short/late.

### Run 20 — retrieve earlier trace chunks

The next scenario should repeat the deterministic Right push and, at frames 50 and 60, fetch 1000-instruction chunks covering the preceding 10,000 instructions (`start=-10000` through `-1000`). Search for `183Bh ADD HL,DE` and `183Fh LD (IY+0F),L` with `IY=C440h`, and record DE. This should reveal the acceleration input and its caller without another memory watchpoint.


### Run 20/21 — scenario publication correction

The first attempt to publish the expanded trace-sampling scenario produced an incomplete 155-byte file; run 20 (`44413619704`) is consequently an invalid harness run and must not be treated as game evidence. The complete version-2 scenario was immediately restored in commit `e966f2af2c55a9fd3f200acca563480a40884485`; run 21 (`44413681880`) is queued behind run 20. The corrected scenario contains 21 trace chunks (1000 entries each) at frames 50, 60 and after the coast.


## Current state — after run 21 (2026-11-18)

The principal egg horizontal-velocity path is now mapped; the earlier instruction to continue searching the five direct absolute writer PCs is superseded.

### Confirmed runtime path

- **Collision-conditioned writer:** `1400h–142Ch`. It calls `07E5h`, tests `A & E0h), and, on the copy branch, transfers player velocity `C40F:C410` to egg `C44F:C450` through `1429h` (high byte) and `142Ch` (low byte), with `IY=C440h). On the alternate branch it clears both velocity pairs.
- **Position consumer:** `0A6Eh–0A81h` adds the egg's 8.8 velocity to X.
- **Friction:** `1802h–181Bh` reduces velocity magnitude by `0010h` (1/16) per update; it has no zero clamp, explaining the observed `FFF0h` residual.
- **Phase correction:** `181Ch–1842h` adds one of `0000h`, `FFE0h` (−1/8), or `0020h` (+1/8), selected from `((C28D+2) & 0Fh)).
- **Movement/animation accumulator:** `17E1h–17F8h` adds velocity to `C28C:C28D`; `C28D` also drives animation and the phase-correction selection. It is not the Cameel idle timer.

Run 21 evidence: workflow `44413681880`, artifact `14479186204`, SHA-256 `b6126387a7077c06d55f6e4aa9f341484327a8f0b364fb8040dff07766da31b1`. Full analysis is in `games/PenguinLand/reverse-engineering/CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`.

### Startup velocity

The initialization sequence `31D0h–321Fh` writes `4Eh` to `+0Fh` for both player (`IY=C400h`) and egg (`IY=C440h`). Assuming the high bytes are cleared, this is `004Eh` (0.3046875 px/frame). It is a concrete candidate for the two-frame startup delay in the Cameel timer, but causality is not yet proven.

### Next work — no repeated baselines

1. Measure the first 10–12 emulated frames after active gameplay begins, sampling `C181:C182` and `C44F:C450) each frame. Establish exactly when the idle timer starts decrementing and whether the initial `004Eh` velocity explains the two gated frames.
2. Decode `07E5h`'s collision-query return value and the meaning of the `AND E0h` branch.
3. Keep the active Gearsystem scenario frame bound at 900 frames per request. Both modified scenarios are version 3 and use `900 + 900` for the 1800-frame baseline. The full local `devlab/validate-local.sh` could not be run because this container has no private-repository checkout or mounted local DevLab; no tools were reinstalled. The modified scenario JSON and frame bounds were checked, and the required .gitignore entries are present.

Do not repeat the long-idle/first-cycle baseline, the five direct absolute writer tests, or the noisy C44F memory watchpoint.
