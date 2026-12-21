# PERF-31 — Dynamic three-actor raster fences and exact restoration unions

Original Pixel Courier SCREEN5 synthetic workload; separate milestone based on
PERF-30 (8d66a147c1c2279f0fc7a729aceb4941e7ad4af7). No existing game
code/assets. Keep PERF-30 and PERF-29 unchanged as regression references.

## Contract and architecture

- Three distinct 16×16 transparent bitmap actors and per-page dirty receipts.
  Legal producer coordinates X=0..240; Y=0..88 (upper) or Y=112..196
  (lower). One or two new actors must occupy each zone. The SAT split
  stays at raster line 112; footprints may not straddle it. This is a
  broadened but still bounded geometry contract, not arbitrary 3-object
  scheduling. The mixed route rotates identities, alternating two upper
  and one lower and one upper and two lower; the two lower actors often
  overlap and share an aligned X, but independent X cases also occur.
- Dynamic fences use **both** the active old receipt and incoming actors.
  Early comparator = max(32, maximum upper bottom); lower deadline =
  minimum lower top minus 8, conservatively normalized to line 104 or
  112 around the SAT split. Old and new membership are independent.
  Upper restores/draws finish before VBlank; publish coherent upper
  result and the old lower area provisionally. Finish all lower
  restores/draws before its first affected scanline. Switching between
  one and two lower actors is not a special-case identity convention.
- Restore all old operands before drawing new ones within each zone;
  stable actor identity priority. Detect at most one pair of aligned
  old rectangles in the same X strip with touching/overlapping Y
  intervals. Their exact union is one HMMM using the immutable atlas:
  16px wide, height 16+absolute old Y difference (16..32). The tested
  mixed route exercises height 24 only, so the remaining union heights
  still need a directed coverage sweep. Opcode 12
  represents this exact union. No expansion into an unrelated dirty
  region; touching pairs across a zone are excluded by the geometry
  contract. All other restorations retain two-strip handling.
- Planner checks physical cost per zone: 48 nominal lines/draw,
  restored width+8 per single strip, merged height+8 for the union.
  Require early cost + early comparator <=208 and pre cost <=deadline
  before mutation. Row caps depend on actual estimated work and
  number of repairs for each band; NTSC allows extra post rows
  when lower cost <=128. The caps are measured and conservative,
  not a certified WCET model for every legal coordinate tuple.
- CPU optimization: one sequential HL write cursor and C cost
  accumulator for the plan, direct fixed three-actor operands;
  no per-op RAM-index append subroutine traffic. This is independent of
  VDP command duration. Immutable successor queues remain overlapped
  with active CE, with separate stream and bitmap prefixes.
- No new VRAM pages; three page receipts, 6-tile repair union,
  nine descriptor slots. New planner state uses the existing
  initialization region C2FC..C2FF and C2F8. ASCII8 still copies
  and verifies the 512-byte bank-4 map/art resource.

## Reproduction

```bash
DEVENV=/path/to/DevEnv-v1.1 bash run.sh
python3 validate.py
```

Local tools: z88dk-z80asm, openMSX, Python/Pillow. No GitHub Actions.
8 ROMs: mixed PAL, NTSC and ASCII8; no-bitmap control; directed
edge profile; missing-repair, invalid producer and predeadline negative
controls. Tcl checks every actual physical command, its source,
receipt and pixels (including variable-height unions); Python independently
constructs each plan, fence, cost and repair union, reconstructs the
raster and matches native input/logic/PSG signatures. Capture samples
include per-actor omission and incorrect split negative controls.

## Decision tree and calibration

1. Dynamic fences without merge, 11-row NTSC stage: first overrun at
   tick 259; reduce the stage caps.
2. Stage 9/10, clean post cap 5: safe in short tested route but cache
   misses around tick 272; increasing unmerged post to 6 overran tick 260.
