# SMS2MSX — Concurrent WORLD revisions during chunked PNT transfers

**2026-11-21; baseline** `dc9d25f9b93dd00155e94ecc8f7bee81cc8e0ed2` on `main`. This is a **locally validated** safety fix for the mutable SCREEN4/G3 MegaROM test, not an optimized production recovery algorithm. **No GitHub Actions run intentionally; all five workflows were checked manual-only before committing.**

## Problem and hypothesis

The 820-frame mutable SAT+G3 regression intentionally deferred tile edits while an 8/32-byte PNT upload was pending. A concurrent WORLD mutation increments `dirty.revision`; the old probe then failed, but a partially overwritten physical ring row remained. Silently committing such a stale row or merely discarding the pending flag would violate synchronization between WORLD and VRAM.

**Hypothesis:** aborting the chunk snapshot and scheduler pending transfer, marking `needs_resync=1`, and restarting a complete 32-row recovery while holding the camera at its last committed position preserves the authoritative WORLD data and eventual VRAM coherence.

## Implemented contract

- New `pl_pnt_frame_abort_partial(scheduler, dirty)` in `pnt_frame_scheduler.{h,c}` clears pending and invalidates the recovery cursor, latches `dirty.needs_resync`, but **does not clear dirty edits or advance the camera**. This is a conservative safety policy: any partial PNT upload can force a 32-row rebuild.
- Caller aborts `pl_pnt_chunk_upload` before invoking that function; the banked scheduler call remains **outside DI/VBlank**. Caller re-prepares the recovery transaction against the latest WORLD revision.
- In `screen4_g3_banked_mutable_sat_chunk_probe.c`, any revision mismatch uses the new path instead of returning an error. `SMS2MSX_TEST_REVISION_RACE` enables two deterministic injections, each after the **first** 8-byte chunk: one in a streamed ROW, another when the overflow recovery has already advanced 16 rows.
- The runner accepts `SMS2MSX_MUTABLE_SAT_RACE=1` (default **0**, preserving the original regression). The independent openMSX VRAM verifier checks the new completion signature, counter expectations, and resulting ring, G3 patterns/colors, SAT and color slots. The original baseline still runs with `RACE=0`.
- `tests/test_pnt_partial_revision_recovery.py` exercises the real C scheduler/chunker/dirty/recovery modules on the host with GCC `-fsanitize=undefined`; it tests a mid-row revision change, full recovery (32 rows x four chunks), no premature camera movement, and interruption of the recovery itself.

## Protocol and results

Development environment: existing DevLab, z88dk 2.5, openMSX 22.0, C-BIOS MSX2, V9938 128 KiB VRAM; no new installations. The exact commands are:

```sh
SMS2MSX_MUTABLE_SAT_RACE=1 SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 SMS2MSX_MUTABLE_SAT_MAPPERS='ASCII8 ASCII16' \
 SMS2MSX_MUTABLE_SAT_POLICIES='otir outi8' \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
SMS2MSX_MUTABLE_SAT_RACE=0 SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 SMS2MSX_MUTABLE_SAT_MAPPERS='ASCII8 ASCII16' \
 SMS2MSX_MUTABLE_SAT_POLICIES='otir outi8' \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
sh devlab/validate-local.sh
```

**Concurrent-revision scenario:** all four mapper/policy combinations **PASS**. Each completes **1012 physical frames, 688 pixel scroll steps, 86 streamed rows, 80 completed recovery rows, 23 WORLD edits, 2 single-cell dirty uploads and 9 D8 exclusions**. The 80 recovery rows comprise 32 for the aborted early ROW, 16 already finished before the second injected edit, then 32 on restart. `S#2.VR=1012/1012` for all four runs. Z80 checks report zero errors. Independent debugger VRAM checks report **0/1024 PNT** and **0/5760 G3** mismatches, with SAT and 48 sprite-color bytes exact. The recorded 48-byte result SHA-256 was identical in all four runs: `dab4f97b089e06122d7775f669c8c0c316715f66073bd27bf88136c7e4b4c19c`.

**Original regression:** four more independent runs, RACE=0, all **PASS** with 820 physical frames, original 86 streamed / 32 recovered / 3 dirty transfers and **0 PNT/G3/SAT/color mismatches**. The updated build's `S#2.VR` was 820/820 for all four combinations (code layout changed, so this does not invalidate the earlier baseline showing two negative samples in ASCII8 OTIR). Result SHA-256 for these local runs: `6a70fe4a9ead05e0b0533882a9ff0da1e29f29e0f0733dd5f3be4509b98c9166`.

- Host suite: **45 PASS** (`sh devlab/validate-local.sh`); new dedicated scheduler test PASS; `pnt_frame_scheduler.c` compiles under z88dk 2.5 with `PL_MUTABLE_BANKED`.
- Log SHA-256: race matrix `d19af656a11d0df41dbd1bf422c5e6c81b42278330b0494b7e64fc47416702b0`; baseline matrix `3710a62cbbe46563ecb43cceea3af67ed8a73eba3fb2f6f9dba4e8df0cd13f5e`; host validation `a1dc7374eb8b8d41829bd09ec5601a6b35469f8d6839185d365fab9e5df6dc21`.
- DevLab doctor PASS when its already bundled SDL3/sndio library directories are exported in `LD_LIBRARY_PATH`, without any system installation. No physical V9938 run.

## What this does NOT establish

1. It proves **eventual ring coherence in the tested scenarios**, not that partially reconstructed visible rows are never briefly displayed. Real gameplay must consider dirty visible rows, raster timing and temporary visual artifacts; the screen-blank/freeze or shadow-ring strategy remains to be chosen.
2. Rebuilding 32 rows after every torn transfer is expensive: the injected scenario took **192 additional frames** over the 820-frame baseline, i.e. 1012 total. In production, limit transaction invalidations or design coalescing, priority, and/or a shadow/staged recovery. No assumption that the future sound, enemy AI, collision and multicolor-sprite costs fit the remaining CPU budget.
3. The race probe introduces edits to world rows 5 and 45, which are no longer in the **final 86..117 ring**. The end-of-run VRAM comparison alone does not prove those edited bytes were visible at their earlier resident positions. The dedicated host simulation verifies the byte written after mid-row recovery. Future emulator runs should capture intermediate PNT snapshots after resynchronization.
4. `OTIR` remains default; `OUTI×8` experimental. No hardware port pacing guarantee.

**Next action:** measure/implement shorter and/or nonblocking recovery while preventing visible partial-row artifacts, add intermediate VRAM checks for concurrent edits, then proceed to authentic actor collisions/gameplay. Preserve both existing 720-frame baseline and 820-frame combined regression. No HUD in Penguin Land. Ordinary commits to `main` are expected; Actions remain manual-only.
