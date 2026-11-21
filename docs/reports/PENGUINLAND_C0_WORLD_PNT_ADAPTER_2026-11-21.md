# Agent A — H06 C0 class-plane / WORLD / PNT adapter (2026-11-21)

## Provenance and objective

B H06/H07 were merged in PR #11/#13; Agent A standalone C0 event engine from merged PR #14 is present in main. This change adds a **bounded adapter**, not the game-specific trigger. The static SMS C0 event replaces four 8×8 name words of a 2×2 macrocell through phases with attribute classes **60h, 60h, 60h, 00h, 00h** at effective service ticks 1/17/33/49/65.

The MSX2 runtime currently uses a 32×110 visual WORLD and a 32×32 VRAM PNT ring. A **separate 32×110 logical class plane** is required: SMS source class bytes cannot be inferred from the MSX2 8-bit graphical tile IDs. The caller supplies four independently mapped visual IDs in row-major order. The caller also supplies actual *world* coordinates; a source SMS name address is a 32-row *ring* and is not sufficient to identify the absolute world Y by itself.

New code `terrain_c0_world.h/.c` validates all inputs up front, then applies each of four class changes to the logical plane and enqueues tile edits through existing `pl_pnt_dirty_edit`. The existing PNT scheduler owns physical transfers, revision invalidation and recovery. Return bits distinguish resident queued, nonresident, and recovery-latched edits.

The adapter supports `PL_MUTABLE_BANKED` via bank 4 and `PL_RUNTIME_ABI`. No changes to `level01_playable.c`, graphical assets, solidity table, actor physics, renderer, or animation timing.

## Executed tests

**Local host:** strict C99 with `-Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all`; built with local mirrors of main `world_collision`, `pnt_dirty_queue`, `pnt_frame_scheduler` and the actual main `pnt_ring_recovery.c` implementation. The overflow path was exercised through full ring recovery (32 row transfers), and all 1,024 physical ring bytes matched authoritative WORLD after acknowledgment. PASS: invalid requests leave both planes and queue unchanged; five phases produce 20 committed PNT writes with four distinct visual IDs per phase and correct logical classes; four edits to nonresident rows modify WORLD only; full dirty queue latches resync without dropping the authoritative WORLD edits. Test source SHA-256: `9dc9b8476402d1352d15f162367f5679a9c54de6c1ebc5245f6dd81b7479f9c5`.

**z88dk 2.5:** `zcc +msx -c` of `terrain_c0_world.c` PASS; second pass with `-DPL_MUTABLE_BANKED` PASS, banked object 3628 bytes. The header declares `PL_RUNTIME_ABI` so the 16-bit banked call ABI is visible to consumers.

**Actual local openMSX:** z88dk 2.5 built a standalone 16,384-byte ROM2 including `terrain_c0_event.c`, `terrain_c0_world.c`, `world_collision.c`, `pnt_dirty_queue.c`, and `test_terrain_c0_world_rom.c`; SHA-256 `b8e1a8c3f4fd655bf047de2b58ca8b9bee877ada28fffd292eb77f42389d004e`. openMSX 22.0 on built-in **C-BIOS_MSX2** after 5 simulated seconds read decimal RAM D800..D804 `165 5 20 0 68` (hex `A5 05 14 00 44`): PASS marker, five phases, 20 world revisions, logical class 00 and final visual ID 44. Independently repeated with portable `tests/terrain_c0_world_smoke.tcl` via environment `SMS2MSX_C0_RESULT_FILE`.

### Commands for exact checkout

```sh
cc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all \
 -Igames/PenguinLand/runtime \
 games/PenguinLand/runtime/{terrain_c0_event,terrain_c0_world,world_collision,pnt_dirty_queue,pnt_frame_scheduler,pnt_ring_recovery}.c \
 tests/test_terrain_c0_world.c -o /tmp/test_c0_world
/tmp/test_c0_world
zcc +msx -c -DPL_MUTABLE_BANKED -Igames/PenguinLand/runtime \
 -o /tmp/terrain_c0_world.o games/PenguinLand/runtime/terrain_c0_world.c
zcc +msx -subtype=rom2 -create-app -Igames/PenguinLand/runtime \
 -o /tmp/c0_world_smoke tests/test_terrain_c0_world_rom.c \
 games/PenguinLand/runtime/{terrain_c0_event,terrain_c0_world,pnt_dirty_queue,world_collision}.c
SMS2MSX_C0_RESULT_FILE=/tmp/c0_world_result.txt \
 openmsx -machine C-BIOS_MSX2 -cart /tmp/c0_world_smoke.rom \
 -script tests/terrain_c0_world_smoke.tcl
```

## Evidence boundaries and next integration

- Host tests use local source mirrors because direct `git clone` is blocked by container DNS; the actual content of `pnt_ring_recovery.c` was mirrored and executed, though the entire main checkout was not available. Repeat tests against exact main checkout during integration review.
- The ROM2 smoke runs actual Z80 adapter code, but only the **nonresident** path: PNT writes and the VDP are not tested in that smoke. Resident scheduler was validated by host tests only.
- The current source does not supply the source-ROM→world-position adapter or a verified visual tile conversion. Those are prerequisites before wiring into gameplay.
- Do **not** use graphical tile IDs as logical collision classifications or claim Button-2 trigger semantics. B pending PR #17/#18 identify a different temporary overlay mechanism (90/B0 classes), not equivalent to H06 C0 destruction.
- Do not claim a Penguin Land MegaROM test or original SMS dynamic frame trace. No GitHub Actions triggered, no ROM assets committed.
