# PERF-28 — Overlapping seam actors and CPU/VDP parallel descriptor preparation

Standalone original Pixel Courier, Z80/V9938 SCREEN5, MSX2 128 KiB VRAM.
Continues PERF-27 (9d8960d). No existing game code/assets/levels/music.
This is isolated emulator qualification, not an integrated game or a
real-hardware worst-case guarantee.

## Run

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
```

Local tools: supplied z88dk-z80asm, openMSX 22.0, Python 3 and Pillow.
Positive mixed ROMs: 32 KiB NTSC/PAL and 64 KiB ASCII8. Arrows move
and scroll; collect the target; Space enables eight drones and two
transparent bitmap actors; release recovers full-rate display.
The bad-* diagnostic ROMs intentionally inject failures.

## No-gap provisional path (mode 4)

PERF-27 only admits a geometric fallback if there is a horizontal
gap separating all enabled footprints into two nonempty groups.
A cluster spanning the old 104/112 boundary can have no such gap.
When both old footprints can be restored after their scan, perform
both restores in the current raster, then defer BOTH new draws in
painter order to the following raster. The provisional page at VBlank
must be exactly the pristine background (mask 12, PRESPLIT 0).
Transparent draws can intersect in both dimensions.

When legacy scheduling rejects and the new pair is entirely at
Y=104..111 with both old tops <=124, prefer this bounded provisional
candidate rather than searching for spatial gaps. Otherwise retain
PERF-27 gap search; if no gap exists, try the provisional candidate
with both new tops >=104 and all four operands enabled. The physical
cost admission remains mandatory: earliest current raster >=
max(96, old bottoms), comparator normalization around line112,
EARLYLINE+COST_EARLY<=208 and COST_PRE<=PREDEAD (dynamic minimum
new top minus eight lines, normalized away from the split).
Both deferred draws forecast 96 nominal lines. A new top below 104
cannot fit the conservative two-draw deadline; reject rather than
risk exposing incomplete pixels. These remain bounded heuristics,
not an exhaustive solver over all potential phase assignments.

## CPU work while the VDP is executing

The operation plan already held immutable op codes and neighbor
receipts. Previously, a live Z80 descriptor build occurred after
each CE completion; the critical pre-raster interval therefore
included that CPU work. Refactor command construction into
build_overlay_desc(index), which writes a 15-byte RAM descriptor
without touching the VDP. Allocate six 16-byte slots at C500h
(outside bank-4 copied resources C300h..C47Fh); PREBUILT_N tracks
a valid prefix, reset with every physical plan.

When the streamer submits the long 240-pixel HMMM and has at least
five rows, and its ready bitmap plan is either a fully deferred
batch (cut=0, >=4 ops) or mode4 (>=4 ops), build the descriptors
while HMMM runs. The VDP has latched its registers at submission;
overwriting CMD scratch is safe, and the next stream command
constructs its own complete descriptor. The main loop may be
interrupted during RAM construction; no VDP writes are performed.
If a long stream is absent, a fully deferred batch can build a
prefix one descriptor at a time during BUSY=4, with LINEREADY
checked before starting each descriptor. A partially prepared prefix
is safe: later entries use the original live builder. The physical
plan fixes all restore-source receipts after victim invalidation,
and stream destination is the invalid victim, not a valid restore
source. No speculative descriptor is submitted.

For an available descriptor, send its immutable 15 bytes directly
via port 9Bh, avoiding reconstruction/copy in the raster service
window. Other commands use the live path. The Tcl oracle checks
all 15 descriptor bytes from the selected slot AND physical VDP
registers for each submission, plus exact affected pixels and full
provisional pages. The prebuild event records actual CE state,
allowing independent accounting of CPU work performed while HMMM
is physically active. PREBUILT_HITS is compared with independent
per-submit counts.

## Streaming interaction

Keep PERF-27 conservative h*(14+p)+6*(2+p) estimate and one-time
repair union recomputation. Mode4 uses the dual-deferred 9/7 caps,
192-COST_EARLY early budget; post budget 210-COST_PRE, reduced to
200-COST_PRE when the initial repair union has >=3 commands.
This reserve was required after observing a post band with four
repair commands complete too close to VBlank. Do not reduce all
bands, which would impair rolling-cache throughput. Existing mode3
and legacy caps remain; an underflow or zero-row plan safely skips.

## Stress and verification

Mixed route: t mod512=152..162 changes both tops to Y104..111,
including transitions without any spatial gap. Both actor identities
appear in the wider route. Directed EDGE_CASES additionally puts
the two new footprints at X65/72 in this interval; six publications
must intersect in both dimensions and preserve correct painter order.
Independent Python planner, native logic/PSG signatures, physical
command/VRAM/raster oracles, exact split IRQs and adaptive cadence.
Negative BAD_COST adds t162: legal screen coords Y102/106, no
separable gap and too early for both draws; reject before any bitmap
write and resume t165. Retain forced budget t150, withheld plan t158,
real spatial cost rejection t174, invalid producer bounds, missing
cache repair, unsafe raster and injected predeadline faults.

See preliminary-trials.txt, results.json and reproducibility.txt.

## Release evidence — two independent complete campaigns PASS

10 ROMs, 11 trace files, results.json byte-identical.
The three mixed 1800-tick profiles produce 1162 presentations and
604 bitmap transactions each; the no-bitmap control produces 1800.
Identical native logic/input/PSG signatures across all four.
No unintended hold, cache miss, geometry reject, compositor fault,
sprite overflow or lost SAT split. Maximum camera lag one pixel.
Sustained heavy intervals have exactly two VBlank gaps; the established
three-tick entry gaps remain.

| Profile | Native Hz | Loaded FPS | New overlap transactions | Descriptors built with CE active | Min new overlap predeadline margin | Global minimum predeadline margin |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| NTSC Normal | 59.923 | 29.962 | 21 | 289 | 0.958 ms | 0.797 ms |
| PAL Normal | 50.159 | 25.080 | 21 | 289 | 5.586 ms | 4.725 ms |
| NTSC ASCII8 | 59.923 | 29.962 | 21 | 289 | 0.958 ms | 0.797 ms |

NTSC: 297 cached descriptors submitted directly,
including 289 built with HMMM CE active and 81
specifically on the new overlap path. The other 8 were
prepared while waiting (or after CE completed). All 51
fully deferred deep transactions had a complete prefix.
The minimum deep predeadline margin increased from PERF-27
0.612089 ms to 1.216356 ms.
Global minimum 0.796749 ms vs 0.612089 ms
(previous limiting deep path), now limited by a legacy mid path.
Both old/new full-window scope remains Y=0..196, all 16 X residues,
78 dual-mid and 48 dual-deep publications.
Each route has 6 dual-deferred, 3 low-heavy,
30 spatial-gap, and 21 overlap transactions.
Actual/forecast maximum streamer ratio 0.970116.
Directed 305 ticks: 182 presentations, 7 new
overlap transactions, 6 with an actual two-dimensional
intersection, 304 exactly checked split interrupts.
All physical page/pixel and command oracles pass.

Negative evidence: cost rejects [150, 158, 174]; t162
legal-coordinate overlap refused before any bitmap submission
and publication resumed at 165. Earlier budget, late-plan and
actual-overbudget tests resumed at 153/161/177 respectively.
Invalid bounds [112, 114, 116, 200] rejected before mutation.
Omitted cache repair detected at tick 92,
unsafe raster start at 62, protective blanking
at 149. ASCII8 bank-4 bootstrap: all 384 bytes verified.

A full prefix was achieved on the tested deep route; live descriptor
fallback remains present (the idle-only preliminary trial exercised
partial prefixes). No guarantee of arbitrary geometry, clipping,
runtime actor sizes, larger actor counts, or physical hardware.
