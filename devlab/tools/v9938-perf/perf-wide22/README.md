# PERF-22 — Native 16×16 dual bitmap with pre-scan admission

Original interactive Pixel Courier SCREEN5 fixture; Z80 / V9938 / MSX2,
128 KiB VRAM. Extends PERF-21 to two 16×16 transparent bitmap objects
with vertical reach to the last visible scanline, alongside ten SPR2
hardware actors and 2048px bidirectional world streaming. No existing
game code, graphics, levels or music.

## Run

Load `multi-ntsc.rom` (Normal 32 KiB), `multi-pal.rom` (Normal 32 KiB),
or `multi-ascii8.rom` (ASCII8 64 KiB). Arrows scroll and move the
player vertically; collect the target. Space enables eight hardware
drones and both bitmap objects; release to restore full-rate display.
The control ROM omits bitmap work but uses the same simulation/input/PSG.

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Python 3 + Pillow; supplied z88dk-z80asm and openMSX 22.0.
`bash run.sh --edges-only` repeats the directed regression alone.

## Scheduler and coherence contract

Two original 16×16 4bpp tiles occupy a 32×16 atlas region at y=736.
Aligned x=0..240 in steps of 16; actor 0 top y=0..32, actor 1
top y=0..196 inclusive. Both are enabled together. The qualifying
foreground transition must not span from y<112 to y>120 in one
transaction (including the old receipt); such a request is rejected
before staging, not clipped. Object 1 is drawn after object 0.

- A non-front page can be updated after IRQ line 64 without raster
  hazard. For a front page, inspect both old/new second-object bounds.
  If all footprints are already scanned at line 64, finish there.
  Otherwise defer lower work to line 136 if old/new y<=120. Early
  old/new actor 0 is safely above line 64; a deferred old actor 1
  starts at >=49, below actor 0, so no late restore erases its draw.
- If either second-object top is >120, and all enabled old/new lower
  footprints start at >=112, use the next VBlank's pre-scan phase.
  Upper restore/draw finishes in the first interval. BUSY=4 fences
  the immutable generation until VBlank; publish R2/R18/top SAT with
  upper pixels already NEW and lower pixels still OLD. Complete lower
  restore/draw before IRQ line 104, at least eight lines before the
  earliest possible lower footprint. Final receipt commits only
  after CE completes. No streaming command admitted ahead of this
  phase. The Tcl oracle checks both regions at publication and the
  full page after completion; the Python oracle checks order, CE,
  deadline and coordinates. A missed deadline blanks R1 before the
  affected lower scanlines, preventing exposure of partial work.
- Hardware SAT switches at line 112 independent of composition; ISR
  re-arms line 136 only for intermediate work. Early work may finish
  after that IRQ, but lower work waits for its completion. All ordinary
  intermediate generations finish before retrace (S2 VR clear).
- Per-page dirty receipts preserve exact old footprints. HMMM restores
  the precise 16×16 rectangle from immutable atlas; LMMM TIMP draws
  transparent pixels. Shifted stale bitmap regions are repaired using
  the union of affected atlas strip indices during each streaming
  band, deduplicating same-strip overlap. Ordinary bands max 10 rows,
  staged compositor bands max 6, post-pre-scan max 8; physical page
  and source integrity checked by the independent Tcl byte oracle.
- One input/simulation/PSG update per VBlank, no logic frameskip.
  Presentation uses 1:2 during load and recovers after 16 eligible
  opportunities. Maximum scroll transport remains 1px per 2 ticks.

## Observed results

| Profile | Native logic Hz | Loaded FPS | Recovered FPS | Publications / holds | Physical commands |
|---|---:|---:|---:|---:|---:|
| NTSC mixed | 59.9227 | 29.9614 | 59.92 | 1162 / 638 | 5403 |
| PAL mixed | 50.1589 | 25.0795 | 50.16 | 1162 / 638 | 5403 |
| ASCII8 NTSC | 59.9227 | 29.9614 | 59.92 | 1162 / 638 | 5403 |
| NTSC control | 59.9227 | 59.92 | 59.92 | 1800 / 0 | 2388 |

Each mixed profile: 1800 ticks, 604 bitmap generations, 291 pre-scan
transactions, 208 intermediate transactions, 565 front / 39 offscreen,
231 ghost repairs (two duplicate indices suppressed), 12 overlapping
publications, 39 independently checked reconstructed raster captures.
Actor 1 traverses y=6..196 during the long route; directed test adds
edge positions. Camera lag <=1px; no sprite overflow (max 4/line),
no busy/cache holds or runtime faults. All four logic/input/PSG
signatures coincide per tick. Three load-entry gaps of three ticks;
steady loaded presentation gaps exactly two ticks.

| Timing | Worst measured |
|---|---:|
| Pre-scan margin to line 104, NTSC | 2.246934 ms (minimum) |
| Pre-scan margin to line 104, PAL | 6.544407 ms (minimum) |
| Intermediate IRQ to completion | 4.239645 ms |
| Intermediate IRQ to resume | 1.355759 ms |
| Early IRQ to end of early commands, split | 5.852979 ms |
| Streaming band, NTSC | 10.776789 ms |
| Presentation gap, NTSC | 49.906063 ms |

## Validation and release boundary

The failure trials and distinct controls establish that the oracles
reject stale-cache propagation, premature front writes, invalid
geometry, and a forced pre-scan deadline miss. The final source and
traces are reproducible; see results.json and reproducibility.txt.
The displayed PNG is an independently reconstructed logical raster,
not optical capture. No physical MSX2 test or game integration is
claimed. This is a throughput/correctness milestone for the original
fixture, not arbitrary 2-object placement, unrestricted scroll speed,
or a guarantee for a full game. Next: broaden the upper actor bounds
and x alignment, qualify incremental dirty rectangles and higher
transport speed under the same deadline and cadence oracle.

Directed route (305 ticks): 182 publications / 123 holds, 122 bitmap
transactions including 71 pre-scan and 27 intermediate, 19 overlap
publications and two duplicate repairs; y=0..196 for actor 1. Negative
BAD_PATCH first corrupts a cache at tick 91; BAD_LATE first unsafe
submission at tick 62; BAD_BOUNDS rejects ticks 112/114/116/200 with
state intact and publication resuming at 119. BAD_PREDEADLINE forces
line 48 and observes R1 blanked at tick 155, 38.273 microseconds from
its deadline marker. ASCII8 bank 4 content (384 bytes) verified.
