## Addendum — 2026-11-21: distributed edits and pre-eviction full-ring audit

The sparse bitmap was then tested with **17 edits distributed across three resident rows** (world rows 45, 46 and 47), rather than all on one row. A new host scenario verifies that exactly **three** physical slots are reconstructed, checks all 1,024 ring bytes and confirms that `needs_resync` clears only after the third successful whole-row ACK.

The emulator fixture now supports `SMS2MSX_MUTABLE_SAT_DISTRIBUTED=1` with sparse 32-byte recovery. Both ASCII8 and ASCII16 reproduce **694 frames, 694/694 positive S#2.VR checks, three recovered rows, and zero final PNT/G3/SAT/color errors**. There are two independent, byte-identical repetitions per mapper. The 48-byte result SHA-256 on both mappers is `d8d34bc2f76ff36b58595ef80306250341e825da5182ffcdb60f33bf585d20cf`. Note that final VRAM at camera tile row 86 does not contain rows 45–47; final VRAM integrity alone is insufficient evidence for those edits.

Therefore a **new one-shot mid-session capture** `SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER=1` pauses the emulator as soon as the third selective row has been committed. A Tcl debugger capture records the full 1,024-byte PNT and a four-byte metadata marker; `tools/mapper/verify_sparse_after_recovery.py` independently constructs the expected physical ring from the pinned original WORLD map and all scripted mutations. At camera top **world row 39**, every PNT byte is correct, and the three modified rows are individually checked **before they leave the VRAM ring**. Both mappers independently yielded snapshot SHA-256 `e8f4a1058ae0eb4b18b086edd3b9ba4832d4499ea35b11fbf771425d7a8c82e7`.

Reproducible commands:

```sh
# 694 frames, strict VBlank + final VRAM, two repetitions per mapper:
SMS2MSX_MUTABLE_SAT_DISTRIBUTED=1 SMS2MSX_MUTABLE_SAT_SPARSE=1 \
 SMS2MSX_MUTABLE_SAT_RECOVERY32=1 SMS2MSX_MUTABLE_SAT_REPEAT=2 \
 SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1 \
 SMS2MSX_MUTABLE_SAT_POLICIES=g3default \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh

# Capture at the THIRD recovered row, before camera advances again:
SMS2MSX_MUTABLE_SAT_DISTRIBUTED=1 SMS2MSX_MUTABLE_SAT_SPARSE=1 \
 SMS2MSX_MUTABLE_SAT_RECOVERY32=1 SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER=1 \
 SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
```

Logs SHA-256: distributed two-repetition runs `4cabb45397f81b8991f12f2e384abe1cadb192e3915b3af680373ca929149a24` (capture log: `19113dcd3c7546aba4bdeb0c82c27a9f3df46a8c3d52162bcfd53db74431c3b2`). `sh devlab/validate-local.sh`: **49 host tests PASS**. This confirms functional correctness for the three-row fixture; it is not a proof of real-game CPU budget, uninterrupted display during all future mutation patterns, or physical V9938 timing. No GitHub Actions.

---
# SMS2MSX — Selective PNT recovery, VRAM mid-flight evidence, whole-row VBlank test

**2026-11-21**. Base of work: `main` at `94799b38b10f629789ed8b7c79ee9992267bd8f1`.
All experiments were run **locally** using the existing z88dk 2.5 / openMSX 22.0 DevLab, C-BIOS MSX2, V9938 / 128 KiB VRAM. None was run as a GitHub Action. All five `.github/workflows/` YAML files were checked manual-only.

## Problem and hypotheses

Previously, an overflow of the 16-entry dirty queue mandated rebuilding **all 32 physical PNT rows**. In the diagnostic overflow, the 17 synthetic tile mutations all belong to **world row 45**, so reconstructing 31 unmodified rows wastes VBlank budget and freezes the camera. The preceding 16-byte-per-frame recovery still took 64 VBlank transactions for 32 rows.

