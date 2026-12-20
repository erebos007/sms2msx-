# PERF-09 — Generation-coherent double-buffer publication

Original synthetic SCREEN5 fixture. No game code, assets or music.
Uses PERF-06 guarded independent audio clock and short atomic VDP
transactions; fixed R23=0 for the bitmap oracle. Both 32KiB pages
are tracked, including unchanged tail bytes of each 212-line visible area.

## Reproduce

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
```

Compare 24 combinations: oldest vs latest admission, 1 or 4 HMMV bands,
8/16/32 lines per band, 64/256 CPU work iterations between pumps.
Two deliberately defective controls. Each valid test observes a fixed
120-VBlank interval, between frame markers 1 and 121. The fixture
advances a synthetic logic counter by 3 at each IRQ; it does not simulate
a game. Audio ticks are independent (144 in each observation interval).

## Protocol

- Each admitted render snapshots a generation. Its immutable logical command
  batch consists of 1 or 4 pending band descriptors; at most one is active.
  This is an implicit bounded FIFO, not the general ring implementation from
  PERF-08.
- For each completion, require CE=0 and validate the band's actual VRAM.
  Never modify the front page. No page is eligible until all bands complete.
- Main marks READY; only VBlank ISR may change R2 and release the old
  front page for reuse. A complete image is displayed until replacement.
- Oldest admits every generation in order; latest coalesces unadmitted
  generations at the next idle opportunity, then completes the chosen
  generation without cancellation. No mid-render abort or removal of
  already-submitted VDP commands.
- At the fixed observation boundary stop, possibly with an unfinished or
  READY generation; report it explicitly rather than treating it as visible.

## Evidence

All 24 valid scenarios pass: 4672 observed command completions, every
submitted generation's band order, front-page byte oracle at VBlank and
render markers, complete-page oracle at READY and flip, R2 page state,
VBlank-only publication, quota, monotonic ticks and six PSG registers.
Maximum flip offset from VBlank marker 66.21 microseconds; maximum
within-epoch audio schedule error 0.0762 ms. The two intentionally faulty
variants are rejected: early READY at first flip (VBlank 2); front-page
destination at first submission (VBlank 1).

| Workload (bands × height; CPU work) | Published images (both) | Oldest max age (VBlanks) | Latest max age (VBlanks) |
|---|---:|---:|---:|
| 1 × 8; 64 | 119 | 1 | 1 |
| 4 × 8; 256 | 83 | 37 | 2 |
| 4 × 16; 64 | 59 | 60 | 2 |
| 4 × 32; 64 | 39 | 79 | 3 |

Under strongest load, final display age is 81 vs 5 VBlanks (measured
relative to generation 120; not the maximum age at flip). The latest
policy does not increase throughput: it prevents backlog-induced
staleness. It skips 78 generations at admission in that case, and
has one admitted but unpublished generation at the observation boundary.
All scenarios preserve the independent logic counter and audio ticks.
Measured publication rates for these four workloads: 49.75, 34.70,
24.67 and 16.31 presentations/s under openMSX.

## Decision and limitations

Use latest-generation admission for visually replaceable snapshots only.
Never skip state updates, irreversible side effects, dependent VRAM
operations or actual audio events. Do not equate render submission with
successful publication. A real renderer must snapshot all visible state
and make independent animation/state advancement explicit. No arbitrary
deadline prediction, cancellation, incremental dirty-region reuse,
sprite compositing, real game performance or physical MSX2 qualification
claimed. The test only changes deterministic rectangular bands, not an
entire moving scene. The next qualification should integrate the generic
cache/pump with dependency fences and independently generated dirty regions,
including sprite-table coherence at page publication.
