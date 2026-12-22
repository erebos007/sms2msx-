# PERF-37 — Global restore-before-draw for conflicting offscreen receipts

Original Pixel Courier SCREEN5 synthetic workload, based on PERF-36
(101621c32411539af07063c845d1024680009aee). No commercial game assets or code.

## Admission and composition

PERF-36 required the combined old/new receipt geometry to permit the two-part
plan before upgrading to a full offscreen composition. This rejects a legal
new receipt when an old lower footprint intersects a new upper footprint.
PERF-37 adds cost mode 8, reached only when the combined guarded gap fails,
the destination is reserved and physically offscreen, load is enabled, and the
new receipt independently passes the partition guards. Existing footprint
bounds, cache identity, and the visible-page path are unchanged.

The global plan restores all old footprints (including eligible merged
restorations) before drawing the new actors in identity order; the aligned
upper pair remains a single opaque composite. No lower pre-scan phase or
provisional publication: EARLYLINE=32, PREDEAD=PRESPLIT=0. Admission requires
nominal command cost + 32 <=208, at most nine descriptors, and no overflow.
If admission fails, no command is launched. The existing completion and
publication protocol reserves the inactive page until the last command.
Mode 6/7 remains the normal path for non-conflicting geometry.

## Directed test

At tick 146 the inactive page 0 is revisited while page 1 is displayed.
Old actor 2 at (160,112) intersects new actor 1 at (160,104), part of an
aligned pair; new actor 2 is at Y=176. The combined guarded gap fails but
new geometry is individually admissible. Commands [12,2,13,10] (old merged
pair, old third, new pair, new third) cost 160 nominal lines. An intentionally
incorrect zone-order planner [12,13,2,10] erases the new pair's lower pixels;
the independent VRAM receipt oracle identifies the failure at ovdone. The next
publication differs by 50 bitmap bytes / 92 pixels on rows 112..119; SAT bytes
are unchanged.
A same-source disabled mode must reject tick 146 safely and recover tick 149.

Reproduce with supplied DevEnv: bash run.sh (complete grouped local matrix),
python3 validate.py, python3 counterfactual.py --run,
python3 front_negative.py --run, python3 wrong_order.py --run.
The short directed matrix is bash run.sh --cross. No CI required.

Scope: only guarded three-actor synthetic compositions and the measured emulator
configuration; no unrestricted overlapping sprites, real-hardware or complete
game throughput claim. No new FPS claim until the entire matrix qualifies.

## Final qualification

Both full campaigns PASS; 21 ROMs and 24 TSVs byte-identical. Native route (1800 ticks) matches PERF-36. All previous publication, bitmap transaction and logical command counts match.

| Profile | Loaded FPS | Full compositions | Full minimum margin ms | All early minimum ms | Physical commands |
|---|---:|---:|---:|---:|---:|
| multi-ntsc | 29.961374 | 37 | 0.719645 | 0.623264 | 7147 |
| multi-pal | 25.079491 | 37 | 0.719645 | 0.891175 | 6692 |
| multi-ascii8 | 29.961364 | 37 | 0.719645 | 0.637232 | 7147 |
| edges | 29.961378 | 6 | 0.721041 | 0.593930 | 1292 |
| unions | 29.961374 | 6 | 0.721041 | 0.617676 | 1186 |
| middle | 29.961372 | 5 | 0.719645 | 0.620470 | 1264 |
| pair | 29.961365 | 6 | 0.719645 | 0.645613 | 1104 |
| revisit | 29.961372 | 5 | 0.721041 | 0.647010 | 1195 |
| revisit-pal | 25.079485 | 5 | 0.721041 | 0.892572 | 1110 |
| revisit-ascii8 | 29.961372 | 5 | 0.721041 | 0.647010 | 1195 |
| cross | 29.961374 | 8 | 0.721041 | 0.647010 | 1101 |
| cross-pal | 25.079484 | 8 | 0.719645 | 0.891175 | 1024 |
| cross-ascii8 | 29.961374 | 8 | 0.721041 | 0.647010 | 1101 |

All three directed variants: mode 8 at tick 146, 160 nominal lines, 2.458692 ms actual completion margin, zero unintended holds. Disabled variant rejects safely; unsafe order corrupts the receipt; both preserve native signature.

Legacy mixed NTSC early minimum 0.707073→0.623264 ms; physical commands 7147→7147. PAL physical commands 6692→6692. No added FPS claim.

Next: evaluate admitting entirely offscreen geometry with a less restrictive new-receipt partition, but only with explicit full cost and receipt proof. Keep visible-page guards and budget fallback.
