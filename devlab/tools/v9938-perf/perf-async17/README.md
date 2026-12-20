# PERF-17 — Asynchronous bitmap pipeline and adaptive 1:1 / 1:2 cadence

Standalone original Pixel Courier interactive fixture using the qualified
PERF-16 native SCREEN5 copy primitive. No existing game code, assets,
music or title integration. Original geometric assets generated locally.

## Design

- Native IM2 VBlank ISR: input, bounded simulation, collection, five-tick
  PSG pickup envelope and independent tick counters. One update per
  VBlank, even while the VDP is busy or a previous frame is being held.
- Foreground atomically captures the latest simulation generation and
  physical back page, then generates a bounded immutable command batch.
  Restore the entire previous footprint of that *physical* back page;
  then draw the new geometry in layer order and score. Per-page history
  is updated only after completion, not at submission.
- The batch is a linear FIFO of 21 x 15-byte V9938 R32..46 descriptors,
  no more than one command active. Each pump call checks CE at most once
  and submits at most one descriptor. CE polling is nonblocking;
  R15 returns to S#0 before EI. Short DI sections protect VDP transactions.
  Foreground runs a small independent-work proxy between calls; useful
  game work is not measured by this counter.
- Ready is published only after the last CE completion. Only ISR changes
  R2, at VBlank; the old front stays immutable while rendering.
  Unadmitted snapshots are coalesced, not replayed. No abort of active
  commands. If a render exceeds the next VBlank, switch to half rate,
  with two VBlanks minimum between flips. Eight consecutive same-tick
  render completions restore full-rate publication. No forced publication
  of incomplete frames, even if a future workload exceeds two VBlanks.
  This is completion-feedback hysteresis, not a predictive cost model.
- Capacity errors latch ERR and suppress publication (fail closed).
  No dynamic allocation. Queue at C300..C43A, planner at C200..C23E;
  state/control/snapshots/history in C000..C07F; 257-byte IM2 table
  at E000 plus vector at E2E2. Stack and fixture assets excluded.

Keep project-specific simulation and hardware drawing independent. For a
larger CPU workload, a short IRQ plus bounded foreground simulation queue
may be preferable; this small fixture's simulation is safe inside IRQ,
but no universal CPU deadline is demonstrated.

## Run

Load output/pixel-courier-async-pal.rom or output/pixel-courier-async-ntsc.rom
as Normal 32 KiB ROM, MSX2 with 128 KiB VRAM. Cursor arrows move; collect
diamonds. The score cycles 0..9; each pickup emits an original short tone.
Hold Space to add three moving drones (five visible actors total).
Release Space to remove them and observe full-cadence recovery. PAL
simulation follows PAL 50 Hz; NTSC simulation follows NTSC 60 Hz. No PAL
timebase normalization is implemented.

Rebuild and qualify using supplied DevEnv v1.1 (z88dk-z80asm, openMSX,
C-BIOS_MSX2_EU); Python 3 and Pillow:

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Four compilations: PAL, NTSC and two deliberately defective NTSC ROMs.
Eight runs: each nominal ROM under baseline (240 ticks), one stress
cycle (240 ticks) and three successive stress/recovery cycles (720 ticks);
plus both negative controls. Space held ticks 61..156 per 240-tick period;
input route keyed to simulation ticks, never frame count. No CI used. A second clean build and full eight-run suite reproduced
results.json byte-for-byte and all ROM hashes.

## Results (openMSX, local DevEnv)

Six nominal runs, 2400 independent simulation/audio ticks, 1946
presentations, 14730 ordered physical commands completed. No lost ticks,
no pixel/immutable-front failures, no premature/partial publication. Every
ready page and flip checked against complete independent composition,
front and immutable sources checked at all instrumented events;
independent input/collision/score and PSG-envelope recurrence per tick.
Baseline and loaded paths (position, target, score, input excluding Space,
PSG/audio state) are identical at every simulation tick. Repeated runs
reproduce the first stress cycle and independently validate subsequent
cycles. Baseline/loaded routes use the exact same executable ROM.

| Metric | PAL | NTSC |
|---|---:|---:|
| Measured simulation Hz, 240-tick stress | 50.158415 | 59.921933 |
| Rendering, light steady phase | 50.158962 | 59.922743 |
| Rendering, five actors steady phase | 25.079505 | 29.961378 |
| Rendering, recovered steady phase | 50.158962 | 59.922743 |
| Maximum flip gap, all stress and repeat runs (ms) | 39.894735 | 33.398379 |
| Maximum generation age at flip (VBlanks) | 2 | 2 |
| Max load render duration (ms), admission to ready | 28.518988 | 28.709515 |
| Max tick interval deviation, single cycle (ms) | 0.147283 | 0.151362 |
| First mode switch full->half (tick) | 62 | 62 |
| First half->full (tick) | 172 | 176 |
| Queue high-water, single stress cycle | 15/21 | 15/21 |
| Lost simulation ticks | 0 | 0 |

Steady-phase intervals measured on ticks 2..60, 70..150, 182..240
in each cycle. Half cadence = 25 FPS at 50 Hz, 30 FPS at 60 Hz.
The measured stable output is at the corresponding VDP refresh rate,
not a rounded 50/60 Hz clock. Frame repeats are not new images.
Stress phase has three more moving bitmap objects *actually drawn*,
not an artificial sleep. Pre/post-transition time is not included in
steady-phase rates; worst gap includes transitions and recovery.
Maximum generation age is measured at presentation, not throughout the
subsequent display hold. ROM hashes in results.json.

Negative controls independently detected: early READY rejected on all
239 ready frames (also visible front corruption); throttled logic skipped
58 simulation/audio ticks. These test ROMs are intentionally defective,
never use them as playable builds.

No scroll, complex terrain, full audio driver/music, hardware sprite
mixing, arbitrary scene size, real-hardware data or game integration.
Maximum tested load sustained half rate; no proof of 30 FPS on a larger
scene. Above two-VBlank budget must degrade safely rather than promise
an impossible rate. Native scene streaming/scrolling and sprite/bitmap
workload mixing remain next. Do not copy SMS display transactions just
to reproduce their timing. Keep game behavior decoupled from renderer.
