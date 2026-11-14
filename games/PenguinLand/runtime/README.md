# Penguin Land Level 1 V9938 streaming module

This module is the game-specific bridge between the verified Level 1 compact
tilemap/atlas assets and the shared MSX2 V9938 backend.

## Contract

- Target mode: SCREEN 5, 128 KiB VRAM, atlas in page 1, ring buffer in page 0.
- One world band is 16 pixels high: two rows of 32 8×8 tiles.
- Each band requires 64 HMMM commands.
- The physical ring has 16 slots, each 16 pixels high (256 pixels total).

## API sequence

1. Call penguinland_level01_stream_init(tilemap).
2. Call penguinland_level01_stream_request_preload(). This queues world
   bands 0..15 in order.
3. At each VBlank, call penguinland_level01_stream_pump(budget). The current
   measured safe baseline is budget=4.
4. Consume penguinland_level01_stream_take_completed_band() events.
5. Do not begin scrolling until penguinland_level01_stream_preload_complete()
   returns nonzero.
6. At scroll step n (16*n pixels from the initial position), call
   penguinland_level01_stream_request_scroll_step(n) after the previous
   requested band has completed. Valid n is 1..39.

The scroll-step request loads world band 15+n into slot (15+n)&15. Requests
must be sequential; the module rejects an out-of-order step or a request while
another band is queued or active.

The pump does not wait for VBlank itself. The game loop owns VBlank
synchronization and calls the pump once per frame. The pump selects VDP status
register S#2, submits up to the requested number of HMMM operations, and polls
CE after each command. A fault is latched if the tilemap references a pattern
outside the 90-pattern atlas or if CE does not clear before timeout.

## Measured budget

On C-BIOS_MSX2_64K / openMSX 22.0 with the actual Level 1 assets:
- Four commands per VBlank-synchronized pump call: 3,520 commands, 112,640
  bytes compared, zero mismatches and zero HMMM-batch VBlank overruns.
- Eight commands per pump call: 184 HMMM-batch VBlank overruns in 440 calls.

Use four commands per frame as the current measured baseline. This does not
yet establish the maximum safe budget on physical MSX2 hardware. A band takes
16 pump calls at this budget, so the game must prefetch sufficiently early for
its actual scroll speed.

## Independent vertical-scroll benchmark

`tests/vdp/penguinland_scroll_bench.c` exercises this scheduler without a
game engine. It scrolls the actual 32×110 Level 1 map through V9938 R#23 at
0.5, 1.0, 1.25, 1.5 and 2.0 pixels per frame. Every frame it checks that all
world bands intersecting the 212-line viewport have the correct generation in
their physical ring slot. It also records ready-slot count, deferred requests,
completion-to-visibility slack and VBlank overruns.

The benchmark is run against both `C-BIOS_MSX2_64K` and `Sony_HB-F1` in CI.
The scheduler source remains unchanged; this is an external consumer test.

Timing model for the 256-pixel ring and 212-line viewport:
- A band becomes recyclable when its 16-pixel range has left the top of the
  viewport.
- Its replacement first enters the bottom of the viewport 29 pixels later:
  for world band 16, the old band 0 leaves at scroll Y=16 and band 16 first
  appears at Y=45.
- A band takes 16 VBlank pump calls at four HMMM commands per frame.
- The sustained producer/consumer limit is therefore 1 pixel per frame.
  The initial 29-pixel visibility lead can absorb transient latency, but it
  cannot compensate for a producer that is slower than the long-term
  consumption rate.

The benchmark treats 0.5 and 1.0 px/frame as sustainable controls and expects
higher rates to expose at least one not-yet-loaded band over the complete
880-pixel map. A benchmark PASS means these expected classifications are
observed, all 55 bands are still processed (3,520 HMMM commands), and no
VBlank batch overrun or scheduler fault occurs. This is an emulator
characterization, not a physical-hardware timing guarantee.

## Tilemap addressing

The compact tilemap contains 32×110 16-bit entries. Each band has two rows,
and each entry occupies two bytes. For band b, row r and column x, the byte
offset is:

    (((b * 2 + r) * 32) + x) * 2

The HMMM source pattern ID is entry & 0x0fff; bit 12 is map metadata.
Source coordinates are SX=(id&15)*8, SY=256+(id>>4)*8. Destination
coordinates are DX=x*8, DY=(b&15)*16+r*8.

## Current limitation

The repository still has no complete Penguin Land game engine or scrolling
renderer. This module is a tested streaming component and diagnostic
integration point, not a claim that the playable game is already integrated.
