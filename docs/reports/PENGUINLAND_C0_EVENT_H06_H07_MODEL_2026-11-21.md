# Agent A — C0 event model H06/H07 (2026-11-21)

## Scope
Based on pending B PR #11 (H06) and #13 (H07), source-ROM-static findings: three-probe C0 gate, 2x2 name-word destination alignment, and service-driven class transitions C0→60→00. These PRs are not merged at preparation time; verify before enabling.

Standalone `terrain_c0_event.h/.c` implements:
- H07 class gate from `(X−5,Y)`, `(X+5,Y)`, `(X,Y)`, including the equal-90h exception.
- H05/H06 name-byte address alignment `L &= BCh`.
- A **single-slot** timer/tag model producing class 60h at effective service ticks 1,17,33 and class 00h at 49,65; slot cleared at service 81.
- Out-parameter API for transition results, compatible with z88dk's classic C ABI.

## Local tests (performed)
```sh
gcc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds \
  -fno-sanitize-recover=all -Igames/PenguinLand/runtime \
  games/PenguinLand/runtime/terrain_c0_event.c \
  tests/test_terrain_c0_event.c -o /tmp/sms2msx-c0-test
/tmp/sms2msx-c0-test
# PASS H06/H07 C0 gate, 1024 address alignments, 81 serviced ticks
zcc +msx -c -Igames/PenguinLand/runtime -o terrain_c0_event.o \
  games/PenguinLand/runtime/terrain_c0_event.c
# PASS; 3884-byte object, empty compiler log
```
The initial by-value C struct return failed in z88dk; replaced with a caller-provided out-parameter and then both tests passed.

Local validated source hashes are recorded in the accompanying ZIP artifact. Comment-only formatting differs in GitHub-authored copies, so the local hashes are **not** asserted as hashes of the GitHub blobs.

## Boundaries
This is **not** wired into `level01_playable.c`, and therefore does not change current gameplay, WORLD, PNT, sprite data or VDP. No original SMS executable test was performed by A. It does not implement full original five-slot queuing/deduplication, random phase-1 artwork, original input gates or class/scroll mapping. A paused ISR is modelled by *not* invoking service; effective service ticks must not be equated with displayed frames. E0/C19C behavior must be supplied by the class-query adapter.

The exact `main` MegaROM could not be rebuilt here: direct GitHub clone from the container failed DNS resolution. An earlier separate z88dk ROM2 smoke was validated with openMSX, but it is not Penguin Land.

## Next
1. Review H06 PR #11 then H07 PR #13 before integration.
2. Obtain actual input/state and dynamic terrain traces on original SMS (Issue #4).
3. Map verified class changes into a mutable logical plane, then hook existing WORLD/PNT dirty updates and validate an interactive ROM under openMSX.
4. Maintain both ASCII8 and ASCII16 and do not trigger GitHub Actions.

## Machine-level smoke, executed after initial report
- z88dk 2.5 linked a standalone ROM2 of 16384 bytes including `terrain_c0_event.c`.
- ROM SHA-256 `80ba23f4ffd01410d2968b13256478bae0f5ec521d1c25af395776b4dcf03945`.
- openMSX 22.0 with integrated `C-BIOS_MSX2` machine, 4 seconds simulated: debugger reads RAM D800..D803 = decimal `165,0,1,5` (hex `A5 00 01 05`).
- Interpretation: success marker, final class 00h, last phase 1, five transition writes.
- The project-local `C-BIOS_MSX2_64K` profile was not mounted in this session; this run deliberately used built-in `C-BIOS_MSX2`.
- Source harness, Tcl and generated ROM are retained in the v2 session archive. This does not establish Penguin Land MegaROM behavior or original SMS physics.

## Follow-on integration test (Agent A; 2026-11-21)
Coordinator has merged B PR #11 (H06) and #13 (H07) into `main`. Their source-level handoff is therefore no longer a pending-review dependency.

Host test added in this branch: `tests/test_c0_pnt_scheduler.c`. Recreates an artificial 2×2 WORLD tile block whose **logical** class follows the C0 service phases; distinct synthetic visual tile IDs flow via existing `pl_pnt_dirty_edit` and `pl_pnt_frame_prepare/commit`. No actual ROM asset map or class→graphics conversion is implied.

Two local GCC strict/UBSan validation paths PASS:
1. `terrain_c0_event.c` + `world_collision.c` + `pnt_dirty_queue.c` (preexisting main logic mirrored for the local test): five phase changes, 20 synthetic PNT ring writes, four nonresident WORLD edits, revision 24. Executable SHA-256 `8d4ed7c481889562335ad4362f46d9c833d19df4c699904456ac843638ae374c`.
2. The same components + a local mirror of `pnt_frame_scheduler.c` (normal dirty path) and test-only stub for the *unused* recovery branch: five phase changes, 20 committed DIRTY transactions, four nonresident edits, revision 24. Executable SHA-256 `cdedaa3f694c6d6444d55d0c64a5df0c877e4252126285ee78a6af1788a262de`.

**Validity limit:** modules were manually mirrored from GitHub `main` because container Git DNS is unavailable; compilation against an exact checkout and the actual ring-recovery implementation is still required for full reproducibility. VDP output was simulated with a 1024-byte RAM ring. This is neither a z88dk MegaROM build nor a real openMSX/Penguin Land integration. The test in the PR must be run on an exact checkout during review. No GitHub Actions were triggered.

The current PR is reviewable as a **standalone feature/model and synthetic regression**, not as a finished brick mechanic. Hooking the original asset/class adapters and real gameplay is future work.