**Hypothesis H1:** a 32-bit physical-slot mask can track the touched rows, including a torn row from an interrupted ROW/RECOVERY transaction; the scheduler need only reconstruct marked rows. **H2:** transferring all 32 bytes of a single affected row in **one** VBlank eliminates its intermediate mixed state in the emulator without exhausting that frame's measured VBlank window.

## Implemented option

- `PL_PNT_SPARSE_RECOVERY` compile-time opt-in: adds `resync_slots[4]` to `pl_pnt_dirty_queue`. When the dirty queue overflows, mark each queued resident row and the overflowing cell by its physical ring slot `world_y & 31`. Later edits while resync is active mark their resident row. A partial transaction aborted on a revision mismatch marks the **torn physical slot** and the pending dirty rows, preserving WORLD as authoritative.
- `pnt_ring_recovery` scans only marked rows, clears a slot after its row commits physically, and clears `needs_resync` only when the mask is empty. A revision change restarts preparation without forgetting already marked rows. The camera is frozen while needed; multi-row overflow can still take more frames.
- `pl_pnt_chunk_begin_limited` now permits **8, 16 or 32** bytes. For the synthetic G3 diagnostic, `SMS2MSX_MUTABLE_SAT_SPARSE=1` selects selective recovery and `SMS2MSX_MUTABLE_SAT_RECOVERY32=1` uploads a marked 32-byte row **within a single VBlank**. The 32-byte transaction uses generic prepared `OTIR`; normal eight-byte PNT streaming continues to use the G3-default `OUTI×8`. Both changes are **opt-in**; previous generic and SCREEN5 paths are untouched.
- The emulator fixture now calls banked `pl_pnt_chunk_peek` and prepares stable RAM pointers **outside DI**, reducing VBlank critical-section work. Unused fixed-bank probe code was removed. The runner now rejects fixed code ending at or above `5F00h` as a precautionary layout margin: a prior larger diagnostic ending at `5F93h` failed at startup, but the exact failure mechanism is **not proven**. Validated race32 build ends at `5E61h`.
- Capturing an *intermediate* 16-byte recovery state is a separate one-shot ROM option: `SMS2MSX_MUTABLE_SAT_CAPTURE_MID=1` with `SPARSE=1`, `RECOVERY16=1`. It halts after a specific 16/32-byte write; Tcl captures RAM metadata, 1024 VRAM bytes and screenshot, then terminates. The verifier `tools/mapper/verify_sparse_mid_recovery.py` checks the actual intermediate bytes. The capture-only ROM is intentionally **not** a completion regression.

## Reproduction

```sh
# Single-VBlank whole-row selective recovery, both MegaROM mappers:
SMS2MSX_MUTABLE_SAT_SPARSE=1 SMS2MSX_MUTABLE_SAT_RECOVERY32=1 \
 SMS2MSX_MUTABLE_SAT_POLICIES=g3default SMS2MSX_MUTABLE_SAT_REPEAT=2 \
 SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh

# Interruption after first 8 bytes of a normal ROW; rollback and selected
# recovery. 32-byte recovery itself has no inter-frame partial window:
SMS2MSX_MUTABLE_SAT_SPARSE=1 SMS2MSX_MUTABLE_SAT_RECOVERY32=1 \
 SMS2MSX_MUTABLE_SAT_RACE=1 SMS2MSX_MUTABLE_SAT_REPEAT=2 \
 SMS2MSX_MUTABLE_SAT_POLICIES=g3default \
 SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh

# Capture a genuinely half-written PNT row using 16-byte recovery:
SMS2MSX_MUTABLE_SAT_SPARSE=1 SMS2MSX_MUTABLE_SAT_RECOVERY16=1 \
 SMS2MSX_MUTABLE_SAT_CAPTURE_MID=1 SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 SMS2MSX_MUTABLE_SAT_MAPPERS=ASCII8 SMS2MSX_MUTABLE_SAT_POLICIES=g3default \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh

# Unmodified complete-ring baseline:
SMS2MSX_MUTABLE_SAT_SPARSE=0 SMS2MSX_MUTABLE_SAT_RECOVERY16=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
sh devlab/validate-local.sh
```

