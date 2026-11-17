# MSX2 SCREEN 2 tile and hardware-sprite visual smoke test

## Purpose

Produce an actual openMSX screenshot of an MSX2 cartridge rendering a Graphics II tilemap and hardware sprites. This VDP bring-up test is independent of the Penguin Land runtime and its SCREEN 5 backend.

## Implementation

- Machine: generic C-BIOS_MSX2_64K (64 KiB main RAM, V9938, 128 KiB VRAM).
- Mode: SCREEN 2 / Graphics II.
- Name table: 1800h, 32×24 cells.
- Pattern table: 0000h, three 2 KiB sections.
- Color table: 2000h, three 2 KiB sections.
- Sprite attribute table: 1B00h.
- Sprite pattern table: 3800h.
- The ROM fills the three tile sections with deterministic procedural 8×8 patterns and per-pattern foreground/background colors, builds a 32×24 tilemap, and displays three 8×8 hardware sprites.
- The capture script waits one second of emulator real time and stores build/screenshots/msx2-tile-sprite-visual-smoke.png.

## Scope

This test proves that the generic openMSX profile boots the cartridge and produces a visible SCREEN 2 tilemap with hardware sprites. It does not validate SCREEN 5, Penguin Land asset conversion, V9938 command throughput, or physical hardware. Those have separate tests.
