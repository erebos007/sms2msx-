# PERF-33 — Independent logical partition across the physical SAT seam

Original Pixel Courier SCREEN5 synthetic workload, separate milestone based on
PERF-32 (5da87dd4bf8e3919e028ae006e66d896d06d0757). No existing game code/assets.

## Changes and invariants

- Physical SAT split remains at raster line 112; the bitmap provisional
  publication boundary is no longer tied to that line. Upper operand
  tops may now be Y=0..104 (previously 0..88); lower tops remain
  Y=112..196. One or two new actors in each class. X remains 0..240.
  Y=105..111 stays excluded. Old and new receipts use the same classification
  by top Y, and must independently remain legal.
- Compute the highest bottom among active upper old/new operands, with
  minimum 32, then conservatively round the early comparator 105..112
  up to 112 and 113..120 up to 120. This avoids adjacent line IRQ
  comparators around the SAT seam; it never schedules a write sooner.
  Compute the minimum lower top across both receipts; subtract 8 lines.
  Reject before peak budget or VRAM mutation unless this raw lower
  deadline is at least the rounded early comparator. The predeadline
  retains the prior conservative normalization around line 112.
- Logical composition boundary = max(112, rounded early comparator).
  In this supported contract it is 112 or 120, independent of fixed SAT
  split. This guarantees each upper old/new footprint is entirely above
  the logical boundary and each lower old/new footprint starts at least
  eight lines after the early comparator. Therefore no restore/draw
  dependency crosses phases, including exact merged old unions.
- Existing cost admission remains mandatory, before any mutation.
  Neither cost estimates nor streamer caps are relaxed. Prior R15
  and asynchronous command submission convention is unchanged.
  Existing split IRQ path first selects bottom SAT, then arms the
  later early comparator; equality (112) is handled in the same IRQ.
- Provisional publication oracle compares every VRAM byte on either
  side of the actual logical boundary against the appropriate old/new
  independent composites. The Python oracle independently derives both
  fences, rounded comparator and expected boundary from active receipts.
  Fixed SAT split checks and per-command physical pixel checks remain.

## Directed new geometry and controls

The new `middle` profile enters one-upper/two-lower configuration
before sweeping the single aligned upper actor through every Y=89..104
(ticks 262..300). It subsequently returns to the ordinary route. Repeats
positive lower operand order at union heights 19 and 27, which PERF-32
could not hit because of physical page transitions. All publications in
the middle sweep are captured; each physical restoration and transparent
draw is checked against the independent source and target oracles.
The existing `edges` and `unions` profiles remain unchanged. The combined
coverage gate requires all 66 height×zone×order classes: both signs for
heights 17..32, equality for height 16, in both zones.

The previous invalid seam coordinate at tick 208 is replaced by two
individually legal positions (upper Y=100; lower Y=120) with insufficient
guarded gap. Both active receipts are considered; reject before stage
or mutation. Other invalid producer requests and injected repair,
predeadline and R15 faults remain covered.

## Decision tree

1. Keep measured PERF-32 caps; separate physical split from logical
   partition using conservative comparator mapping and explicit guard.
2. First grouped 321/305-tick profiles passed (PAL, NTSC, edges, unions,
   middle). Early line 112 and 120 observed in middle, with no hold or
   corruption. No new budget class was introduced.
3. Add two missing lower merge order repetitions to the same middle
   profile. Directed 305 ticks pass, 182 publications, 49 captures.
   Combined actual union coverage reaches 66/66; 112 and 120 phases
   remain admitted safely.
4. Two independent complete campaigns; require complete legacy regression,
   all new coverage and negative controls, byte-identical artifacts/traces.

## Reproduction

```bash
DEVENV=/path/to/DevEnv-v1.1 bash run.sh
python3 validate.py
```

Local tools: z88dk-z80asm, openMSX, Python/Pillow. No GitHub Actions.
11 ROMs; three mixed, one control, three directed, four negative.
`--middle` rebuilds and runs only the directed 305-tick profile;
`--quick` groups all short positive profiles; `--ntsc-long` groups
long NTSC and all directed NTSC profiles. Full campaign verifies
ASCII8 512-byte resources, per-page receipts, all VDP commands and
pixels, R15 domain, physical split, input/audio/simulation and cadence.
No arbitrary 3-object producer, seam-crossing lower or arbitrary-size
actor claim. The actual covered seam path is an aligned single upper
actor with two lower actors, not every admitted coordinate combination.
Hardware timing and integrated game throughput remain unqualified.

## Final qualification

Two independently built and executed grouped campaigns: 11 ROMs, 12 traces, byte-identical result JSON. Both validators PASS. Native logic/input/PSG signatures match all four full profiles and PERF-32 for 1,800 ticks. Three mixed profiles each have 1,162 publications, 604 completed bitmap transactions and 600 draws of each original actor. No unintended holds, cache misses, dropped splits or compositor faults. Every positive marker satisfies its R15 domain invariant.

| Profile | Loaded FPS | Physical commands | Minimum early→VBlank (ms) | Minimum stream→VBlank (ms) | Minimum predeadline (ms) |
|---|---:|---:|---:|---:|---:|
| multi-ntsc | 29.961374 | 7212 | 0.786692 | 0.994819 | 3.148724 |
| multi-pal | 25.079489 | 6673 | 2.146921 | 1.563327 | 7.652090 |
| multi-ascii8 | 29.961374 | 7212 | 0.786692 | 0.994819 | 3.148724 |
| edges | 29.961376 | 1300 | 0.748978 | 0.994819 | 3.148724 |
| unions | 29.961365 | 1200 | 0.972470 | 0.994819 | 2.710959 |
| middle | 29.961372 | 1270 | 0.775518 | 1.064660 | 3.148724 |

Middle profile: 182 publications, 122 transactions and 49 independent raster captures. All 16 new upper Y positions 89..104, with fixed SAT split 112. Actual critical margins on the new seam-crossing path:
| Early comparator | Transactions | Minimum early→VBlank (ms) |
|---|---:|---:|
| 112 | 12 | 1.349613 |
| 120 | 9 | 1.609422 |

Combined actual exact-union order coverage: 66/66. Middle adds 3 positive lower height-19 and 4 positive lower height-27 merged submissions. No order case missing.

Mixed NTSC early minimum changes 0.987835→0.786692 ms; physical command count remains 7212. Bitmap opcode totals identical. No new claim of overall speedup; this is broader geometry under the controlled workload.

Negative controls: producer ticks [112, 114, 116, 200, 208, 224] reject safely and recover, including insufficient guarded gap at 208 (rounded early comparator 120, lower top 120, raw predeadline 112). Omitted repair detected tick 91, forced predeadline fault blanks display tick 67, R15 fault caught at tick 80 before submission. ASCII8 checked 512 resource bytes.

## Next decision

The physical SAT split is no longer a hard geometric limit on the upper bitmap lane. Next qualify alternative guarded cuts including a lower footprint closer to the seam or two upper crossing footprints, with explicit physical operation admission and reject/defer policy. The present guard and cost classifier are not a general arbitrary producer proof. Retain these profiles as regression gates and verify actual hardware separately.
