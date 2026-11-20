# Penguin Land — 32x110 world collision adapter — 2026-11-20

## Source and correctness boundary
The SCREEN4/G3 renderer's 32x110 PNT world is distinct from the 32x32 VRAM ring. Collision detection MUST query the **world** tilemap, not the ring index, so a recycled ring row cannot change gameplay.

The visual PNT contains converted graphics pattern indices, **not a verified solid/empty collision flag**. The engine therefore requires an independent, caller-provided 256-entry `solid_ids` lookup table (0=passable, nonzero=solid). Identifying the real SMS solid/diggable tile semantics from ROM / gameplay is outstanding. No assumption that visual tile index equals collision type has been introduced.

## Implementation
- `games/PenguinLand/runtime/world_collision.c/.h`: callback `pl_world_is_solid(x,y,ctx)` matches the existing `pl_solid_fn` signature in `actor_sim.h`; returns solid for world-out-of-bounds or missing table, indexes `world_pnt[y*32+x]` for in-bounds queries.
- `pl_world_replace_tile()`: mutates the **world data** at a checked coordinate, leaving ring/VRAM updates to a later dirty-tile bridge. It is intentionally policy-free and does not claim an SMS digging rule.
- `tests/test_penguinland_world_collision.py`: real native-C compilation with `actor_sim.c` + new `world_collision.c`; synthetic 32x110 fixture verifies solid/passable cells, all-world boundaries, floor contact, successful and blocked player+egg push, map modification and restored push.
- Conservative existing 16x16 actor hitboxes and fixed integer velocity steps remain **provisional**; source-derived SMS physics have not yet been substituted.

## Validation
- Host-C world collision test PASS, Cameel timer test PASS, actor kernel test PASS.
- `sh devlab/validate-local.sh`: **42 tests PASS** using the restored Base64 CRAM asset.
- The VBlank/SAT probe runs separately under openMSX. See `docs/reports/SCREEN4_G3_VBLANK_BUDGET_2026-11-20.md`.
- These C modules are not yet connected into the MSX ROM game loop; tests validate their interface and safety properties, not original Penguin Land behavioral equivalence.

## Next
1. Derive a correct solidity/diggability table from original SMS ROM / controlled gameplay trace; do not infer it solely from graphics.
2. Integrate world collision queries, player and egg movement into deterministic simulation frames, including the source-derived Cameel timer.
3. Propagate world tile mutation events to the visible ring/PNT only when the affected world row is mapped and visible.
4. Connect multi-sprite actor composition and collision/gameplay state to ROM input/output, then test with openMSX and targeted physical MSX2.


## Target Z80/MSX2 integration smoke (later in same session)

A reproducible ROM2 test was added in `tests/vdp/penguinland_runtime_kernel_smoke.c`, `tests/vdp/capture_penguinland_runtime_kernel_smoke.tcl` and `tools/run-penguinland-runtime-kernel-smoke.sh`. The ROM links **all three** actual runtime sources: `actor_sim.c`, `world_collision.c`, and `cameel_timer.c` with z88dk 2.5. This proves target compilation/linking and execution; it is not yet a playable control loop.

- Target: ROM2, 16,384 bytes.
- Machine: openMSX 22.0 C-BIOS MSX2 / V9938 / 128 KiB VRAM.
- Result `11 01 00 FF 07`: player moved from Y=16 to 17, egg push succeeded, Cameel timer returned no spawn and decremented from 0800h to 07FFh.
- Validation: PASS, exactly 5 bytes.
- ROM SHA-256: `a4f170a902c9dc2741fc9ac24de23920bed5351a6bcf922d4d84926f3e6fdd76`.
- Result SHA-256: `e0f3d6dabffde9422edb85c82647b2116e27cbbd79ebf84fce85a2cf03a766bd`.
- Native tests: `sh devlab/validate-local.sh` 42/42 PASS.

Next: replace synthetic solidity table with measured SMS tile collision semantics and drive actors + camera from a deterministic game state. The runtime smoke proves link compatibility only.
