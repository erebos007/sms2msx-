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

The initial direct-port backend compiles and the basic test ROM runs. However, the C data-port path has not passed an independent VRAM bank-isolation test. Do not treat the C backend as validated for multi-bank transfers yet.

### Validation results

**Toolchain validation: PASS**
- Z80 assembler byte comparison.
- MSX2 C compile/link.
- V9938 backend and diagnostic ROM builds.
- 16 KiB ROM2 image size checks.
- openMSX Sony HB-F1 initialization and ROM2 cartridge load.

**SCREEN 5 coordinate/HMMM probe: partial PASS in openMSX 21.0**
- CPU source readback: 8/8 signatures exact.
- HMMM destination readback: 8/8 signatures exact.
- X coordinates: 0, 2, 4, 6, 8, 10, 240, 248.
- Source Y=256, destination Y=32, NX=2 dots, NY=1.
- A later C bank-isolation probe returned the bank2 signature for both bank0 and bank2 reads. Therefore this test is not accepted as proof of independent bank selection or cross-page CPU readback.
- Physical Sony HB-F1 validation: not performed.

Full method and caveat: [SCREEN 5 coordinate probe v1](research/SCREEN5_COORDINATE_PROBE_v1.md).

**C VRAM bank-isolation probe: FAIL**
- Bank0 was initialized with 10h..17h.
- Bank2 was initialized with 80h..87h.
- Both bank0 and bank2 readbacks returned 80h..87h.
- The probe uses explicit assembly for R#14/pointer selection and the current C data-port wrappers for reads/writes.
- A separate direct-assembly reference probe v3 was rerun successfully in the same openMSX profile and distinguished banks 0, 1, 2, and 7. The C-path failure is therefore narrowed to the C/test access path, but its exact cause remains unknown.

See [VRAM bank-isolation probe v1](research/VRAM_BANK_ISOLATION_C_PROBE_v1.md).

## Assembly reference path: atlas upload and HMMM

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

These two tests use a direct assembly port path. They do not validate the current C backend's bank-switching implementation.

## BIOS LDIRVM banking limitation

The Sony HB-F1 BIOS LDIRVM vector 005Ch jumps to 0780h. In the normal transfer path, 0780h calls 07F4h, which explicitly writes R#14=0 before programming the 14-bit VRAM address. Runtime values FCAFh=00h and FAFCh=00h select this path.

Consequently, passing DE=8000h does not select bank 2 in this path; the helper masks the high address and leaves R#14 at zero. The direct VDP backend must explicitly select R#14 for banked transfers. Full disassembly and experimental evidence: [BIOS LDIRVM banking analysis](research/BIOS_LDIRVM_VRAM_BANKING.md).

This explains why the BIOS LDIRVM path cannot be used as-is for the tested bank2 upload. The alternative BIOS branch at 079Ch still requires inspection.

## Penguin Land code analysis

Research journal v28 identifies:
- C115h as previous input state, C113h as current input state, and C114h as the intersection/held state.
- C17Dh as a software restart/return-to-initialization request.
- Routine 2B96h as a conditional countdown-to-decimal-display service; the counter's semantic unit and exact cadence are not yet established.

Remaining analysis includes input-mask consumers, C2A7h writers, the consumers of C90Bh/C94Bh, and the conditions controlling C110h.

## Immediate priorities

1. Isolate and fix C data-port VRAM bank selection.
2. Inspect the alternative BIOS LDIRVM path at 079Ch.
3. Add a regression test proving independent bank0/bank2 access.
4. Rerun all 64 band0 HMMM commands with a 0x80 row stride.
5. Continue the ROM control/input trace and add regression tests.
