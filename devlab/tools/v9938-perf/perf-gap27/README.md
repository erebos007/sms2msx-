# PERF-27 — Dynamic spatial gap admission

Original Pixel Courier Z80/V9938 SCREEN5 benchmark, MSX2 128 KiB
VRAM, continuing PERF-26 b1e59ec. No existing game code, assets,
levels or music. This change qualifies a wider bounded geometry,
not arbitrary overlapping objects or a real-hardware WCET.

## Run

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
```

Local tools: supplied z88dk-z80asm, openMSX 22.0, Python 3 and Pillow.
The three normal positive mixed ROMs are 32 KiB NTSC/PAL and 64 KiB
ASCII8 (bank-4 resources). Arrows move/scroll; collect the target.
Space enables eight drones and two transparent 16x16 bitmap actors.
The diagnostic ROMs named bad-* are intentionally faulty: not for
normal play. No GitHub Actions required.

## Why spatial partitioning

PERF-26 fixed cuts at 104/112 impose unnecessary geometric rejection
when a footprint crosses the seam even if there is a large empty
interval separating it from other operands. Preserve the qualified
legacy policy for ordinary placements. On a *geometric* rejection,
scan the at most four enabled restore/draw top coordinates. A
candidate cut C is accepted geometrically iff:

- C>=56; both upper and lower sets are nonempty.
- All upper rectangles satisfy top+16<=C; all lower tops >=C.
- Choose the highest valid candidate (reduces pre-scan work in the
  qualified route). This is a deterministic heuristic, not exhaustive
  physical-cost optimization over alternate masks.

Opposite-phase footprints are vertically disjoint; their restore
and painter order therefore cannot conflict. Physical operation order
within each phase stays restore0, restore1, draw0, draw1. Publish
exactly new pixels above C and exactly old pixels below C; the
independent Tcl oracle compares the complete physical page at the
provisional publication, before completion of the lower batch.

Early raster comparator = max(48, max upper bottom); move 105..112
to 112 and 113..119 to 120; never advance before a footprint ends.
Pre fence is C-8, moved from 105..111 to 104 or 112..119 to 112.
The SAT split at 112 remains independent of the bitmap cut. Compute
actual HMMM/LMMM operation costs after cache-victim invalidation,
as in PERF-26. Require EARLYLINE+COST_EARLY<=208 and
COST_PRE<=PREDEAD before any bitmap submission. If no geometric cut
or if physical budget is insufficient, hold safely. Invalid producer
bounds (X>240 or Y>196) still bypass the fallback entirely.

## Streaming and latency

Both dual-deferred mode 1 and new gap mode 3 now check the final
band after legacy caps. New empirical forecast (nominal lines,
63.6 microseconds each): h*(14+p)+6*(2+p), with h rows and p physical
repair commands. Previously the row coefficient was 13. Stage budget
192-COST_EARLY, post budget 210-COST_PRE for mode1 or
202-COST_PRE for mode3. The slightly larger forecast budgets compensate
the increased row coefficient; mode1 still has the old 9/7 row caps,
mode3 max 8/8. This does not claim that every physical slack increased.
The initial union is a conservative upper bound for any shorter band.
Shrink with that bound and recompute the actual repair union only
once. If even one row cannot fit or subtraction would underflow,
clear BUSY and sleep with LASTSLICE reserved, without submitting CE.
The Python oracle derives actual cost from actual final repair union.
A separate legacy cap limits early pre-stage bands with >=3 deferred
logical operands, nonempty early cut and >=3 repair commands to
five rows. That fixes the late VBlank violation found in the trial.

## Directed evidence and negative controls

The mixed route now places the upper actor at Ys94..97 in
t mod512=170..189, while the other actor remains low. Both actor
identities exercise the changes; old/new coordinates can straddle the
former cut. The exit transition is also qualified. The independent
Python planner reconstructs the legacy and spatial-gap decisions,
and verifies each actual command and pixel/fence event; Tcl checks
exact bytes of provisional pages, cache receipts, raster-safe
submission, and SPR2 interrupts. All established stress and
negative tests remain, with the fourth producer-bounds mutation
changed to Y198 (actually invalid, rather than a legacy geometric
restriction). BAD_COST additionally injects legal but expensive
coordinates at tick174 and requires actual cost rejection before
bitmap writes, with later publication resumed. Forced budget and
late planner controls retained.

See preliminary-failure.txt for experimental counterexamples and
results.json/reproducibility.txt for release evidence. No claim for
all legal coordinate tuples: when no separable gap exists or the
selected partition fails physical cost admission, safe hold remains
the designed behavior. The zero-row guard is a defensive branch;
the negative test exercises bitmap rejection, not forced zero-row
stream starvation.

## Release evidence — two independent complete campaigns PASS

10 ROMs, 11 trace files, results.json byte-identical.
The three mixed 1800-tick profiles produce 1162 presentations and
604 bitmap transactions each; the no-bitmap control produces 1800.
Identical native logic/input/PSG signatures across all four.
No unintended hold, cache miss, geometry reject, compositor fault,
sprite overflow or lost SAT split. Maximum camera lag one pixel.
Sustained heavy intervals have exactly two VBlank gaps; the established
three-tick entry gaps remain.

| Profile | Native Hz | Loaded FPS | Spatial gap transactions | Min gap predeadline margin | Max cost-model band ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| NTSC Normal | 59.923 | 29.962 | 30 | 4.138 ms | 0.971 |
| PAL Normal | 50.159 | 25.080 | 30 | 8.436 ms | 0.953 |
| NTSC ASCII8 | 59.923 | 29.962 | 30 | 4.138 ms | 0.971 |

Each mixed route: 27 dual-deferred, 3 low-heavy
and 30 dynamic spatial-gap transactions. NTSC
102 cost-budgeted streamer bands. Max measured/model
ratio 0.971257 vs PERF-26 0.994755;
minimum modeled slack 0 line(s).
A zero forecast slack is allowed: the command-service forecast is
already inflated. This is measured, not WCET.
Global predeadline margin 0.612 ms
NTSC, 4.646 ms PAL. The old deep
path remains limiting. Both actors retain Y=0..196, all 16 X residues,
78 dual-mid and 48 dual-deep publications.
Directed 305 ticks: 182 presentations, 10 spatial
gap transactions, 304 exactly checked split interrupts.
All physical page/pixel and command oracles pass.

Negative evidence: budget rejects [150, 158, 174].
The spatial gap rejection combines a line 120 start and a physical
early cost of 122 nominal lines (242 > 208); no bitmap mutation and
publication resumes at 177. Forced pre budget 80 vs forecast
96; withheld plan at 158; resumes at
153/161. Invalid producer requests [112, 114, 116, 200]
rejected before mutation. Omitted cache repair detected at tick
92, unsafe raster start at
62, protective blanking at
149. ASCII8 bank-4 bootstrap: all 384 bytes verified.

Emulator-only qualification; no arbitrary-geometry or hardware guarantees.
