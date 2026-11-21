# Agent A — Real Penguin Land Level01 C0 graphics, SMS 0766 scrolling and MSX2 bridge (2026-11-21)

## Objective and status
Integrate the source-verified Level01 SMS terrain class source and real graphical phase mapping into the existing SCREEN4/G3 backend, avoiding both pattern-ID collision guesses and unsafe SMS name-table→absolute WORLD coordinate assumptions.

**Achieved:** exact source-ROM/atlas verification, 106-pattern real graphical phase atlas, 440-byte macrocode class expansion, exact 0766h 224px/28-row name-table address model, host WORLD/PNT scheduler tests, z88dk module compilation and a 16KiB ROM2 run under openMSX.

**Not achieved yet:** the final user acceptance test requiring a playable 128KiB Penguin Land ASCII8/ASCII16 MegaROM executed under openMSX from an exact current main checkout. Container GitHub DNS resolution prevents cloning the private repository, and no current checkout is mounted. The opt-in MegaROM build integration is included for subsequent validation. No original gameplay button/egg state logic is asserted.

## Source provenance and authenticity
- User-supplied original SMS ROM read locally: 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- ROM Level01 record physical `0x10000`, 440 bytes, SHA-256 `7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f`.
- SMS pattern block physical `0x180DC`, 5472 bytes, SHA-256 `78a4940099de08124a670fdcf787f0526967c8a1cef03092880c2219801c6d77`.
- User's previously verified compact V9938 asset ZIP, SHA-256 `ca648fd8bb5d9f085b3aef8ea08135ae0431736a40a21a3f39c67879d0451769`.
- Existing 90-pattern G3 conversion output verified byte-for-byte: pattern table SHA-256 `b29b737f581f1a260e68c71d331ec7f7ed2ae1b0ceb96dd287a2ab3dcf3dbd42`, color table SHA-256 `099c20f4d633ec94d1564b95fa7fe25fc8fff10870b4b68a4e25b49f32762b3b`.
- Every one of 880 initial Level01 2×2 macrocell identities matched corresponding source SMS descriptor class and compact MSX2 tilemap. Code 0's run-time randomized *appearance* is intentionally separate from its static class.

The 16 dynamic C0 phase graphics are extracted from source SMS tiles 288..303 and converted through the established G3 two-color-per-row policy, appended to the existing 90 motifs. Full atlas is 106 patterns, each bank3 G3 section 848 bytes. Extra 84 pixel samples are lossy relative to SMS for those newly converted motifs, not lossless reconstruction.

Graphics templates:
| H06 service phase | SMS terrain class | MSX2 visual pattern IDs |
|---|---|---|
| 5 | 60h | 90 91 92 93 |
| 4 | 60h | 94 95 96 97 |
| 3 | 60h | 98 99 100 101 |
| 2 | 00h | 102 103 104 105 |
| 1 | 00h | source-derived four alternate templates using existing compact IDs 25..28, 29..32, 33..36, 82..85 |

Bank3 staging stores one 848-byte pattern section and one 848-byte color section, rather than storing triplicate sections of identical bytes. Its immutable byte payloads total 5688 bytes (world3520 + G3patterns848 + G3colors848 + source macro record440 + graphics templates32). Generated C compiled with z88dk; the final 8KiB bank-image capacity and mapper layout are **not yet validated by MegaROM linking**.

## SMS scrolling correction: original ROM 0766h
An earlier prototype (now withdrawn) assumed 32 physical name-table rows for vertical scroll. Inspection of the actual ROM byte signature for `0766h` proves the software scroll is modulo **224 pixels / 28 tile rows**, despite 32 physical addressable rows in the name table. This is not the MSX2 WORLD PNT ring, which remains 32 rows.

For source screen pixel Y<C0h, scroll byte `C15Bh<224`, the original routine uses 8-bit `ADD A,C`; on carry or when sum byte >=E0h it adds 20h; masks Y with F8h and calculates a 64-byte-per-row SMS name-table address. The additional `JR C` after ADD is necessary and was independently checked. The returned 2×2 C0 block requires L& BCh alignment.

`pl_sms_make_anchor(absolute_scroll_px,C15B)` validates `absolute_scroll_px % 224 == C15B`. `pl_c0_name_to_world` translates with the validated anchor and rejects invalid macrocell alignment, wrap pairs across the 28-row boundary, nonresident targets and out-of-bounds WORLD coordinates. It does not infer the absolute WORLD Y from VRAM address alone. **The original SMS display register is updated one frame after the main-loop scroll state; callers must use matching epochs.**

For example WORLD (X=2, Y=50), world top40 / absolute scroll320 / C15B96, source `0766h` returns name address `3D84h`; `pl_c0_name_to_world` maps it back to (2,50). After scrolling to absolute480 / C15B32, that *same physical name address* resolves to WORLD (2,78): no mutation may be applied without the current anchor.

