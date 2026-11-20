# SCREEN 4/G3 session recovery — 2026-11-20

## Status
This report records the SCREEN 4/G3 work recovered in the 2026-11-20 session and the Sprite Mode 2 address audit. The source patch is distributed to the user as a complete local archive; the source files are **not yet committed to this repository**.

- Remote base observed: `main` at `91f501f17db8d4571c0b77a41b1b6b6960b16182`.
- Complete source archive SHA-256: `f137c5e5634671d3df4ceb1748e0de65545c327e0cd71a67b2b552b974ccdda5`.
- Unified patch SHA-256: `c1d81beecd94a75596bf7cf734b2e7083f03b0485672de41ec87488925b88732`.
- Archive contains the complete changed/new file snapshots and a patch generated against the current main tree (the e5c8e3 base with the subsequent deleted DevLab part removed).

## Four-section G3 scroll ring — previously tested
- Layout: pattern sections `2000h/2800h/3000h/3800h`; color sections `6000h/6800h/7000h/7800h`; 32×32 PNT at `8000h`.
- openMSX 22.0 / C-BIOS MSX2 / 128 KiB VRAM tests at R#23 = 0, 8, 64, 192 all returned `A5 5A 00 00`.
- Each probe read back 5,760 pattern/color bytes with zero mismatches. Captures showed no blank band at the tested offsets, including the fourth 64-line section.
- This is an experimental extension beyond the manual's documented standard three-section G3 layout. It is not yet established as portable V9938 hardware behavior.
- The 32×32 PNT is exercised visually but is not byte-readback verified by that ROM. The 32×110 row streamer is not implemented.

## Sprite Mode 2 address audit — important correction
The Yamaha/ASCII V9938 Technical Data Book specifies R#6 bits 5..0 as sprite-pattern base address bits A16..A11; R#5/R#11 encode the SAT base; Sprite Mode 2's color table is automatically at SAT base minus 512 bytes; and R#1 bit 1 selects 16×16 sprites (User's Manual pp. 4–6 and 91–95).

For the intended allocation:
- Sprite pattern table `A000h`: R#6 = `14h` (`A000h >> 11`).
- SAT `AA00h`: R#5 = `54h`, R#11 = `01h`.
- Sprite color table `A800h`: automatically `AA00h - 0200h`.

The earlier four-section probe had R#6=`17h` while commenting that it selected A000h. That encoding actually selects B800h. The source snapshot corrects it to `14h`. This does not invalidate the prior background-only readback evidence because that probe did not draw sprites.

## New Sprite Mode 2 probe — source and test status
The archive adds:
- `tests/vdp/screen4_g3_sprite_mode2_probe.c`
- `tests/vdp/capture_screen4_g3_sprite_mode2_probe.tcl`
- `tools/run-screen4-g3-sprite-mode2-probe.sh`
- `tests/test_screen4_g3_sprite_layout.py`

The ROM sets up the four-section G3 background, uploads a 16×16 checkerboard sprite to `A000h`, 16 line colors (`0Eh`) to `A800h`, and a sprite attribute record at `AA00h`. It selects 16×16 size with R#1=`E2h`. Expected RAM signature at C000h: `A5 5A 00 00 00 14`.

Local validation in this session:
- 13/13 Python unit tests passed (4 sprite-layout, 5 G3 packer, 4 CRAM converter).
- Python AST parse, JSON parse, shell syntax and host C syntax checks passed. The host C syntax check stripped z88dk #asm blocks and used stub VDP I/O functions; it is not a z88dk target build.
- z88dk/openMSX execution and screenshot inspection were **not run**: those executables and the pinned DevLab were not mounted in this workspace.
- Sprite rendering, Sprite Mode 2 table fetch, sprite/background priority and simultaneous R#23 scrolling remain unverified.
- No physical validation of the fourth section or sprite overlay has yet been performed on the Panasonic A1-WSX.

## Next steps
1. Restore the existing pinned DevLab; do not reinstall z88dk 2.5/openMSX 22.0/Gearsystem 3.9.25 blindly. The deleted DevLab multipart part may require a verified alternate copy.
2. Run `sh tools/run-screen4-g3-sprite-mode2-probe.sh`; require exact signature `A5 5A 00 00 00 14` and inspect the screenshot.
3. If it passes, run a controlled R#23 sweep with the sprite visible, then implement the 32×110 world-row streamer and test update timing/tearing.
4. Perform one targeted Panasonic A1-WSX validation after the emulator tests pass. Do not launch a broad MSX2 model campaign.
5. Integrate the complete source archive into main as soon as a reliable file-transfer path is available. Never describe this report or local archive as proof that the source files are already committed.

Primary reference: https://map.grauw.nl/resources/video/yamaha_v9938.pdf
