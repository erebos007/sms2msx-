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
