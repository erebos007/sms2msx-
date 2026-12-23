# PERF-19 — Native strip streaming and split SPR2 adaptive pipeline

Standalone original Pixel Courier scene. No existing game code, levels,
assets or music. Reuses PERF-18 CE fencing, three cache pages and
PERF-17 completion-feedback cadence policy. All rendering is native
V9938 SCREEN5 / SPR2, not SMS VDP emulation.

## Large map and cache

- World 2048 x 212 pixels, 128 mapped 16-pixel strips, generated
  original 16-strip atlas in VRAM page 3 (27,136 bytes), 128-byte
  ROM map of tile IDs. 11-bit cyclic world positions; 7-bit coarse
  strip tags. Each source strip occupies 16 x 212 pixels. Map is not
  a 256-pixel periodic panorama; atlas strips can recur but ordering
  spans eight screens.
- At startup construct the center and both neighbors directly from
  atlas strips. Runtime prefetch latches the valid adjacent source
  page and direction. Each band copies 240 pixels from the neighbor
  and adds 16 pixels from the atlas at the newly revealed edge.
  No original transparency/pixel processing in the CPU hot copy path.
- Three physical bitmap pages, valid tags published only after 212
  lines complete. Front and opposite neighbor protected from writes.
  Cancel a partial build only at a completed band boundary, then
  restart with immutable source and new direction. Source-page
  provenance, tag relation, tile lookup and both physical commands
  checked independently. One band per VBlank, nominal 10 lines,
  22 bands per full page. Directional lookahead and modular
  camera demand prioritized. Qualified scroll speed one px/2 ticks.
- R18 fine signed -8..+7, R2 page flip at same VBlank. Both
  require entire band transaction complete / CE=0.
  See https://map.grauw.nl/articles/scrolling.php for the R18 hazard.

## Split hardware sprite attribute tables

16x16 SPR2; two SATs / two identical color tables:
top SAT 1F200 (R5=E7), top colors 1F000, bottom SAT 1F600
(R5=EF), bottom colors 1F400, patterns 1F800. Each SAT has 8
left masks (EC) + 8 right masks, instead of 28 mask entries
for an unsplit full-height SAT. 16 mask entries leave 16
actor entries per table (one can be needed for terminator).
Fixed viewport 240 x 212. Top masks cover 0..127, bottom
96..223; both include the same actor entries. 32-line overlap
tolerates transition uncertainty. R19=112, native IM2 line IRQ
selects bottom SAT through R5; VBlank restores top even on a
held frame. S0/S1 independently acknowledged, S0 restored after
S2 CE polling. R5 is changed by line IRQ even during a command
because it does not change any command coordinates or R18;
emulator qualification only, no vendor/physical hardware claim.

The active top SAT is generated/uploaded **first** and checked
complete while S2 VR is still set. The bottom SAT is inactive
until the line IRQ; it is generated/copied/uploaded afterwards,
before the switch. Combined publication marker can be after
vertical retrace in NTSC; this is intentional only for the
inactive table. Both tables use one atomic scene generation.

Scene: one geometric craft, one collection target (normal +
EC variant, only one visible), eight additional drones enabled
while Space held (up to 10 visible actors). Drones use deterministic
tick-based screen-space motion and staggered y. Maximum observed
four sprites/line including two masks. 8/line hardware limit;
dynamic priority/culling of crowded actors not implemented or
validated. The scene uses 11 allocated actor slots + one
terminator; four further slots available per table.

## Adaptive cadence

Simulation, input, collection, PSG pickup tone every VBlank,
regardless of presentation. Safe publication whenever possible.
A missed deadline (busy band or missing cache) enters 1:2 pacing;
require 16 consecutive safe opportunities before returning 1:1.
Longer hysteresis than PERF-17's eight avoids oscillations on
the periodic prefetch workload. Hold never changes R18/R2/sprite
generation; R5 still switches the appropriate existing SAT.
For stress-only variant HEAVY, Space selects **real 24-line
prefetch bands** in addition to drones. This intentionally exceeds
one NTSC VBlank; same map workload and input, different subdivision.
It is a controlled deadline stress, not evidence that eight
additional actors alone require half rate. No artificial waits.

## Run

Load stream-ntsc.rom or stream-pal.rom as Normal 32 KiB ROM, MSX2
with 128KiB VRAM. Left/right move across the original 2048px map;
Up/Down move the craft vertically; Space enables eight drones.
heavy-ntsc.rom is the playable stress variant: hold Space to trigger
longer prefetch bands and stable 30 FPS, release for recovery.
No HUD, music driver, full terrain physics or existing game assets.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Python3/Pillow, z88dk-z80asm, openMSX C-BIOS_MSX2_EU from supplied
DevEnv. Four grouped compilations, five runs: PAL/NTSC normal
2400 ticks each; HEAVY NTSC 600 ticks; exactly matched 600-tick
route replayed under the unmodified normal NTSC binary; negative
BAD_SPLIT 240 ticks. --replay reuses nominal NTSC ROM without
recompilation. No CI. Two independent directories reproduced
results.json byte-for-byte and all ROM hashes.

