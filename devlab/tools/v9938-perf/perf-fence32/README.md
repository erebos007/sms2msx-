# PERF-32 — Persistent VDP status selector and qualified exact restoration heights

Original Pixel Courier SCREEN5 synthetic workload, separate milestone based on
PERF-31 (0ee6967cbc9f4c3a5bc055098a73f155a953783b).
No existing game code/assets. Keep prior milestones as independent regression references.

## Critical-path changes

- Runtime R15 invariant: S#2 stays selected outside interrupt handlers.
  CE polling reads port 99h and tests bit 0 without rewriting R15 each time.
  The handler explicitly selects and reads S#0 and S#1, leaves S#1 selected
  inside the ISR, and restores S#2 before RETI. AF/BC/DE/HL remain preserved.
  Front/raster IRQ semantics are unchanged. Initialization and bootstrap
  retain the original guarded poll and S#0 restoration, then select S#2
  once before enabling runtime IRQ. All paired VDP register writes remain
  protected by DI or execute inside the ISR. This is a runtime convention,
  not a claim that arbitrary external routines may change R15.
- Fixed-size R32..46 command submission uses 15 unrolled OUTI instructions
  instead of OTIR. No command field skipped; the same full 15-byte packet
  is sent. The physical CE fence, immutable descriptor and submit/complete
  markers remain unchanged. After known successors, skip the redundant
  main busy-state dispatch and resume polling directly.
- The previous measured budget for early cost 80..82 allowed nine clean
  stream rows on NTSC. New caps permit ten when there are no repair tiles;
  repair-specific caps and higher-cost classes remain unchanged.
  Same scroll/cache/phase contract and unchanged producer geometry in the
  primary mixed route. No new VRAM pages and no change to simulation or PSG.
- Independent selector oracle: R15 must be 1 at ISR-domain markers and
  2 at main-domain markers, including command submission/completion.
  Tcl checks this in addition to the prior register/command/pixel checks;
  Python separately checks every positive trace event. Fault-injection ROM
  deliberately leaves S#1 selected at IRQ exit on tick 80; the probe
  terminates the run at its first main-domain violation before submission.
  This is a detection control, not a production recovery policy.

## Directed union coverage

PERF-31's normal route only exercised 24-line exact merged restorations.
New original synthetic directed profile `unions` sweeps same-strip old
rectangles with all 17 separations of 0..16 pixels (heights 16..32), in
both physical zones. Upper pairs at X=96, Y=8..24; lower pairs at X=96,
Y=168..184; the third actor occupies the opposite zone. The producer
alternates Y order when the rectangles differ. The exact union is
verified against immutable atlas bytes and stable restore-before-draw
ordering. Capture and reconstruct the directed raster at every swept
publication. Some lower operand order cases are skipped by physical cache
page switching; closed height×zone coverage, not an exhaustive Cartesian
product of every identity, order, X, Y, page, phase and workload.
The original seam-edge profile remains intact.

## Decision tree / trials

1. Profile PERF-31's minimum early margin: five early commands following
   the 6-row stream band (tick 228, also 1188). Reduce CPU submission
   overhead before widening the geometry.
2. Trial 1: persistent selector, unrolled submission, direct pump
   dispatch. Short mixed PAL/NTSC and seam edges have zero unintended
   holds. All 34 union height×zone combinations observed, but new
   directed route first misses a cache at tick 240 (208 of 212 lines).
   No raster fault. On clean early class 80..82 with 9 rows the short
   measured early margin exceeded 2 ms; retain other caps.
3. Trial 2: increase only this clean NTSC stage cap from 9 to 10.
   Primary NTSC 1800 ticks and both directed 305-tick profiles pass,
   with zero cache misses and all 34 union height×zone combinations.
   Re-run two independent complete campaigns including the new selector
   fault injection and standard negative cases. Do not silently relax
   the proof to admit one missed publication.

## Reproduction

```bash
DEVENV=/path/to/DevEnv-v1.1 bash run.sh
python3 validate.py
```

Local tools: z88dk-z80asm, openMSX, Python/Pillow. No GitHub Actions.
10 ROMs: three mixed profiles (PAL, NTSC, ASCII8); no-bitmap control;
two directed (edges, unions); four negative controls (repair omission,
bounds, predeadline, R15 selector). Explicit physical command and pixel,
per-page receipt, plan, exact repair union, early/pre deadlines, split
SAT, capture and input/logic/PSG oracles. ASCII8 verifies copied 512
bytes. `--quick` uses four 321/305-tick profiles; `--ntsc-long` groups
long NTSC and both directed cases.

Only emulator measurements; actual V9938 hardware submission timing
(including the shorter OUTI intervals) and arbitrary-height/width or
seam-crossing actors remain unqualified. No integrated game throughput claim.

## Final qualification

Two independently built and executed grouped campaigns: 10 ROMs, 11 traces, byte-identical result JSON. Both validators PASS. Native logic/input/PSG signatures match all four full profiles and PERF-31 for 1,800 ticks. The three mixed profiles each have 1,162 publications, 604 completed bitmap transactions and 600 draws of each original actor. No unintended holds, cache misses, dropped splits or compositor faults. Every positive marker satisfies its R15 domain invariant.

| Profile | Loaded FPS | Physical commands | Minimum early→VBlank (ms) | Minimum stream→VBlank (ms) | Minimum predeadline (ms) |
|---|---:|---:|---:|---:|---:|
| multi-ntsc | 29.961374 | 7212 | 0.987835 | 0.994819 | 3.148724 |
| multi-pal | 25.079489 | 6673 | 2.146921 | 1.563327 | 7.652090 |
| multi-ascii8 | 29.961374 | 7212 | 1.007391 | 0.994819 | 3.148724 |
| edges | 29.961372 | 1300 | 0.774121 | 0.994819 | 3.148724 |
| unions | 29.961365 | 1200 | 1.028343 | 0.994819 | 2.710959 |

Matched command-successor comparison against PERF-31 (run `python3 compare.py ../perf-zones31` with that baseline already built and qualified):
| Queue | Matched identical-successor gaps | Mean before (ms) | Mean now (ms) | Reduction |
|---|---:|---:|---:|---:|
| bitmap | 2295 | 0.237857 | 0.218465 | 8.15% |
| stream | 1086 | 0.212940 | 0.193384 | 9.18% |

NTSC earliest minimum margin: 0.433854→0.987835 ms; directed seam-edge minimum 0.405918→0.774121 ms. Command count 7244→7212, with identical counts per bitmap opcode and changed streamer band grouping. These are observed emulator intervals, not a worst-case timing proof. Ulterior geometry changes require a separate qualification.

Directed union sweep: 34/34 height×zone combinations, 85 actual merged restoration submissions; same cadence, 81 independent raster captures. All 17 heights in both zones, both signs of separation observed in both zones; two specific lower height/order combinations absent (19/+1, 27/+1). Old/new receipts, pixel output, command shape and raster fence independently verified.

Negative controls: invalid producer ticks [112, 114, 116, 200, 208, 224] rejected before mutation and recover; omitted repair detected at tick 91; forced predeadline fault blanks display at tick 67; R15 injection detected at plan marker, tick 80 before command submission. ASCII8 checked 512 resource bytes.

## Next decision

The CPU-side queue now has more headroom. Next qualify a broader producer geometry without relaxing any of these regression checks, first testing the two missing lower height/order cases and then a measured seam-gap/third-phase path. If safe raster partition fails, reject or defer rendering rather than change the native logic cadence. Validate real hardware separately before claiming the shorter output sequence is safe on all MSX2 models.
