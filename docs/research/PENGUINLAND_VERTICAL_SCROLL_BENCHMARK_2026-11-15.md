# Penguin Land Level 1 — independent vertical-scroll benchmark

**Date:** 2026-11-15  
**Status:** PASS on both reference profiles  
**Source commit:** `8de506abdcfdb662eec5b84b5f4a69d040bc8a9d`

## Purpose and test boundary

This benchmark exercises the existing `games/PenguinLand/runtime/level01_stream.c`
scheduler as an external consumer. The scheduler implementation and API were
not modified for this test.

The ROM scrolls the real 32×110 Level 1 map vertically by updating V9938
register R#23. Once per VBlank it calls the scheduler with a four-HMMM budget.
It tracks the world-band generation in each of the 16 physical ring slots and,
on every displayed frame, verifies that every band intersecting the 212-line
viewport is resident in the correct slot.

A slot is never overwritten while any part of it is visible. If the requested
rate exceeds the producer throughput, the test records visible missing-band
observations, then blanks the display and drains the remaining scheduler queue.
This lets every scenario execute all 55 bands without introducing an unsafe
write into a displayed slot.

Profiles tested with openMSX 22.0:

- `C-BIOS_MSX2_64K`: generic MSX2, 64 KiB RAM, V9938, 128 KiB VRAM.
- `Sony_HB-F1`: Sony HB-F1 OEM profile.

## Timing model

- Band height: 16 pixels.
- Commands per band: 64 HMMM.
- Safe command budget: 4 HMMM per VBlank-synchronized frame.
- Load time: 64 / 4 = **16 frames per band**.
- Ring height: 16 × 16 = 256 pixels.
- SCREEN 5 viewport: 212 lines.

For the first recycled slot, world band 0 leaves the viewport at scroll Y=16.
Its replacement, world band 16, first enters the bottom of the viewport at
Y=45. The usable lead between slot release and replacement visibility is
therefore **29 pixels**, not the full 44-pixel difference between ring height
and viewport height.

A new 16-pixel band is consumed every 16/v frames at scroll speed v. Since
the scheduler produces one band every 16 frames, the sustained throughput
condition is:

`16 / v >= 16`, hence **v <= 1 pixel per frame**.

The 29-pixel lead can absorb initial latency, but cannot compensate for a
long-term producer rate below the consumer rate.

## Measured results

The two profiles produced identical scenario metrics.

| Scroll speed | Frames incl. preload | Missing-band observations | First exposed band | Max request wait | Min deadline slack | VBlank overruns |
|---:|---:|---:|---:|---:|---:|---:|
| 0.5 px/frame | 1,592 | 0 | — | 0 | +21 px | 0 |
| 1.0 px/frame | 924 | 0 | — | 0 | +13 px | 0 |
| 1.25 px/frame | 1,160 | 4,479 | 19 | 194 frames | −367 px | 0 |
| 1.5 px/frame | 1,190 | 4,329 | 17 | 165 frames | −495 px | 0 |
| 2.0 px/frame | 1,119 | 3,449 | 16 | 127 frames | −531 px | 0 |

Additional invariants, true for every scenario and both profiles:

- 3,520 / 3,520 HMMM commands executed (55 bands × 64 commands).
- Minimum ready ring slots during scrolling: 15 (one slot may be under construction).
- VBlank overruns: 0.
- Scheduler faults: 0.
- All 55 bands complete, including the deliberate post-scroll drain for
  unsustainable rates.

**Metric definitions:**

- “Missing-band observations” counts visible band/frame mismatches, not
  unique bands.
- “First exposed band” is the first zero-based world-band index found missing.
- “Max request wait” is the maximum number of frames a due scroll-step request
  had to wait before the scheduler could accept it.
- “Min deadline slack” is the smallest (visibility deadline Y − scroll Y at
  band completion). Negative values mean completion was late. For rates that
  fall behind, some bands complete only after the display is blanked at the
  end of the map; those late completions are included in this worst-case
  slack value.

The 0.5 and 1.0 px/frame cases are sustainable on both profiles. At 1.25,
the initial lead delays the first failure until band 19; at 1.5 it is band 17;
at 2.0 it is band 16. The four-command budget itself stays within VBlank in
all cases: the failure above 1 px/frame is a **throughput deficit**, not a
VBlank overrun.

## CI evidence

- ROM Build #95: run `43653750454`, SUCCESS.
- openMSX Diagnostics #96: run `43653821646`, SUCCESS.
- Generic artifact: `sms2msx-msx2-reference-profile-96`, ID `14137850831`.
- Sony artifact: `sms2msx-openmsx-diagnostic-96`, ID `14137870401`.
- Scrolling benchmark ROM SHA-256:
  `915627766c89352428bb49989fd183f0c0298db4f0c348380a0595f57cdb2356`.
- Result block SHA-256:
  `785b60a750ab8926933870a422295a9326818a1d5b13fb8b7ad39eb076d3b483`.

The benchmark and all existing generic SCREEN 5/HMMM, VRAM-bank, generic
page-3 RAM, and Sony OEM page-3 tests passed in Diagnostics #96.

This is openMSX evidence only. No physical MSX2 or HB-F1 hardware test has
been performed.

## Engineering implications and next actions

1. Determine the actual vertical scroll speed and frame cadence in the
   original Penguin Land ROM before integrating the scheduler into gameplay.
2. Treat 1 px/frame as the measured upper bound for the current 64-HMMM-band /
   four-HMMM-frame design, not as a comfortable operating point. At exactly
   1 px/frame the scheduler consumes all four HMMM slots every frame.
3. If the original game needs more than 1 px/frame, optimize the transfer plan
   (reduce HMMM commands per band or change the copy/upload strategy). Simply
   raising the budget to eight is not justified: the earlier timing probe
   measured 184 VBlank overruns in 440 calls at eight commands.
4. Integrate the scheduler with the real scroll-position state machine, then
   arbitrate its HMMM budget against sprites, palette work and other VDP tasks.
5. Validate on physical hardware when available.

The complete game engine/scroll renderer is still not present; this benchmark
validates the ring scheduler's live consumption contract in isolation.
