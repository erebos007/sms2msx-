# Cameel anti-idle investigation — decision tree (2026-11-18)

## Current evidence

- User Chimera capture: 63.333 s, Gearsystem core. Directional input precedes a long idle interval. Cameel is visible around 56 s; brick release follows around 60–61 s.
- Gearsystem stationary-egg probe #44298059623: no Cameel-like actor at 80 s; candidate actor records at C740h/C780h populated at 85 and 90 s; inactive again at 120 s.
- Candidate identity remains provisional. C740h/C780h are actor-pool slots, not yet proven to be Cameel and brick.
- Timer routine at 2B96h decrements C11Ch:C11Dh by 2 when its gate expires and C8C2h is nonzero. The branch at 2BE5h is entered when C8C2h is zero and reinitializes actor-related state; it is NOT evidence of timer expiry.
- Working hypothesis: Cameel's anti-idle trigger is tied to the egg remaining at one position for a threshold interval. Confidence: medium-low until an intervention verifies egg-coordinate change and compares event delay.

## Experiment currently running

Workflow run: https://github.com/erebos007/sms2msx-/actions/runs/44306291983

Scenario: .github/poc/penguinland-cameel-single-egg-push-probe-v1.json

Protocol:
1. Start Round 01 with the same deterministic sequence as previous probes.
2. Leave the game idle for 30 s.
3. Hold Left for 60 frames, then release.
4. Read the complete actor pool immediately before and after input. Egg actor is C440h; compare its fixed-point X/Y coordinates, not merely the controller input.
5. Send no further input; sample screenshots, globals and actor pool at +20, +25, +30, +35, +40 and +45 s after release.

The intervention is valid ONLY if C440h's position changes. Otherwise this run cannot test the egg-inactivity hypothesis.

## Decision tree

```text
START
  |
  v
Did C440h move during the 60-frame Left intervention?
  |-- NO --> INVALID INTERVENTION
  |           - Inspect C400h (Overbite) position and collision geometry.
  |           - Adjust approach/direction/duration until egg motion is confirmed.
  |           - Do not interpret Cameel timing from this run.
  |
  `-- YES --> Record exact final egg coordinate and release frame.
              |
              v
       Did Cameel / candidate actor appear after release?
              |
       +------+------------------------------+
       |                                     |
       v                                     v
   Around +25–35 s                      Around original round-time
   after egg movement                  (~80–85 s total elapsed)
       |                                     |
       v                                     v
   Supports resettable                 Supports absolute level-time
   egg-stationary timer                 or another round-age condition
       |                                     |
       v                                     v
   Repeat with a second                 Repeat with movement at a
   movement at a different              different round age; compare
   round age to test reset               absolute onset time.
       |
       v
   If onset tracks last egg movement
   across both trials: strong evidence
   for egg-position inactivity timer.

Other outcomes:
- Candidate records populate but Cameel is not visible: inspect OAM/sprite list and determine whether slots are hidden, off-screen, or a related projectile.
- Cameel is visible but C740h/C780h remain inactive: slot mapping is wrong or allocation uses another slot; rescan C400h–C9FFh and OAM.
- No event by +45 s despite verified egg movement: threshold may be longer, intervention may reset a different timer, or another state is required; extend the observation window once, then inspect the writer path.
- Event occurs before +20 s: repeat with denser early samples (+5/+10/+15/+20 s).
- Egg moves but onset is neither tied to last movement nor stable in round time: investigate a compound condition (position stability plus player/enemy state, proximity, or timer gate); do not force a single-timer model.
```

## Next reverse-engineering step

Once the actor slot is confirmed, trace writes to that slot's 0x40-byte record. The current scenario runner supports execution breakpoints and RAM snapshots but not a demonstrated write-watchpoint. First identify the allocation/update routine from the Z80 trace or add and validate narrow memory-write instrumentation; do not claim a watchpoint exists until tested.

## Interpretation constraints

- A controller command is not proof that the egg moved. C440h coordinates are the validity check.
- A populated C740h/C780h record is not by itself proof of Cameel identity.
- Distinguish elapsed time since round start from elapsed time since the last observed egg-coordinate change.
- Current sampling interval is 5 s; onset can only be bounded to a 5-second interval.
