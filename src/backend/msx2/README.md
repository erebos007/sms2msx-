# MSX2 Backend — V9938

Experimental direct-port backend for MSX2 systems using the Yamaha V9938. This layer must not depend on MSX BIOS routines for normal runtime access.

## Current API

`vdp.h` currently exposes:
- VDP register writes;
- status-register selection and reads;
- 17-bit VRAM read/write address setup;
- byte-level VRAM reads and writes;
- SCREEN 5 (GRAPHIC 4) setup;
- display blank/unblank helpers.

## VDP ports

| Port | Function |
|---|---|
| `98h` | VRAM data |
| `99h` | Control / status |
| `9Ah` | Palette data (defined, not yet implemented) |
| `9Bh` | Indirect register access (defined, not yet implemented) |

## VRAM organization: R#8.VR

R#8 bit 3 (`VR`) selects the installed VRAM DRAM organization:
- `VR=0`: 16K × 1-bit / 16K × 4-bit organization.
- `VR=1`: 64K × 1-bit / 64K × 4-bit organization.

The Sony HB-F1 BIOS configuration uses R#8=`08h`. The previous SCREEN 5 setup incorrectly cleared this bit, which caused R#14 banks 0 and 2 to alias in openMSX. The backend now preserves the HB-F1 64K-organized VRAM setting.

This value is board-specific, not a universal V9938 constant. If additional hardware configurations are supported, VRAM organization should become an explicit backend/board configuration.

Primary reference: Yamaha/ASCII *V9938 MSX-VIDEO Technical Data Book*, Part 1, Register Functions, R#8, printed page 4 (PDF page 17):
https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

## VRAM read-pointer behavior

The validated openMSX 21.0 / Sony_HB-F1 sequence does **not** perform an extra dummy read after programming the read pointer. Adding a dummy read shifted the returned stream by one byte. This remains emulator-validated; physical HB-F1 behavior has not been measured.

## SCREEN 5 geometry

SCREEN 5 is GRAPHIC 4: 256 dots × 212 visible lines, 16 colors, 128 bytes per line. VRAM page addressing and HMMM coordinate quantization are documented in [V9938 VRAM/HMMM findings](../../docs/research/V9938_VRAM_HMMM_FINDINGS.md).

## Validation status

- Toolchain build and ROM2 startup: PASS in openMSX.
- CPU access to R#14 banks 0 and 2 through the C backend: PASS; see [bank-isolation probe v2](../../docs/research/VRAM_BANK_ISOLATION_C_PROBE_v2.md).
- SCREEN 5 coordinate and minimal HMMM probe: PASS for eight tested X positions in openMSX.
- Direct atlas upload/readback: 6144/6144 bytes exact in openMSX.
- Direct-upload HMMM cross-page copy: 32/32 bytes exact in openMSX.
- Physical MSX2 validation: not performed.
- Complete 64-command band0 validation: not performed.
- Status-register selection and interrupt concurrency: not yet audited.

Do not treat this backend as frozen. Preserve diagnostic source, emulator scripts, logs, readbacks, and hashes for every new validation.
