# PERF-15 — Pixel-accurate odd-X rectangles, logical edges / packed interiors

Standalone original synthetic SCREEN5 fixture. No game code, assets, music
or integrated game validation.

## Design

PERF-14 planner now accepts any integral signed X and nonnegative width
satisfying the existing signed endpoint contract. Whole-screen clipping
still uses 16-bit arithmetic. Tile X intersection uses inclusive unsigned
pixel endpoints 0..255 (width at most 64); computing last pixel as
(x+width-1) mod 256 is safe for already clipped nonempty rectangles.
Y intersection remains exclusive unsigned (0..212). Footprint lookup
and physical page snapshots unchanged.

Logical recipes keep the previous six-byte rectangle layout
(x,y,wlo,whi,h,colour). Input color denotes one opaque 4-bit color,
encoded as 17*color; arbitrary two-different-nibble patterns are not
supported. All layers are processed in order with the restoration of
the background first. No transparent source copies in this milestone.

Dispatcher:
- If all rectangles in a cell have even X and even width, submit the
  original records as HMMV (R46=C0h). No expansion/copy.
- Otherwise expand the logical rectangles, preserving ordering:
  at odd X, issue a width-1 LMMV IMP (R46=80h), then aligned even-width
  HMMV, then width-1 LMMV if one pixel remains. Empty pieces omitted.
  LMMV takes a single color nibble, HMMV takes the repeated packed byte.
- ALL_LOGICAL forces LMMV for all rectangles, benchmark reference only.
- NARROW=n optionally uses a single LMMV on an unaligned rectangle
  of width <= n. Tested n=4,8,16; n=4 is a conservative candidate for
  the next integration, not forced default and not a universal optimum.

Dispatcher RAM: 70-byte array, max ten seven-byte commands
(1 aligned background + 3 object rectangles * 3 pieces), one count,
one format byte; two guard bytes checked. All scratch indices caller-save
(IX/IY); existing planner allocation 611 bytes, ABI unchanged except
odd coordinates allowed. In sparse_t12 nominal build, planner itself
1096 bytes (previous 1087); expander 164 bytes, excluding host call site.
Physical commands complete serially after CE polling, and page
publication/cache commit still wait for every piece. No concurrent
writer to the hidden page. Background/target remains 256x212.

## Reproduce

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 audit_tables.py
    python3 validate.py

Local DevEnv z88dk-z80asm, openMSX 22.0, C-BIOS_MSX2_EU. 68 nominal
cases and 5 negative controls, 60 logical VBlanks each.
Original even workloads reproduced; three odd workloads compare hybrid
and logical-only at 0/8/12/17 cell thresholds; narrow 4/8/16 at 8/12.

Probe captures the entire hidden bitmap before command issue. Independent
Tcl expected physical page modifies only specified pixels (packed or
single nibble); compare entire 27,136 visible bytes after CE completion,
including all pixels outside the rectangle and the other nibble at
each edge. Independently generated Python pixel oracle tests final
cell/page images, ordered command sequence, both physical caches,
sprite table, logical tick cadence, PSG cadence, IRQ timing and guard
bytes. Edge phases contain x=255/y=211, negative and oversized regions,
empty extents and four-cell intersections. Odd scenes independently
modify parity and width while active rendering continues.

## Results

Coherent presentations/s, threshold 12:

| Odd workload | All LMMV | Hybrid | Hybrid narrow<=4 |
|---|---:|---:|---:|
| sparse | 5.02 | 16.72 | 16.72 |
| mixed | 2.51 | 10.03 | 10.87 |
| edge | 3.34 | 12.54 | 12.54 |

Hybrid base is 3.33x / 4.00x / 3.75x relative to the all-LMMV
reference. Narrow 4 improves mixed by one presentation over the
60-VBlank window; 8 and 16 tie in count and reduce some command counts.
No universal narrow optimum inferred.

Even workload comparison:

| Scene / threshold | PERF-14 | Always expand | Direct aligned path |
|---|---:|---:|---:|
| sparse / 12 | 17.56 | 17.56 | 17.56 |
| overlap / 8 | 10.03 | 9.20 | 10.03 |
| dense / 8 | 8.36 | 7.52 | 7.52 |
| dense / 12 | 8.36 | 7.52 | 8.36 |
| mixed / 12 | 10.87 | 10.87 | 10.87 |

Direct path recovers the lost publication in overlap t8 and dense t12.
Dense t8 still loses one publication (about 10%) versus PERF-14; choose
t12 or forced full for dense cases. Odd sparse t12 16.72 vs even sparse
17.56 (~4.8% fewer presentations), odd mixed 10.03 vs even 10.87
(~7.7% fewer); these are different geometry workloads, not isolated
command-overhead measurements. The narrow candidate recovers mixed
publication count. Always-expand patch/results included as experiment;
apply patch -p1 in a copy. comparison.json compares previous even
workloads, including those with different admitted generations.

68 nominal configurations: 7,651 CE-observed command completions
(6,077 HMMV, 1,574 LMMV), 5,916 verified cache hits, 852 coherent
publications, 4,080 logic updates, 4,896 PSG events. Max audio interval
error 0.270 ms, max VBlank publication offset 0.086 ms.
Five detected negative controls: omitted erase (first failure frame 1),
omitted old coverage (11), aliased page coverage (13), omitted external
invalidation (26), deliberately shifted LMMV edge (5).
Two clean independent builds had byte-identical results.json and
validation.txt, including nominal ROM SHA-256 values.

Limits: emulator only; no physical MSX2 or integrated game tests.
Opaque solid-color rectangles only. Transparent copy, source/destination
odd parity, overlap direction and scrolling remain independent work.
Next: qualify LMMM IMP/TIMP for original synthetic source patterns,
with HMMM for aligned opaque copies and independent nibble/overlap oracle.
