# PERF-18 — Native horizontal SCREEN5 scrolling, 3-page predictive cache

Independent original Pixel Courier panorama. No existing game code,
graphics, music, levels or title integration.

## Why this architecture

V9938 R18 is a signed 4-bit horizontal display adjustment, not an
unbounded scroll register. Positive values shift the active area left.
A coarse base at multiples of 16 plus fine offset -8..+7 gives a
continuous logical camera. Do not write R18 while CE is active;
this is explicitly hazardous on real V9938 hardware (Grauw's article).
R2 and R18 are published together at VBlank; a split/copy does not
become visible before its full page is complete.

References:
- https://map.grauw.nl/articles/scrolling.php (MSX2 adjust register,
  moving borders, sliced copying and CE hazard)
- https://map.grauw.nl/resources/video/v9938/v9938.pdf (V9938 application manual)

## Implementation

- Pages 0,1,2: cache complete 256x212 coarse views. Page 3: immutable
  256x212 cyclic original panorama. The two adjacent coarse pages are
  prefetched at startup. Runtime prefetch follows actual direction of
  camera demand (lag takes priority over predicted direction).
- Each 16-pixel coarse view built from source with bounded HMMM bands
  of up to 16 lines (two packed commands if source wraps). No VDP
  emulation or per-pixel CPU movement; all x and widths even.
  14 bands complete a full 212-line page.
- Current page and the opposite cached neighbor are protected from
  writes. On reversal, discard only an invisible partial page after
  its current band has completed. Invalid pages are never published.
  One band per VBlank; if a band overruns, wait for the next VBlank
  after completion and hold the last coherent visible page.
- Native IM2 simulation/input/audio update every VBlank, independently
  of band completion. Camera moves one pixel every two ticks by default,
  or one pixel each tick with Space held. A visual catch-up step is
  bounded to one pixel per safe VBlank. On a missing coarse page or
  busy command, hold visual output, not simulation.
- V9938 SPRITE MODE 2: 16x16, 28 high-priority black border masks
  (14 per side), two original geometric actors; four sprite slots total
  remain for actual gameplay actors including these two. Left masks use
  Early Clock. The fixed effective viewport is x=8..247, 240x212;
  masked edges match black backdrop. Native sprite x coordinates
  incorporate coarse base and fine shift. SAT 1F600, colors 1F400,
  patterns 1F800, all in page 3 tail outside the panorama.
- Same nonblocking CE-fence/immutable publication principles as PERF-17,
  but this is a separate pipeline with hardware actors, not yet a
  combination with PERF-17's bitmap actor compositor or its
  completion-feedback adaptive 1:1/1:2 presentation policy. The main
  loop polls CE between independent IRQ ticks; no measured CPU work
  budget beyond the simple fixture.

## Build and exercise

Load scroll-ntsc.rom or scroll-pal.rom, Normal 32 KiB ROM, MSX2 with
128 KiB VRAM. Left/right move the camera and geometric craft through
the looping panorama; Up/Down move the craft vertically; Space boosts
scroll speed. Touch diamonds to collect them (short PSG tone).
No HUD, music driver, complex collisions or level assets.

Use existing DevEnv v1.1 (z88dk-z80asm, openMSX, C-BIOS_MSX2_EU):

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Python 3 + Pillow for generator and state-derived raster proof.
Four grouped compilations; six emulator runs. Both PAL/NTSC executable
ROMs are reused at both speed settings. Per run: 900 ticks with
reversals, rapid reversals, camera wrapping, vertical input, collection,
audio. Two 240-tick extra NTSC variants with deliberately oversized
32-line bands: positive CE fence and negative bypass. Negative ROM
is never a playable candidate.

## Measurements

| Metric, 900 ticks per run | PAL half/fast | NTSC half/fast |
|---|---:|---:|
| Tick rate (fast) | 50.159 Hz | 59.923 Hz |
| Visual publication | 900 / 900 | 900 / 900 |
| Camera moves (including stops/reversal) | 430 / 859 | 430 / 859 |
| Coarse page swaps | 27 / 55 | 27 / 55 |
| Full page builds | 25 / 48 | 25 / 48 |
| Partial page cancellations | 2 / 7 | 2 / 7 |
| Physical commands | 714 / 1406 | 714 / 1406 |
| Worst band time (ms) | 11.879 / 11.823 | 13.380 / 13.380 |
| Worst presentation interval (ms) | 20.018 / 19.984 | 16.771 / 16.735 |
| Output holds, nominal | 0 / 0 | 0 / 0 |
| Maximum camera lag at publication | 0 px | 0 px |

Four nominal sessions total 3600 ticks/publications, 4240 physical
HMMM completions, 164 coarse page swaps, 146 completed prefetches,
18 safe cancellations. All valid pages compared byte-for-byte against
independently rotated world at every instrumented event; immutable
world/pattern/color tables checked likewise. Each complete command
destination independently compared for its exact portion. Source and
destination descriptors, ordered band lifecycle, no write to front,
R2/R18/SPR2 registers, actual SAT bytes, inputs/collection/audio and
CE=0 publication verified. 40 sampled complete logical rasters
constructed from actual VRAM and SAT and compared against a separate
world-coordinate reference (not an emulator screenshot or physical
raster capture). Four deliberate mask perturbations rejected.

Oversized true workload: safe variant 240/240 simulation/audio ticks,
189 publications + 51 holds, zero CE violations. Worst band 24.871 ms,
worst presentation gap 33.390 ms. Deliberate unsafe variant: 51 R18
fences rejected with CE active. openMSX is not claimed to reproduce
the real hardware corruption mechanism; the checker independently
rejects the forbidden register/CE combination.

Second clean build reproduces results.json and all four ROM hashes.
No CI. ROM SHA-256 values in results.json. Worst nominal band plus
IRQ/dispatch from tick marker to final completion: 15.112 ms NTSC
(observed; not a hard WCET bound). Approx. 1.58 ms until next nominal
NTSC tick at this worst load, not enough to assume extra bitmap actors
fit. 60 px/s is for this looping scene with 2 hardware actors only.

## Decision tree and limits

1. If CE still active at VBlank, hold display and continue simulation;
   do not change R18 even if a visual deadline is missed.
2. If a direction change invalidates partial prefetch, cancel only
   after the current band completes; retain opposite neighbor.
3. If full speed with added load cannot fit, use half-speed scroll
   and smaller slices (e.g. 8–10 lines), measuring actual shared
   bitmap/scroll bandwidth; retain tick rate. The benchmark's 16-line
   slices are tuned for this simple scene, not a general scheduling
   budget.
4. To scroll a map larger than one 256-pixel periodic panorama,
   replace page-3 full world by a strip/tile atlas, copy 240-pixel
   overlap from a validated adjacent coarse cache and stream the newly
   exposed 16-pixel strip. Validate map/bank transitions and reversals.
5. The 28 mask sprites consume almost all 32 SAT entries; qualify
   split SAT/mask strategies and sprite overflow before scaling
   actor count. Only four sprite slots remain (two used here).
6. Integrate with PERF-17 as a single scheduler, managing ownership
   of VRAM and CE. No bitmap overlay compositing during prefetch
   qualified yet; source page occupies most of VRAM. A full-size
   level, physical V9938, actual raster/flicker and a complete game
   are not yet qualified. Preserve original simulation rate separately.

