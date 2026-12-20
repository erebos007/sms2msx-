# PERF-13 — Callable rectangle planner and live simulation

Original synthetic SCREEN5 fixture. No game code, assets, music or game
integration. No prerecorded frame position table in the ROM: three
object slots and sprite position are advanced by Z80 once per logical
VBlank, even while the renderer is busy. The foreground atomically
captures generation, raw objects and sprite coordinates under DI.
The planner itself copies these bytes and keeps them immutable until
commit, while the independent simulation continues.

## Reproduce

    export DEVENV=/absolute/path/to/DevEnv-v1.1
    bash run.sh
    python3 validate.py

Local DevEnv z88dk-z80asm, openMSX 22.0, C-BIOS_MSX2_EU.
Four workload profiles, five thresholds (0,4,8,12,17), alternate RAM
base, actual external VRAM corruption/invalidation, sprite overflow,
three negative controls. 60 logical updates per case.

## Planner ABI

Include renderer_layout.inc followed by renderer.asm in the caller's
assembly. Set RBASE at assembly time; reserve RENDERSIZE=0x249 (585)
consecutive bytes. Supported bases exercised: C100h and C800h. The
module contains no direct VDP I/O, IRQ, game state, clock or SAT calls.
Code is 992 bytes in the nominal build (measured from mul25 to set_line).
Build-time RAM relocation and source-level inclusion only, not a
position-independent binary or independently linked object. Scratch
and internal symbol names are not namespaced; a caller must avoid collisions.

- renderer_init: clears both page validity bytes. Call before first use.
- renderer_begin: A=physical hidden page (0/1), HL=pointer to 27
  immutable input bytes for duration of call, B=threshold 0..17.
  Returns A=1 (full) or 16 (partial) slot count. All general registers
  including IX are caller-save for the planner. 0 bypasses admission
  analysis and always plans full; 1..16 selects full if this many cells
  are affected; 17 forces partial on a valid page. An invalid page
  always redraws fully. Input copied into private storage.
- renderer_cell: A=slot number 0..count-1. NZ: HL points to recipe;
  Z: no VDP writes required. Recipe count byte followed by up to four
  6-byte commands (x,y,w low,w high,h,packed colour). First command
  erases old content; remaining commands rebuild ordered opaque layers.
  Pointers remain valid until next begin.
- renderer_commit: commits private raw generation to selected page,
  **only** after every planned command is observed complete (CE=0).
  No calls to begin/commit/invalidate concurrently with an in-flight
  render. Caller owns VDP, background, page flip and SAT publication.
- renderer_invalidate: A=page 0/1. Before external writers change
  cached bitmap pixels, mark page invalid; no VDP operation by the
  module. Next begin for that page performs full reconstruction.
  Calling context must fence external writes and ensure page ownership.

Input layout: three stable ordered nine-byte slots: LE signed x,y;
LE nonnegative width,height; packed 4bpp opaque colour. Even x and
width; x+width and y+height within signed 16-bit; width=0 disables
an object. Background currently fixed colour 1. Screen 256x212,
16 cells of 64x53. Full rectangle clip once and dirty cell rebuild
in Z80. Page histories are physical, not display-generation aliases.
No arbitrary odd-X, transparency, textures, scrolling, or sprite
raster pixel comparison. No hardware MSX2 qualification.

RAM reduced from the PERF-12 planner range C100h..C6A0h (1441 bytes,
plus some host fields) to 585 bytes. Obsolete exact tag and cost-model
storage removed. Guard bytes immediately before/after the new allocation
checked throughout both base-address tests. Hardware sprite SAT, colour
and pattern tables verified in VRAM, not by screenshot or analog output.
Synthetic ISR producer is intentionally lightweight; not a recommendation
to move an entire game's simulation into the IRQ.

## Results (effective coherent bitmap+SAT presentations/s)

| Scene | Direct full | Threshold 4 | Threshold 8 | Threshold 12 | Threshold 17 |
|---|---:|---:|---:|---:|---:|
| sparse | 9.20 | 13.38 | 17.56 | 17.56 | 17.56 |
| overlap | 9.20 | 8.36 | 8.36 | 9.20 | 9.20 |
| dense | 8.36 | 7.52 | 7.52 | 8.36 | 7.52 |
| mixed | 8.36 | 9.20 | 9.20 | 10.87 | 10.87 |

Threshold 12 is an empirical candidate, not an analytic optimum.
On mixed, objects change extent every 16 logical frames; threshold 12
matches 17 in publications with lower mean planning time (8.70 vs
9.53 ms). Sparse threshold 12 gains 1.91x; mixed gains 1.30x against
the full baseline. Dense and overlap tie full in publication count,
but full is still cheaper in CPU planning (mean 1.57/1.67 ms versus
8.02/11.44 ms). Caller can select explicit full mode for known
dense content. Different moving scene and extra simulation work mean
PERF-12 and PERF-13 absolute FPS cannot be compared as an isolated
measurement of planner optimization.

23 nominal, 3 negative cases; 2,531 observed command completions,
1,878 validated cache hits, 307 coherent publications. 1,380 live
simulation updates and 1,656 PSG events across nominal cases.
Max audio interval error 0.323 ms, max flip offset 0.086 ms.
Four deliberate hidden-page byte corruptions detected at the writer
and fully recovered with invalidation; skipping invalidation first
causes a wrong hit at VBlank 26. Omit erase: first bad command VBlank
1. Omit old footprint: wrong hit VBlank 11. Clustered ten sprites
overflow on 19 VBlank samples, spread control zero.
Two independent builds had identical results.json and validation.txt,
including nominal ROM SHA-256 values.

Next: optimize old/new footprint calculation and mask scanning with
cached per-object cell coverage; compare same dynamic traces under
all thresholds and add odd-X/transparent bitmap primitives only when
independently qualified. Keep module contracts strict and reuse in
original generic fixtures.