## Results

| Metric (normal, 2400 ticks each) | PAL | NTSC |
|---|---:|---:|
| Measured simulation Hz | 50.158957 | 59.922721 |
| Visual publication count | 2400 | 2400 |
| Camera moves, including stops/reversals | 1120 | 1120 |
| Coarse swaps | 69 | 69 |
| Distinct valid coarse tags, including startup | 65 | 65 |
| Cyclic-map seam crossings | 2 | 2 |
| Full page builds / cancellations | 66 / 3 | 66 / 3 |
| Worst band time (ms) | 7.771658 | 8.801677 |
| Max tick-marker to last command completion (ms) | 11.560967 | 12.590986 |
| Top SAT completion from tick (ms), max | 1.873702 | 1.873702 |
| Bottom SAT completion from tick (ms), max | 3.356572 | 3.356572 |
| Earliest line switch from tick (ms) | 13.405335 | 10.156598 |
| Max presentation interval (ms) | 20.034390 | 16.785932 |
| Camera lag at publication/hold | 0 px | 0 px |
| Hold count | 0 | 0 |
| Sprite overflow flags | 0 | 0 |

| Matched-route NTSC stress / control | 24-line stress | 10-line control |
|---|---:|---:|
| Simulation ticks/Hz | 600 / 59.922655 | 600 / 59.922655 |
| Light phase (FPS) | 59.920409 | 59.920409 |
| Heavy steady phase (FPS) | 29.961377 | 59.922738 |
| Recovery phase (FPS) | 59.922777 | 59.922768 |
| Adaptive transitions | 66 -> half, 338 -> full | none |
| Published images | 464 | 600 |
| Holds (busy / paced / missing cache) | 73 / 63 / 0 | 0 / 0 / 0 |
| Worst presentation gap (ms) | 33.432182 | 16.784815 |
| Camera lag at all tested holds and pubs | 0 px | 0 px |
| Lost simulation/audio ticks | 0 | 0 |

Phase rates measured on tick ranges 2..60, 100..300, 360..600.
Same input, exact simulation, score, coordinates and PSG state at
all 600 ticks. Oversized bands 18.686ms worst; stress still
maintains 1:2 for entire steady load phase. Regular pipeline
leaves about 4ms of wall-clock time after worst measured tick-to-
command-completion until next nominal NTSC tick; this is not
guaranteed CPU bandwidth nor proof that a bitmap overlay fits.

Four positive runs: 6000 logic/audio ticks, 5864 publications,
6852 verified physical HMMM completions, 5996 verified split
line IRQs, 162 page flips, 156 completed cache builds, six safe
partial discards, 48 logical raster sample checks; no overflow,
bad page, unsafe R18 fence or lost tick. At every instrumented
event compare all valid pages byte-for-byte against an independent
map oracle; check immutable atlas/pattern/color tables; compare
actual commands and completed bands; validate both SATs on
publication/switch and each top upload's VR flag. Independent
Python simulation and conservative sprite line occupancy. State-
derived raster from captured VRAM and both SATs compared against
separately computed world view; no emulator screenshot or physical
raster capture. Wrong line switch negative: 239/239 rejected;
3 logical mask perturbations rejected.

## Scope / decision tree

- If band exceeds deadline, retain last complete generation,
  never R18 during CE. Resume 1:1 only after verified hysteresis.
- If prefetch cannot maintain camera demand, adapt slice size or
  admit earlier, never slow game clock. Tested 30 px/s at NTSC;
  not 60 px/s in this expanded mixed workload.
- If sprite crowding exceeds 6 actor sprites/line (2 masks), need
  deterministic sprite admission / priority and overflow handling.
  Actual physical split timing/flicker still needs real MSX2 test.
- Larger levels require banked strip or tile resources, not just
  the current 16-strip atlas; all 128 possible coarse tags have a
  static oracle, 65 different tags visited during normal routes.
  No ASCII8 banking implemented in this 32KiB fixture.
- PERF-17's moving **bitmap** compositor is not yet unified with
  neighbor-scroll cache (must protect pristine backdrop from
  overlay contamination). Prioritize a dependency-aware dirty
  restoration/overlay strategy or sprite admission before
  adopting actual game workloads. No full-size game integration,
  physical MSX2 timing, or performance claim for an existing title.
