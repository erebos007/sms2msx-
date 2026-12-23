# PERF-24 — Geometry-driven dual bitmap scheduling

Original Pixel Courier SCREEN5 benchmark (Z80/V9938/MSX2, 128 KiB VRAM).
Two transparent 16×16 bitmap actors, ten SPR2 hardware actors, horizontal
R18 coarse/fine scroll and bidirectional cache streaming. Extends PERF-23
without depending on an existing game's code, assets, levels, or music.

## Run

Load `multi-ntsc.rom` (32 KiB Normal), `multi-pal.rom` (32 KiB Normal),
or `multi-ascii8.rom` (64 KiB ASCII8). Arrows move/scroll; collect the
target. Space enables the eight drones and bitmap composition; release
to recover full-rate display. The geometry is a deterministic stress
animation. Use provided DevEnv z88dk-z80asm and openMSX 22.0.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Python 3 + Pillow. The quick/qualify/edges-only switches are diagnostic
subsets; a release requires the complete suite.

## Native geometry and raster contracts

X is 0..240 and Y is 0..196 inclusive per 16×16 rectangle; neither
actor has a fixed upper/lower identity. Group the four logical operands
(old0 restore, old1 restore, new0 draw, new1 draw) by footprint geometry.
The enable and phase masks are immutable during execution. Preserve
restore-before-draw dependencies and draw0-before-draw1 when their
vertical intervals intersect; conservatively use Y overlap even when
X is disjoint. HMMM handles byte-rounded restoration; LMMM TIMP writes
transparent pixels at exact X, including odd X. Neighbor-backed restore
remains gated on exact world coordinate match and clean source rectangle.

- Offscreen: ordinary early slot with no raster hazard. On the front,
  all footprints with top <48 use the early slot, after every enabled
  early footprint has been scanned.
- Intermediate: defer operands with Y>=48 and any dependent draws until
  line 128, provided maximum top<=112 and at most two logical operands
  are deferred. Complete all ordinary commands before retrace.
- Pre-scan: if maximum top>112, all enabled operands must lie entirely
  above 104 (Y<=88), or start at/after 104. Up to two deferred operands
  use deadline 96. Three or four deferred operands require minimum
  Y>=152 and a deadline of min(Y)-8. The split SAT IRQ at 112 remains
  independent and is executed before a later dynamic deadline. Publish
  the page at VBlank only when the upper 104 lines match the NEW
  generation and the lower 108 lines match the OLD receipt. Finish all
  deferred writes and commit the receipt before the deadline. Blank on
  a deadline failure. Geometry outside this conservative contract is
  rejected before a physical mutation, not silently approximated.

**Scope:** both actors can visit the entire vertical range individually
in the qualified stress route, exchange vertical roles, and occupy the
deep region simultaneously. Arbitrary pairs of middle-height rectangles
and arbitrary cross-zone transitions are **not** yet admissible on the
front page. These are conservative restrictions in the scheduler,
not inherent restrictions of the V9938 or coordinate format.

The route exchanges vertical roles every 512 ticks; additionally, during
selected 24-tick intervals both actors move near Y=168..184. The directed
profile covers extreme X, overlapping footprints and repairs, odd X,
and transitions among slots. Physical writes, CE completion, published
page receipts and deadlines are independently checked in Tcl. Python
reconstructs the expected raster with a separate geometry/priority
implementation and independently simulates the input and PSG ticks.

## Streaming budget and ROM footprint

Prepare the operation order only after potential stream-victim
invalidation. Ordinary early streaming uses 3 rows, capped to 1 when
five or more overlay commands and three or more repairs coincide.
Normal pre-scan stage uses 7 rows; post-phase uses 7 for <=2 physical
deferred commands, else 6. Heavy pre-scan uses 12 rows when the early
cut is empty, otherwise 9; post-phase 3 for <=4 deferred physical
commands, else 2, capped to 1 when >=2 repairs coincide. Other loaded
bands use 11 rows. As before, cap bands of >=10 rows and >=3 repairs at
9. Streaming bands include the exact union of dirty strips.

Lossless byte RLE compresses the original 27,136-byte atlas at ROM
build time. It is decoded directly to VRAM once at boot, never during
the gameplay loop. The generator verifies round-trip and the emulator
checks the entire atlas against uncompressed bytes. This keeps 32 KiB
Normal ROMs and the existing 64 KiB ASCII8 layout. No lossy graphics
conversion or frame-rate-dependent simulation.

## Evidence

See `results.json`, `reproducibility.txt` and
`preliminary-failure.txt`. Metrics are emulated raster presentation
rates, not a game port or real-hardware performance measurement.

Both independent complete campaigns PASS; all 9 ROMs, 10 trace files
and results.json are byte-identical across builds.

| Profile | Native simulation Hz | Heavy presentation FPS | Publishes / 1800 | Dual-deep publishes | Minimum predeadline margin |
| --- | ---: | ---: | ---: | ---: | ---: |
| NTSC Normal | 59.923 | 29.961 | 1162 | 36 | 1.041 ms |
| PAL Normal | 50.159 | 25.080 | 1162 | 36 | 5.076 ms |
| NTSC ASCII8 | 59.923 | 29.961 | 1162 | 36 | 1.041 ms |

Each mixed profile: 604 bitmap transactions, all 16 X residues per
actor, both Y ranges 0..196, zero unintended holds, no sprite
overflow, max camera lag one pixel. In the loaded phases, every
presentation gap is exactly two VBlanks; three transition gaps of
three VBlanks at load entry. The matched no-bitmap control is full rate.
Across four 1800-tick profiles the simulation/input/PSG signatures
are identical. NTSC deep multi-operand minimum margin:
1.675 ms. Directed 305-tick profile:
182 publications, 12
simultaneously deep, minimum predeadline margin
1.050 ms.

Four negative profiles: omitted ghost repair (first cache mismatch
tick 95), unsafe raster slot (first
unsafe submit tick 62), four invalid
requests [112, 114, 116, 200] rejected before mutation,
and forced deadline line 48 blanking at tick
145. ASCII8 boot verified all 384 bytes
read from bank 4. Boot atlas shrinks 27,136 -> 11,617 bytes (57.2%).
