# SCREEN 4 / G3 — R#19 horizontal-interrupt and fixed-HUD diagnostic

Date: 2026-11-19
Target: V9938, MSX2, 128 KiB VRAM
Emulator: openMSX 22.0, `C-BIOS_MSX2`
Status: **PASS in openMSX; physical MSX2 validation pending.**

## Objective

Establish whether a V9938 line interrupt can split a SCREEN 4 / G3 256-line virtual raster into a fixed 24-line HUD and a vertically scrolling playfield, without replacing the BIOS IM 1 handler or losing VBlank processing.

## BIOS analysis

The installed openMSX C-BIOS MSX2 ROM is 32 KiB and has SHA-256:

`625a740ba093e2987acc6c995825724feaba6200b2ecc845820cd8bd5447515a`

Its IM 1 vector at `0038h` contains `JP 199Ah`. The C-BIOS source was inspected at upstream commit `ce3094bddd38b169ab0bfab998cb192bb627e11e`:

- `src/hooks.asm` declares `H_KEYI = FD9Ah` and `H_TIMI = FD9Fh`.
- `src/main.asm`'s `keyint` saves the interrupted register set, calls `H_KEYI`, reads VDP status register S#0, stores it in `STATFL`, and exits if bit 7 is clear. It calls `H_TIMI` only when S#0 bit 7 is set.
- Therefore H.KEYI is called before interrupt-source qualification, while H.TIMI is reached only for the VDP vertical interrupt in this C-BIOS implementation.

Source object identifiers:
- `src/main.asm` blob `449ef61171dec0afd6a675b6e8a3e3b78608cd9b`
- `src/hooks.asm` blob `b9724487d2f4ff43cb43b8da308e13e9e6251e82`

The ROM vector and upstream source were both inspected, but the installed ROM was not byte-for-byte rebuilt from that source revision. Do not generalize the exact C-BIOS implementation to every vendor BIOS without a separate check.

## Interrupt and VDP semantics

- R#0 bit 4 (IE1) enables horizontal line interrupts.
- R#19 selects the line that sets S#1 bit 0 (FH). Reading S#1 acknowledges/clears FH.
- R#15 selects the status register to read. The H.KEYI hook must restore R#15 to 0 before returning, because C-BIOS immediately reads S#0.
- R#23 selects the first virtual raster line displayed; the virtual raster is 256 lines.
- For a scrolling split, the tested relationship is `R#19 = (R#23 + active_scanline) mod 256`. The manual documents R#19 and R#23 separately; the sum relationship is an implementation observation corroborated by the emulator test and community technical discussion, not an explicit equation in the manual.
- VDP control-port register writes are two-byte sequences. The manual warns that an interrupt between the two writes can corrupt the sequence. The diagnostic disables CPU interrupts during initial VDP setup; ISR register writes execute with maskable interrupts already disabled.

## Tested architecture

The diagnostic keeps the BIOS IM 1 handler and installs small hooks in the C-BIOS hook slots:

1. **H.KEYI** runs for both FH and VBlank interrupts. It selects S#1, reads FH, increments the FH counter when set, writes the current playfield offset to R#23, clears R#0.IE1 to prevent a second line event in the same frame, and restores R#15=0 before returning.
2. **H.TIMI** runs on VBlank. It increments the VBlank counter, advances the playfield offset by one pixel, resets R#23=0 so the HUD starts at the same virtual line, writes R#19=24, and re-enables R#0.IE1 for the next frame.
3. The first H.TIMI arms the line interrupt. This avoids relying on the time at which the ROM finishes booting relative to the first active scanline.

The test overrides the default C-BIOS RET hooks; it does not implement chaining to an existing resident H.KEYI/H.TIMI handler. A production implementation must preserve and chain any pre-existing hook, and must verify the target vendor BIOS's interrupt path.

## Test raster and geometry

- SCREEN 4 / G3, 128 KiB VRAM.
- 1024 pattern-generator entries and 1024 pattern-color entries populate the full 256-line virtual raster.
- PNT is 32×32 at `4000h`.
- The top 24 active lines use R#23=0 and remain fixed.
- At active line 24, FH switches R#23 to a changing playfield offset.
- At VBlank, R#23 returns to 0 and the next line interrupt is armed.
- The playfield offset increments by one pixel per VBlank.

## Results

Final ROM SHA-256:

`775bfb2a2aefaf15e5f19642388317229f4ff33ff4bf2e719f6e83942ee00ac0`

ROM size: 16,384 bytes (ROM2).

Final openMSX capture and counters:

