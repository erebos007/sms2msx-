# PERF-34 — Immutable transparent pair composition across the SAT seam

Original Pixel Courier SCREEN5 synthetic workload, based on PERF-33
(commit c8bb36edc96d3c4f0ee9984d0c935c7849e28983). No existing game code/assets.

## Contract and implementation

* Keep the physical SAT split at 112 and logical partition/admission from
  PERF-33. No changes to fence rounding, phase budgets, streamer caps, or
  physical sprite ordering.
* When actors 0 and 1 are both upper, share a strip-aligned X and differ by
  exactly four Y pixels, opcode 13 replaces their two transparent 16x16 LMMM
  draws with one transparent 16x20 LMMM. Actor 2 is in the lower zone by the
  existing one/two-per-zone admission. Both source Y orders are available.
  Stable identity precedence is retained (identity 1 over identity 0),
  including transparent holes and pixels shared by both actors.
* The generator allocates 320 bytes of immutable pair art at X48..79,
  Y224..243 of VRAM page 2 (outside all 212-line cache views). Both
  source orders are independently reconstructed pixel by pixel from
  original single-actor art in Python, and the uploaded bytes are checked
  at runtime by Tcl. ASCII8 retains its existing bank-4 512-byte resource
  layout; these 320 bytes reside in the fixed bootstrap ROM.
* Two 256-pixel LMMM rectangles become one 320-pixel rectangle
  (-37.5% nominal pixel work, -50% command count). Nominal draw cost
  96→60 raster lines. With an exact aligned 20-line old restore (28),
  88 lines fit after comparator 120 under the unchanged cap 208.
  No claim of 37.5% wall-time or general speedup.
* Existing per-actor receipts remain unchanged; old restoration and
  streamer repair union continue to consider every identity. Only the
  physical draw command is coalesced. Other geometry uses the generic
  planner and fails closed if the original admission cannot prove safety.

## Directed producer and decision tree

The `pair` route prepares the aligned pair at low Y during ticks 64..78;
ticks 80..110 sweep the pair over the SAT split, with lower top 97..100
and other top 101..104, alternating both ID orders, four X strips
and a third distinct lower actor. Then the pair returns to low Y and
continues until tick 178 so stale crossing receipts on physical pages
are replaced across the reversal/revisit. An early exit at 126 was
experimentally rejected at 146..174 because old crossing receipts
still constrained the budget. This is safe rejection, not a proof of
automatic arbitrary-producer recovery; the directed producer explicitly
maintains the qualified transition until the revisit.

1. Qualify exact pair source composition, operation, receipt, raster and
   budget gate before accepting the extended route.
2. Test overlapping order/position and page-turn recovery, without
   relaxing the existing capacity estimate.
3. Disable only pair selection in a counterfactual build. Submit the same
   producer: all 16 crossing requests must be rejected before bitmap
   mutation and recover when the pair returns low. This measures the
   actual necessity of the optimization under this admission model.
4. Retain all legacy positive and negative profiles; compare native
   input/logic/audio signatures and timing across full grouped tests.

## Reproduction

```bash
DEVENV=/path/to/DevEnv-v1.1 bash run.sh
python3 validate.py
DEVENV=/path/to/DevEnv-v1.1 python3 counterfactual.py --run
```

`bash run.sh --pair` runs only the 305-tick directed NTSC route.
The full campaign includes PAL, NTSC, ASCII8, control, edges, unions,
middle, pair and four negative profiles. The counterfactual is a separate
build using exactly the same directed producer with pair selection disabled.

Scope: exact two-actor static-art composite with bounded relative
geometry; not a general dynamic composition cache, arbitrary identity
pair, arbitrary overlap, third crossing actor, integrated port or physical
V9938 timing qualification. Native game simulation cadence is represented
by this synthetic workload only.

## Final qualification

Both full campaigns PASS; 12 ROMs and 13 traces byte-identical. Input, simulation and PSG signatures match all four full profiles and PERF-33 for 1800 ticks.

| Profile | Loaded FPS | Physical commands | Early→VBlank minimum ms | Predeadline minimum ms |
|---|---:|---:|---:|---:|
| multi-ntsc | 29.961377 | 7212 | 0.747581 | 3.148724 |
| multi-pal | 25.079486 | 6673 | 2.147480 | 7.652090 |
| multi-ascii8 | 29.961368 | 7212 | 0.747581 | 3.148724 |
| edges | 29.961378 | 1300 | 0.722438 | 3.148724 |
| unions | 29.961367 | 1198 | 0.917994 | 2.679950 |
| middle | 29.961381 | 1270 | 0.750375 | 3.148724 |
| pair | 29.961363 | 1112 | 0.740597 | 3.148724 |

Directed pair: 182 publications, 122 transactions, 74 independent captures, 58 coalesced draws including 16 double-crossing draws, two orders, minimum crossing completion margin 1.022197 ms. No unexpected holds, cache misses, dropped splits or faults. Counterfactual: 16 rejections at cost 124 + fence 120 > 208, zero rejected bitmap mutations, 166 vs 182 publications, restored at tick 113. Same native signature.

Legacy mixed NTSC early minimum 0.786692→0.747581 ms, physical commands 7212→7212. Existing union profiles additionally exercise the pair opcode twice. Full 66/66 restoration union order coverage, all legacy injected faults and 512-byte ASCII8 banking retained.

Next: avoid stale-receipt rejection by qualifying an explicit bounded producer transition protocol and expand the immutable composite key beyond the single identity pair if measured benefit warrants the VRAM cost.
