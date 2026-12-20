# PERF-20 — Native mixed bitmap/SPR2 compositor with strip streaming

Standalone original Pixel Courier fixture, SCREEN5 / V9938 / MSX2,
128 KiB VRAM, pure Z80 assembly. No existing game code, assets or
levels. Integrates the native strip streamer (PERF-19) and bounded
bitmap composition; previously these were separate experiments.

## Interactive ROMs

- `mixed-ntsc.rom` (Normal 32 KiB; 60 Hz).
- `mixed-pal.rom` (Normal 32 KiB; 50 Hz).
- `mixed-ascii8.rom` (ASCII8 64 KiB; 60 Hz).
- Arrows: horizontal world scroll and vertical movement; collect the
  target. Space: eight hardware drones plus a transparent bitmap actor.
  Releasing Space restores full-rate presentation after cleanup and
  hysteresis. Logic, input and pickup PSG continue on every VBlank.
- `control-ntsc.rom`: matching input/logic and eight drones, no bitmap
  actor or half-rate admission. Experimental negative build BAD_PATCH
  is only for the test harness.

## VRAM and rendering contract

Three physical bitmap cache pages 0..2, each 256x212, containing tagged
16-strip views of a wrapping 2048x212 world. Page 3 holds the original
27,136-byte strip atlas, the two SAT/color banks and sprite patterns.
A 16x16 4bpp original transparent actor (128 bytes) is at VRAM
0x17000, y=736 absolute; it occupies eight bytes on each of 16 lines,
outside the displayed 212 lines of page 2. Split SPR2 SATs as in PERF-19.
R18 fine scroll enables native pixel movement; R2 page flip and R18
are fenced on CE=0 and vertical retrace. Each frame has at most ten
visible hardware actors (player, target, eight drones), plus one bitmap actor.

### Bitmap transaction, scheduled after the raster leaves its band

1. On even simulation ticks, latch demand, camera, selected physical
   cache page, coarse tag, actor x, player/target state and input load
   as a single immutable presentation generation.
2. Streamer can submit at most one band that tick, bounded to 8 rows
   when a bitmap transaction is pending (12 otherwise during load,
   10 during ordinary operation). A band consists of HMMM copies of
   a 240px neighbor strip region, new 16px edge, and any repair strips.
3. At R19=112, line ISR changes to bottom SAT. It arms the staged
   transaction only if streaming is idle and the request is current.
4. Foreground nonblocking CE pump restores the two old affected
   16x16 map strips from authoritative atlas if the destination had
   a dirty receipt; LMMM TIMP writes the actor with transparent
   source zero if enabled. Only y=64..79 is modified, after that
   visible band has been scanned; destination can be the current front.
5. On completion, record physical page dirty bit and actor x. Only
   after a complete transaction publish latched generation at next
   VBlank. On an unexpected unfinished bitmap command at VBlank,
   runtime blanks display, records sticky OVFAULT, holds publication.
   This fallback is implemented, not fault-injection-qualified here.

### Cache contamination repair

Every physical cache page records its own overlay provenance, even
when it is not the front. When constructing a neighbor, shifted HMMM
can copy a dirty source's overlay pixels. The dirty receipt allows the
streamer to calculate which of the two source strips survive the
240px shift. If the band intersects y=64..79, restore those target
strips from the immutable map atlas before marking the band complete.
A full valid cache build must be pristine. The Tcl oracle independently
compares every valid non-transient page byte-for-byte, source assets
and per-command descriptor/affected region. Python independently
checks repair strip indices and reconstructed final logical raster.
BAD_PATCH disables the repair; detected at tick 85 on cache commit,
despite individual physical copies matching their descriptors.

### Cadence policy

The bitmap producer proactively switches to even-tick staging,
odd-tick publication (a conservative deadline admission policy,
not proof that full rate is impossible). Clean candidate pages can
return to 1:1 after 16 consecutive safe opportunities. 1:2 cadence
is maintained in three load intervals. Render generation is one tick
old when composed; input, movement, collision/collection and PSG
pickup envelope always advance each VBlank independently. The
first transition from clean to bitmap load costs a 3-tick presentation
gap (ticks 60→63, 540→543, 1100→1103). Steady loaded gaps exactly
two ticks; no unexpected busy/cache holds or missed line IRQs.
Camera lag ≤1px at the qualified speed of one pixel per two ticks.

