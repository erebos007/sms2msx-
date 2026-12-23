# PERF-30 — Three bitmap actors, bounded two-zone raster compositor

Original Pixel Courier V9938 SCREEN5 synthetic workload, derived from
PERF-29 (7a31dd2aa48977268e8392711787a06d43feb658). Separate directory;
the previous full-range two-actor benchmark remains unchanged and is
still the reference regression gate. No existing game code/assets.

## What changed

- Three 16x16 transparent bitmap actors with three distinct original
  images at page 2 Y=224, X=0/16/32. The 48-pixel-wide source is immutable,
  occupies 24 bytes/row × 16, and is verified in VRAM. ASCII8 bank-4
  resource copy expands from 384 to 512 bytes (128 map + 384 art;
  C300..C4FF, inclusive).
- Actor identity is independent of raster zone. The synthetic route
  rotates all three identities through the deep lane. One upper actor
  moves through all strip residues, one upper actor follows a strip-aligned
  lane, and the deep actor is normally strip-aligned. The upper pair
  overlaps deliberately. Directed edge cases introduce unaligned deep
  restoration and extreme X values for all three.
- The general three-entry X/Y arrays and physical per-page dirty receipts
  drive a nine-command plan: IDs 0..2 restore first strip, 4..6 restore second
  strip, 8..10 transparent draw. Operations are grouped by raster zone,
  then restore-all-before-draw-all in stable actor identity order within
  each zone. No adjacent-page restore shortcut in this milestone: all
  restores read the immutable atlas, including overlapping old footprints.
- Admission requires exactly one new deep actor (Y=176..196), with the
  other two upper (Y=0..16). Six-coordinate bounds and zone validator
  run before any transaction. Both old/new footprints are known to be
  in one of the two zones. There is no dependency across the zones.
  Upper phase starts after raster line 32; complete before next VBlank.
  At next VBlank the upper result is published with old lower receipt,
  then lower restores/draws finish before line 160 (16+ lines before
  earliest deep footprint). SAT switches at line 112 throughout.
  This fixed-zone contract is deliberately not the arbitrary vertical
  placement contract of PERF-29.
- Cost forecast per zone: 48 nominal NTSC lines for a 16x16 LMMM,
  restored width+8 for HMMM. Check early cost +32<=208 and pre cost<=160
  before mutation. The exact empirical streaming caps are independent:
  on NTSC early maximum 5 clean rows, 3 with one repair, 2 with >=2;
  post-pre maximum 10 clean, 9 when deep cost >=80, 8/7/6 with
  one/two/three-or-more repairs. Existing caps also apply where tighter.
  No claim of worst-case execution proof for all legal producer geometry.
- Stream repair union extends to six potentially distinct tiles, the
  strip/repair queue to eight slots. Bitmap command queue at C500 holds
  nine 16-byte slots; stream queue at C600 holds eight. All counters and
  array state use C2CB..C2FB; RAM was already cleared through C2FF.
  No new VRAM pages and no allocation/copy of a full framebuffer.
- During HMMM, prepare immutable descriptor successors when CE active.
  When the early phase completes and waits for VBlank, skip any
  *consumed* early slots in the prefix and build only future deep
  descriptors. Live fallback remains valid. The pixel/command oracles
  check the descriptor and VDP registers even for direct submissions.

## Reproduction

```bash
DEVENV=/path/to/DevEnv-v1.1 bash run.sh
python3 validate.py
```

Local tools: z88dk-z80asm, openMSX, Python/Pillow. No GitHub Actions.
Normal NTSC/PAL and ASCII8 NTSC positive ROMs, no-bitmap control, directed
edge route, and three deliberately bad ROMs (ghost repair omission,
producer bounds/zone rejection, deadline fault). No bad ROM for general
cost-mode/late-plan behavior: those are still covered by unmodified PERF-29.
Three positive mixed profiles use the same 1800 input ticks as PERF-29.
Independent Python reference checks route, six-footprint receipt/plan,
repair union, operation order, native logic/audio, frame gaps, SAT/raster
samples. Tcl independently verifies every physical command and pixel,
including three distinct image inputs and provisional full-page state.

