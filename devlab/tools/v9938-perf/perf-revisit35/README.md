# PERF-35 — Safe offscreen revisit of stale crossing receipts

Original Pixel Courier SCREEN5 synthetic workload; incremental milestone
based on PERF-34 (64e12237b5b15025fb90b578b06840f4adc0f202). No existing
commercial game code or assets.

## Problem and decision

PERF-34 qualified a transparent pair crossing the fixed SAT split at 112,
using a precomposed immutable 16x20 source. A previously displayed VRAM
page can retain its old crossing receipt while inactive. Returning to it
with a non-composite producer can demand a nominal early cost of 124
lines; the stale geometry forces the old early comparator to 120.
124 + 120 exceeds the unchanged maximum 208, so the producer can be
rejected repeatedly even though the destination page is not scanned.

The previous workaround prolonged the low-pair transition until tick
178. Instead, separate two meanings of the raster fence:

* Logical partition: still derived from **all** old/new active footprints,
  rounded as in PERF-33/34. The original geometric gap check remains
  mandatory. The provisional publication boundary remains 112 or 120.
* Early write permission: if the geometric comparator is at least 112,
  new upper bounds are at most 104 (including disabled producer),
  and the reserved destination is not the displayed physical page,
  move the write comparator forward to line 64. Nothing else is relaxed.
  The new upper bound is saved before folding old receipts into geometry.

Page reservation, streamer victim exclusion, per-actor receipts, exact
restoration union, physical command cost model and streamer caps retain
their existing contracts. Early phase is still finished before VBlank,
and the lower phase has its original predeadline. No early advance is
allowed on the displayed page. The Tcl oracle verifies actual R2 and
front identity at each offscreen command, checks the true descriptor and
pixels, and compares all other valid pages to their independent receipts.
The Python oracle derives the temporal and logical fences separately
and requires every early operation to stay above the logical cut; if it
extends past the early comparator, the reserved page must be invisible.

## Qualification routes

* Existing long pair profile retains the low-pair transition through
  tick 178; its same stale receipt at 146 is now eligible for earlier
  admission even when the previous budget would fit.
* New short transition `revisit`: low pair only through tick 124, then
  normal producer. The stale page is revisited at tick 146; the exact
  20-row merged restore and two separate upper draws need 124 nominal
  lines. New comparator 64 gives 188 <= 208. The prior physical SAT split
  is still 112, logical cut is still 120.
* Run the same short transition in NTSC, PAL and NTSC ASCII8. Check
  all pixels, both exact SATs, source atlas, receipts, publication
  cadence, simulation/PSG signatures and bank-4 resource bytes.
* Compile the same short route without the offscreen advance
  (`NO_OFFSCREEN_ADVANCE`). The 15 requests 146..174 must reject before
  mutation; after reversal the producer can resume on a different candidate.
* Inject a single incompatible request on the *visible* page at tick
  112, with the advance enabled. It must still be rejected with the
  comparator unchanged at 120 and recover at tick 115.
* Preserve the PERF-34 negative control disabling pair composition;
  the new optimization must not rescue unqualified crossing geometry.

## Reproduction

```bash
DEVENV=/path/to/DevEnv-v1.1 bash run.sh
python3 validate.py
DEVENV=/path/to/DevEnv-v1.1 python3 front_negative.py --run
DEVENV=/path/to/DevEnv-v1.1 python3 counterfactual.py --run
```

`bash run.sh --revisit` executes the four directed profiles together.
No GitHub Actions. The complete grouped campaigns include all previous
mixed, control, edge, union, middle, pair and fault profiles.

Scope: this is a bounded offscreen transition, not arbitrary conflicting
new/old geometry. The original guard rejects insufficient vertical gaps,
and visible-page requests continue to obey the visible raster fence.
Only the directed stale receipt cases have been qualified. There is no
claim of additional FPS beyond the existing 30/25 cadence, general
arbitrary producer liveness, real-hardware timing or integrated game
throughput.

## Final qualification

Both full campaigns PASS; 16 ROMs and 18 TSVs byte-identical. Input, simulation and PSG signatures match all four full profiles and PERF-34 for 1800 ticks.

| Profile | Loaded FPS | Physical commands | Early→VBlank minimum ms | Predeadline minimum ms |
|---|---:|---:|---:|---:|
| multi-ntsc | 29.961379 | 7212 | 0.740597 | 3.148724 |
| multi-pal | 25.079484 | 6673 | 2.147480 | 7.652090 |
| multi-ascii8 | 29.961370 | 7212 | 0.725232 | 3.148724 |
| edges | 29.961374 | 1300 | 0.630248 | 3.148724 |
| unions | 29.961369 | 1198 | 0.924978 | 2.679950 |
| middle | 29.961381 | 1270 | 0.688914 | 3.148724 |
| pair | 29.961369 | 1112 | 0.684724 | 3.148724 |
| revisit | 29.961369 | 1202 | 0.684724 | 3.148724 |
| revisit-pal | 25.079490 | 1110 | 1.022197 | 7.652090 |
| revisit-ascii8 | 29.961369 | 1202 | 0.683327 | 3.148724 |

Short transition: 182 publications vs 167 without advance; 122 transactions and 74 raster captures. All 15 formerly rejected requests are accepted. Actual tick 146 margins:

| Profile | Early comparator | Logical cut | Early nominal cost | Completion margin ms |
|---|---:|---:|---:|---:|
| revisit | 64 | 120 | 124 | 2.448356 |
| revisit-pal | 64 | 120 | 124 | 2.413435 |
| revisit-ascii8 | 64 | 120 | 124 | 2.448356 |

Visible-page negative control: rejected tick 112 with unchanged comparator 120; recovered at 115. Pair-disabled counterfactual still rejects 16 requests and recovers at 113. All 66 previous union classes, existing negative controls and bank proofs pass.

Legacy mixed NTSC early minimum 0.747581→0.740597 ms; physical commands 7212→7212. No added throughput claim.

Next: qualify a larger range of logical-to-physical transition geometries and consider offscreen scheduling of additional independent draw/restore work without compromising publication or repair safety.
