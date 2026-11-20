# SCREEN 4 DevLab fixes — targeted validation — 2026-11-20

## Provenance
- Branch: `fix/screen4-devlab` (four file commits).
- PR: https://github.com/erebos007/sms2msx-/pull/1
- Squash merge on `main`: `23ed48167e1b9c6ca55fce03bf0191307b14cd63`.
- Changed paths: `src/backend/msx2/vdp.c`, `src/backend/msx2/vdp.h`, `tools/validate-toolchain.sh`, `tests/vdp/screen4_penguinland_tile_preview.c`.
- Local Git object checks for these four files, in order: `c01f7fb200f33624d2e588070b0b5339d957b402`, `528fa8ccd12b11c6361ab58c0c79e34390067cca`, `837dc24db291f2dac39f2d23f2a9cd275d926958`, `9c2f585e40f6a1e2ead6cea2f343f6b7fc5e4721`.

## Test environment
- Local workspace: source handoff snapshot, with Git blob identity verified against the four branch files.
- Pinned z88dk 2.5 source tree: diagnostic builds succeeded using locally built native tools and target libraries.
- openMSX 22.0, C-BIOS MSX2 (64 KiB RAM, V9938, 128 KiB VRAM).
- Restored CRAM from `games/PenguinLand/assets/level01_sms_cram.bin.b64` as tracked on GitHub: SHA-256 `30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd`.
- No GitHub Actions and no hardware testing performed.

## Observations
1. `sh -n tools/validate-toolchain.sh`: PASS. The two literal `\\` line continuations were corrected to a single shell backslash.
2. `sh tools/build-screen4-penguinland-tile-preview.sh`: PASS, ROM2 16,384 bytes; SHA-256 `7f0fa97d39577503920c41797b6a9e09965d2e7fd3abb184c1df50d3246abdea`.
3. `sh tools/run-screen4-penguinland-tile-preview.sh`: PASS. Diagnostic block `A5 5A 00 00`; readback matches 3 x 720 pattern bytes, 3 x 720 color bytes, and 768 PNT bytes, total 5,088 bytes. Result block SHA-256 `3ca4f90350a3e8d3a10ad40647b2b13d1e7ac2b3bbd5c53982ee568ee0bcbcb8`. Screenshot SHA-256 `4da7c720274362a23b5ef260814184b1b61664da5e075ff6d625e9e1c92727d3`.
4. Independent palette verification using openMSX `debug read_block "VDP palette" 0 32` after ten seconds: **32/32 bytes identical** to `build/screen4-assets/level01_v9938_palette.bin`; SHA-256 `65f7842334fdff74b556d740a0b140a5e349a4f72758561e877f54eeb100c500`.
5. SCREEN 5: `zcc +msx -subtype=rom2 -create-app -Isrc/backend/msx2 -o build/v9938-screen5-coord-hmmm tests/vdp/v9938_screen5_coord_hmmm_probe.c src/backend/msx2/vdp.c` compiled. ROM SHA-256 `0420ecd8f5e0206b160ae8b284fadf1ce50b5bdeb58dbe4971a044a87a8055d0`. The existing `capture_screen5_probe.tcl` under C-BIOS MSX2 returned the expected 26-byte signature `a55a31425364758697a831425364758697a831425364758697a8`; result SHA-256 `a68751f0a905b31bb20224a51e66267ff746a6e5eac0942df9bb7ba39df01645`; PASS.

## Environment limitations
- The historical `tools/run-screen5-probe.sh` defaults to Sony HB-F1 and cannot run on this sandbox without `hb-f1_basic-bios2.rom`. Same test ROM and Tcl were executed on the already validated C-BIOS MSX2 profile instead.
- Full z88dk source installation remains incomplete: a separate full `build.sh` attempt in the throwaway workspace aborted during the broad `libsrc` build with a host configuration target `chatgpt-prod-5p4`. This is distinct from the successful targeted ROM builds.
- The above results do **not** revalidate the full 39-test suite, gameplay/actor integration, or physical hardware.
- Palette readback verifies correct VDP data, not necessarily subjective color fidelity. The SCREEN 4 conversion is documented as lossy.

## Conclusion
The four-file fix passes the targeted SCREEN 4 compile/runtime, palette readback, and SCREEN 5 compile/runtime regressions. Confidence: high for the specified openMSX environment. Accepted for `main` as PR #1.

## Next
Return to instrumented VBlank budget measurements, then actor/gameplay integration. Avoid rerunning the unchanged 688-frame streamer regression without a code change. A single targeted Panasonic A1-WSX validation may follow stable emulator integration.
