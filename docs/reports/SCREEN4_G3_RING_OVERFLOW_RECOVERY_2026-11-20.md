# SCREEN4/G3 — bounded PNT ring overflow recovery (2026-11-20)

## Baseline and decision tree

Base main at start: `90d92ad84c2e36606424561578d449f2b2722748`. The already validated 32x110 world / 32x32 ring, 688-frame scroll and dirty-cell scheduler remain untouched. Original tests were not needlessly repeated.

At `pnt_dirty_queue` capacity 16, the 17th distinct resident edit changes the authoritative world map, latches `needs_resync=1` and blocks the normal flush. Next decisions:
1. If no overflow, continue existing dirty-cell staging.
2. If overflow, begin a 32-row pass at the current top world row; prepare each 32-byte transfer outside VBlank, perform one `z80_otir` row upload inside VBlank, commit that row after successful physical upload. Freeze camera and world edits for fastest convergence.
3. If the world is edited or scroll row changes during the pass, discard progress and restart from row zero using current WORLD data. A mutation **between prepare and commit** invalidates the commit.
4. Only after 32 successful uploads at the same scroll row and mutation revision, clear `needs_resync` and resume normal queuing. Do not clear the latch on a partial pass.

## New source and invariants

- `games/PenguinLand/runtime/pnt_ring_recovery.c/.h` introduces `pl_pnt_ring_recovery_prepare` and `pl_pnt_ring_recovery_commit`. A 32-byte source row plus VRAM address `0x8000+((world_y&31)*32)` are staged outside VBlank. Rows 110..117 use zeros.
- `pnt_dirty_queue` now records a 16-bit mutation revision incremented for every valid world tile edit, even while `needs_resync` is latched, so the recovery pass can detect concurrent changes. `pl_pnt_dirty_reset` initializes this revision to zero.
- No direct VDP calls in the recovery module. `commit` may be called only after the prepared row has been physically uploaded successfully. The caller must not perform edits or scroll during the critical preparation-to-upload section. The current ROM test keeps scrolling fixed; integration into gameplay scheduler remains pending.
- This mechanism is conservative: a pass restart after an edit or scroll change can cost another 32 frames. Recovery convergence requires eventually quiescent inputs. Production must either freeze simulation/camera or manage such restarts explicitly.
- The revision is 16-bit; a pathological full wrap of 65536 edits between checks is outside the current test coverage.
- The ring can contain partially updated rows *during* recovery. The caller may keep display blanked or freeze gameplay as appropriate; visual transition policy remains unimplemented.

## Local validation

Host regression `tests/test_penguinland_pnt_ring_recovery.py` compiles actual C modules with GCC `-std=c99 -Wall -Wextra -Werror -fsanitize=undefined` and verifies:
- 17th resident edit latches overflow without corrupting world;
- exactly 32 commits are required for full recovery, and all 1024 physical PNT bytes then match WORLD;
- an intervening world edit restarts the pass and updated data is present;
- scroll changes invalidate earlier work and stale scroll commits are refused;
- bottom world rows beyond 109 are zero-filled at scroll row 86;
- no recovery runs without overflow.

`sh devlab/validate-local.sh` **45/45 PASS**.

A dedicated ROM2 `tests/vdp/screen4_g3_ring_recovery_probe.c` linked with z88dk 2.5 and ran in openMSX 22.0 C-BIOS MSX2 (V9938, 128 KiB VRAM):
- Exactly **16,384-byte ROM2**, 17 edits trigger overflow, one 32-byte `OTIR` row transfer per VBlank for 32 frames.
- **32/32 VR status S#2 bit 6 high after the row transfer** and **32/32 high after SAT X updates**.
- Re-read all 1024 bytes of PNT with **zero mismatches**, confirm final SAT X=131, `needs_resync=0`, queue count=0, recovery inactive.
- Exact 13-byte result: `a55a00002001000020208300c8`.
- ROM SHA-256: `61bfb20b40375abcc68ea53f707b6f0aa87aa2d7c73e5f098ca389fae9de58d6`.
- Result SHA-256: `da9f89248e3cbfac2ae091e88ea14e3a2e1bc6cea32116fb1b724c5878221cc2`.
- Previous 18-byte runtime-kernel ROM smoke still PASS; new ROM SHA-256 `dbb0640a992c454f2fac449b41edbf72972c213dfef32fa4d26f642c8ed8f67e`, unchanged 18-byte output SHA-256 `3c158d72cb450a0791aba577d6dbcae6501ccb1bcca8c46b5e523e2d443785c4`.

## Reproduction

```sh
sh devlab/validate-local.sh
# If the pinned full z88dk source build is used (rather than installed prefix):
export Z88DK_HOME="$PWD/.tools/build/z88dk-src/z88dk"
export ZCCCFG="$Z88DK_HOME/lib/config"
sh tools/run-screen4-g3-ring-recovery-probe.sh
sh tools/run-penguinland-runtime-kernel-smoke.sh
```

Sources SHA-256:
- `pnt_ring_recovery.c`: `aaf8a8648d580483170d3f3a2d3d3b69f541332e6b1f453c6d18f38990e83585`
- `pnt_ring_recovery.h`: `f70cef5c11146412f8e914aa27a8ce922ed0ccede6403c951f6bc530dc325b42`
- `pnt_dirty_queue.c`: `18ae50339be4b8f9524ebe4ccacb21f8d8d4a352acea9f225c61286ee25471dc`
- `pnt_dirty_queue.h`: `5606c33367c40db429520ec340342bf863046b6984555cf010b71445163c5111`

All eight modified/new remote files were checked against corresponding local Git blobs, exact byte equality. No GitHub Actions triggered.

## Limits and next work

The S#2 VR flag proves only that the observable vertical blank/border state is still active at checkpoints; it is **not** a precise CPU cycle budget or a hardware timing margin. The 32-frame stress test is a diagnostic, not a playable renderer. Existing streamer still needs actual overflow recovery sequencing integration; the code modules are ready but not attached to the game's normal frame loop. Original SMS terrain solidity/diggability and egg physics remain unproven. Do not infer them from visual PNT indices.

`devlab/doctor.sh`: the toolchain and openMSX probes PASS; complete doctor FAIL solely due to missing Gearsystem executable at the expected `.tools/gearsystem-3.9.25` in this workspace. No rebuilding or installing redundant toolchains was attempted.

Next: integrate the repair and dirty scheduler into a single production SCREEN4/G3 frame update, then derive real brick mutation triggers from SMS disassembly and link player/egg/Cameel state. One targeted Panasonic A1-WSX test when the emulator gameplay prototype is stable.
