# PERF-36 — Complete offscreen composition before publication

Original Pixel Courier SCREEN5 synthetic workload; incremental milestone
based on PERF-35 (f213de02b0dae870f1d86360b9e9d166f1081905). No existing
commercial game code or assets.

## Decision and implementation

PERF-35 separates the logical upper/lower partition from the temporal
write permission for a reserved offscreen page. PERF-36 reuses that
proof without changing the existing two-phase fallback.

After the original split plan passes admission, upgrade to full
offscreen mode (COSTMODE=7) only if:

* physical destination is not the stage's displayed page;
* all old/new footprint guards and the original phase budgets passed;
* the non-wrapping sum of original early + pre costs + early comparator
  is <=208 nominal raster lines.

The existing descriptor sequence is unchanged, so old restorations and
stable per-zone transparent draws retain their order and the exact
receipt contract. Set the cut to the entire sequence, charge both
phase costs to the early phase, and zero the deferred cost.
The inactive page is reserved by the existing OVPENDING/OVPAGE protocol.
At completion, commit the full receipt, clear BUSY/OVPENDING and set
OVREADY. LASTSLICE prevents another streamer admission until the next
VBlank, which publishes the complete page with CE idle and no PREARM.
The visible page and current R2 must remain unchanged during every
command of this transaction. No new geometry or cost tolerance is used.

The same measured nominal streamer predictor already present in prior
code is enabled for mode 7. Reserve 16 lines from the 208-line cap and
subtract the complete bitmap cost before admitting the even-tick
streamer band. If the remaining budget cannot fit one row plus repair
commands, skip the band. The following odd tick can use the normal
streaming cap: no deferred lower drawing competes with the streamer.
This is a budget heuristic validated in emulator, not a hardware WCET.

## Validation

* Independent Python planner re-derives eligibility and requires the
  actual merged phase budget/cut to match. For every full transaction,
  check CE fences, physical command geometry, fixed front identity and
  R2 during all commands, complete receipt at even-tick completion,
  publication exactly one tick later with PREARM inactive, and positive
  measured completion margin. Tcl independently checks actual pixels
  of every command, every valid unmutated page, and the complete
  receipt before publication.
* Mixed PAL, NTSC and ASCII8: long 1800-tick routes. Retain all edge,
  union, middle, pair, revisit and injected previous fault profiles.
* The same 321-tick NTSC route with NO_FULL_OFFSCREEN uses the original
  provisional publication and lower pre-scan stage; compare identical
  input and simulation signatures, publication cadence, and actual
  deferral events. Prior negative pair and front-page controls are
  separately rerun.
* Existing post-publication capture oracle covers fully completed pages
  at the publication marker, and provisional pages at pre-completion.

## Reproduction

```bash
DEVENV=/path/to/DevEnv-v1.1 bash run.sh
python3 validate.py
DEVENV=/path/to/DevEnv-v1.1 python3 front_negative.py --run
DEVENV=/path/to/DevEnv-v1.1 python3 counterfactual.py --run
```

`bash run.sh --full` groups the short NTSC positive and disabled profiles.
No GitHub Actions. Complete campaigns include all legacy profiles.

Scope: this is an opportunistic full-page *composition* on an already
cached page, not a claim that full backgrounds are rebuilt every frame.
No full path for a visible page or overbudget configuration. Throughput
is that of the synthetic test, not a complete port or physical V9938.

## Final qualification

Both full campaigns PASS; 17 ROMs and 19 TSVs byte-identical. Input, simulation and PSG signatures match all four full profiles and PERF-35 for 1800 ticks.

| Profile | Loaded FPS | Full compositions | Full minimum margin ms | All early minimum ms | Physical commands |
|---|---:|---:|---:|---:|---:|
| multi-ntsc | 29.961370 | 37 | 0.721041 | 0.707073 | 7147 |
| multi-pal | 25.079484 | 37 | 0.719645 | 0.891175 | 6692 |
| multi-ascii8 | 29.961370 | 37 | 0.719645 | 0.707073 | 7147 |
| edges | 29.961372 | 6 | 0.721041 | 0.644216 | 1292 |
| unions | 29.961367 | 6 | 0.721041 | 0.892572 | 1186 |
| middle | 29.961367 | 5 | 0.719645 | 0.672152 | 1264 |
| pair | 29.961376 | 6 | 0.721041 | 0.631645 | 1104 |
| revisit | 29.961376 | 5 | 0.721041 | 0.631645 | 1195 |
| revisit-pal | 25.079485 | 5 | 0.721041 | 0.892572 | 1110 |
| revisit-ascii8 | 29.961374 | 5 | 0.721041 | 0.631645 | 1195 |

Matched 37 odd ticks per mixed profile: no lower pre-scan commands or deadline interrupts for the full transactions. 36 clean destinations and one dirty cleanup; the pair route additionally exercises a dirty composed destination with draws. Aggregate streaming metrics are not a pure VDP microbenchmark: band grouping and partial cache builds can change.

| Profile | Publication→next band mean ms before | After | Rows across 37 matching odd ticks before→after | Pre phases before→after |
|---|---:|---:|---:|---:|
| multi-ntsc | 5.003437 | 1.170925 | 264→423 | 604→567 |
| multi-pal | 3.725032 | 1.161985 | 410→423 | 604→567 |
| multi-ascii8 | 5.003437 | 1.170925 | 264→423 | 604→567 |

Same-source negative build disables full mode for 321 ticks: 6 actual pre-scan phases at [64, 96, 208, 240, 272, 304]; simulation and 190 publications identical. All 66 previous union classes, existing negative controls including disabled pair and visible-page rejection, and bank proofs pass.

Legacy mixed NTSC early minimum 0.740597→0.707073 ms; physical commands 7212→7147. PAL physical commands 6673→6692. No added FPS claim.

Next: evaluate allowing an earlier temporal comparator for entirely offscreen pages with new crossing footprints, and a global restore-before-draw plan for mutually intersecting old/new geometry. Keep two-phase fallback and explicit admission.