### ASCII8 bootstrap

Bank 0 contains fixed runtime code, banks 1–3 contain bootstrap
assets. Set mapping registers at 6000/6800/7000/7800 to 0/1/2/4,
copy 256 bytes (128-byte strip map + 128-byte bitmap) from bank 4
at A000h to C300h, verify actual bank and RAM bytes in debugger,
restore bank 3. Source RAM bytes stay immutable throughout route.
This verifies actual banking, not just mapper header or ROM size.
No runtime streaming from arbitrary resource banks is qualified;
the strip atlas is still uploaded at initialization.

## Results (openMSX 22.0 C-BIOS_MSX2_EU)

1800 VBlank route ticks per positive profile, 3 load/recovery cycles,
reversal and wrap crossing. Independent simulation/input/PSG signatures
exactly identical at each tick for all four profiles.

| Profile | native simulation Hz | light FPS | loaded FPS | recovery FPS | publications / holds | commands |
|---|---:|---:|---:|---:|---:|---:|
| NTSC mixed | 59.9227 | 59.92 | 29.96 | 59.92 | 1162 / 638 | 4194 |
| PAL mixed | 50.1589 | 50.16 | 25.08 | 50.16 | 1162 / 638 | 4194 |
| ASCII8 NTSC | 59.9227 | 59.92 | 29.96 | 59.92 | 1162 / 638 | 4194 |
| NTSC control | 59.9227 | 59.92 | 59.92 | 59.92 | 1800 / 0 | 2388 |

Per mixed profile: 604 complete bitmap transactions and publications,
148 ghost repair commands, 52 complete cache builds, three direction
cancellations, 1799 line IRQs, 19 independently reconstructed raster
samples, no SPR2 overflow (max 4 sprites per line), zero unexpected
holds, zero transaction drops/faults. Worst line-IRQ-to-overlay start
0.168737 ms, line-to-overlay completion 5.324420 ms; all bitmap
transactions completed before the next VBlank. Worst entire band
12.667532 ms NTSC, 11.401728 ms PAL. Worst light-to-load presentation
interval 49.904946 ms NTSC / 59.650039 ms PAL (3 ticks).
Stable loaded intervals have 2-tick gaps, not 60 unique FPS.
Control omits only bitmap workload/policy and retains same drones/input.
Both SAT splitting and bitmap layer omission are rejected by raster
negative controls. BAD_PATCH is detected at cache commit, tick 85.

Two full campaigns from independent source-only directories regenerated
five byte-identical ROMs, all five identical primary traces and identical
results.json. No CI consumed. See results.json, validation.log,
reproducibility.txt and archive SHA256SUMS.

## Run locally

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Python 3 + Pillow (raster PNG only), supplied z88dk-z80asm and openMSX.
The harness rebuilds four positive profiles and one negative profile as
one batch. Captures contain actual VRAM and both SATs; PNG reconstructs
logical raster, not an optical/display capture.

## Bounds and next decision

Qualified only for *one* transparent bitmap actor in upper fixed band
y64..79, actual mapped strip cache and two SATs. This is not integrated
game performance or proof of arbitrary actor positions, multiple
bitmap actors, hardware line timing/flicker, terrain collisions or
game music. PAL/NTSC logic follows native retrace; equality is per tick,
not wall-clock game speed. Current sprite cardinality/line limits are
fixture-specific.

Next: generalize safe bitmap transaction admission to multiple bands
and variable raster bounds, with independent deadline/fault injection
and per-page dirty-region union; if a bounded transaction cannot meet
deadline, use a pristine offscreen candidate or reduce producer work.
Measure steady load and transitional gaps, then add a randomized
long route and actual hardware timing check. Preserve independent
simulation signature and strict VBlank publication fence. Only
integrate generic components once those contracts have passed.
