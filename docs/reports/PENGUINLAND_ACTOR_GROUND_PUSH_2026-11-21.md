# Penguin Land — actor collision correctness checkpoint (2026-11-21)

## Scope
This is a targeted **gameplay-kernel** repair, not a playable ROM or a replacement for the existing SCREEN 4/G3 engine. Baseline: `24190a755f457483a23833dae6e2118dac048290`.

## Observations and changes
1. `pl_actor_step()` previously cleared `grounded` every call and only restored it when `vy>0` collided. A stationary grounded actor consequently lost ground contact on the following frame. The new final adjacent-footprint occupancy query preserves ground contact when `vy>=0`.
2. `pl_actor_push_egg()` tested the displaced egg hitbox but did not test the displaced player hitbox. It now rejects either blocked destination before committing both positions.

These are conservative fixes to the existing provisional 16×16 actor model, **not evidence of authentic SMS collision dimensions, acceleration or jump arc**.

## Local verification
The current execution container lacks the repository checkout, z88dk and openMSX, and cannot resolve `github.com` via git. Existing DevLab tools therefore could not be reused here. The touched C source and harness were reproduced locally and verified using native GCC:

```
gcc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined -I <local-runtime> actor_sim.c test.c -o test
./test
python3 -m unittest discover -s tests -p 'test_actor_floor_and_push.py' -v
```

Observed: native harness PASS (exit 0), Python discovery 1 test PASS. The test covers landing, stationary ground contact, upward departure, successful actor/egg push and atomic cancellation when only the player's destination is blocked.

Local staged C source SHA-256: `606b140e66eaa0f5974035840bc994f3072bf00485b0ec20e8a4fdc92badd85f`. This SHA-256 covers the exact local C implementation retested after comment alignment; it is **not** a compiled ROM hash.

GitHub source change commit: `3b4b36a307db7c9611b469abe873bfac3d331f00`.
Tracked regression commit: `0152c2f8a83adf7a236453ec11754dca4431db3c`.

## Not yet verified
- Full `devlab/validate-local.sh` suite and z88dk compile.
- An actual gameplay loop using these primitives.
- Real Level 1 asset build / hardware SAT / openMSX execution.
- ROM output and SHA-256.
- Physical V9938.

## Priority next
Restore access to the complete existing DevLab without reinstalling it; integrate actual MSX2 controller input, actor update, sprite SAT and R#23 camera into the existing `tests/vdp/screen4_g3_banked_mutable_sat_chunk_probe.c` production-path foundation (refactor into game entry only as necessary). Obtain a first input-driven ROM before expanding PNT diagnostics. Preserve the strategic directive and do not launch Actions. The partially written PNT appearance risk remains documented but is not currently demonstrated to block gameplay.
