# PERF-21 — Two-object native bitmap compositor, split raster admission

Original interactive Pixel Courier SCREEN5 fixture; pure Z80, V9938,
MSX2 with 128 KiB VRAM. Extends PERF-20 native strip streaming,
per-physical-page dirty receipts, transparent bitmap composition,
split SPR2 and ASCII8 resource bootstrap. No existing game code,
graphics, levels or music.

## Run

Load `multi-ntsc.rom` (Normal 32 KiB), `multi-pal.rom` (Normal 32 KiB),
or `multi-ascii8.rom` (ASCII8 64 KiB). Arrows scroll the 2048px world
and move the player vertically; collect the target. Space enables eight
hardware drones and two distinct transparent bitmap objects.
Release to recover full-rate display without resetting simulation.
`control-ntsc.rom` uses identical input/logic/drone load but no bitmap
composition. `edges.rom` is a directed regression fixture, not a release.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Python 3 + Pillow; supplied z88dk-z80asm, openMSX 22.0.
`bash run.sh --edges-only` rebuilds and reruns the directed profile
without unnecessarily rebuilding the complete suite.

## Physical layout and contract

Same triple cache and atlas as PERF-20. Each physical cache page
holds a validity/coarse tag and independent dirty receipt:
enable bit, x0/y0 and x1/y1. Two original 8x8, 4bpp transparent
tiles share the immutable 16x16 upload at absolute y=736, tile
source x=0 and x=8. Both actors are enabled together for this fixture.
X positions are aligned to 8 (0..248); each 8-pixel footprint is
therefore entirely inside one 16-pixel atlas strip. Y is per-pixel,
upper actor y=0..96 (bottom <=104), second actor y=0..152
(bottom <=160). Both may move independently, cross and overlap
in the upper region. The ordering is actor 0 then actor 1;
hardware sprites remain above bitmap. Geometry beyond this contract
is rejected before staging or writing any page. The lower 52 lines
and larger bitmap objects are **not qualified**.

## Scheduler

At even tick, choose the valid candidate cache page, latch one
generation of simulation state and actor coordinates, and validate
geometry. For a non-front candidate, both objects can be composed
after line 112 independent of Y. For a front candidate, choose
early-only or early+late based on the old and new second actor
footprints. Precisely restore the former 8x8 rectangles with HMMM
from the authoritative atlas (one command per object), then LMMM
TIMP draws transparent objects in priority order.

- Early-only: old0, old1, draw0, draw1 as applicable.
- Split: at line 112 restore old0 and old1 if old1 is already scanned,
  then draw0. Wait in BUSY=3 (no CE command, no streamer admission).
  At line 160 restore old1 if deferred, then draw1. Late old1
  starts at >=105, disjoint from early actor0 (bottom <=104),
  so late restore cannot erase new actor0. Draw1 is last, preserving
  overlap priority including high-to-low transition.
- Line 112 always changes SAT R5 to bottom. Only when needed, update
  R19 to 160 and arm a second line IRQ. On next VBlank restore R19
  to 112 and top SAT. A staged transaction cannot publish partially;
  CE and transaction completion are required. If BUSY=2/3 persists
  at VBlank, existing hard-fault policy blanks display and prevents
  partial publication (not a recovery guarantee). Nominal runs
  never hit this policy.
- At most one streaming band per tick (8 rows when overlay staged,
  12 during other loaded ticks, 10 ordinary). Pacing and coherence
  identical to PERF-20: one logic/input/PSG tick per VBlank,
  1:2 presentation while composing, 16 safe opportunities to
  restore full-rate presentation, 3-tick transition gap on entry.

### Cache contamination repair

For each source actor independently compute its footprint's intersecting
Y interval with the stream band and the surviving shifted strip index.
Union the up-to-two indices (deduplicate overlap), then repair the
shifted dirty region using atlas HMMM before cache commit. Restoration
is deliberately a full strip across the affected stream band. A
full-valid page built from neighbor is pristine. Retained physical
pages have independent receipts. Every cache byte checked against
independent atlas/map/composite oracle, every command descriptor and
affected region checked against expected, transient page excluded
only while BUSY=2/3. Python validates the operation order, two-slot
admission, CE, R19, receipt geometry, repair indices/dedup, actual
logical raster and simulation signature.

