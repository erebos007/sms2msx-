# SMS2MSX — openMSX VRAM proof of sparse recovery at PNT slot rollover

**Date:** 2026-11-21. **Base commit:** `6bdb70e174ed9f29076f38e019461f1e98bb3163`. No production runtime logic was modified; this commit adds a compile-time diagnostic path to the existing mutable G3/SAT MegaROM, a one-shot openMSX capture, and an independent PNT verification script.

## Objective / hypothesis

At camera top tile row **31**, the next streamed WORLD row **63** maps to the *same physical PNT slot 31* as the outgoing world row 31. The normal ROW upload spans four 8-byte pieces. If a WORLD mutation happens after the first piece, that physical slot contains a mixture of incoming row 63 and outgoing row 31. An explicit `pl_pnt_chunk_abort` + `pl_pnt_frame_abort_partial` should restore the outgoing row and all other affected resident slots before allowing the camera to advance.

**Prediction:** Immediately after sparse recovery, but **before retrying incoming ROW 63**, the entire physical 32×32 ring matches WORLD rows 31–62; the edit to WORLD row 63 remains authoritative in RAM yet is **not present** in physical slot 31.

## Diagnostic sequence

Compile with `SMS2MSX_TEST_SLOT_ROLLOVER` and `SMS2MSX_CAPTURE_SLOT_ROLLOVER`, selected through `SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT=1` in the existing MegaROM runner, plus `SPARSE=1` and `RECOVERY32=1`.

1. Advance the normal SCREEN4/G3/SAT machine to camera top tile row 31. Initiate normal eight-byte ROW stream for incoming row 63 into physical slot 31; acknowledge only the first 8 of 32 bytes.
2. Inject three synthetic edits: world row 31 x3 → `0x91` (outgoing resident row), world row 63 x4 → `0x92` (incoming not-yet-resident row), and world row 36 x7 → `0x93` (another resident row).
3. On next frame, detect changed `dirty.revision`, abort and mark resync for the torn physical slot and pending resident edits; freeze camera at world row 31.
4. Reconstruct exactly **two** unique physical PNT slots with 32-byte RECOVERY uploads (the outgoing edit and torn incoming upload alias the same slot). No premature ROW63 stream commit.
5. After the second recovery commit, write marker `0x6e` at RAM `D828h`; halt the diagnostic ROM. Tcl captures 1,024 PNT bytes and four bytes of metadata, then exits.
6. `tools/mapper/verify_sparse_slot_reuse_capture.py` independently reconstructs the expected ring from the pinned `screen4_g3_pnt_world.bin`, applies those three edits to the *WORLD* map, and verifies all 1,024 physical PNT bytes. Explicit checks confirm outgoing row 31 x3 and other resident row 36 x7 are current; the future row 63 x4 is **not** displayed in the aliased physical slot.

The capture-only ROM is not a completed gameplay/scroll benchmark and deliberately does not produce the usual final 48-byte result signature. It must not be included in a production ROM.

## Reproduction

```sh
SMS2MSX_MUTABLE_SAT_SPARSE=1 \
 SMS2MSX_MUTABLE_SAT_RECOVERY32=1 \
 SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT=1 \
 SMS2MSX_MUTABLE_SAT_REPEAT=2 \
 SMS2MSX_MUTABLE_SAT_POLICIES=g3default \
 SMS2MSX_MUTABLE_SAT_MAPPERS='ASCII8 ASCII16' \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
```

All four runs (**ASCII8/ASCII16 × two repetitions**) **PASS** the independent physical PNT audit. Each snapshot is byte-for-byte identical:

- **Snapshot SHA-256:** `e5d4f809c59c5aa0ff5836733488266121c3fc79ba4e495c4314dbf9bfae31d1`.
- **Physical PNT:** 1024/1024 bytes correct.
- **Camera top:** 31.
- **Recovered rows:** 2.
- **Incoming row 63:** not prematurely substituted for outgoing row 31.

The original combined MegaROM non-regression was then **rebuilt and rerun** with no slot-capture options: `SPARSE=1 RECOVERY32=1 DISTRIBUTED=1` on ASCII8 and ASCII16; both report **694/694 positive S#2.VR checks**, zero PNT/G3/SAT/color mismatch, matching result SHA-256 `d8d34bc2f76ff36b58595ef80306250341e825da5182ffcdb60f33bf585d20cf`. The independent host suite now contains **50 PASS**.

Hashes of raw verification logs:
- Capture repeat matrix: `0426491d44174fca1c29a923f96c90f08094ff815976222aea54f0d4d7f34daf`.
- Non-regression emulator matrix: `c0a2fbe817a04c306e2fdc82bab04a84b384e8d0278abd9969c4bf43cfc29c0b`.
- Host validation: `9c596d8bee5f526cd89805eb0c4c4e5a107a9c711c52e198f030116bfcb0d143`.

## Interpretation and remaining limits

This supports with **high confidence (for the emulated configuration)** the correctness of restoring the outgoing physical row after a torn incoming stream at a slot boundary. The previous host-only slot-reuse regression is now independently corroborated by openMSX debugger VRAM data.

It does **not** prove the same transient pixels can never be displayed before recovery; during the interrupted 8-byte ROW, a physically mixed VRAM slot exists. It does not prove that 32-byte OTIR writes or 8×OUTI writes meet timing on a physical V9938 in all states. Nor does it include the costs of PSG, enemy AI, collision, gameplay animations or compound multicolor sprites.

**Next discriminating step:** instrument the **pre-abort** snapshot to show the mixed physical slot and establish whether it can be in the visible raster, then consider a shadow-buffer/offscreen timing strategy. Add CPU budget and real penguin/egg/Cameel behavior once the critical region's integrity policy is established.

**CI:** All five workflows are manual-only. No GitHub Actions were invoked.