## Results (openMSX only)

| Workload | Full 32-row recovery, 16 B/frame | Selective recovery, 16 B/frame | Selective recovery, 32 B/frame |
|---|---:|---:|---:|
| 17 edits on one row, no midflight race | 755 frames | 693 frames | **692 frames** |
| Mid-ROW WORLD mutation, then overflow | 852 frames (two injected races) | 698 frames (two injected races) | **694 frames (one injected ROW race)** |
| VBlank checks for G3-default OUTI×8 | all positive | all positive | all positive |
| Final VRAM PNT 1024 / G3 5760 / SAT / color | exact | exact | exact |

The 32-byte option was repeated twice per mapper on both no-race and one-ROW-race scenarios: **eight emulator runs**, all PASS, zero S#2.VR negative samples and identical raw result and VRAM bytes across repetitions. For the one-race 32-byte scenario, both ASCII8 and ASCII16 48-byte result SHA-256: `87832456b36c8e2bc41826f0b2ac5f19b855ab6e1d7a5377ce4cb2354af6a54c`; PNT SHA-256 `06e9ab9514aced1dc25989b750f73f314e2a6bdf9a0ebbe471760e6cf8f15c92`.

The explicit `OTIR` eight-byte fallback with sparse 32-byte recovery also passed 692/692 on both mappers, with the same VRAM integrity (single reproduction each). The existing **full 32-row** path still passes 755/755 on both mappers. Host `sh devlab/validate-local.sh`: **49 PASS** (including the new real-module sparse recovery test with overflow, torn ROW, concurrent edit during RECOVERY and single-ACK 32-byte row).

**Independent intermediate screenshot/VRAM proof:** at world row 45, physical slot 13, camera row 39, the capture after the *first 16-byte chunk* contains bytes x=0..15 already updated and x=16 still `0x03`, whereas the current WORLD expects `0x70`. This proves a real mixed name-table row can exist between two VBlank writes with 16-byte recovery; because row 45 is within the visible field at camera row 39, an artifact is **plausible**, though screenshot-level pixel visibility was not independently measured. Snapshot SHA-256: `1cf6fb1ebea536d93c96b666003b31076452053f0f9683e353daf23008b02f51`.

Log SHA-256: repeat no-race `4cee109701a7394602e952a2ffdfc8436fd61b32f1d25ee151d38627377c6d84`, repeat race `d58d1d2589bb9bd592178a30641e719a5a343da622ed0c7d79d235a137c670e3`, mid-flight capture `6a23099b48a25e2135339bf263b14121dda1383200348465978b93391345b4b2`.

## Engineering interpretation, risk and next decision

- A single changed row now costs **one recovery VBlank**, compared with 64 for full-ring reconstruction in the prior 16-byte setup. This is a result for this **concentrated one-row synthetic workload**; if edits touch many distinct rows, the cost scales with their number (up to 32).
- A 32-byte PNT transfer is complete before the next displayed frame in the tested emulator mode and avoids the split-row state observed with 16-byte chunks. It does **not prove** compatibility or exact CPU headroom on all physical V9938 hardware, nor cover mid-frame game edits, interrupt contention, PSG, enemy AI, sprite multiplication or collision costs.
- In the 32-byte recovery race test, a normal ROW is still interrupted after eight bytes; there is **no second mid-RECOVERY race injection**, because that recovery executes inside one DI/VBlank transaction. Thus do not compare the 694 frames as though the exact 852-frame two-race workload were identical.
- Optional sparse bitmap assumes all callers latch resync using `pl_pnt_dirty_edit` or `pl_pnt_dirty_force_resync` / scheduler abort; directly assigning `needs_resync=1` without marking slots is unsupported in sparse mode.
- Keep full-ring recovery as a conservative fallback while moving toward production. To validate next: distributed edits across multiple rows, eviction during camera scroll, recovery interruptions, and real Panasonic A1-WSX / V9938 timing. Once real player/egg/Cameel/PSG execute, repeat CPU/VBlank stress measurements. No HUD in Penguin Land, no automatic GitHub Actions.