## Trials and decision tree

1. Three independently unaligned actors and 12-row post bands:
   PAL 321-tick profile passed; NTSC first overrun at tick 66. A post
   band outlived the VBlank; the recovery display subsequently blanked,
   rather than showing partial mutation.
2. NTSC stage/post caps (4/10 clean; repair-specific 8/7/6 post):
   first overrun at tick 68 on an 8-row post band with two repairs.
3. Bounded calibration: align one upper and the deep lane, move early
   comparator to 32, cap repair-heavy stage/post. The mixed NTSC/PAL
   1800-tick profiles passed (1162 publications, zero unintended holds).
   Directed test exposed one NTSC overrun at tick 104 after an
   intentionally unaligned deep restoration. Reduce maximum clean
   post-band from ten to nine when actual deep cost >=80.
4. Final release uses the latter cap and six negative producer cases,
   reruns the complete grouped campaigns. Accept only with identical
   independent traces, correct image oracles and no unintended holds.

This is evidence for bounded three-object throughput, not a fully generic
N-object geometry scheduler, integrated game performance or real MSX2
hardware qualification. Next: broaden the zone geometry with a measured
cost planner, or reduce physical restoration/draw volume first;
do not relax NTSC/PAL caps simply because the synthetic route passes.

## Final qualification

Two independent runs: eight ROMs, nine traces, byte-identical result JSON.
The three full mixed profiles each have 1,800 ticks, 1,162 publications,
604 completed bitmap transactions and 600 draws of each distinct actor.
Native logic/input/PSG signatures are identical to one another, the
no-bitmap control, and the previous PERF-29 NTSC reference. No missed
split, unintended hold, cache miss, geometry reject or compositor fault.

| Profile | Native Hz | Loaded FPS | Stream cache hits | Bitmap cache hits | Minimum early-to-VBlank margin | Minimum stream-to-VBlank margin |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| NTSC Normal | 59.923 | 29.961 | 1711 | 3288 | 0.662375 ms | 0.769092 ms |
| PAL Normal | 50.159 | 25.079 | 1574 | 3280 | 2.486629 ms | 1.232838 ms |
| NTSC ASCII8 | 59.923 | 29.961 | 1711 | 3288 | 0.662375 ms | 0.767695 ms |

NTSC completes 7464 physical commands and
51 full cache builds; repairs 437 strips,
including 120 unique contributions from actor ID 2,
and 110 deduplicated strip requests. All three identities
occupy the deep lane (ID 0/1/2 = 268/
192/140 publications).
All 600 loaded mixed presentations include actual
two-dimensional upper-actor intersection. Normal mixed plans use at most
7 commands; edge plans reach 8 of nine slots.
NTSC physical command count rises from PERF-29 5,821 to 7464
under three-object bounded load, rather than a directly comparable
arbitrary-placement two/three-actor speedup.
Minimum lower fence margin 6.497194 ms;
last early complete marker to VBlank minimum 0.662375 ms.
These are measured fence-point margins, not certified WCET bounds.

Directed edge route: 182 presentations,
122 transactions; early-to-VBlank minimum
0.395860 ms; stream-to-VBlank minimum
0.769092 ms. No unexpected holds.
The small early minimum is the next critical limit.
Full raster inspection includes a negative control for removing each
individual actor independently, not just removing the bitmap layer.

Negative producer ticks [112, 114, 116, 200, 208, 224] all reject
before mutation; publication resumes. Missing repair detected at tick
93; forced predeadline fault at tick
67 safely blanks the display.
ASCII8 proof: 512 copied bank-4 bytes independently compared against
original fixture data.

## Next decision

First reduce early restore/draw volume or split admission into measured
work classes, then test moving the third object through more of the middle
raster. Reuse PERF-29's general gap planner concepts only after confirming
dependencies for three old/new footprints. If no valid two-phase partition
meets the measured budgets, use the hardware sprite partition or defer a
visual update without changing native simulation. Continue to retain the
three-object bounded test as a regression profile.
