# PERF-12 — Runtime Z80 clipping and footprint-based admission

Original synthetic SCREEN5 renderer fixture, no game code/assets/music.
PERF-11 used precomputed command recipes. Here ROM contains only 27
bytes per scene generation (three stable object slots, each signed x/y,
nonnegative width/height, packed colour). All clipping, background
restoration, command construction and routing execute in Z80 ASM.
Python creates the raw input stream and independent pixel oracle,
not the HMMV recipes. Object positions themselves are still prerecorded.

## Reproduce

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
# optional: reproduce command-service model fit using PERF-11 full traces
python3 calibrate.py ../perf-rect11/output
```

31 nominal scenarios (3 profiles × 5 policies × 2 work sizes, plus
clustered sprites) and 3 negative controls; 60-VBlank observation window.

## Module and contracts

renderer.asm foreground routines:
- prepare_recipes: convert raw signed rectangle origins to clipped
  whole-screen opaque recipe; use unsigned byte-pair X (0..128), Y
  (0..212) for tile intersections. Coordinates and extents fit signed
  16-bit when summed; horizontal edges must be even. 4x4 fixed grid,
  64x53 pixels per cell; 1 background + at most 3 overlay commands.
- exact tag policy: RAM recipe record (count + up to 4 six-byte commands),
  two physical-page tag arrays (800 bytes); compare only used payload;
  copy on final observed CE=0, not submission.
- footprint policy: 2 x 27 bytes physical-page raw snapshots and validity,
  16-byte dirty mask; mark union of visible old and new object footprints
  when a stable slot changes. Untouched cells preserve the last completed
  image for that physical page; repaint all intersecting objects in order.
  Initial invalid page or at least 8 candidate tiles => full redraw;
  otherwise build recipes for those candidates only. Snapshot saved only
  after all bitmap commands complete, before READY. No conflicting
  external writers allowed without invalidating the page snapshot.
- Scratch/recipe/tag ranges C100h–C6A0h; clock/queue/SAT metadata below
  C100h. ISR preserves AF/BC/DE/HL and does not touch IX or renderer state.
  Foreground owns these ranges. Not yet a relocatable library ABI.
- Full, dirty, adapt9, model, footprint tested on identical raw streams.
  Existing native clock and VBlank R2/R5 publication retained.

## Model experiment

Fit observed command service from PERF-11 (submit to CE observation,
including polling): work64 intercept 0.503 ms, slope 0.001379 ms/pixel;
work256 1.463 ms, 0.001368 ms/pixel. RMSE 0.466/0.870 ms. Rounded estimate
uses ceil(area/64)+6 or +17 units per command. Not a physical VDP timing
formula; cost computation itself has significant overhead.

Initial runtime planner clipped signed coordinates for every cell and
took about 18–30 ms (preliminary, not final matrix). Preclip once then
unsigned intersection reduces that cost, but exact tile comparison and
cost model still consume too much CPU. Footprint admission reduces the
number of built recipes and avoids full per-cell scanning of payloads.

## Decision

Retain footprint as candidate for sparse motion, full redraw for known
dense producers. Do not select the detailed cost model for now; it
increases CPU preparation time and can lose presentations. Full fallback
threshold 8 is empirical. Compare against original PERF-11 precomputed
benchmark: runtime work is newly included and rates are lower.
No existing game integration, arbitrary odd-X clipping, transparencies,
texture copies, actual sprite rasterization, scroll or physical MSX2
tested. Next: profile and extract a relocatable module, use hardware
sprite primitives for independent moving overlays, qualify runtime API
against a second synthetic scene with independent state updates.

## Final matrix results

| Profile (work64) | Full FPS | Dirty FPS | Model FPS | Footprint FPS | Footprint mean prep ms |
|---|---:|---:|---:|---:|---:|
| Sparse | 9.20 | 19.23 | 17.56 | 22.57 | 5.00 |
| Overlap | 9.20 | 8.36 | 7.52 | 8.36 | 4.65 |
| Dense | 8.36 | 6.69 | 6.69 | 7.52 | 4.60 |

Sparse work64 exact dirty preparation mean 10.76 ms; model 17.98 ms.
Footprint is 2.45x the runtime full baseline for sparse, but loses one
publication over 60 VBlanks versus direct full for overlap/dense work64.
All valid cases: 2975 observed command completions, 2456 validated hits,
385 coherent publications, independent 72 ticks / 60 logical updates,
max audio interval error 0.317 ms, max flip offset 0.086 ms.
Negative controls: shared tags first bad hit at VBlank 9; omit erase
first bad command at VBlank 1; omit old footprint first bad hit at
VBlank 11. Clustered ten-sprite variant reports overflow at 18 VBlank
samples; spread controls zero (S0 is also acknowledged by line IRQ).
Two independent builds had byte-identical result JSON including ROM hashes.
