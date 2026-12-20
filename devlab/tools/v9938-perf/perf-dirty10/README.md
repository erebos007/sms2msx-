# PERF-10 — Page-local dirty regions and coherent sprite tables

Original synthetic SCREEN5 fixture derived from PERF-09. No game code,
assets or audio. Compares full vs dirty render for 4 fixed 256-pixel-wide
bands, 16/32 lines each, with 64/256 CPU-work iterations between pumps.
Sparse/mixed/dense synthetic scene identities are generated independently
of timings. The scene uses 16 exact packed-colour identities, not arbitrary
textures or hashes. 24 matched cases, one valid external-write test,
three deliberately defective controls.

## Reproduce

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
```

## Contracts

- Physical page × band tags: 8 identities in RAM; FFh means invalid, valid
  IDs 0..15. Compare the desired identity of the admitted generation against
  the actual hidden physical page, never the last displayed generation.
  Update a tag only on observed CE=0, not on submission.
- The four-band batch is the bounded implicit queue of PERF-09, with
  interruptible work between polls. Hit bypasses the command; miss submits
  and waits for completion before advancing. No arbitrary rectangle overlap
  or full PERF-08 ring integration claimed.
- CPU VRAM writes require a dependency fence; the external writer runs at
  generation admission with no active command, mutates hidden band 1 and
  invalidates exactly that physical tag. A diagnostic settlement margin
  precedes the trace marker for both positive and negative variants.
- Mode-2 sprite attributes double buffered: SAT at 10200h/10600h, fixed
  colour data at 10000h/10400h, shared immutable 8-row pattern at 12000h.
  Main writes the hidden SAT only after the bitmap batch is complete.
  READY is published after that write. ISR switches R2 and R5 in the
  same VBlank before releasing the old front page. R11=2 and R6=24h remain
  fixed. Probe checks both SAT bytes and selected registers, not actual
  rasterized sprite appearance. CPU port transaction remains bounded.
- Oracle checks entire 212-line front bitmap, complete hidden bitmap at
  READY, SAT bytes, fixed colour and pattern data, each band at completion
  or hit; trace validator independently reconstructs all physical-page tags.
  Logic counter and guarded PSG clock advance independently.

## Results (openMSX 22.0, C-BIOS_MSX2_EU)

25 nominal scenarios: 4424 observed HMMV completions, 2166 validated
cache hits, 1624 coherent publications. All retain 120 logical updates
and 144 audio ticks per observation window; maximum flip offset from
VBlank marker 85.49 microseconds; max within-epoch audio schedule error
0.092 ms. No physical MSX2 measurement.

Representative cases with 64 CPU iterations per pump:

| Scene / height | Full presentations/s | Dirty presentations/s | Full commands | Dirty commands | Dirty hits |
|---|---:|---:|---:|---:|---:|
| Sparse / 16 | 24.67 | 48.92 | 240 | 86 | 386 |
| Sparse / 32 | 16.31 | 40.56 | 160 | 84 | 307 |
| Mixed / 16 | 24.67 | 45.16 | 240 | 268 | 167 |
| Mixed / 32 | 16.31 | 24.25 | 160 | 168 | 68 |
| Dense / 16 | 24.67 | 24.67 | 240 | 240 | 0 |
| Dense / 32 | 16.31 | 16.31 | 160 | 160 | 0 |

Fixed 120-VBlank observation window: more presentations can increase
the aggregate command count even while per-image work falls. In sparse
16-line case, 117 vs 59 presentations, 86 vs 240 completed commands.
Dense cases have equal publication counts, not proven zero CPU overhead.
Mixed 16-line case with 256-iteration pacing achieves 29.69 presentations/s
rather than 45.16; pump frequency still matters.

Negative controls fail at intended points: shared tags (hit, VBlank 3),
missing SAT selector flip (flip, VBlank 3), missing invalidation (hit,
VBlank 40). External write itself is confirmed for both positive and
negative cases; positive repairs exactly one extra band on this scenario.

## Decision and limitations

Retain page-local identities, completion-based tags and atomic
bitmap+SAT publication for replaceable snapshots. Do not equate this with
a validated whole-game renderer: fixed nonoverlapping colour bands, one
synthetic sprite and immutable pattern/colour data. No arbitrary
texture blending, scrolling, dynamic pattern/color cache, real game
integration, actual rendered sprite pixel or physical hardware validation.
The next qualification should cover moving dirty rectangles, overlap
dependencies, clipping and multi-sprite contention using the same contracts.
