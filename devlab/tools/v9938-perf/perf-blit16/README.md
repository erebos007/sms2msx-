# PERF-16 — Native SCREEN5 VRAM copy and playable original fixture

## API
`blit_plan` accepts HL -> 13 bytes: six little-endian words SX, SY, DX,
DY, W, H, then flags (bit 0 = source zero transparent, bit 1 = force
logical reference, other bits rejected). Coordinates must already be
clipped to the 256 x 1024 SCREEN5 space (128 KiB). Zero dimensions,
overflow and out-of-bounds inputs are rejected (CF=1, A=0).
On success CF=0, A=1..3 and HL points to consecutive 15-byte V9938
R32..46 descriptors. Registers caller-save; 63 bytes private RAM at
assembly-time configurable BBASE ($C200 default). Caller owns command
submission, completion, clipping and synchronization.

* Opaque, byte-aligned geometry: HMMM.
* Disjoint opaque same-parity rectangles: logical odd edges and packed
  interior; different coordinate parity: LMMM IMP.
* Transparent source: LMMM TIMP.
* Overlapping rectangles: single direction-correct command; no splitting.
* No contribution from game code/assets. Library module is independent
  and not yet integrated with previous planner/FIFO modules.

## Reproduction
Use supplied DevEnv v1.1 (z88dk-z80asm and openMSX, C-BIOS_MSX2_EU).
Set DEVENV to its absolute path; Python 3 and Pillow required.
Run from this directory:

    bash run.sh
    python3 validate.py
    bash demo_run.sh
    python3 demo_validate.py

Two independent clean runs reproduced the JSON results byte-for-byte.
Both RAM layouts ($C200/$C800) pass 173 cases each (165 valid, 8
invalid), 180 commands per layout. Full 128 KiB VRAM is compared after
each completed command and at end, plus descriptor/guard/carry checks.
Negative controls: wrong direction -> 27 pixel failures; wrong
transparency -> 50 pixel failures, 55 total plan/pixel failures.
Timing includes submission and CE polling, not just internal VDP time.

| Geometry | Native ms | Forced LMMM IMP ms | Speedup |
|---|---:|---:|---:|
| 64x17 aligned | 2.512 | 7.535 | 3.00x |
| 64x17 same parity odd | 4.186 | 10.109 | 2.42x |
| 64x17 different parity | 8.435 | 8.652 | 1.03x |
| 256x212 aligned | 150.365 | 427.776 | 2.84x |

Full-page copies still take many video frames: dirty restoration is
essential. These are isolated emulator command timings, not game FPS.

## Playable original demo: Pixel Courier
Load output/pixel-courier.rom (PAL) or output/pixel-courier-ntsc.rom
(NTSC) as a Normal 32 KiB ROM on an MSX2 with 128 KiB VRAM.
Use cursor arrows to collect diamonds; score cycles 0..9.
Original geometric artwork generated locally. Two physical display pages
are restored from an immutable background; transparent draws source
from an immutable atlas; page flips only at VBlank via native IM2 ISR.
No SMS emulation, no external artwork, no existing game mechanics reused.

| | PAL | NTSC |
|---|---:|---:|
| Verified updates / flips | 160 | 160 |
| Missed VBlanks (steady state) | 0 | 0 |
| Mean FPS | 50.158978 | 59.922737 |
| Worst flip interval (ms) | 19.937730 | 16.689272 |
| Mean render (ms) | 11.301077 | 11.425254 |
| Worst render (ms) | 12.252395 | 12.330617 |
| Pickups on scripted route | 4 | 4 |

An independent Python input/collision recurrence and Tcl visible-page
composition validate all 160 frames in each mode, including every
visible pixel, immutable data and R2 publication. The PNG is reconstructed
from the actual frame-70 VRAM capture; not an emulator screenshot.
ROM SHA-256 values are in demo_results.json.

## Scope / next decision
Qualified copy primitive and original interactive workload only. No
real hardware test, scrolling, audio, hardware sprites or integration
into a particular existing title. Synchronous CE polling and simulation
locked to rendering would drop simulation ticks under overload; next
step is native scene streaming, queue-driven asynchronous command
submission and independently timed simulation. Stress the original
fixture before measuring a larger workload. No CI triggered.
