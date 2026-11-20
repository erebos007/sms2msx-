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


## 2026-11-20 continuation — dirty world tile to ring PNT address

The world collision adapter now includes `pl_world_ring_pnt_address(tile_x,tile_y,scroll_row,&vram_addr)`. Its return value is 1 only when the tile lies in the current **32-row resident interval** `[scroll_row, scroll_row+32)`, with bounds `x<32, y<110`. The physical VRAM cell is `0x8000 + ((world_y & 31)*32) + x`. This is address resolution, **not** a direct VRAM write; keep all writes in the known precompute/OTIR VBlank scheduler. When a world mutation is nonresident, the world array already holds the new ID and the future row streamer must load it when the row becomes resident. The helper deliberately does not assume a solid/diggable tile classification.

A native GCC `-Wall -Wextra -Werror -fsanitize=undefined` test exhaustively iterates all 32 x 110 world cells for scroll rows 0 through 86 (306,240 candidate positions), checking resident decisions and addresses, out-of-bounds and a wrapped slot alias (world row 0 when scroll row 32). PASS.

The existing z88dk 2.5 ROM2 smoke additionally evaluates resident world tile (31,86) at scroll row 86 -> VRAM **0x82DF** and nonresident world tile (1,0) at scroll row 32 -> FALSE. Tcl capture was increased from four to eight realtime seconds after an initial early capture yielded an all-zero result; at eight seconds, target signature **`11 01 00 FF 07 01 01 35 DF 82 00`** passed. ROM SHA-256 **`50bfd3dade81660c7dd357149a235e5fe001389dcd140110d1aae67e594537ba`**, 11-byte result SHA-256 **`f0b67bb7ebafa72d5988e3530e9f15b7c79a02c3cf13ce418e33d6c928fd96db`**. No render path changed and no 688-frame rerun was required. Host suite still **43/43 PASS**. The older 5-byte and 8-byte smoke hashes above are historical and superseded for current code by the 11-byte result.

Remaining integration work: queue/deduplicate dirty tile edits, arbitrate against 32-byte row replacement within VBlank, and derive actual SMS terrain collision rules independently of graphics.
