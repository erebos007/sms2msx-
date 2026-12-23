# PERF-23 — Pixel-positioned dual 16×16 bitmap compositor

Original Pixel Courier SCREEN5 benchmark, Z80 / V9938 / MSX2 with
128 KiB VRAM. Extends PERF-22's native renderer to pixel-unit X motion
of both transparent 16×16 bitmap actors, ten SPR2 hardware actors,
and bidirectional native strip streaming. No existing game code,
graphics, levels or music.

## Run

Load `multi-ntsc.rom` (32 KiB Normal), `multi-pal.rom` (32 KiB Normal)
or `multi-ascii8.rom` (64 KiB ASCII8). Arrows scroll and move the
player; collect the target. Space enables the eight drones and bitmap
actors. Release to return to full-rate rendering. Control ROM omits
bitmap composition with identical input, logic and PSG.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Python 3 + Pillow; supplied z88dk-z80asm, openMSX 22.0.
`--qualify` runs the 1800-tick NTSC and 305-tick directed edge profiles
alone. `--edges-only` repeats only the latter.

## Geometry and scheduler

Both X coordinates range from 0 to 240 inclusive, at single-pixel
resolution. Odd X is legal: HMMM restoration aligns down/up to the
packed pixel byte boundaries (16 pixels for even X, 18 for odd X).
LMMM TIMP writes the exact 16px transparent shape. Y contract remains
upper y=0..32 (bottom <=48), lower y=0..196 (bottom <=212). Both
actors enabled together, upper drawn first. Deep lower footprint
transitions on the front page must have all enabled old/new y>=104
if either exceeds 112; otherwise reject before any VRAM mutation.
No claim of arbitrary cross-zone teleport, free upper Y or unclipped
out-of-range coordinates.

- If an old rectangle crosses its 16px atlas strip, restore using two
  exact byte-complete HMMM segments. Alternatively, obtain the whole
  clean rectangle with one HMMM from a valid neighboring coarse cache
  page. The source must have matching world coordinates, fit on page,
  and be disjoint from both of the neighbor's dirty receipts. A bounded
  atlas-only path is used at the extreme x ranges or for coincident old
  footprints. No dependency on unconstrained content or game assets.
- Prepare the immutable operation plan after next-stream victim selection
  (so invalidated pages cannot be selected as sources), before admitting
  the stream band. Adjacent source pages remain immutable through the
  physical command plan. If the early raster IRQ arrives with the
  stream still busy, latch readiness and defer composition until CE
  and the band fence; never begin a front mutation ahead of its raster.
  A stale stage is rejected if the VBlank tick changed.
- Early-only / intermediate: early IRQ at max(48, last early footprint
  bottom), with offscreen candidates starting at 48. Old lower y>=48
  is deferred to line 128 when using the intermediate slot. SAT swaps
  at 112; lower work waits for early CE completion as needed. The last
  ordinary physical command must complete before retrace and receipt
  must be committed before the next VBlank publication.
- Deep lower object: early upper phase admitted at line 96; retain
  BUSY=4 fence through VBlank; install immutable R2/R18/top SAT only
  when upper region is new and lower region is old. Finish lower
  commands before line 96 of the following raster (all such footprints
  y>=104). Blank display on missed deadline, as independently tested.
- Streaming repairs cover the union of the up-to-four shifted strip
  indices touched by both old objects. Compute/commit the repair union
  before stream commands begin, avoiding CPU gaps between commands.
  Stage budgets 3 rows for ordinary early slot / 8 for deep slot;
  post-pre-scan 6, ordinary loaded 11; cap bands with >=3 repairs at
  9 rows. No changes to native input, simulation or PSG tick rate.

## Verification

The Tcl oracle independently checks immutable source bytes, physical
command descriptors (including legal VDP progress of Y/NY registers
before the breakpoint), partially composed upper/lower raster at
pre-publication, complete cache pages and command target bytes. Python
independently derives original world mapping, simulation, source
admission and operation ordering, overlap union, physical deadlines,
actual reconstructed raster, and presentation cadence.

Decision path: the naive two-segment plan failed the physical deadline;
dynamic raster alone improved safety but had cache holds; changing the
band budget and allowing late pre-admission solved the short route but
not long low-y cases. Neighbor-backed restore reduced command count but
its search overhead remained on the deadline path. Moving selection
and planning out of the raster window and bounding repair-heavy bands
addresses these bottlenecks. See preliminary-failure.txt.

The 1800-tick profiles cover all 16 X residues for each actor. Directed
positions include both boundaries, odd and even positions, overlapping
footprints, adjacent strips and raster zone transitions. Negative
controls test stale cache, unsafe raster write, invalid geometry and
pre-scan deadline. Results are emulator measurements, not physical
hardware qualification or game integration. PNG reconstruction is a
logical pixel oracle rather than optical screen capture.

## Observed results (two independent campaigns)

| Profile | Native logic Hz | Loaded FPS | Recovered FPS | Publications / holds | Physical commands |
|---|---:|---:|---:|---:|---:|
| NTSC mixed | 59.9227 | 29.9611–29.9615 | 59.92 | 1162 / 638 | 5752 |
| PAL mixed | 50.1589 | 25.0793–25.0795 | 50.16 | 1162 / 638 | 5752 |
| ASCII8 NTSC | 59.9227 | 29.9611–29.9615 | 59.92 | 1162 / 638 | 5752 |
| NTSC control | 59.9227 | 59.92 | 59.92 | 1800 / 0 | 2388 |

Each mixed profile: 604 complete bitmap generations; 1200 draws,
1015 contiguous neighbor restores, 115 first atlas segments and
34 continuation segments; 426 strip repair commands; 315 deep and
187 intermediate phases. All 16 X residues covered per actor. No
fault, dropped stage, busy/cache hold, overflow or receipt in
retrace. Three-tick load-entry gaps remain (worst NTSC 49.904946 ms).
39 checked raster samples per mixed profile. Simulation signatures
identical in four profiles. NTSC minimum pre-scan margin 1.058235 ms
(PERF-22: 2.246934 ms); PAL 5.095899 ms. The reduced safety margin
and increased traffic (+349 physical commands per mixed profile)
are measurable costs of pixel positions, not yet real-hardware
margin guarantees. Worst stream-band NTSC 11.571303 ms.

Directed route: 305 ticks, 182 publications / 123 holds, 122 bitmap
transactions, 152 neighbor restores, seven suppressed duplicate
repair indices. Both actors reach bounds of their qualified Y range.
Negative BAD_PATCH first cache mismatch at tick 95; BAD_LATE first
unsafe submit tick 62; BAD_BOUNDS rejects ticks 112/114/116/200 with
state intact and resumes publication. BAD_PREDEADLINE first blanking
at tick 145, line 48, 38.273 microseconds after deadline marker.
ASCII8 bank 4, 384 resource bytes verified. Both independent runs
PASS; nine ROMs, ten TSV traces, and results.json byte-identical.
