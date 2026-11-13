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

The initial direct-port backend is built and its basic VRAM read/write path is validated in openMSX. The SCREEN 5 coordinate probe confirms CPU-side byte addressing and minimal HMMM coordinate mapping for eight X positions, including X=240 and X=248.

### Validation results

**Toolchain validation: PASS**
- Z80 assembler byte comparison.
- MSX2 C compile/link.
- V9938 backend and diagnostic ROM builds.
- 16 KiB ROM2 image size checks.
- openMSX Sony HB-F1 initialization and ROM2 cartridge load.

**SCREEN 5 coordinate/HMMM probe: PASS in openMSX 21.0**
- CPU source readback: 8/8 signatures exact.
- HMMM destination readback: 8/8 signatures exact.
- X coordinates: 0, 2, 4, 6, 8, 10, 240, 248.
- Source Y=256, destination Y=32, NX=2 dots, NY=1.
- Physical Sony HB-F1 validation: not performed.

Full method and hashes: [SCREEN 5 coordinate probe v1](research/SCREEN5_COORDINATE_PROBE_v1.md).

## Atlas upload and HMMM cross-page validation

**Direct atlas upload/readback: PASS in openMSX**
- 6144 bytes uploaded to R#14 bank 2, address 0000h.
- Full readback is byte-identical to the source atlas.
- Source and readback SHA-256: `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531cc6ed61b`.

**Direct-upload HMMM cross-page copy: PASS in openMSX**
- Source: bank 2, address 0004h, corresponding to SX=8, SY=256.
- Destination: bank 0, address 1000h, corresponding to DX=0, DY=32.
- 8x8 dots; 4 bytes per row; 0x80 row stride.
- Source and destination: 32/32 bytes identical.
- Source bytes match the expected atlas tile at byte-column 4 (pixel X=8).

## BIOS LDIRVM banking limitation

The Sony HB-F1 BIOS LDIRVM vector 005Ch jumps to 0780h. In the normal transfer path, 0780h calls 07F4h, which explicitly writes R#14=0 before programming the 14-bit VRAM address. Runtime values FCAFh=00h and FAFCh=00h select this path.

Consequently, passing DE=8000h does not select bank 2 in this path; the helper masks the high address and leaves R#14 at zero. The direct VDP backend must explicitly select R#14 for banked transfers. Full disassembly and experimental evidence: [BIOS LDIRVM banking analysis](research/BIOS_LDIRVM_VRAM_BANKING.md).

This explains the atlas upload discrepancy with high confidence. The exact provenance of stale/non-atlas data previously observed in bank 2 under the old BIOS-loaded test remains unproven. The alternative BIOS branch at 079Ch still requires inspection.

## Penguin Land code analysis

Research journal v28 identifies:
- C115h as previous input state, C113h as current input state, and C114h as the intersection/held state.
- C17Dh as a software restart/return-to-initialization request.
- Routine 2B96h as a conditional countdown-to-decimal-display service; the counter's semantic unit and exact cadence are not yet established.

Remaining analysis includes input-mask consumers, C2A7h writers, the consumers of C90Bh/C94Bh, and the conditions controlling C110h.

## Immediate priorities

1. Inspect the alternative BIOS LDIRVM path at 079Ch.
2. Add a regression test for BIOS LDIRVM bank selection versus direct banked writes.
3. Rerun all 64 band0 HMMM commands with a 0x80 row stride.
4. Continue the ROM control/input trace and add regression tests.
