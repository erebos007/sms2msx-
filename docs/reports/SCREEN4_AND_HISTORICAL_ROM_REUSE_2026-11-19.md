# SMS2MSX — SCREEN 4 and historical ROM reuse assessment

Date: 2026-11-19
Repository HEAD inspected: `cb86c2dfe29cc5f84cf9c70314684a4026b6b326`.

## Historical ROM/source comparison

Archive `SMS2MSX_test_ROMs_2026-11-17(1).zip` SHA-256:
`cc53cac1e17eb2c50f3899c411c40f689447141dbad9ee38ed71485753801efd`.
It contains 12 ROMs, each 16,384 bytes.

Five PenguinLand streaming/scrolling ROMs were rebuilt with z88dk 2.5. All five rebuilt binaries are byte-identical to the supplied historical ROMs:

| ROM | SHA-256 |
|---|---|
| 55-band runtime | `04f7b5351666f95d2a8a80e287033fb55de632708bec85c7478bfeeaceced762` |
| 55-band runtime, real assets | `6ed2e7f8728b47a08e792e9f63558c7c348c216edb9338eacdd47921b9f0e633` |
| Scroll benchmark, real assets | `c38fabdc5d78d1bbe64fcca4ef511ba043a644e581729a0b9fb5fe5d9320c9f5` |
| CPU-stream benchmark, real assets | `dc1cf91e1a8b555886c135c2ea5eaa60dd3bac8d0123bf5ea32dcf3f840ad869` |
| Grouped benchmark, real assets | `7dd92e22e4e2fc79647644940285f86d3451e3cc5321b37cd326b8cbdf27b1ac` |

The real-asset 55-band runtime ROM passed in openMSX 22.0 on a locally derived C-BIOS MSX2 profile with 64 KiB main RAM, V9938 and 128 KiB VRAM: 3,520 HMMM commands, 112,640 destination bytes compared, zero mismatches, 880 scheduler frames, at most four commands per frame, zero VBlank overruns.

## Reuse classification

**Reusable independent of display mode:** VDP port access, 17-bit VRAM addressing via R#14, VRAM bank access primitives, low-level status/transfer code, RAM and slot probes, input mapping, asset ingestion and game logic. Scheduling concepts may be reused after separating them from pixel geometry.

**SCREEN 5-specific:** packed 4-bpp bitmap assets, 128-byte scanline stride, bitmap page mapping, pixel-to-byte conversion, HMMM coordinates/rectangles, 256-pixel ring buffer, and CPU streaming line-buffer packing. These must not be copied into a SCREEN 4 renderer unchanged.

The MSX2 Technical Handbook Appendix 5 documents SCREEN 4/G3 as three 8 KiB pattern-generator sections (0000h-17FFh), three 256-byte name-table sections (1800h-1AFFh), and three 8 KiB colour-table sections (2000h-37FFh). It is 256x192, 32x24 patterns, 16 colours from 512, with sprite mode 2. The SCREEN 4 renderer therefore needs a pattern/tile representation and three vertical sections, not the SCREEN 5 bitmap atlas.

The historical visual tile/sprite smoke ROM writes G2-style table locations (including SAT at 1B00h); those are not a drop-in SCREEN 4 layout. Its visual capture was reported black and remains unvalidated.

## New SCREEN 4 test ROM

`tests/vdp/screen4_vram_bank_smoke.c` and `tools/build-screen4-vram-bank-smoke.sh` produce a 16 KiB ROM2 diagnostic. It calls BIOS CHGMOD with A=4, writes the three G3 pattern and colour sections and the 32x24 name table, then tests distinct signatures at VRAM 0100h and 8100h through R#14 bank selection. It writes a result block at C000h; on mismatch it changes the background colour to red.

Validated in openMSX 22.0 on the 64 KiB RAM / 128 KiB VRAM C-BIOS profile. SCRMOD at FCAFh was 04h; bank 0 and bank 2 signatures both read back exactly. ROM SHA-256:
`ada5ed6a3062108b5304073a86cac01f13f4d0a970b09eb7fd6a64389af1a4d4`.

This is a hardware smoke test, not a PenguinLand port or complete SCREEN 4 renderer.

## Source/repository divergence

At the inspected GitHub HEAD, `src/backend/msx2/vdp.c` still exposes only `sms2msx_vdp_set_screen5()`; the header defines SCREEN 5 and no SCREEN 4 renderer was found. The SCREEN 4 direction may be a project decision made after the checked-in source snapshot, but the switch is not represented in this `main` source tree. Keep this discrepancy visible until the SCREEN 4 port code is checked in.

## Chimera captures

All four projects identify Gearsystem core commit `fbd5a45f9737955bfceb209f56d8d33408698a18`, SMS system and ROM SHA-1 `8762239C339A084DFB8443CC38515301476BDE28`.

| Capture | Frames | Press/release cycles | Controls |
|---|---:|---:|---|
| START01 | 1,497 | 3 | P1 Button 1 ×3 |
| START02 | 8,843 | 19 | P1 Button 2 ×8, Left ×7, Button 1 ×2, Right ×2 |
| START03 | 4,219 | 2 | P1 Button 2 ×2 |
| START04 | 4,471 | 32 | P1 Button 1 ×6, Right ×8, Left ×18 |

Frame-indexed Gearsystem scenarios and analog sidecars were compiled, but not executed. The input schema was reconstructed minimally from the named axis columns; the original core `waterbox.config` was not available. No matching MP4s were present, so visible gameplay-event correlation remains blocked.

## DevLab

`devlab/doctor.sh` and `devlab/validate-local.sh` passed: 27 Python files, 48 JSON files, 13 active Gearsystem scenarios and 24 unit tests. The SCREEN 4 diagnostic compiled to exactly 16 KiB and passed in openMSX. A complete clean bootstrapper install was not validated.

## Physical MSX2 validation — 2026-11-19

The user subsequently tested the exact SCREEN 4 VRAM-bank smoke ROM on their physical MSX2 and confirmed that it works correctly. This closes the previously pending hardware-validation step for this diagnostic. The report is limited to the user's confirmation; the exact MSX2 model, VRAM configuration, test duration and individual on-screen/result-byte observations were not provided.

ROM SHA-256: `ada5ed6a3062108b5304073a86cac01f13f4d0a970b09eb7fd6a64389af1a4d4`.

**Conclusion:** SCREEN 4 mode setup, G3 table population and R#14 bank-0/bank-2 signature test are now validated both in openMSX and on the user's physical MSX2. This does not validate a PenguinLand SCREEN 4 renderer or game port; those remain separate implementation work.
