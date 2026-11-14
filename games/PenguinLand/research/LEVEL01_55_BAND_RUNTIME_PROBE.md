# Penguin Land Level 1 — 55-band HMMM runtime probe

Date: 2026-11-14

## Objective

Execute the complete Level 1 55-band HMMM command stream on the generic
C-BIOS_MSX2_64K reference profile, using the actual extracted Level 1 assets.
This is separate from the synthetic generator regression and the historical
Sony HB-F1 band-0 test.

## Real asset inputs

Input archive: Level1_V9938_runtime_assets_v1.zip.

| Asset | Size | SHA-256 |
|---|---:|---|
| level01_patterns_v9938_packed_90.bin | 2,880 | 1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b |
| level01_tilemap_v9938_compact.bin | 7,040 | d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7 |

The runtime header generator rejects unexpected sizes and pattern references
outside the 90-pattern bank. It does not embed the copyrighted source ROM.

## Runtime probe implementation

tests/vdp/penguinland_55band_runtime_probe.c:

1. Selects SCREEN 5 with R#8=08h and blanks the display.
2. Reconstructs the page-1 atlas from the 90 packed patterns. The reconstructed
   6,144-byte atlas is independently confirmed against the archived atlas:
   SHA-256 d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b.
3. Walks the compact 32×110 tilemap, masks each entry with 0FFFh, and computes
   the HMMM source/destination coordinates for every tile.
4. Executes 55 × 64 = 3,520 HMMM commands, polling S#2.CE after each command.
5. Reads each 8×8 destination tile back through the VDP CPU port and compares
   its 32 bytes with the corresponding packed source pattern.

The comparison covers 112,640 destination bytes. It checks each tile immediately
after its HMMM command, so later ring-slot overwrites do not hide an earlier
copy error. The ROM reports a compact result block at C000h.

## Host-side real-asset model

tools/test-penguinland-55band-assets.py reconstructs the atlas and simulates
the same source/destination byte geometry for all 3,520 commands.

Result: **PASS**.

- Commands: 3,520
- Destination bytes checked: 112,640
- Pattern-bank SHA-256: 1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b
- Tilemap SHA-256: d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7
- Reconstructed atlas SHA-256: d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b
- Final 256×256 ring SHA-256: fc3af41b90a1357e51e5accb752e12c1af64f9acc8ea873248c144c80cecbeb3

This is a host-side model, not a V9938 execution result.

## Reproduction

Set SMS2MSX_PENGUINLAND_ASSETS to the path of
Level1_V9938_runtime_assets_v1.zip and run:

    sh tools/run-penguinland-55band-runtime-probe.sh

Or use make penguinland-55band-probe.

The script generates a temporary C header under build/generated, compiles a
ROM2 diagnostic, runs openMSX on C-BIOS_MSX2_64K, captures the C000h result
block, and requires all 3,520 commands and all 112,640 byte comparisons to pass.

## Current evidence boundary

The host-side real-asset model has been executed and passes. The Z80 runtime
probe and its openMSX execution have been added, but have **not yet been built
or run** in this environment: this session has neither z88dk nor openMSX
installed. Do not describe the runtime as PASS until the captured C000h result
block is available and byte-exact validation succeeds.

The runtime probe is intentionally opt-in and is not wired into ordinary CI
because the asset ZIP is private Library material and is not present in the
GitHub checkout.
