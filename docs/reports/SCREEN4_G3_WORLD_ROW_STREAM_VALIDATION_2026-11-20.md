# SCREEN 4/G3 — 32×110 world-row streamer and actor validation

Date: 2026-11-20

## Result

**PASS on openMSX 22.0 / C-BIOS MSX2 / V9938 / 128 KiB VRAM.**

The 32×110 source tilemap is converted to a 3,520-byte world PNT. The probe initializes a 32×32 ring (1,024 bytes), then scrolls through 688 pixel positions, one pixel per VBlank. At every 8-pixel boundary it advances R#23 and replaces the row that has just left the 192-line viewport.

- Scroll distance: 688 pixels (86 tile rows).
- R#23 final value: 176 (688 modulo 256).
- Streamed PNT rows: 86, each 32 bytes.
- World rows 32..109 are streamed from the map; rows 110..117 are filled with pattern 0.
- Final ring represents world rows 86..117 in slots (world_row & 31).
- Full final 1,024-byte ring readback: zero mismatches.
- A 16×16 Sprite Mode 2 actor remains at world Y=40 (SAT Y byte 39) throughout the scroll; the VDP renders it at screen Y=120 at final R#23=176.
- Probe signature: A5 5A 00 00 56 B0 FF FF 00 00 00 78 27.

## Important ordering and concurrency findings

1. Advance R#23 before overwriting the outgoing PNT slot. At scroll row k, world row k+31 is safe to replace only after the scroll origin has advanced to k. Writing first touches a row that is still visible.
2. Protect VDP control-port transactions with DI/EI. BIOS VBlank handling can interrupt the two-byte VDP control-port sequences and corrupt the address/register latch. With interrupts masked across R#23 writes and each PNT row upload, final readback is exact.
3. Poll VBlank with interrupts masked. Otherwise the BIOS interrupt handler can consume the VBlank status flag before the foreground polling loop observes it.
4. R#23 also scrolls the hardware sprite plane. The probe leaves actor SAT Y at world coordinate 39 (display Y=40) throughout all 688 frames. At final R#23=176, the sprite appears at screen Y=120, i.e. (40−176) modulo 256. Do not subtract R#23 from a world-space actor's SAT coordinate each frame; the VDP already applies the offset. For a screen-fixed overlay, compensate in the opposite direction: SAT world Y = desired screen Y + R#23 modulo 256, then subtract one for the SAT Y byte.

## Address and ring mapping

- PNT base: 8000h (R#2=20h), 32 bytes per tile row.
- Ring height: 32 rows = 256 virtual scanlines.
- Visible viewport: 24 rows = 192 scanlines.
- On scroll-row transition k (1..86): set R#23 to (k×8) modulo 256; source world row = k+31; destination slot = (k+31) modulo 32; write 32 bytes to 8000h + slot×32.
- Rows outside the 110-row map are zero-filled.
- Sprite pattern generator: A000h (R#6=14h); color table A800h; SAT AA00h.

## Reproduction

- Build: sh tools/build-screen4-g3-world-row-stream-probe.sh
- Run: sh tools/run-screen4-g3-world-row-stream-probe.sh
- Full local validation: sh devlab/validate-local.sh (39 tests) and sh tools/validate-toolchain.sh.

Validated ROM SHA-256: 48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237.
Latest validated screenshot SHA-256: 0ad385615a87e6473840f8ccc229f45b8fe2d0bf2c9124d56f2b79e5e6a2ca6d.

## Scope and next work

This validates deterministic PNT streaming, per-frame R#23 progression and one world-space Sprite Mode 2 actor in openMSX. The actor's SAT Y remains fixed while the VDP scrolls the sprite plane automatically. It does not establish tear-free output on a physical V9938 or the timing margin on every MSX2 configuration.

Next: one targeted Panasonic A1-WSX test, measure VBlank budget and upload duration, then integrate real actor movement and collision/gameplay logic. Keep actor SAT coordinates in world space; use R#23 compensation only for screen-fixed overlays.
