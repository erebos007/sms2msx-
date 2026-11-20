# SCREEN 4/G3 — Sprite Mode 2 emulator validation

Date: 2026-11-20

## Result

**PASS on openMSX 22.0 / C-BIOS MSX2, 64 KiB RAM, V9938, 128 KiB VRAM.**

The Sprite Mode 2 test ROM compiles with the pinned z88dk 2.5 toolchain to a 16 KiB ROM2. It uploads and reads back the 16×16 sprite pattern, 16-line color table and SAT entry at the relocated VRAM addresses. Exact RAM result:

\`A5 5A 00 00 00 14\`

Interpretation:
- \`A5 5A\`: probe completion and no readback mismatch
- \`00 00 00\`: zero byte mismatches in pattern, color and SAT regions
- \`14\`: R#6 value selecting pattern base A000h

A screenshot comparison against a build with the SAT entry disabled confirms that the 16×16 checkerboard sprite is actually rendered, not merely stored correctly.

## Address audit

| Resource | VRAM address | Register encoding |
|---|---:|---|
| Four G3 pattern sections | 2000h, 2800h, 3000h, 3800h | R#4=07h |
| Four G3 color sections | 6000h, 6800h, 7000h, 7800h | R#3=FFh, R#10=01h |
| PNT 32×32 | 8000h | R#2=20h |
| Sprite pattern generator | A000h | R#6=14h |
| Sprite color table | A800h–A9FFh | SAT−512 |
| Sprite attribute table | AA00h–AA7Fh | R#5=54h, R#11=01h |

The V9938 manual specifies R#6 as address bits A16..A11, so \`A000h >> 11 = 14h\`. The earlier value 17h selected B800h, not A000h. The SAT address is encoded by R#5/R#11; the Sprite Mode 2 color table is automatically located 512 bytes before the SAT.

Primary source: Yamaha/ASCII, *V9938 MSX-VIDEO Technical Data Book* (1985), register table and Sprite Mode 2 section, pp. 4–6 and 91–95: https://map.grauw.nl/resources/video/yamaha_v9938.pdf

## R#23 sweep with the sprite enabled

Four separate 16 KiB ROM2 images were built and run. Each run returned the exact signature \`A5 5A 00 00 00 14\`; each capture was compared to a corresponding no-sprite run to isolate the sprite pixels.

| R#23 | Observed sprite Y in 192-line viewport | ROM SHA-256 | Screenshot SHA-256 |
|---:|---:|---|---|
| 0 | 80 | \`c6ceeb777c544350d2775ddd9c5ccd25ebc972dcaea165bd40826bc59aa7bd25\` | \`829151afed6bd4e79ae573d05cab05396472e522a34633ede65a9060e3529ec7\` |
| 8 | 72 | \`779df564e230e72aee1948240dc47e7cb861d2be63c5c346571412db8573bc67\` | \`c93f91af795d5c8b6b6e8419d9272632fb02580757139d3ef92dd40e54fd0616\` |
| 64 | 16 | \`b72376e056294c0386395af8f74816d15d715085b55118e56399824c66714688\` | \`f7485668fe16840026208254d8da270b7c00b45253b151af30a8a3d61c118346\` |
| 192 | 144 | \`13fb4a2c1303b53ca851f8ac3797d971be291f44c59307f57536bea243e1d312\` | \`d678749c21b0b941a4408273105fad90e800130c2bfd83ac46e0f0b76f728d75\` |

The measured Y coordinate follows \`(80 - R#23) mod 256\`, restricted to the visible 192-line viewport. Thus the apparent movement at R#23=192 is not sprite loss: the sprite follows the 256-line world ring and appears at Y=144. For world-space actors this is expected; a screen-fixed overlay must compensate its Y coordinate for the current scroll origin.

This confirms coexistence of the relocated Sprite Mode 2 tables and the four-section G3 ring for the tested offsets. It does not yet prove tear-free updates while changing R#23 every frame, nor the behavior of multiple actors or the eight-sprites-per-scanline limit.

## Reproducibility

- Sprite-only probe: \`sh tools/run-screen4-g3-sprite-mode2-probe.sh\`
- R#23 sweep: \`sh tools/run-screen4-g3-sprite-r23-sweep.sh\`
- Test result bytes are read from CPU RAM at C000h.
- Screenshot capture uses the checked-in C-BIOS MSX2 profile and openMSX Tcl capture script.
- Local validation also passed \`sh devlab/doctor.sh\`, \`sh devlab/validate-local.sh\` (37 Python tests plus syntax/JSON/scenario checks), and \`sh tools/validate-toolchain.sh\` (target ROM2 builds and V9938 backend checks).

## Scope and remaining work

This is emulator validation only. The 256-line/four-section G3 ring remains an experimental V9938 layout and has not been validated on the Panasonic A1-WSX. No all-model MSX2 campaign is proposed.

Next engineering step: implement the 32×110 world-row streamer and a minimal actor update path. When calculating actor screen coordinates, use the measured ring relationship \`screen_y=(world_y-R#23) mod 256\`; clip against the 192-line viewport. Then test a controlled per-frame R#23 update with one sprite before adding gameplay behavior.
