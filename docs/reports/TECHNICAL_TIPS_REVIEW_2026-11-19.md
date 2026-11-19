# SMS2MSX — Review of user technical tips

Date: 2026-11-19
Source: user-provided SMS2MSX_Technical_Tips.md (653 lines)
Scope: architecture, SCREEN 4 scrolling, Penguin Land, V9938, palettes and sprites.

## Decisions and reusable design principles

- Keep SMS/game logic in a stable logical coordinate space, independent of the MSX2 display backend.
- Keep SCREEN 4 and SCREEN 5 as selectable per-game backends. Penguin Land's current target is SCREEN 4; this is not a global framework default.
- Separate shared VDP I/O, interrupt dispatch, palette conversion and common sprite abstractions from mode-specific rendering and VRAM layout.
- Keep backend-specific capabilities explicit. A generic API must not pretend that a SCREEN 4 tile-row update and a SCREEN 5 bitmap rectangle are the same operation.
- Use C for game state/logic and Z80 assembly for measured timing-critical paths, after defining and testing exact z88dk calling conventions and register preservation.
- Investigate R#23 vertical scrolling as a candidate for Penguin Land. Use a fixed-point world/camera model and update tile data only at tile-boundary crossings if measurements confirm the expected behavior and VRAM layout.
- Treat line-interrupt HUD splitting (R#19) as an experimental feature, not a dependency of the first renderer.
- Build sprite conversion around the V9938 Sprite Mode 2 constraints, including per-line color, CC/IC/EC behavior and the eight-sprites-per-scanline limit.

## Verified reference facts

The V9938 Programmer's Guide describes R#23 as a vertical offset selecting the first displayed line in a cyclic 256-line virtual screen. This supports testing ring-buffer-style vertical scrolling, but does not by itself validate every proposed SCREEN 4 update formula.

In G3 / MSX SCREEN 4:
- Pattern size is 8x8.
- There are 768 pattern types, 256 per one-third of the screen.
- The standard display is 32x24 patterns (256x192).
- Pattern generator and pattern color data are arranged in three 8 KiB sections; the pattern name table is 32x24 in the standard layout.
- SCREEN 4 uses Sprite Mode 2.

Sprite Mode 2:
- The sprite color table has 512 bytes, 16 entries per sprite.
- The color table base is the SAT base minus 0x200.
- The per-line fields include EC, CC, IC and the 4-bit color code.
- CC affects priority/color mixing and disables collision handling for the affected line; IC controls line collision detection; EC shifts the sprite 32 dots left.
- The V9938 supports 32 active sprites, with at most eight on one horizontal line.

Sources:
- Yamaha/ASCII V9938 Technical Data Book, Programmer's Guide, transcription: https://sysadminmosaic.ru/_media/msx/yamaha_v9938/v9938-programmers-guide_20240405.pdf
- V9938 Technical Data Book / User's Manual: https://map.grauw.nl/resources/video/v9938/v9938.pdf

## Items requiring validation before implementation

1. R#23 in SCREEN 4: confirm exact G3 behavior on openMSX and physical hardware, including sprite displacement and wraparound. The generic R#23 description is not a substitute for a mode-specific test.
2. PNT ring-buffer update: derive exact address mapping and visible/hidden rows for the chosen R#23 phase, display height and HUD split. Do not assume a fixed eight-row cushion.
3. R#19 split: prototype fixed HUD + scrolling playfield, measure interrupt timing/jitter and verify VDP register-latch protection.
4. Sprite Y compensation: derive and test the formula against actual VDP scanline behavior, including the D8h end marker. Do not apply the source document's proposed formula without a diagnostic ROM.
5. Sprite multiplexing: convert actual Penguin Land sprites, count per-scanline occupancy after decomposition into monochrome planes, and determine which assets exceed the eight-sprite limit.
6. Palette conversion: validate SMS CRAM decoding, V9938 palette byte order, all 64 source colors, and the merged background/sprite palette. Preserve the source palette index mapping where possible.
7. z88dk assembly snippets: treat all supplied routines as sketches. Verify calling convention, symbol naming, clobbers, nested interrupt state and VDP register/status side effects before reuse.

## Known risks / corrections to the supplied tips

- The HAL example mixes generic concepts with mode-specific operations. Keep shared primitives small and expose backend capabilities rather than forcing all rendering through a tile API.
- The proposed DI / EI wrappers unconditionally enable interrupts on return. This is unsafe if called with interrupts already disabled or from an ISR. Use a documented critical-section policy and preserve the caller's interrupt state where required.
- The palette assembly listing contains redundant intermediate calculations and should not be copied as production code. Prefer a small tested 4-entry expansion LUT (0,2,5,7) and exhaustive 64-color tests.
- The proposed sprite Y workaround around D8h is not yet validated. D8h terminates lower-priority sprite display; any workaround must be tested with multiple active sprites and scrolling.
- The suggested vertical bank flipping by changing R#4/R#3 is an advanced experiment with substantial VRAM and register-coherency implications, not the baseline scrolling strategy.
- SCREEN 5 command-engine examples remain SCREEN 5-specific and must not leak into the SCREEN 4 renderer.

## Proposed implementation order

1. Add a mode-independent logical video/game interface and explicit backend capability/configuration selection.
2. Build a SCREEN 4 diagnostic ROM for R#23 scrolling, PNT wrap, sprite compensation and D8h handling.
3. Build a second diagnostic for R#19 HUD split and timing.
4. Derive the SCREEN 4 VRAM layout and renderer from those results.
5. Convert Penguin Land assets and measure sprite occupancy/palette conflicts.
6. Integrate the game logic only after the renderer contract and timing budget are established.

This review records engineering decisions and test requirements. It does not claim that the untested suggestions or code snippets have been validated.
