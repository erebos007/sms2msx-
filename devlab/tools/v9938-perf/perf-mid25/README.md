# PERF-25 — Provisional publication and dynamic mid-raster scheduling

Standalone original Pixel Courier benchmark, Z80/V9938 SCREEN5,
MSX2 128 KiB VRAM. Extends PERF-24 (ff24803). No existing game code,
assets, levels or music.

## Run

Load multi-ntsc.rom or multi-pal.rom (32 KiB Normal), or
multi-ascii8.rom (64 KiB ASCII8). Arrows move/scroll; collect the
target. Space enables eight drones and two transparent bitmap actors.
Release to recover full-rate display. Supplied DevEnv-v1.1 contains
z88dk-z80asm and openMSX 22.0. Python 3 and Pillow are required.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

--quick and --qualify are diagnostic subsets; release uses the entire
suite. The renderer retains 60/50 Hz independent simulation/audio and
the 1:2 presentation scheduler. Both 16×16 bitmap actors have an
individual coordinate range of X 0..240 and Y 0..196. Presentation
admission is geometry- and budget-dependent, not unconditional.

## Changes

- Dynamic late line: when all enabled operands have Y<=96, the
  line-112 SAT split IRQ simultaneously admits the late compositor
  phase. Otherwise retain line 128. All early operands must have been
  scanned, and CE plus the physical early cut must be complete before
  late commands execute.
- Dynamic clean split: if a front footprint straddles row 104, attempt
  row 112 with all upper operands ending at/before line 108, and
  all lower operands beginning at/after row 112. For up to two
  deferred logical operands, use the lower min(Y)-8 deadline
  (line 111 instead of 112 in the coincident comparator case).
  Retain 104 otherwise. Heavy lower batches require min(Y)>=148
  (was 152); deadline min(Y)-8. Keep independent SAT split at 112.
- Provisional publication: if ordinary late admission would need
  at least three logical operands, defer one new draw across VBlank.
  All old restores and the other draw must be complete before the
  fence. Normally draw1 is deferred for exact priority; draw0 can
  be deferred instead only when draw1 is above it and the rectangles
  are vertically disjoint. Both early restore footprints and the
  early draw must have Y<=92; the deferred draw Y>=56.
  The deadline is its top minus eight lines. At publication the
  entire physical page must equal clean background with precisely
  the one already-composed actor. No scan is allowed to see the
  missing actor: the command plus receipt must complete before
  the independently monitored deadline. This replaces the earlier
  assumption that old/new pixels had to lie on separate sides of a
  fixed horizontal cut.
- SAT publication: two fixed 64×OUTI sequences per table rather than
  repeated OTIR. The bottom table uses its own 64-byte mask prefix
  and the top buffer's shared 64-byte actor suffix, removing redundant
  LDIR copying. Verify both complete tables, including constant
  entries and terminators, at every publication. Real hardware
  access timing has not been qualified.
- Repair-aware budget: provisional stage 5 rows, post phase 10 rows.
  NTSC stage capped to 3 with >=3 repairs; post capped to 9 with
  two repairs or 7 with >=3. Ordinary early/late stages are capped to one row for >=5 bitmap commands and >=2 repairs. Ordinary loaded post-publication bands increase from 11 to 12 rows with at most one repair, retain 11 with two repairs. Existing >=3 repair cap for >=10 rows
  and heavy pre-stage/post budgets remain. This is intentionally
  conservative; no speculative frame-rate increase.

The full route includes dual low/middle, overlapping middle, and
dynamic clean-split transitions, retains deep dual and role reversal,
and exercises all X residues. The Tcl oracle independently compares
complete provisional page bytes, exact command descriptors, source
bytes, physical completion, cache receipts, SAT contents and deadlines.
Python independently derives the phase order and checks raster/logic,
camera/cache, cadence, and negative controls.

## Scope

Unrestricted mid-screen geometry is NOT yet supported. In particular,
configurations where the early drawing or restoration ends near/after
the SAT split and where a deferred rectangle starts too high remain
conservatively rejected. No claim of arbitrary teleport, integrated
game performance or real-hardware qualification. The next step is a
cost-based partition of physical command lists and more general
provisional receipt, including admission after the SAT split.

## Release evidence — two independent complete campaigns PASS

All 9 ROMs, 10 trace files, and results.json are byte-identical across
builds. All three mixed 1800-tick profiles produce 1162 presentations
and 604 completed bitmap transactions; the matched non-bitmap
control publishes every tick. Identical native input/logic/PSG signatures
across the four profiles. No unintended hold, no cache miss, no geometry
reject, no sprite overflow, maximum camera lag one pixel.
The three-tick entry gaps are retained; all sustained heavy phase gaps
are exactly two VBlanks.

| Profile | Native Hz | Loaded FPS | Mid dual publishes | Provisional publishes | Min predeadline margin |
| --- | ---: | ---: | ---: | ---: | ---: |
| NTSC Normal | 59.923 | 29.962 | 78 | 76 | 0.631 ms |
| PAL Normal | 50.159 | 25.080 | 78 | 76 | 4.646 ms |
| NTSC ASCII8 | 59.923 | 29.962 | 78 | 76 | 0.631 ms |

Mid dual means both top Ys are between 48 and 96 inclusive.
Per NTSC route: 75 draw1-deferred and
1 draw0-deferred publications;
1 row-112 clean-boundary publication,
78 late admissions at SAT split,
48 dual-deep publications (both top Ys>=152).
All sixteen X residues for each actor and both individual Y ranges
0..196. NTSC minimum provisional margin
0.769 ms. Minimum heavy pre margin
0.631 ms.

Worst NTSC time from tick marker through SAT publication:
3.451 ms (PERF-24) →
2.712 ms (PERF-25);
21.4%
reduction of measured publication interval. This is not a game
frame-rate comparison and includes different fixture geometry.

Directed 305 ticks: 182 publications,
17 dual-mid, 16
provisional; exact pixels, no fault.
Negative tests: repair omission first cache mismatch at
tick 92, unsafe raster start
first detected at tick 62,
four invalid producer requests [112, 114, 116, 200]
rejected before mutation, forced deadline 48 triggers display
blanking at tick 149.
ASCII8 bank-4 bootstrap: all 384 bytes verified.

See results.json, reproducibility.txt, preliminary-failure.txt and
the complete trace archive. Emulator qualification only.