| Metric | Observed |
|---|---:|
| H.KEYI calls | 2,634 |
| FH detections | 1,316 |
| H.TIMI calls (VBlank) | 1,318 |
| H.KEYI = FH + H.TIMI | 2,634 = 1,316 + 1,318 |
| Captured scroll offset | `4Eh` (78 decimal) |
| Screenshot split boundary | y=48 in the 320×240 capture |
| Active display split | 24 lines (top border occupies 24 capture rows) |

The two-count difference between VBlank and FH counters is consistent with startup/in-flight phase at capture; it is not attributed to a proven lost-interrupt mechanism. Importantly, every observed H.KEYI invocation is classified as either FH or VBlank (KEYI = FH + H.TIMI). A prior fixed-offset run independently produced 1,301 FH detections, 1,301 H.TIMI calls and 2,602 H.KEYI calls, with no count discrepancy.

The screenshot command runs before the subsequent RAM/VDP register reads; those later reads may occur after the next VBlank has reset R#23 to zero. Do not treat the final register snapshot as simultaneous with the screenshot.

Artifacts from the final dynamic-scroll run:
- ROM: `build/screen4-r19-irq-probe.rom`
- ROM SHA-256: `775bfb2a2aefaf15e5f19642388317229f4ff33ff4bf2e719f6e83942ee00ac0`
- Screenshot: `build/screen4-r19-irq-split.png`
- Screenshot SHA-256: `63593c1be1eee7de584a259293d15b98dacaf8e2a5b8a266737584ab39ceddba`
- Result block SHA-256: `11fefdb5e624b1eb8cb1126bd107214757569ac76e24588de069d1e8ae6bf035`
- VDP register snapshot SHA-256: `18b5b4dc781cecf4a71e72e805122a4fca8c26c3e315097c99609a8761d1f14f`

## Interpretation

**PASS in openMSX:** H.KEYI is a viable place to distinguish FH from VBlank without replacing the BIOS IM 1 handler. Reading S#1 and restoring R#15=0 allows the BIOS to perform its subsequent S#0 qualification. H.TIMI can re-arm the next line event at VBlank. The synthetic SCREEN 4 raster displays a fixed 24-line top region and a playfield whose R#23 offset advances every frame.

**Not yet proven:**
- Physical V9938 timing margins and jitter on the user's MSX2.
- Compatibility with the exact vendor BIOS and any existing H.KEYI/H.TIMI hooks.
- Hook chaining and interaction with disk/serial/other resident software.
- Worst-case ISR latency when other interrupt hooks are installed.
- Real game HUD/tile streaming workload and VBlank budget.

## Decision

R#19 HUD splitting is technically viable in the tested C-BIOS/openMSX configuration. It is no longer necessary to defer the feature solely because of BIOS dispatch uncertainty. However, the first production renderer should keep a compile-time/runtime fallback to full-screen R#23 scrolling until the physical MSX2 test and hook-chaining test pass.

## Next tests

1. Run the ROM on the user's physical MSX2 and verify the 24-line split, scrolling lower region and stable operation.
2. Add a hook-chaining variant that preserves a pre-existing H.KEYI/H.TIMI slot rather than assuming RET.
3. Stress the split while updating the PNT/tile strip and executing the planned sprite workload; measure VBlank time budget and missed line events.
4. Only then integrate the split into the production SCREEN 4 backend.

## Environment

- z88dk 2.5
- openMSX 22.0
- C-BIOS MSX2 profile
- DevLab `doctor.sh`: PASS when the existing temporary SDL3 library prefix is supplied.
- DevLab `validate-local.sh`: PASS (27 Python files, 48 JSON files, 13 active Gearsystem scenarios, 24 unit tests).
- `tools/validate-toolchain.sh`: PASS; existing non-fatal z88dk warnings in older probes remain unchanged.
- No GitHub Actions were triggered.


## Physical hardware update — 2026-11-19

The user reports that the diagnostic ROM identified above was tested on a **Panasonic A1-WSX** and works correctly. Record this as a successful physical MSX2 test, independent of the openMSX/C-BIOS result.

No further test details were supplied: BIOS revision, installed RAM/VRAM, display/capture method, test duration, exact visual observations and workload conditions are unknown. The result validates basic operation on this particular reported machine; it does not establish compatibility across Panasonic models or other vendor BIOS implementations. In particular, this ROM still replaces the default C-BIOS hook slots and does not exercise preservation/chaining of pre-existing H.KEYI/H.TIMI handlers.

**Updated conclusion:** R#19 HUD splitting has passed the openMSX/C-BIOS test and a user-reported physical Panasonic A1-WSX test. Hook chaining, resident-software coexistence and PNT/tile/sprite workload stress remain outstanding before production integration.