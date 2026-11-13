# Level 1 runtime HMMM band generation

Date: 2026-11-13

## Result

A deterministic generator derives one 16-pixel band (64 HMMM commands) directly from the compact 32 x 110 tilemap. It emits the 15 register bytes R#32..R#46 for each tile copy.

The generator is `tools/generate-hmmm-command-band.py`.

## Mapping

For band `b`, row `r` in `{0,1}`, and tile column `x` in `[0,31]`:

- Read the little-endian 16-bit tilemap entry at `(2*b+r, x)`.
- The compact atlas index is `entry & 0x0FFF`; bit 12 is map metadata and must not be interpreted as part of the pattern index.
- `SX = (pattern_id & 15) * 8`.
- `SY = 256 + (pattern_id >> 4) * 8`.
- `DX = x * 8`.
- `DY = (b & 15) * 16 + r * 8`.
- `NX = NY = 8`, `CLR = ARG = 0`, `CMD = 0xD0`.

Register bytes are emitted in V9938 order R#32 through R#46, with 16-bit coordinates in low-byte/high-byte order.

## Independent equivalence check

The generator was run for all 55 bands and the resulting 52,800-byte stream was compared byte-for-byte with the archived `level01_hmmm_commands_55bands_v1.bin` reference.

- Records: 3,520 (55 x 64)
- Bytes: 52,800 (3,520 x 15)
- Mismatches: 0
- Generated stream SHA-256: `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`
- Archived reference SHA-256: `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`

This establishes that the command plan can be regenerated from the compact tilemap without embedding the 52.8 KiB precomputed stream in the ROM.

## Runtime implications

A ROM can generate a 960-byte band command buffer (64 x 15 bytes), then submit it to the VDP. The complete command plan need not occupy cartridge ROM or RAM simultaneously. The next implementation step is to port this mapping into Z80 code and execute the 55-band stream in openMSX, with CPU-port VRAM readback and independent byte comparison.

## Limits

This is a host-side generation/equivalence test only. It does not prove that a Z80 implementation, VDP command submission loop, ring streaming schedule, or 55-band HMMM execution works at runtime. No timing measurement is included.
