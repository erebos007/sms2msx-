# SMS2MSX — Atomic G3 VDP transactions and full-screen sprite SAT D8h

**Date:** 2026-11-21. Initial remote `main`: `bcd22419dd16516746c245656779b945ad5b4bc7`. All work was done locally with pinned z88dk 2.5 and openMSX 22.0, C-BIOS MSX2 / V9938 128 KiB VRAM. **Zero GitHub Actions invoked.**

## Objective and abnormal observation

The existing 128 KiB ASCII8/ASCII16 MegaROM had passed a 720-physical-frame full-level scheduler with mutable 3520-byte WORLD, 86 streamed PNT rows, 3 dirty writes and 32 recovery rows, but the complete 5760-byte G3 pattern/color VRAM readback had been validated only in a separate ROM. Add that final check to the *same* 720-frame ROM, use independent openMSX VRAM debugging, and resolve any graphics discrepancy.

An exploratory unguarded ASCII16 run produced a real 16-byte hole at **VRAM 6170h–617Fh**, all zero where 15 source bytes were nonzero. It was independently confirmed with `debug read_block VRAM` (not just the Z80-side audit). The likely cause was maskable interruption during the non-atomic graphics uploader's VDP address/data sequence. This remains a **strong hypothesis**, not an interrupt trace proving causation.

**Remediation:** keep each graphics 16-byte payload staged through bank-3 code into RAM *outside* the critical section. Enclose only the VDP address selection and 16-byte upload inside `DI/EI`. Apply the same short transaction protection to each 16-byte graphics readback. Do not replace the validated dirty-queue/scheduler code or move bank switching inside VBlank.

## Emulator test: genuine 128 KiB MegaROM (repeated twice)

Source files:
- `tests/vdp/screen4_g3_megarom_mutable_gfx_readback_probe.c`
- `tests/vdp/capture_megarom_mutable_gfx_readback.tcl` (polls final completion marker at D81Ch; captures 29-byte RAM result and two full 8 KiB independent VRAM images)
- `tools/mapper/run_level01_banked_mutable_gfx_readback.sh` (builds both mappers from repo-tracked original assets and independently verifies VRAM with the source bytes)

Command: `sh tools/mapper/run_level01_banked_mutable_gfx_readback.sh`.

| Metric | ASCII8 | ASCII16 |
|---|---:|---:|
| ROM size (actually linked) | 131072 | 131072 |
| Pixel advances / physical VBlank frames | 688 / 720 | 688 / 720 |
| Streamed / dirty / recovery PNT writes | 86 / 3 / 32 | 86 / 3 / 32 |
| S#2 VR after PNT and SAT | 720/720 each | 720/720 each |
| Final PNT ring (1024 bytes) | 0 errors | 0 errors |
| G3 pattern/color sections (5760 bytes), Z80 audit | 0 errors | 0 errors |
| G3 sections, independent emulator VRAM audit | 0 errors | 0 errors |

**Both runs reproduced identical ROM and result SHA-256**:
- ASCII8 ROM: `0c0794f36d5a5aff2f62fb8037d254e99d39418623e705a642fe10cb2a655d1d`
- ASCII16 ROM: `677c462cd97e12e7a529488392c74ecf24826fafa787833baf20f6c4ed6b0f35`
- Both 29-byte results: `3d59ecd80b034ed6e47a38a0a3b2ed835f38db6d0393ddc260c86985f6c07e1f`
- Exact result: `a55a0000b002d00256032015d002d0025600000070cb0000000000007e`. The last byte `7E` is a write-after-audit completion signal, preventing premature emulator captures.

## Real sprite-2 SAT terminator experiment (no HUD)

`tests/vdp/screen4_sprite_sat_terminator_probe.c` with screenshot Tcl and `tools/run-screen4-sprite-sat-terminator-probe.sh` builds **nine real 16 KiB ROM2 images**: raw SAT first-sprite Y `D7h` / `D8h` / `D9h` crossed with full-screen R#23 = `0`, `192`, `255`. A second 16×16 sprite at raw SAT Y=95 (world Y=96) and X=120 remains visible at all three R#23 offsets when the preceding sprite's raw Y is `D7h` or `D9h`, but **disappears** for `D8h`—even when it would otherwise be well inside the active raster.

Screenshot sampling in openMSX raw PNG (320×240) at screen X=154, Y=`24+((96-R23)&255)+4`:
- `D7h`/ `D9h`: RGB (255,255,255), sprite #2 displayed.
- `D8h`: RGB (43,43,255), matching background, sprite #2 suppressed.
- Same outcome at R#23=0, 192 and 255. Screenshot comparison and nine ROMs are stored in the incremental local handoff archive, not in source Git.

The SAT proof is based on **actual rendered screenshots**, not just a PNT/SAT register read. A deliberate terminal `D8h` is placed *after* the last active sprite. The full-screen experiment uses **no HUD and no R#19 line interruption**; that remains an optional framework extension for other games.

## Framework protection primitive

`src/backend/msx2/sprite_sat.{h,c}` exports `sms2msx_sat_fullscreen_world_y()`: map absolute world top-left Y to **raw SAT Y = (worldY-1) modulo 256**, because hardware R#23 already scrolls sprites. The function **rejects** the sentinel `D8h` instead of silently nudging sprites. The only forbidden positions within the 880-pixel first-level world are world Y=217, 473 and 729; the actor renderer must decide whether to clip, shift 1 px, or use another explicit policy. Never assume raw `D9h` is permanently offscreen.

`tests/test_msx2_sprite_sat.py` checks all 880 first-level Y positions, the three excluded positions and all 256 R#23 scroll offsets for representable positions. `sh devlab/validate-local.sh`: **46/46 PASS**; local log SHA-256 `fe219fa6e76707c4985825ac22e043dfab7752e6242bb3296bf8ba40076e1f33`.

## Remaining limitations and next work

1. Interrupted address/data transaction is **most probable** explanation of the original 16-byte hole; no cycle-accurate IRQ trace yet. Audit other unguarded VDP transactions (notably initial VRAM PNT and sprite writes) before production gameplay.
2. Two complete repeated emulator runs establish reproducibility for this environment, not physical V9938 hardware timing margins. S#2.VR checkpoints are not CPU T-state budgeting.
3. SAT screenshots establish `D8h` termination, not a finished multi-actor renderer. Implement active-list packing, one explicit final terminator, sprite priority/line saturation and exact-vs-approximate Y policy before integrating egg/Cameel.
4. Real SMS terrain solidity/digging/egg/Cameel semantics remain to be derived from disassembly/trace rather than invented from visual tile indices.
5. Keep all GitHub Actions manual-only; all builds run in the DevLab. Retain only one targeted Panasonic A1-WSX hardware test when the gameplay ROM is representative.
