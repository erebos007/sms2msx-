# Penguin Land Level 1 — 55-band HMMM runtime probe

Date: 2026-11-14

## Objective

Execute the complete Level 1 55-band HMMM command stream on the generic
C-BIOS_MSX2_64K reference profile, using the actual extracted Level 1 assets.
This validates the V9938 atlas upload, source coordinates, destination ring
slots, HMMM command launch/completion and CPU-port VRAM readback. It is separate
from the synthetic generator regression and the historical Sony HB-F1 band-0
test.

## Real asset inputs

Input archive: Level1_V9938_runtime_assets_v1.zip.

| Asset | Size | SHA-256 |
|---|---:|---|
| level01_patterns_v9938_packed_90.bin | 2,880 | 1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b |
| level01_tilemap_v9938_compact.bin | 7,040 | d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7 |

The compact asset archive is preserved in the private repository as
games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64. It is the
base64 representation of the exact 3,543-byte Library archive, not a modified
or regenerated archive. The generator and host model accept either the ZIP or
this .b64 representation.

The runtime header generator rejects unexpected sizes and pattern references
outside the 90-pattern bank. It does not embed the original copyrighted source
ROM.

## Runtime probe implementation

Source: tests/vdp/penguinland_55band_runtime_probe.c.

1. Bootstraps RAM from BIOS slot tables: derives the BIOS-selected page-3 slot
   using RSLREG, EXPTBL and SLTTBL, maps page 2 to that same slot with ENASLT
   only when required, then relocates SP to BFF0h before entering the C runtime.
   No Sony-specific slot ID is hardcoded.
2. Selects SCREEN 5 with R#8=08h and blanks the display.
3. Reconstructs the page-1 atlas from the 90 packed patterns. The reconstructed
   6,144-byte atlas matches the archived atlas SHA-256:
   d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b.
4. Walks the compact 32×110 tilemap, masks each entry with 0FFFh, and computes
   the HMMM source/destination coordinates for every tile.
5. Selects S#2 once and polls the CE bit directly through the VDP status port,
   following the already validated V9938 command-polling sequence.
6. Executes 55 × 64 = 3,520 HMMM commands.
7. Reads each 8×8 destination tile back through the VDP CPU port and compares
   its 32 bytes with the corresponding packed source pattern.

The comparison covers 112,640 destination bytes. Each tile is checked
immediately after its HMMM command, so later ring-slot overwrites cannot hide
an earlier copy error. The ROM reports a compact result block at C000h.

## Host-side real-asset model

tools/test-penguinland-55band-assets.py reconstructs the atlas and simulates
the same source/destination byte geometry for all 3,520 commands.

Result: PASS.

- Commands: 3,520
- Destination bytes checked: 112,640
- Pattern-bank SHA-256: 1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b
- Tilemap SHA-256: d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7
- Reconstructed atlas SHA-256: d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b
- Final 256×256 ring SHA-256: fc3af41b90a1357e51e5accb752e12c1af64f9acc8ea873248c144c80cecbeb3

This host-side result is independent of the openMSX runtime result below.

## V9938 runtime result

<badge>PASS</badge> — actual Level 1 assets, C-BIOS_MSX2_64K, openMSX 22.0.

ROM Build #64: run 43629993472.
openMSX Diagnostics #65: run 43630083948.
Generic reference-profile job: 132554583022.
Source commit: 622fb0f862febc689f751ee0092f02c9446fefb4.

| Check | Result |
|---|---:|
| HMMM commands executed | 3,520 / 3,520 |
| Destination bytes compared | 112,640 |
| Mismatches | 0 |
| First bad band / tile | none |
| ROM SHA-256 | 2b5ae096aef12d6b79fd651c323051e40d37aed86ba61bb2c5207dea2fc02b0c |
| Result-block SHA-256 | 10113c91d2c30b53bc8ec6ff7a9f7ea38eae153b956211f3b8dc2330053991e9 |

Captured result block at C000h:
A5 5A C0 0D 00 00 FF FF FF FF

The first byte is the completion marker, the second is the PASS status, and
C0 0D is the little-endian command count 3520. The error count is zero.

The same diagnostics run also passed:
- SCREEN 5 CPU-port and HMMM readback.
- VRAM bank isolation with R#8.VR enabled.
- Generic page-3 RAM slot discovery and page-2 stack mapping.
- Dedicated Sony HB-F1 OEM page-3 remap job.

Generic artifact: sms2msx-msx2-reference-profile-65 (ID 14127208988).
Sony artifact: sms2msx-openmsx-diagnostic-65 (ID 14127577285).

## Reproduction

With z88dk and openMSX 22.0 installed, run the real-asset probe using:

    SMS2MSX_PENGUINLAND_ASSETS=games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64 sh tools/run-penguinland-55band-runtime-probe.sh

Or use make penguinland-55band-probe after setting the same environment
variable. The CI build also compiles both a synthetic diagnostic ROM and a
real-asset diagnostic ROM; the generic openMSX job executes the real-asset ROM.

## Evidence scope and limitations

This is byte-exact V9938 runtime evidence on the generic MSX2 reference profile
under openMSX 22.0. It is not a physical MSX2 hardware test.

The probe executes all 55 bands sequentially and validates every HMMM tile
copy into the 256×256 ring layout. It does not yet validate the live scrolling
scheduler, frame-by-frame preload/update timing, the 8-commands/frame budget,
sprite rendering, palette integration or the complete game runtime.

Next engineering step: integrate the proven 16-band preload and subsequent
ring-slot update schedule into the game runtime, then measure actual HMMM
completion time and the per-frame command budget. Physical hardware validation
remains separate.
