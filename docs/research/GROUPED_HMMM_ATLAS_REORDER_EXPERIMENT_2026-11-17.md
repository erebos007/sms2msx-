# Grouped HMMM atlas reordering experiment — 2026-11-17

## Objective

Reduce the number of V9938 HMMM commands needed to stream the 55 Level 1 bands without changing the rendered pixels. The existing grouped scheduler only merges horizontal sequences when pattern IDs are consecutive in the same 16-pattern atlas row.

## Inputs and reproducibility

- Source asset archive: Library file `/SMS2MSX/PenguinLand/Level1_V9938_runtime_assets_v1.zip`.
- Asset contents: 90 packed SCREEN 5 patterns (2,880 bytes), 32×110 compact tilemap (7,040 bytes).
- ROM Build #316: run ID `44092327519`, source commit `7fe0fcbb91e0b3c1bcc92db0507b5116ce7a5276`.
- Baseline ROM SHA-256: `7dd92e22e4e2fc79647644940285f86d3451e3cc5321b37cd326b8cbdf27b1ac`.
- Optimized experiment ROM SHA-256: `75f2137340fc29dab08b0f1b82696c419425ec92c9a9e9ec7a1a41a1716d17b6`.
- Machine/emulator: `C-BIOS_MSX2_64K`, openMSX 22.0.

## Atlas-layout algorithm

Only 45 of the 90 packed patterns are referenced by the Level 1 tilemap. Horizontal adjacent tile pairs with no retained flags were counted as directed weighted edges between pattern IDs. A greedy weighted path-cover heuristic then:
- limits each pattern to one predecessor and one successor;
- rejects cycles;
- limits paths to 16 patterns (one atlas row);
- packs the paths into three 16-pattern rows;
- places unused pattern variants in the remaining atlas slots.

The tilemap low pattern-ID bits were remapped to the new atlas positions. All upper flag bits, including priority bit 12, were preserved. The pattern bytes were permuted without changing their contents.

## Static equivalence

The original and reordered assets were independently decoded into a 256×880 SCREEN 5 pixel map. The resulting pixel arrays are byte-identical:

`SHA-256 = 41ecf7d2344b389972b4f8f15abda835b9de62adde5f5fcb6c3eae82047537d3`

This validates the host-side atlas/tilemap permutation, not yet a physical VDP display capture.

## HMMM command count

| Metric | Baseline atlas | Reordered atlas | Change |
|---|---:|---:|---:|
| HMMM commands over 55 bands | 1,794 | 1,524 | −15.05% |
| Average commands per band | 32.62 | 27.71 | −4.91 |

## openMSX benchmark result

The experiment ROM was derived by patching the existing 16 KiB ROM in place: pattern payload, tilemap payload, and the embedded expected command-count constant were updated. The runtime code was not recompiled. Result block SHA-256: `ae4c45e0048605be8288d3ff3a642ba0cf703d94e530d799f191a064759a08bd`.

| Nominal speed | Baseline: exposures / overrun | Reordered: exposures / overrun | Reordered min slack |
|---:|---:|---:|---:|
| 1.00 | 0 / 255 | 0 / 255 | +21 px |
| 1.50 | 0 / 255 | 0 / 255 | +16 px |
| 2.00 | 0 / 255 | 0 / 255 | +13 px |
| 2.25 | 1 / 40 | 0 / 255 | +8 px |
| 2.50 | 1 / 23 | 1 / 55 | +1 px |

The overrun counter is saturating at 255. The reordered atlas completes the nominal 2.25 scenario without a visible band exposure, whereas the baseline exposed band 20. At nominal 2.5, the first exposed band moves from 18 to 23. This is a real improvement in the benchmark's band-deadline behavior.

However, VBlank overruns remain present and saturate through nominal 2.25. This experiment is **not** a 2 px per physical VDP-frame PASS.

## R#23 physical-frame trace

The independent Tcl trace counts openMSX `after frame` callbacks while R#1 BL is set and samples R#23. Effective average rates:

| Nominal logical-step rate | Baseline | Reordered |
|---:|---:|---:|
| 1.00 | 0.681 px/VDP frame | 0.710 px/VDP frame |
| 1.50 | 0.880 px/VDP frame | 0.929 px/VDP frame |
| 2.00 | 1.026 px/VDP frame | 1.095 px/VDP frame |
| 2.25 | 1.213 px/VDP frame until first exposure | 1.166 px/VDP frame, full traversal |
| 2.50 | 1.389 px/VDP frame until first exposure | 1.314 px/VDP frame until first exposure |

The first three reordered scenarios traverse the full 668-pixel range. The last scenario is partial. The nominal rate is a logical `frame_step()` increment; because the HMMM pump can cross VBlank, it must not be equated with pixels per actual VDP frame.

## Conclusions and limits

- **Confirmed:** atlas reordering reduces command count by 15.05% and is pixel-exact at host decode.
- **Confirmed:** openMSX records better band-deadline behavior at nominal 2.25 and 2.5.
- **Not solved:** VBlank overruns persist. The HMMM pump still does not satisfy a strict one-pump-per-VBlank timing contract.
- **Not established:** physical hardware behavior, or exact equivalence of this instrumented ROM to the separate visual runtime demo.
- **Implementation status:** exploratory ROM patch only. No production source, generated asset header, benchmark parser, or CI workflow was modified. No GitHub Actions were run.

## Next work

1. Integrate the permutation into the asset-generation pipeline so the optimized pattern order and remapped tilemap are generated reproducibly from source assets.
2. Add an explicit layout manifest and update the benchmark's expected command count to 1,524.
3. Profile HMMM command setup and CE wait time. Do not remove the VBlank-overrun assertion.
4. Rebuild the benchmark from source and repeat on both `C-BIOS_MSX2_64K` and `Sony_HB-F1` locally before one consolidated CI run.
5. Ask the user to compare the exploratory ROM in WebMSX; treat this as additional visual evidence, not as a replacement for the openMSX timing trace.
