# PERF-11 — Moving rectangles, overlap, clipping and adaptive redraw

Original synthetic SCREEN5 fixture only. No game code, assets or audio.
Derived from PERF-10's page-local cache, latest-frame admission, native
clock and coordinated R2/R5 publication. 60-VBlank observation window,
three independently generated rectangle profiles, four policies, two
pump work sizes, plus one clustered sprite control and two negative
controls. All 27 variants built locally.

## Reproduce

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
```

The Python scene generator constructs immutable per-generation recipes
for clipped, even-X HMMV rectangles with opaque, packed-pixel colours.
The runtime selects recipes for a 4×4 grid (64×53 pixels per cell),
covers the complete 256×212 bitmap, and restores each changed cell's
background before compositing intersecting objects in original order.
Negative coordinates and offscreen right/bottom edges are clipped by
the generator. Recipe pointers are exact identities (not hashes).
A separate per-pixel coverage oracle verifies every completed cell,
entire page at READY, and front bitmap at trace markers. The validator
also reconstructs expected command rectangles and exact ordering from
raw object coordinates. This qualifies runtime application of clipped
recipes; it does not yet implement runtime arbitrary object clipping in ASM.

Policies:
- full: one full-screen background fill followed by the clipped objects;
- dirty: physical-page tags, per-cell restoration and ordered composition;
- adapt6 / adapt9: count mismatching physical-page recipes before admission;
  choose full redraw if at least 6 / 9 cells differ, otherwise dirty.
  After final full command completion refresh all 16 tags for that physical
  page. 32 word tags (64 bytes) plus working state. Never refresh tags
  on submission. The threshold is empirical, not a universal cost model.

Ten original 8×8 opaque synthetic sprite entries in double-buffered SATs,
with shared fixed pattern and per-sprite colour bytes. Spread case places
sprites at separated Y; clustered case places all ten on same scanline.
Registers R2 and R5 change together in VBlank. SAT data, fixed colour and
pattern regions are checked. S0 overflow sampled at VBlank; line IRQ reads
also acknowledge S0, so count is diagnostic and not total overflowing
scanlines. This test does not verify actual rasterized sprite pixels.

## Results

Representative 64-work-iteration pump, presentations/s:

| Load | Full | Dirty | Adaptive 6 | Adaptive 9 |
|---|---:|---:|---:|---:|
| Sparse motion | 9.20 | 35.95 | 35.95 | 35.95 |
| Overlap | 9.20 | 10.03 | 9.20 | 10.03 |
| Dense motion | 8.36 | 7.52 | 8.36 | 8.36 |

At work 256, sparse full/dirty/adapt9 = 9.20/22.57/24.24;
overlap = 9.20/8.36/9.20; dense = 7.52/6.69/7.52.
Adaptive9 matches or exceeds full publication count in each matched
case and matches dirty at its best (64-work cases); at higher work
it improves sparse compared with pure dirty. These sampled cases are
not proof of a generally optimal threshold. In sparse 64 it performs
192 commands vs dirty 229 at the same 43 publications.

All 25 valid variants pass independent pixel-pair/command oracle,
front-page integrity, SAT coherence, physical tag/order checks, 60 logical
updates and 72 audio ticks. Negative shared tags rejected at first bad hit
(VBlank 7); omitted background restoration rejected at command completion
(VBlank 1). Spread sprite cases report zero overflow samples; clustered
case reports 19 at VBlank. No actual sprite pixel-level or physical hardware
validation; emulated bitmap oracle is byte-exact.

## Decision

Use measured or producer-declared full/dirty fallback, with adaptive9
as a candidate under this fixture only. Dense motion can make many
small commands slower than one global fill, even with valid cache hits.
Next: runtime clipping/rectangle admission in ASM and measured command
cost model, then integration into a reusable renderer module. No existing
game code or assets changed. Effective presentation rates are for this
artificial scene only, not a game FPS claim.
