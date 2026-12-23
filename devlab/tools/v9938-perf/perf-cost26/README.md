# PERF-26 — Physical-cost admission and post-SAT-split restoration

Standalone original Pixel Courier Z80/V9938 SCREEN5 benchmark,
MSX2 128 KiB VRAM. Extends PERF-25 (bcf6ac0). No existing game
code, graphics, levels or music.

## Run

Load multi-ntsc.rom or multi-pal.rom (32 KiB Normal), or
multi-ascii8.rom (64 KiB ASCII8). Arrows move/scroll; collect the
target. Space enables eight drones and two transparent bitmap actors;
release to recover full-rate display. Supplied DevEnv-v1.1 contains
z88dk-z80asm and openMSX 22.0. Python 3 and Pillow required.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

--quick/--qualify/--edges-only are diagnostic subsets. Complete suite
includes the original four negative controls and a new physical
budget rejection control.

## New raster path

For a heavy front-page pre-scan batch with earliest deferred top Y
112..147, the old fixed min(Y)>=148 rule is replaced by a physical-cost
check. Both new actors at Y>=112: restore both old rectangles after
their scan, then defer **both** transparent draws to the following
frame. At VBlank the provisional page must be exactly the pristine
background. No draw is exposed missing: both are complete before the
first affected row is scanned and before an explicit deadline. If one
new actor is above this region, retain the clean geometric split and
budget the actual lower phase. The old qualified paths are unchanged
in scheduling policy, except for the common comparator handling.

The early comparator may now lie after line 112. In that case the
line-112 interrupt first switches the active SPR2 SAT, then arms the
later early comparator. The physical transaction may only write
after the last enabled early footprint ends; simultaneous early
admission and SAT split execute in the same IRQ. No substitute for
the SAT line interrupt: every simulated frame requires its exact
split, including held frames.

The pre deadline is min(Y)-8, adjusted down to 104 for 105..111,
or to 112 for 112..119. At line 112 the split and deadline checks
share an IRQ. This prevents a second comparator too close to the
split from being missed during the first handler. The missed split
was observed in the preliminary trial; the independent full-route
line counter rejects it even when individual VRAM rectangles match.

## Empirical physical cost model

Units: nominal NTSC raster lines, 63.6 microseconds/line, used for both
standards as a conservative common admission model. All components
below include an allowance for command setup and completion pumping.
These are empirically calibrated model coefficients, not a vendor
guarantee or formal WCET proof.

- LMMM TIMP 16x16: 48 lines (3.053 ms). Previous measured physical
  submit-to-complete maximum ~2.615 ms; remaining budget for setup.
- HMMM restore: width in pixels + 8 lines, calculated per actual
  command. Byte-complete atlas segment width is 16-(X&14) for the
  first segment, ((X&15)+1)&254 for the second; whole neighboring
  restore is 16+2*(X&1). No assumption that one rectangle is one
  command.
- Construct actual list after cache victim invalidation. Sum the
  costs before and after the physical cut. New path requires
  EARLYLINE+COST_EARLY <=208 and COST_PRE <= PREDEAD. If rejected,
  clear the pending stage, disarm early comparator, preserve cache
  and display, and record a rejection **before any bitmap write**.
  Logic/PSG continue and later stage may resume. If the physical plan
was not ready when the early IRQ fires, reject before any bitmap
mutation and do not start a late streaming band. Existing qualified
  path remains subject to its prior geometric admission.
- New dual-draw stage starts with at most nine stream rows, post
  phase at most seven. Stream model:
  h*(13+p)+6*(2+p) nominal lines for h rows and p physical
  repair commands. Budget 183-COST_EARLY before raster admission,
  202-COST_PRE after publication. Reduce candidate height until
  forecast fits, then recompute repair union. The existing
  additional repair caps are retained. The validator independently
  checks final cost from actual chosen height and union and compares
  measured intervals to predicted line cost (0.5% numerical tolerance).
- Measured timing is checked against the model **and** independent
  CE/deadline/VRAM/raster oracles. No claim that cost alone proves
  safety on arbitrary content or hardware.

## Stress route

Adds a dense lower-middle interval (top Ys 116..128) at
t mod512=148..164 and a transition out of it. Both restores can
execute after the SAT split and before VBlank, both draws execute
before their deadline. Role reversal, low/middle overlap, deep dual,
pixel X residues, directed edge/union tests and 1800-tick native
cadence are retained. With forced pre budget of 80 at tick150
(a real physical list forecasts 96 lines), the negative test must
reject before any bitmap submission, preserve cache and native
logic/audio, and resume the next valid presentation. At tick158 the same
negative ROM deliberately withholds the plan until the raster IRQ.
This must be rejected before bitmap or late streaming submission.

## Scope

This is a new bounded admission domain, not unrestricted
placement. Geometry rejected upstream or physical budgets that do
not fit are deliberately held. Cost-based alternate paths for all
arbitrary mixed old/new rectangles and clipping are not yet
implemented. No existing game integration or real-hardware
qualification.

## Release evidence — two independent complete campaigns PASS

10 ROMs, 11 trace files and results.json byte-identical across builds.
All three mixed 1800-tick profiles produce 1162 presentations and 604
bitmap transactions. The 1800-tick no-bitmap control publishes each
tick; identical native logic/input/PSG signatures across all four.
No unintended hold, cache miss, geometry reject, compositor fault,
sprite overflow or lost SAT split. Maximum camera lag one pixel.
Sustained heavy intervals have exactly two VBlank gaps; three-tick
entry gaps remain as previously documented.

| Profile | Native Hz | Loaded FPS | Both draws deferred | Cost-qualified batches | New path minimum deadline margin |
| --- | ---: | ---: | ---: | ---: | ---: |
| NTSC Normal | 59.923 | 29.962 | 27 | 30 | 1.446 ms |
| PAL Normal | 50.159 | 25.080 | 27 | 30 | 5.697 ms |
| NTSC ASCII8 | 59.923 | 29.962 | 27 | 30 | 1.446 ms |

Each mixed route: 27 split-first early interrupts,
3 cost-admitted clean geometric batches, and
50 cost-budgeted streamer bands. NTSC maximum observed
service/prediction ratios: early 0.900,
pre 0.923, stream
0.995. Smallest stream forecast slack:
1 nominal line. These are measurements,
not WCET. Across all pre paths, lowest NTSC predeadline margin
0.613 ms (the old deep path remains
the limiting case). Both individual Y ranges 0..196, all 16 X residues,
78 dual-mid (top Y48..96) publications,
48 dual-deep (top Y>=152) publications.

Directed 305 ticks: 182 presentations,
9 dual-draw batches, 1 low-heavy
batches, 304 exactly verified split interrupts. All
physical pixel and command oracles pass.

Negative evidence: first cache mismatch for omitted repair at tick
92, unsafe raster start tick
62, invalid producer requests
[112, 114, 116, 200] rejected before mutation,
forced line-48 predeadline triggers protective blanking at tick
149. Cost control rejects ticks
[150, 158]: forecast 96 vs forced budget 80,
then missing physical plan at raster deadline. No bitmap submission in
either rejected transaction and no late streamer band at tick158;
native logical signature unchanged, display resumes at 153/161.
ASCII8 bank-4 bootstrap: all 384 bytes verified.

See results.json, reproducibility.txt, preliminary-failure.txt and
full trace archive. Emulator-only qualification.
