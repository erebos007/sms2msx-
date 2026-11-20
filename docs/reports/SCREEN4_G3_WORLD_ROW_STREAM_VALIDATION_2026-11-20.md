# SCREEN 4/G3 — 32×110 world-row streamer validation

Date: 2026-11-20

## Result

**PASS on openMSX 22.0 / C-BIOS MSX2 / V9938 / 128 KiB VRAM.**

The 32×110 source tilemap is converted to a 3,520-byte world PNT (one pattern index per tile). The test initializes a 32×32 ring (1,024 bytes), then scrolls through 688 pixel positions, one pixel per VBlank. At every 8-pixel boundary it advances R#23 and replaces the row that has just left the 192-line viewport.

- Scroll distance: 688 pixels (86 tile rows).
- R#23 final value: 176 (688 modulo 256).
- Streamed PNT rows: 86, each 32 bytes.
- World rows 32..109 are streamed from the map; rows 110..117 are filled with pattern 0.
- Final ring represents world rows 86..117 in slots (world_row & 31).
- Full final 1,024-byte ring readback: **zero mismatches**.
- Probe signature: `A5 5A 00 00 56 B0 FF FF 00 00 00`.

## Important ordering and concurrency findings

1. Advance R#23 before overwriting the outgoing PNT slot. At scroll row k, world row k+31 is safe to replace only after the scroll origin has advanced to k. Writing first touches a row that is still visible.
2. Protect VDP control-port transactions with DI/EI. During early experiments, BIOS VBlank handling could interrupt the two-byte VDP control-port sequences and corrupt the address/register latch. With interrupts masked across R#23 writes and each PNT row upload, the final readback is exact.
3. Poll VBlank with interrupts masked. Otherwise the BIOS interrupt handler can consume the VBlank status flag before the foreground polling loop observes it.

## Address and ring mapping

- PNT base: 8000h (R#2=20h), 32 bytes per tile row.
- Ring height: 32 rows = 256 virtual scanlines.
- Visible viewport: 24 rows = 192 scanlines.
- On scroll-row transition k (1..86):
  - set R#23 to (k×8) modulo 256;
  - source world row = k+31;
  - destination slot = (k+31) modulo 32;
  - write 32 bytes to 8000h + slot×32.
- Rows outside the 110-row map are zero-filled.

This mapping is also covered by the host-side regression test `test_streaming_updates_only_the_row_outside_viewport`.

## Reproduction

- Build: `sh tools/build-screen4-g3-world-row-stream-probe.sh`
- Run: `sh tools/run-screen4-g3-world-row-stream-probe.sh`
- Full local validation: `sh devlab/validate-local.sh` (39 tests) and `sh tools/validate-toolchain.sh`.

Validated ROM SHA-256: `02f71de76f9c37337d5b8e4792cad09ae1a9a10b0cbaafc1dc6fdca861b1fee2`.

Validated screenshot SHA-256: `b8e7c1cc888f195fe1296d575f8edeec2d15e1c7bf29bba48a5bc063becb835c`.

The exact screenshot is the final 688-pixel viewport after all rows have been streamed.

## Scope and next work

This validates deterministic PNT streaming and per-frame R#23 progression in openMSX. It does not establish tear-free output on a physical V9938, or the timing margin of a 32-byte row upload on every MSX2 configuration.

Next:
1. Run the same ROM on the Panasonic A1-WSX as one targeted physical check.
2. Measure the VBlank budget and row-upload duration; avoid readback in the production path.
3. Integrate actor world coordinates using `screen_y=(world_y-scroll_pixel) mod 256`, with clipping to 0..191.
4. Add gameplay logic (Cameel/egg) only after actor updates and row streaming are integrated.