3. Add exact old-union restore; cap clean stage at 9 for early cost
   80..82. Trial 5: no mixed-route VDP fault, but cache one row short
   at tick 272; directed route early deadline fault at tick 205.
4. Replace generic per-actor append/index loop with direct cursor
   planner. Increase repair-specific post caps only for lower cost
   <=128. Trial 6 passes 321 mixed NTSC ticks, 321 mixed PAL ticks and
   305 directed NTSC ticks, including predeadlines 104, 112 and later;
   zero unintended holds or missed deadlines.
5. Qualify through two independent full local campaigns; require both
   pixel/command oracles, cadence, negative controls and reproducibility.

6. Trial 6's full NTSC trace exposed late cache requests at ticks 1552
   (six rows short) and 1586 (four rows short); no raster fault. PAL
   completed with no unintended hold. Direct A/B on the short NTSC
   route (trial 5 versus trial 6), matching 105 transactions before
   the first cache hold by tick, cost, merge mask and op count:
   mean stage-to-plan marker 1.845874 → 1.019781 ms (−44.8%);
   worst 1.944381 → 1.145397 ms. This includes the actual marker
   interval, not isolated cycle accounting. Reinvest only measured
   headroom: NTSC early class below 160 lines with no repairs can
   run 6 rows rather than 5; with one repair 4 rather than 3.
   High-cost no-repair class and two-or-more repairs remain capped.
   Retest long directed and mixed NTSC before full campaigns.

## Final qualification

Two independently built and executed grouped campaigns: 8 ROMs, 9 traces, byte-identical result JSON. Both validators PASS. Native logic/input/PSG signatures match all four full profiles and PERF-30 (1,800 ticks). Three mixed profiles each have 1,162 publications, 604 completed bitmap transactions and 600 draws of each distinct actor. Zero unintended holds, cache misses, dropped splits or compositor faults.

| Profile | Loaded FPS | Physical commands | Stream cache hits | Bitmap cache hits | Minimum early→VBlank (ms) | Minimum stream→VBlank (ms) | Minimum predeadline (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| multi-ntsc | 29.961368 | 7244 | 1813 | 3388 | 0.433854 | 0.600076 | 2.749791 |
| multi-pal | 25.079486 | 6673 | 1515 | 3053 | 1.929575 | 1.246807 | 7.416864 |
| multi-ascii8 | 29.961368 | 7244 | 1813 | 3388 | 0.433854 | 0.600076 | 2.749791 |

NTSC: 208 exact combined restorations, each replacing two physical commands (one saved per qualifying old pair). Across the changed geometry route: 7464→7244 commands, not a pure speed comparison. 51 distinct fence pairs, 17 early comparator values, 39 lower deadlines; 6 changes in number of lower active actors. All three identities independently enter both zones. Receipt transitions: {'0->1': 22, '1->1': 309, '1->2': 3, '2->2': 248, '0->2': 17, '2->0': 2, '2->1': 1, '1->0': 2}. Actual sampled ranges Y: [[0, 183], [8, 183], [0, 175]].

Directed cases: 182 publications, 122 transactions, 24 merged restores. Includes X=0/240/239 and lower Y=112/120; deadline 104 or 112. Minimum early margin 0.405918 ms; lower margin 2.749791 ms. Normal minimum early margin narrows compared to PERF-30 (0.662375→0.433854 ms).

Negative controls: six invalid producer requests reject before mutation and recover ([112, 114, 116, 200, 208, 224]); omitted repair detected at tick 91; forced predeadline fault blanks the display at tick 67. ASCII8 boot verified 512 resource bytes.

## Next decision

The remaining critical limit is the early-to-VBlank margin, not the current lower deadline. Next, reduce restore/draw and CPU work in costly upper combinations or exploit a measured dynamically selected third phase, preserving this three-object route as a regression gate. If placement falls outside the current zone contract, do not assume the tested caps apply: classify and reject/route to another safe path, preserving native logic. No arbitrary-geometry, real hardware or integrated game performance claims.
