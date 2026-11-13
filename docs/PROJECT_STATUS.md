# Project Status

Last updated: 2026-11-13

## Reference environment

- Target: MSX2 with Yamaha V9938 and 128 KiB VRAM.
- Reference machine profile: Sony HB-F1.
- Toolchain: z88dk 2.5, built from the archived source distribution.
- Emulator: openMSX 21.0, with the Sony HB-F1 machine profile and system ROMs restored from checkpoint v15.
- Reproducible local validation: `tools/validate-toolchain.sh`.
- Reproducible SCREEN 5 diagnostic: `tools/run-screen5-probe.sh`.

## V9938 backend

Source files:
- `src/backend/msx2/vdp.h`
- `src/backend/msx2/vdp.c`
- `tests/vdp/v9938_vram_probe.c`
- `tests/vdp/v9938_screen5_coord_hmmm_probe.c`

The backend is an initial direct-port prototype. It provides register writes, status reads, 17-bit VRAM pointer setup, byte reads/writes, and a provisional SCREEN 5 setup.

### Validation results

**Toolchain validation: PASS**
- Z80 assembler byte comparison.
- MSX2 C compile/link.
- V9938 backend and diagnostic ROM builds.
- 16 KiB ROM2 image size checks.
- openMSX Sony HB-F1 initialization and ROM2 cartridge load.

**SCREEN 5 coordinate/HMMM probe: PASS in openMSX 21.0**
- CPU-side VRAM readback: 8/8 signatures exact.
- HMMM copies: 8/8 signatures exact.
- X coordinates: 0, 2, 4, 6, 8, 10, 240, 248.
- Source Y=256 (page 1), destination Y=32 (page 0).
- HMMM NX=2 dots, NY=1.
- Result block status: 5Ah.
- Physical Sony HB-F1 validation: not performed.

Full method and hashes: [SCREEN 5 coordinate probe v1](research/SCREEN5_COORDINATE_PROBE_v1.md).

## Unresolved technical issue

The coordinate probe confirms the expected SCREEN 5 G4 byte mapping and HMMM coordinate mapping at the tested positions. It does not resolve the earlier atlas discrepancy: bank2:0004h matched a repeated motif at atlas byte-column 8 (pixel X=16), while the original command used SX=8 (pixel X=8).

Do not modify the atlas plan or attribute the issue to HMMM before auditing the full atlas upload and pointer initialization.

## Penguin Land code analysis

Research journal v28 identifies:
- C115h as previous input state, C113h as current input state, and C114h as the intersection/held state.
- C17Dh as a software restart/return-to-initialization request.
- Routine 2B96h as a conditional countdown-to-decimal-display service; the counter's semantic unit and exact cadence are not yet established.

Remaining analysis includes input-mask consumers, C2A7h writers, the consumers of C90Bh/C94Bh, and the conditions controlling C110h.

## Immediate priorities

1. Read back the complete 6144-byte atlas from bank 2 and compare it with the upload stream.
2. Trace the atlas upload pointer and reconcile source origin with HMMM SX.
3. Rerun the complete 64-command band0 comparison with a 0x80 row stride.
4. Continue the ROM control/input trace and add regression tests.
