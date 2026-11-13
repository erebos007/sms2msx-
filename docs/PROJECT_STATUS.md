# Project Status

Last updated: 2026-11-13

## Reference environment

- Target: MSX2 with Yamaha V9938 and 128 KiB VRAM.
- Reference machine profile: Sony HB-F1.
- Toolchain: z88dk 2.5.
- Emulator: openMSX 21.0.
- Toolchain validation: `sh tools/validate-toolchain.sh`.
- SCREEN 5 diagnostic: `sh tools/run-screen5-probe.sh`.
- VRAM bank regression: `sh tools/run-bank-isolation-probe.sh`.

## Philips NMS 8250 memory characterization\n\nA non-destructive ROM2 mapper probe has been added under `tests/memory/`. It reads the current page-2 slot identity through RSLREG/EXPTBL/SLTTBL, tests eight page-2 mapper segments through port FEh with byte save/restore, and captures a 16-byte result block. The probe and runner are implemented but **have not yet been built or executed**. Run `sh tools/run-mapper-probe.sh` (or `make mapper-probe`) in the configured z88dk/openMSX environment. Method and limitations: [Philips NMS 8250 mapper probe](research/PHILIPS_NMS8250_MAPPER_PROBE.md).\n\n## Development environment recovery (2026-11-13)

openMSX 21.0 and the user-provided Philips NMS 8250 / Sony HB-F1 ROM sets have been recovered from the shared SMS2MSX Library. The official openMSX archive SHA-256 matches `53cc1e9d...92284a`; `ldd` reports no missing libraries. Headless startup under Xvfb passed for both `Philips_NMS_8250` and `Sony_HB-F1`. These are machine-startup checks, not functional mapper or VDP tests.

The z88dk 2.5 source archive and Bison/Flex/Modern::Perl Debian packages are present in the shared Library root. They have not yet been materialized into this execution environment; archive hashes, package dependency closure and a fresh z88dk build remain unverified. The earlier statement that the source archive was absent was incorrect. Full recovery details: [environment recovery report](research/ENVIRONMENT_RECOVERY_2026-11-13.md).

## V9938 backend

The first direct-port C backend is operational for the tested SCREEN 5 and VRAM bank operations in openMSX. The bank-isolation failure was traced to an incorrect R#8 configuration, not to the C port wrappers.

### Root cause: R#8.VR

The original SCREEN 5 register table wrote R#8=00h. R#8 bit 3 (`VR`) selects the installed VRAM organization:
- VR=0: 16K × 1-bit / 16K × 4-bit organization.
- VR=1: 64K × 1-bit / 64K × 4-bit organization.

The Sony HB-F1 BIOS configuration uses R#8=08h. Clearing VR caused R#14 bank 0 and bank 2 to alias in openMSX. Restoring R#8=08h makes the banks independent in both direct assembly and the C backend API.

Primary reference: Yamaha/ASCII *V9938 MSX-VIDEO Technical Data Book*, Part 1, Register Functions, R#8, printed page 4:
https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

Full controlled experiment: [VRAM bank-isolation root-cause report v2](research/VRAM_BANK_ISOLATION_C_PROBE_v2.md).

### Validation results

**Toolchain: PASS**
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
- This test now runs with the corrected R#8.VR setting.
- Physical Sony HB-F1 validation: not performed.

Full method and hashes: [SCREEN 5 coordinate probe v1](research/SCREEN5_COORDINATE_PROBE_v1.md).

**C backend VRAM bank isolation: PASS in openMSX 21.0**
- Bank 0 address 0100h: 10h..17h exact.
- Bank 2 address 8100h: 80h..87h exact.
- The test uses the production C address/data API and verifies a 34-byte RAM result block.
- ROM SHA-256: `a70b7dd54fc4fa9fdc003fac08c463e13509b649540c18de566ff25234c3f2ca`.
- Result-block SHA-256: `9855649ad46850054b8a1d1f588e04e90bd5c42a26d4b9f208a69e48b5217ea7`.

Reproduce with `tools/run-bank-isolation-probe.sh`. Raw output and metadata are in [vram_bank_isolation_result_openmsx21.txt](research/vram_bank_isolation_result_openmsx21.txt) and [v2 report](research/VRAM_BANK_ISOLATION_C_PROBE_v2.md).

