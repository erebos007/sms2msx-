# PERF-38 — Advance clean offscreen high-seam composition

Original Pixel Courier SCREEN5 synthetic workload; based on PERF-37
(15a7d2e3251a367e2ef35ee443756ce7e550cbf6). No commercial game assets.

## Decision and implementation

Do not admit arbitrarily unpartitionable new receipts just because the current
destination is offscreen: the next transaction might have to repair that
receipt on the displayed page. Instead reuse the existing independent
geometry proof and remove an unnecessary temporal restriction.

The original guarded split geometry must pass. If the upper guard rounds to
112/120 and the new upper extent exceeds 104, inspect the target: only a
reserved physically invisible page whose DIRTY receipt is clear and whose
new overlay is enabled takes this shortcut. Existing mode 8 sets the early
comparator to 32, clears the provisional deadline and publishes only when the
whole atomic composition is complete. Three independent 16x16 LMMM draws
cost at most 144 nominal lines (108 with the aligned pair), giving
32+144=176 <=208. The general cost/count checks still run before submission.
Visible pages, dirty pages, disabled overlays and invalid geometry retain
the previous path. No new unrestricted geometry or hardware claim.

## Directed proof

The pair/revisit routes reach a clean offscreen cache at tick 96. Two
seam-straddling actors and one deep actor are composed in full before VBlank;
the middle route at tick 272 exercises all three independent draws.
A one-shot negative composite control at tick 96 uses three LMMM draws
instead of the pair atlas, retains identical pixels, SAT and logic, and
tests the worst clean nominal cost. Earlier pair-disabled controls cannot
reach the same offscreen page because they repeatedly reject the visible
transition; they remain separate tests.

Same-source NO_CLEAN_ADVANCE builds exercise the old pre-scan path at ticks
96 and 272 without changing input/logic/audio. All existing dirty-crossing
and bounds tests remain applicable.

Run locally in supplied DevEnv: bash run.sh; python3 validate.py;
python3 counterfactual.py --run; python3 front_negative.py --run;
python3 wrong_order.py --run; python3 clean_no_pair.py --run.
No CI. 

## Final qualification

Both full campaigns PASS; 23 ROMs and 26 TSVs byte-identical. Native route (1800 ticks) matches PERF-37; all three long mixed traces (NTSC/PAL/ASCII8) are byte-identical to PERF-37. All previous publication, bitmap transaction and logical command counts match.

| Profile | Loaded FPS | Full compositions | Full minimum margin ms | All early minimum ms | Physical commands |
|---|---:|---:|---:|---:|---:|
| multi-ntsc | 29.961374 | 37 | 0.719645 | 0.623264 | 7147 |
| multi-pal | 25.079491 | 37 | 0.719645 | 0.891175 | 6692 |
| multi-ascii8 | 29.961364 | 37 | 0.719645 | 0.637232 | 7147 |
| edges | 29.961378 | 6 | 0.721041 | 0.593930 | 1292 |
| unions | 29.961374 | 6 | 0.721041 | 0.617676 | 1186 |
| middle | 29.961376 | 6 | 0.721041 | 0.620470 | 1265 |
| pair | 29.961378 | 7 | 0.721041 | 0.647010 | 1103 |
| revisit | 29.961374 | 6 | 0.721041 | 0.647010 | 1194 |
| revisit-pal | 25.079490 | 6 | 0.721041 | 0.892572 | 1110 |
| revisit-ascii8 | 29.961363 | 6 | 0.719645 | 0.645613 | 1194 |
| cross | 29.961374 | 8 | 0.721041 | 0.647010 | 1101 |
| cross-pal | 25.079484 | 8 | 0.719645 | 0.891175 | 1024 |
| cross-ascii8 | 29.961374 | 8 | 0.721041 | 0.647010 | 1101 |

| Directed profile | Tick | Cost | Completion margin ms | Publication→band ms before→after | Band rows before→after |
|---|---:|---:|---:|---:|---:|
| pair | 96 | 108 | 5.148978 | 3.635378→0.943416 | 10→12 |
| revisit | 96 | 108 | 5.148978 | 3.635378→0.943416 | 10→12 |
| revisit-pal | 96 | 108 | 5.148978 | 2.829131→0.917714 | 12→12 |
| revisit-ascii8 | 96 | 108 | 5.148978 | 3.635378→0.943416 | 10→12 |
| middle | 272 | 144 | 2.968534 | 6.252471→0.943416 | 7→12 |

No extra FPS claim: the optimization releases the odd-frame pre-scan phase only on the newly qualified clean offscreen high-seam transactions. Same-source negative controls and both old negative-order controls confirmed.

Next: evaluate safe handling of genuinely unpartitionable new geometry via a same-tag alternate cache or bounded visible repair, before admitting such receipts.