## Observed results

Two independent final campaigns: 8 byte-identical ROMs, 8 identical
primary traces, matching results.json. Four 1800-tick profiles,
directed edge test 321 ticks, three negative profiles 320/321 ticks.
No GitHub CI used.

| Profile | Native logic Hz | Stable loaded FPS | Recovered FPS | Publications / holds | Commands |
|---|---:|---:|---:|---:|---:|
| NTSC mixed | 59.9227 | 29.96 | 59.92 | 1162 / 638 | 4776 |
| PAL mixed | 50.1589 | 25.08 | 50.16 | 1162 / 638 | 4776 |
| ASCII8 NTSC | 59.9227 | 29.96 | 59.92 | 1162 / 638 | 4776 |
| NTSC control | 59.9227 | 59.92 | 59.92 | 1800 / 0 | 2388 |

Each mixed profile: 604 complete generations, 1200 draws + 1130
precise restores, 130 ghost-repair commands, 180 second-slot
transactions, 565 front / 39 offscreen transactions, 16 overlapping
publications, 52 complete cache builds, three direction cancellations.
All ordinary publications and holds: camera lag <=1px at the
qualified 1px / 2 ticks. 1799 early split IRQs and 180 extra late
IRQs, no overflow (max 4 sprites/line), no unintended holds,
no runtime faults, dropped stages or position rejects. 31 logical
raster samples/profile. Input/logic/PSG signatures match the control
at every tick including PAL (per tick rather than wall-time equality).

| Timing | Worst measured |
|---|---:|
| Early IRQ to final early command completion (split tx) | 2.729956 ms |
| Late IRQ to transaction completion | 1.820343 ms |
| Late IRQ to resume | 0.087441 ms |
| Early IRQ to complete transaction (any) | 4.860674 ms |
| Early IRQ to admission completion / begin | 0.459276 ms |
| Stream band NTSC (load and repairs) | 12.741843 ms |

All composed generations finish same VBlank interval, with S2
VR clear at completion (before next retrace). Early phase completes
before the late IRQ in all 180 split transactions/profile. The
first load entry still has a three-tick display gap; steady load
exactly two ticks. The two objects are smaller than PERF-20's 16x16
actor, so this is a scheduling/correctness milestone, **not an
area-normalized throughput improvement or proof of two 16x16 actors**.

## Decision tree and evidence

1. Initial experiment delayed all four 8x8 operations until line 160.
   Both NTSC and PAL had first hard deadline fault at tick 163,
   95 busy holds, 1005 publications / 795 holds. Rejected.
   See preliminary-failure.txt (trace hashes and first failure).
2. Split the operation graph at line 112 / 160; ensure late restore
   cannot overlap upper draw, all old footprints restored before
   priority-dependent new draw. Three nominal load cycles pass.
3. Add fail-closed geometry admission. Directed edge profile exercises
   x=0/248, y=0/96/105/152, coincident footprints, transition across
   early/late, and same-strip overlap while streaming. It publishes
   190 frames, 130 generations; exactly one deduplicated repair at
   tick 71 and 23 overlapping publications.
4. Negative BAD_PATCH: corrupted cache first at tick 85; physical
   command matching alone would not have detected the stale overlay.
   BAD_LATE: first unsafe front command tick 162, 88 unsafe
   submissions rejected by independent raster deadline oracle.
   BAD_BOUNDS: invalid lower Y=153, misaligned X=249, upper Y=97
   at ticks 112/114/116; explicit runtime rejection, cache and
   simulation intact, presentation resumes tick 119.
5. Freeze source, validate both independent builds. If any positive
   fails, do not release; if all pass, publish original fixture and
   retain the limits above.

## Next steps

Expand beyond 2 small objects: schedule operations based on old/new
footprint bounds and command-time budget, allowing a safe pre-scan
phase on the next VBlank for bottom-region operations or an offscreen
fallback. Require generation coherence by line, not merely CE at
final marker. Test actual 16x16 actors, varied widths, unaligned x,
more objects, clipping, transition gap elimination, randomized long
routes, explicit deadline fault injection and physical V9938 timing.
No claim of arbitrary y, optical tearing/flicker tests, real hardware
qualification or game integration. Captured PNG is reconstructed
logical raster, not an actual screen capture.