## Tests actually executed
- Host GCC strict C99, warnings-as-errors, undefined/bounds sanitizers: **PASS 1,376,256 exact address-vector checks** against an independent port of the original arithmetic, **PASS 18,736 2×2 aligned WORLD conversions** and invalid/out-of-window cases.
- Host integration from true Level01 C0 locations: **PASS eight real C0 anchors**, 5 transition phases, and **20 committed PNT writes** via existing mutable WORLD / dirty queue / frame scheduler / ring recovery modules. VRAM ring simulated in RAM.
- z88dk 2.5 compilation of the coordinate adapter with `+msx -c -DPL_MUTABLE_BANKED`: **PASS**.
- z88dk 2.5 ROM2 16384-byte diagnostic linked from the real source-verified fixtures (no proprietary ROM data embedded): SHA-256 `c2023080562b5d550f7a0aa06a96c97f98d2752e1acda7e5d8ffb6f8fd48dfb6`.
- openMSX 22.0 built-in `C-BIOS_MSX2`: **PASS**, debugger RAM `D800h..D807h = A5 05 14 00 1C 02 32 4E`; marker, 5 phases, 20 WORLD revisions, final class 00h, final tile 1Ch, source mapped (2,50), newer anchor resolves same physical name address to WORLD Y78.
- The ROM2 diagnostic **does not** validate the 128KiB game's boot, VDP phase graphics or 128KiB ASCII8/ASCII16 mapper.

## Opt-in game build wiring
`tools/mapper/build_level01_playable.sh` retains the original standard build path. Set `SMS2MSX_ORIGINAL_SMS_ROM=/path/to/original.sms` to activate source-hash-gated 106-pattern atlas, immutable class grid, and original phase IDs in bank 3. Set `SMS2MSX_C0_DIAGNOSTIC=1` as well to enable a *synthetic* C0 destruction probe in `level01_playable.c`. That diagnostic only starts after the current MSX2 scrolling row makes the real C0 block (2,50) resident and the verified SMS name-table address maps to its WORLD coordinate, with a valid PNT transfer boundary. It invokes the existing C0 event model and PNT dirty scheduler; does not claim original SMS Button 2 or egg input/trigger semantics. Default gameplay remains unchanged.

Rebuild check from an exact checkout is required:
```sh
SMS2MSX_ORIGINAL_SMS_ROM="/private/Penguin Land (USA, Europe).sms" \
SMS2MSX_C0_DIAGNOSTIC=1 SMS2MSX_PLAYABLE_MAPPERS="ASCII8 ASCII16" \
sh tools/mapper/build_level01_playable.sh
```
Then launch both generated `build/penguinland-playable/penguinland_level01_ascii{8,16}.rom` in openMSX 22.0, using the target C-BIOS MSX2 profile and replay inputs reaching WORLD row 50. Verify D800h+20..27, visual PNT four-cell mutations, per-frame VBlank budget, and a reference no-diagnostic build as the non-regression control. **No such full MegaROM run is claimed here.**

## Remaining constraints
1. The project still has no authenticated original dynamic state/input trigger for the secondary egg in the playable MSX2 runtime, and no proper original player/egg collision response table.
2. Original H06 uses five queue slots, deduplication and service pauses; Agent A standalone model is single-slot and only represents one event.
3. Phase 1 randomized SMS template choice is currently a controlled synthesized four-way selection by frame count, not a reproduced SMS R-register PRNG.
4. Original ROM and byte-exact extracted proprietary graphics remain private and are neither committed nor placed in the handoff source ZIP.
5. Preserve bank-aware VDP transaction boundaries and record exact code/data bank sizes, ROM hashes and openMSX traces upon full MegaROM reproduction.
6. No GitHub Action was triggered.

## Existing playable MegaROM baseline replay (2026-11-21)
To establish a control for subsequent modified-ROM regression, the two previously archived interactive preview ROMs were extracted from `SMS2MSX_PenguinLand_Level01_InteractivePreview_2026-11-21.zip` and independently run with openMSX 22.0 on built-in `C-BIOS_MSX2`.
- ASCII8 original archive SHA-256: `f17d692caa1a5cf6a30b6fcfaf16d03dd8fc539b6f6b9379f23a359549c3d02e`.
- ASCII16 original archive SHA-256: `d1d8e4f370bc5334ed71c25a68f62f1e7f6b8ab8e716ff7ee036e0e38711a78e`.
- At 5 simulated seconds the D800..D80F readback was all zero (not sufficient to infer runtime failure; program had not yet reached the marker).
- At **20 simulated seconds** both mapper variants returned decimal `199 176 96 0 0 0 0 170 1 1 0 0 0 0 0 1` for D800..D80F, first marker hex **C7**. Both profiles agreed byte-for-byte. The 16-byte capture files have SHA-256 `6fbf63561366a1974e0b63fbbfd58652a9f9983d6c1a2ecc0e016b802fe5af92`.