## Atlas upload and HMMM

**Direct atlas upload/readback: PASS in openMSX**
- 6144 bytes uploaded to R#14 bank 2, address 0000h.
- Full readback is byte-identical to the source atlas.
- Source and readback SHA-256: `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.

**Direct-upload HMMM cross-page copy: PASS in openMSX**
- Source: bank 2, address 0004h, corresponding to SX=8, SY=256.
- Destination: bank 0, address 1000h, corresponding to DX=0, DY=32.
- 8×8 dots; 4 bytes per row; 0x80 row stride.
- Source and destination: 32/32 bytes identical.

**Full band0 HMMM validation: PASS in openMSX 21.0**
- 64 HMMM commands executed.
- All 2048 page-0 destination bytes compared against an independently generated reference.
- Mismatches: 0.
- The six tiles that failed in v1 (commands 30–33 and 62–63) now pass with R#8=08h.
- Expected and actual SHA-256: `dd40090c0f75242006aa005bc22256ba55a64286b65dc466f92b398be67e11b2`.
- Patched ROM SHA-256: `cc302d56c00bdc3b9349ef9fa9811e7213b9ab9ab2e5536e69c727ddfea3cc4a`.

Method, limitations, and hashes: [Band0 HMMM validation v2](../games/PenguinLand/research/BAND0_HMMM_VALIDATION_v2.md).

## BIOS LDIRVM banking limitation

The Sony HB-F1 BIOS LDIRVM vector 005Ch jumps to 0780h. In the normal transfer path, 0780h calls 07F4h, which explicitly writes R#14=0 before programming the 14-bit VRAM address. Runtime values FCAFh=00h and FAFCh=00h select this path.

Passing DE=8000h therefore does not select bank 2 in this path. The alternative branch at 079Ch appears to derive R#14 from the destination address, but has not yet been functionally tested; see [alternative LDIRVM path analysis](research/BIOS_LDIRVM_ALTERNATE_PATH.md). Use the direct VDP backend for banked transfers until that path is validated. Full disassembly and evidence: [BIOS LDIRVM banking analysis](research/BIOS_LDIRVM_VRAM_BANKING.md).

## Penguin Land code analysis

Research journal v28 identifies:
- C115h as previous input state, C113h as current input state, and C114h as the intersection/held state.
- C17Dh as a software restart/return-to-initialization request.
- Routine 2B96h as a conditional countdown-to-decimal-display service; the counter's semantic unit and exact cadence are not yet established.

Remaining analysis includes input-mask consumers, C2A7h writers, the consumers of C90Bh/C94Bh, and the conditions controlling C110h.

## Immediate priorities

1. Inspect the alternative BIOS LDIRVM path at 079Ch.
2. Extend the band0 regression to the remaining level bands and verify the 55-band streaming/ring-buffer schedule.
3. Continue the ROM control/input trace and add regression tests.
4. Audit status-register selection and interrupt concurrency in the VDP backend.


## Library inventory correction — 2026-11-13

The z88dk 2.5 source archive is present in the user Library at `/SMS2MSX/z88dk-src-2.5.tgz` (58,950,343 bytes), contrary to the earlier recovery paragraph above. The prior search was incomplete. Raw-byte materialization is currently blocked by the Files interface, so archive checksum, source contents and a fresh build remain unverified. The existing “z88dk unavailable” statement should be read as “not restored into this execution environment”, not “absent from Library”. See [next-session handoff](../NEXT_SESSION.md).


## Sony HB-F1 page-3 RAM remap diagnostic

A standalone diagnostic now explicitly selects expanded slot 3.3 for page 3 using BIOS ENASLT (0024h, A=8Fh, HL=C000h). It moves the stack to BFF0h in page 2 before remapping page 3, then records RSLREG and SLTTBL[3] (FCC8h) and verifies two complementary patterns in page-3 RAM. Run `sh tools/run-page3-slot-probe.sh`. The probe is included in toolchain compile validation. **Not yet built or executed; no result is claimed.** See [Sony HB-F1 page-3 slot remap diagnostic](research/SONY_HB_F1_PAGE3_SLOT_REMAP.md).
