# MSX2 Backend — V9938

Experimental direct-port backend for MSX2 systems using the Yamaha V9938. This layer must not depend on MSX BIOS routines for normal runtime access.

## Current API

`vdp.h` currently exposes:
- VDP register writes;
- status-register selection and reads;
- 17-bit VRAM read/write address setup;
- byte-level VRAM reads and writes;
- provisional SCREEN 5 (GRAPHIC 4) setup;
- display blank/unblank helpers.

## VDP ports

| Port | Function |
|---|---|
| `98h` | VRAM data |
| `99h` | Control / status |
| `9Ah` | Palette data (defined, not yet implemented) |
| `9Bh` | Indirect register access (defined, not yet implemented) |

## VRAM read-pointer behavior

The historical openMSX 21.0 / Sony_HB-F1 diagnostic sequence that passed did **not** perform an extra dummy read after programming the read pointer. Adding a dummy read shifted the returned data by one byte. Treat this as an emulator-validated behavior until confirmed on physical hardware.

The current C backend follows the no-extra-dummy-read sequence. Its comment must not imply that a physical HB-F1 has been tested.

## SCREEN 5 geometry

SCREEN 5 is GRAPHIC 4: 256 dots × 212 visible lines, 16 colors, 128 bytes per line. VRAM page addressing and HMMM coordinate quantization are documented in [V9938 VRAM/HMMM findings](../../docs/research/V9938_VRAM_HMMM_FINDINGS.md).

## Validation status

- Historical CPU-port access tests: PASS in openMSX for selected banks and pointers.
- Historical HMMM cross-page 8×8-dot test: 32/32 bytes equal in openMSX.
- Physical MSX2 validation: not performed.
- Complete 64-command band0 validation: not performed.
- Current backend SCREEN 5 register table: provisional; must be checked against the Yamaha data book and measured VDP state.
- Status-register selection and interrupt concurrency: not yet audited.

Do not treat this backend as frozen. Preserve diagnostic source, emulator scripts, logs, readbacks, and hashes for every new validation.
