# SMS2MSX — Unified SCREEN4/G3 frame scheduler (2026-11-20)

## Baseline and objective

Initial remote `main`: `7ebbda1fe9867ad7d71b6c21ffe77c92ebadd4df`. The existing 32x110 world map, 32x32 ring PNT, four-sector G3, R#23 scroll and Sprite Mode 2 implementation remain unchanged. The prior 688-frame streamer and 32-frame recovery diagnostics remain reference artifacts. Objective: arbitrate per-frame **row streaming**, **resident dirty-cell upload**, and **full-ring overflow recovery** with one prepared PNT transaction per frame.

## Implemented

New target-compatible C module `games/PenguinLand/runtime/pnt_frame_scheduler.{c,h}`, depending on existing `pnt_dirty_queue`, `world_collision`, and `pnt_ring_recovery`.

- `pl_pnt_frame_prepare()` operates before VBlank, snapshots one PNT transaction (32-byte row for scroll transition, one byte for resident dirty cell, or 32-byte recovery row), and stores its world mutation revision.
- Priority: `RECOVERY` if overflow latched, else `ROW` on exactly one-row camera advance, else `DIRTY` for one pending resident tile, else `NONE`.
- During recovery a requested camera advance is ignored: the caller must keep the camera frozen at the scheduler's current row. Full reconstruction uses the existing 32-frame guarded recovery mechanism.
- `pl_pnt_frame_commit()` is called **after successful physical VRAM upload**; it only then removes a dirty entry or advances the camera/row state. A changed world revision between preparation and commit rejects the acknowledgement and preserves pending edits. During recovery, the existing revision guard restarts the pass on mutation. On a successful row replacement, stale dirty edits and edits covered by the incoming streamed row are pruned.
- The writer is intentionally external. The caller handles R#23, DI/EI, `OTIR`/byte writes and SAT movement inside VBlank. In a row-transition frame, advance R#23 **first**, before writing the replacement row, in agreement with the previously validated streamer.
- One prepared PNT operation per frame is conservative. Recovery is a diagnostic-quality mechanism: a partially reconstructed ring can be visible, and a production transition/hide policy has not yet been added.
- Source-derived SMS solidity, breaking rules, player/egg velocities, sprite allocation, and Cameel animation remain outstanding; synthetic tile edits are **not** actual gameplay.

## Decision tree

1. No overflow and camera advances one tile row -> prepare 32-byte incoming world row; reserve PNT bandwidth for it.
2. No overflow and camera stationary -> prepare one dirty resident cell if available; retain it until commit.
3. Overflow -> freeze camera; stage and commit one of 32 physical row uploads per VBlank. Resume scrolling only after the full ring has been rebuilt and overflow flag cleared.
4. WORLD revision changed before acknowledgement -> reject commit, retain dirty entries, restart recovery if required.
5. Never treat the VR status bit as a direct CPU-cycle measurement or claim hardware timing headroom.

## Local validation

- `sh devlab/validate-local.sh`: **46/46 PASS**, including native C99 `-Wall -Wextra -Werror -fsanitize=undefined` test `tests/test_penguinland_pnt_frame_scheduler.py`.
- Dedicated z88dk 2.5 ROM2, 16,384 bytes: `tests/vdp/screen4_g3_frame_scheduler_probe.c`, built/run by `tools/run-screen4-g3-frame-scheduler-probe.sh` using openMSX 22.0 / C-BIOS MSX2 / V9938 / 128 KiB VRAM.
- 35 frames: 2 single-byte dirty tile updates, one incoming streamed row, 17 edits causing overflow, followed by exactly 32 recovery rows with camera frozen.
- Bit VR of V9938 S#2 high at both checkpoints **35/35** after PNT and **35/35** after SAT. Final **1,024-byte ring VRAM exact**, final SAT X=134, queue empty, overflow cleared, scheduler/recovery inactive, camera top row=1.
- Exact 18-byte result `a55a0000012002012323000086c900002055`.
- Final ROM SHA-256: `3199c8885ed71b3bce101251aeb6dfff51276d2f97ee40cb60cdfb8a501840f1`.
- Result SHA-256: `11ac457e856a4a15925789d44b67776d5115f3084bc495653997badaf6dde32d`.
- The current actor/Cameel runtime smoke still PASS 18/18 and is byte-identical to the previously documented result. ROM SHA-256 `dbb0640a992c454f2fac449b41edbf72972c213dfef32fa4d26f642c8ed8f67e`.
- Previous ring-recovery ROM remains byte-identical, 32/32 transfer checks PASS, 1,024-byte VRAM 0 mismatches. ROM SHA-256 `61bfb20b40375abcc68ea53f707b6f0aa87aa2d7c73e5f098ca389fae9de58d6`.
- No GitHub Actions, no unnecessary 688-frame rerun, no hardware tests.

## Reproduction

```sh
sh devlab/validate-local.sh
export Z88DK_HOME="$PWD/.tools/build/z88dk-src/z88dk"
export ZCCCFG="$Z88DK_HOME/lib/config"
sh tools/run-screen4-g3-frame-scheduler-probe.sh
sh tools/run-penguinland-runtime-kernel-smoke.sh
sh tools/run-screen4-g3-ring-recovery-probe.sh
```

## Validation boundary and next actions

These tests demonstrate correct transport/scheduling in a **synthetic 35-frame ROM**; they do not demonstrate a production ROM with the full 688-frame scrolling world, genuine Penguin Land terrain physics, or visible player/egg/Cameel interaction. The request to advance R#23 precedes the row upload in the final diagnostic. A later test should combine the scheduler with the **actual 32x110 map and complete scroll**.

Next:
1. Exercise scheduler against real level01 world and scrolling, including dirty-tile mutation and recovery, with VRAM readback across camera movement.
2. Derive tile solidity/diggability from original SMS logic, not visual pattern IDs.
3. Connect source-derived actor-pair, egg and Cameel timer to a deterministic simulation loop.
4. Then target one hardware validation on Panasonic A1-WSX.

## Evidence provenance

All six new files are stored on `main` and verified by matching Git blob SHA-1 to their local tested originals. The pinned DevLab was reused; no toolchain rebuild occurred.
