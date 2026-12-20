# PERF-14 — Physical page object-coverage cache

Original synthetic SCREEN5 benchmark. No game code/assets or integration.
Same four live simulations and timings as PERF-13, plus boundary cases
and a run that alternates forced full and adaptive operation at runtime.

## Changes

Each clipped object has a 16-bit conservative footprint (bit y*4+x),
including zero for fully clipped/disabled objects. The full-screen
recipe computes the footprint from coordinates it has already clipped.
No second signed clip for the new object and no signed old-object
clipping. For changed raw slots, OR the cached old and new masks.
Unchanged raw slots remain untouched. Unpack union once into the existing
16-byte cell mask. Cache three words per physical page, committed with
the 27-byte raw snapshot only after CE=0 and all planned commands finish.
Invalidated pages always reconstruct; no old footprint read on invalid
pages. Forced full still computes new coverage, allowing later adaptive
operation without stale history.

A 512-byte 4D rectangle table was qualified first. Factorization into
16 column masks and 16 row masks (64 bytes total), combined by AND,
retains the same coverage, saving 437 bytes of total planner code/data.
A third build tested early rejection of nonintersecting objects before
tile clipping; it gave no publication improvement, usually slightly
worse planning cost, so it was rejected. Patches and results for both
alternatives included; apply in a separate copy of the directory with
patch -p1. These alternative reports predate the two edge scenarios.

## API and reproduction

PERF-13 ABI unchanged, with allocation RENDERSIZE=0x263 (611 bytes)
instead of 585, +26. Code/data 1087 bytes instead of 992 (+95).
RBASE can be selected at assembly time, both C100h and C800h tested.
No VDP I/O in planner. Caller must fence external writes and invalidate
before use. Raw input: three stable ordered nine-byte slots (signed
LE x,y; nonnegative LE width,height; packed opaque colour); even x/width;
signed sum must not overflow. Screen 256x212, cells 64x53, fixed
background. Not arbitrary odd-X, transparency, textures or scrolling.
Source include, not a position-independent binary. No physical MSX2
or integrated game validation.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 audit_tables.py
    python3 validate.py
    # after rebuilding PERF-13 or supplying its trace archive:
    python3 compare.py ../perf-module13

## Results

Effective coherent presentations/s (same four synthetic workloads):

| Workload | PERF-13 t8 | PERF-14 t8 | PERF-13 t12 | PERF-14 t12 |
|---|---:|---:|---:|---:|
| sparse | 17.56 | 17.56 | 17.56 | 17.56 |
| overlap | 8.36 | 10.03 | 9.20 | 9.20 |
| dense | 7.52 | 8.36 | 8.36 | 8.36 |
| mixed | 9.20 | 10.03 | 10.87 | 10.87 |

Mean preparation ms:

| Workload | PERF-13 t8 | PERF-14 t8 | PERF-13 t12 | PERF-14 t12 |
|---|---:|---:|---:|---:|
| sparse | 7.09 | 6.14 | 7.09 | 6.45 |
| overlap | 5.00 | 3.40 | 11.44 | 8.92 |
| dense | 4.56 | 3.39 | 8.02 | 6.30 |
| mixed | 4.84 | 3.66 | 8.70 | 7.51 |

Matched old/current scene generations (same threshold, admission pair)
are reported separately in comparison.json. At t8, sparse matched
17 admissions: 6.63 -> 5.97 ms; overlap and dense matched only 3 each
so their aggregate reductions are not purely isolated measurements.
Mixed t12 matched all 14 admissions: 8.70 -> 7.51 ms.
Forced full adds ~0.55–0.65 ms per preparation for coverage generation,
with unchanged publication count in these workloads. Tradeoff is explicit:
keeping coverage coherent even during forced-full mode costs CPU, but
supports later dynamic mode switching. For mixed load t12 is still best
of tested thresholds; for overlap t8 now wins by one presentation.
No universal optimal threshold inferred.

26 nominal configurations: 2939 HMMV completions verified, 2300 cache
hits, 361 coherent publications, 1560 simulation updates, 1872 PSG ticks,
2256 individual coverage words checked against Python geometric reference
at preparation or commit. 256 row/column endpoint combinations audited.
3 deliberately corrupted hidden-page bytes restored with invalidation.
Max audio interval error 0.219 ms, max VBlank publication offset 0.086 ms.
Edge fixture exercises full 256-pixel width, clipping oversized/negative
coordinates, zero extent, offscreen and cross-cell boundaries. t12/t17
both pass. Runtime-switch fixture alternates direct full / threshold 12
according to generation bit 4; 13 coherent publications.
Four negative controls: omitted erase (VBlank 1), omitted old footprint
(11), aliased page coverage (13), omitted external invalidation (26).
Both physical-page raw and coverage state must be committed after VDP
completion. The negative controls prove the visual/cell oracle catches
these classes of faults.

Next: qualify odd-X edges using logical VDP commands while retaining
fast packed HMMV interiors; then transparent source copies and scrolling
on independent original fixtures. Keep separate timing and pixel checks.
Independent rebuild: results.json, validation.txt, and comparison.json byte-identical (including nominal ROM SHA-256).