This independently confirms that the **existing pre-change ROM binaries** boot and reach their interactive runtime under the available emulator. It does **not** prove the newly generated 128KiB MegaROM build, change implementation, or lack of regression. The latter remains the acceptance blocker before the PR can be marked ready.

## Agent C follow-up: MegaROM acceptance work (2026-11-21)

Review requested three checks: ASCII8+ASCII16 linker capacity, openMSX WORLD row50 and physical PNT mutation, and baseline scrolling/rendering/VDP non-regression. **These are not yet all PASS. Do not merge PR #25.**

### Bank-3 object measurement (actual local build)
The original user-supplied SMS ROM and verified V9938 ZIP were reprocessed locally by `augment_level01_c0_assets.py` and `generate_level01_c0_bank3.py`. Both succeeded. The resulting `bank3.c` SHA-256 is `b13103ad0739d82f88bb570d42e11f61057d9eb7d597de7a48519ea59395dcf4`.
`zcc +msx -c bank3.c` PASS, and `z88dk-z80nm bank3.o` reports `RODATA_3=5699` and `CODE_3=418`, for **6117 / 8192 bytes** at object-section level, **2075 bytes nominal headroom** before linker placement/other bank overhead. This does **not** prove final MegaROM linker headroom; dual mapper linking remains required.

### Baseline emulator check (actual local execution)
Recovered the two previously validated 131072-byte Level01 preview ROMs (ASCII8 SHA-256 `f17d692caa1a5cf6a30b6fcfaf16d03dd8fc539b6f6b9379f23a359549c3d02e`, ASCII16 SHA-256 `d1d8e4f370bc5334ed71c25a68f62f1e7f6b8ab8e716ff7ee036e0e38711a78e`). Launch: openMSX 22.0, C-BIOS MSX2 64KiB RAM custom profile, explicit `-romtype ASCII8` / `-romtype ASCII16`; simulate **30 seconds** (5 seconds was insufficient and produced a blue screen / zero markers).

At 30 seconds **both original reference builds show the same visible Level01 scene** and identical D800..D80F data bytes:
`C7 B0 60 00 00 00 00 D5 02 01 00 00 00 00 00 01`
(PC differs, as expected across mappers); D800=C7 active-game marker, D80D=00 no scheduler failure, D80C=00 scroll row (this is baseline, not WORLD50). This verifies useful reference operation, but not a before/after comparison with new PR code. The screenshot files differ by hash but appear visually identical; no pixel-identical claim.
A 40-second attempted replay exceeded the container execution limit without completing and is explicitly **INCONCLUSIVE**, not evidence of a game defect.

### Additional PR-test coverage
`tests/openmsx/penguinland_c0_pr25_probe.tcl` captures D800..D81B, VDP R#23, and the exact four physical PNT bytes for WORLD(2,50) at MSX VRAM `0x8242,0x8243,0x8262,0x8263`.
`tests/openmsx/validate_penguinland_pr25.sh` provides a strict local dual-mapper procedure to rebuild no-diagnostic and diagnostic ROMs, boot both mapper types, compare runtime markers, verify reaching scroll row ≥27, check five C0 phases, final class 00 and logical/physical PNT synchronization. It is **committed but not executed end-to-end** in this container; do not report those assertions as passing.

Only when `SMS2MSX_ORIGINAL_SMS_ROM` is set are the original-asset extension and class plane generated. Only when `SMS2MSX_C0_DIAGNOSTIC=1` in addition does the synthesis path, C0 animation, and deterministic 2px/frame camera sweep to WORLD row27 activate. This diagnostic is explicitly artificial and disabled in the standard build; player control remains in the standard game loop. The test does **not** validate the original SMS Button2/egg state trigger.

### Blocking integration problem
Current GitHub tree and branch files were read using the authorized GitHub connector, but this container cannot clone the private repo because DNS resolution to github.com fails. Older historical ZIP snapshots in Library could not be materialized to the filesystem. Consequently the exact 128KiB PR#25 ASCII8/ASCII16 MegaROMs have **not been linked or run** here; bank3 object sizing and previously compiled small ROM2 smoke are not a substitute. Agent C should keep PR draft pending actual two-mapper link map + openMSX VDP tests and compare to the no-diagnostic build. No GitHub Action was triggered.

### Reproducibility
From a full current branch checkout with z88dk and openMSX available, export:
```
export Z88DK_HOME=/path/to/z88dk
export OPENMSX_SYSTEM_DATA=/path/to/openmsx/share
export OPENMSX_BIN=/path/to/openmsx
export SMS2MSX_ORIGINAL_SMS_ROM=/private/Penguin_Land_original.sms
sh tests/openmsx/validate_penguinland_pr25.sh
```
The script writes logs, screenshots, ROM SHA256 and field-level dumps under `build/pr25-validation` and fails closed on incorrect markers and mapper divergence. It is a local harness, not a CI/Actions workflow.
