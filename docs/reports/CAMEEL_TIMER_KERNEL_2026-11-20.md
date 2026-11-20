# Penguin Land — source-derived Cameel anti-idle kernel — 2026-11-20

## Existing primary evidence (reused, not re-tested)
- Original SMS ROM: SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Exact mechanism, previously verified by direct ROM analysis: `games/PenguinLand/reverse-engineering/cameel_timer_static_validation_2026-11-18.json`, `CAMEEL_ANTI_IDLE_DECISION_TREE_2026-11-18.md`, and `CAMEEL_STARTUP_TIMER_GATE_RUN24_2026-11-19.md`.
- ROM address `29E7h`, timer `C181:C182` little endian, reload 0x0800 (2048 ticks). Timer reloads whenever egg horizontal velocity `C44F:C450` is nonzero or Cameel actor type `C741` is nonzero; otherwise it decrements. The main-loop call is suppressed by `C15A != 0` through the `026Ah` dispatcher. On zero the SMS ROM initializes actors at `C740` (type 34h, Cameel) and `C780` (type 35h, brick). The vertical velocity word is not tested by this routine.
- Known timer cadence is approximately one decrement per active game frame from previous Gearsystem captures. It must **not** be used as a raw wall-clock timer irrespective of game state.

## New code
- `games/PenguinLand/runtime/cameel_timer.h` and `.c`: VDP-independent, 16-bit integer timer with explicit game-loop enabled gate, horizontal-velocity input and Cameel-present input; produces a single spawn-request edge at expiry.
- `tests/test_penguinland_cameel_timer.py`: compiles the actual C module with GCC C99 `-Wall -Wextra -Werror -fsanitize=undefined`; tests 2048-tick expiration, startup gate, egg-motion reload, Cameel-presence reload, suppressed duplicate spawn, and reinitialization.
- The `pending_spawn` latch is **an adapter-level idempotence guard** absent from the recovered ROM instruction sequence, preventing duplicate spawn requests until the game engine allocates the actor. This is explicitly not a claim about original SMS actor-allocation side effects.

## Validation
- Native C timer test PASS, and existing actor collision kernel test PASS.
- `sh devlab/validate-local.sh` PASS: **41 tests** (the local workspace has the restored `level01_sms_cram.bin`, reconstructed from tracked Base64, SHA-256 `30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd`).
- New module and test Git blobs verified identical to local files.
- This is **not** yet integrated into the ROM main loop, egg dynamics, or Cameel/brick actor simulation. Existing collision code still has provisional rather than recovered physical parameters.

## Next engineering path
1. Connect the actor's movement/collision state machine and the tilemap to a deterministic frame update independent of VRAM.
2. Supply the egg horizontal velocity from actor state (8.8 representation) and the Cameel-present flag from actor allocation; do not call the timer during transition frames.
3. On one timer event allocate both Cameel and brick records, then implement their source-derived motion/collision phases. The exact trajectories and collision effects remain work items.
4. Build a ROM integration POC and compare deterministic input traces with the original SMS; one targeted Panasonic A1-WSX validation after emulator stability.
