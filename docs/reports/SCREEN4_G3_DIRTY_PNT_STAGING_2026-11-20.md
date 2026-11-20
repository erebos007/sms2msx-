# SCREEN4/G3 dirty-PNT staging validation — 2026-11-20

## Goal and preserved baseline
The validated 32x110 world / 32x32 ring, 688-frame R#23 scroll, 86 line replacements and Sprite Mode 2 layout remain unchanged. The original baseline streamer and the original `screen4_g3_vblank_budget_probe.c` are **not modified**. This experiment is a separate derived probe.

## New runtime API
- `games/PenguinLand/runtime/pnt_dirty_queue.{c,h}`: fixed-capacity (16) queue of **world-space** tile edits. All edits immediately mutate the authoritative 32x110 world array, never the 32x32 ring alone.
- Edits to nonresident rows return `PL_PNT_EDIT_NONRESIDENT` without queuing; the future row streamer reads the mutated world.
- Repeated edits of the same world cell coalesce; the upload callback reads the **latest** world tile value.
- At flush, reassess current residency so a stale world row never aliases a recycled physical ring row. A full streamed row supersedes queued per-cell writes to that world row.
- `PL_PNT_DIRTY_CAPACITY=16`; overflow sets `needs_resync`, blocks uploads and retains the authoritative world data. **Production code must explicitly rebuild the resident ring from world data before calling `pl_pnt_dirty_reset`. This recovery routine is not implemented yet.** There is no silent data loss.
- The `pl_pnt_dirty_flush` callback may write VRAM but SHOULD instead prepare a transaction **before** VBlank. No dynamic allocation, BIOS calls or direct port I/O inside the reusable queue module.

## Experiment and causal diagnosis

openMSX 22.0, C-BIOS MSX2, V9938, 128 KiB VRAM; z88dk 2.5 ROM2, 16384 bytes. A temporary mutable copy of the 3520-byte world PNT is used.

Four controlled synthetic edits, **not claimed SMS gameplay rules**:
1. Pixel/frame 8, world (1,32) is not yet resident: mutate world to 42h, next streaming row picks it up.
2. Frame 9, world (2,33) nonresident: mutate world to 43h, later row streaming picks it up.
3. Frame 12, world (5,109) nonresident: mutate world to 44h, later streaming picks it up.
4. Frame 680, world (3,100) resident: enqueue tile 45h; defer its one-byte VRAM write to frame 681 (row-replacement frames reserve budget 0).

The first implementation processed `pl_pnt_dirty_flush()` **inside VBlank** after R#23 and row upload. Final VRAM contents were correct but S#2 VR after SAT was high only **687/688** frames, rejecting this implementation under the existing VR-retention criterion. Simply deferring the dirty write from frame 680 to 681 did not solve it.

**Accepted implementation**: preprocess/deduplicate queue and stage a final (VRAM address, value) tuple **before** `wait_vblank()`; allow at most one dirty cell on frames without row replacement, none on replacement frames. After R#23, streamed row (if any), the critical section performs only the prepared one-byte write and the SAT X update. This version preserves VR on **688/688 after R#23, 86/86 after the 32-byte OTIR row, and 688/688 after SAT**. Result verified:
- Full 1024-byte final ring: **0 mismatches** against the *mutated* world map.
- SAT world Y=39, screen Y=120, final X=112.
- 4/4 edit events recognized; exactly **one** dirty VRAM byte upload; queue drained, no resync flag; VR retained on dirty-write frame.
- Exact 29-byte result: `a55a000056b0ffff0000007827b002b002560056b00270c70104000001`.

## Validation commands and hashes

```sh
sh devlab/validate-local.sh
# With the existing pinned DevLab and environment:
sh tools/run-penguinland-runtime-kernel-smoke.sh
sh tools/run-screen4-g3-dirty-pnt-probe.sh
```

- Host unittest total **44/44 PASS**; new `tests/test_penguinland_pnt_dirty_queue.py` compiles actual native C with GCC `-Wall -Wextra -Werror -fsanitize=undefined`; exercises coalescence, budget, residence, scroll alias, streamed-row precedence, capacity exhaustion and recovery latch.
- Target runtime smoke z88dk 2.5 + openMSX: all **18/18 bytes** exact, including queue writes to `0x82DF` of final value 2Ah and an empty queue. ROM SHA-256 `d5f7f688f43887c7df98d2c0aaed3de9b5169d8c0106cde6fa0e1667056967a4`; result SHA-256 `3c158d72cb450a0791aba577d6dbcae6501ccb1bcca8c46b5e523e2d443785c4`.
- New visual/streaming integration ROM SHA-256 `e6498a6107f7da5324330557c3ca92352aedc653c65b48364c9d0ce91e888566`; 29-byte result SHA-256 `44547d78694bd2636ea92ecc21cdcdd37db68dd8d529e148faa17db9ce2aee87`.
- Runtime sources SHA-256: `pnt_dirty_queue.c` = `5ffac37f1dec689c96c7711ceca4aa8a9b029bab40fa0673946af9fea07d18a1`; updated `pnt_dirty_queue.h` must be hashed from current `main`.
- Source exactness: local diagnostic and remote diagnostic differ in comments/whitespace only. Both normalized sources (strip C comments and whitespace) were compared via 32-bit FNV-1a: 7147 characters, hash `9318aad8`. The published build must be rerun independently to establish **binary-identical** ROM under a different checkout; no claim of byte-identical C source is made. All other added scripts, queue module and native test match their tested local Git blobs.

## Limits / next decisions
This is **scheduler + tile-transport** validation, not the reconstruction of the SMS destructible-tile semantics or a playable game. The 16-entry overflow fallback requires an explicit full-ring rebuild implementation and its own test before gameplay integration. The VR status criterion is not an exact CPU T-state or worst-case physical-hardware headroom measurement.

Next: implement a bounded resynchronization sequence when overflow occurs, preserve the pre-VBlank staging strategy, and only then drive tile mutation from ROM-derived gameplay events. A single targeted physical Panasonic A1-WSX check is appropriate once a representative interactive ROM is stable; no all-MSx2 campaign.
