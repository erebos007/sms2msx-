# GNG-05 — Renderer hardware 16x16, six sorts : qualification partielle

Base immuable: `development/gng04-scroll-fire` commit `018425b79945f5d19e8cd1d546cc1bd4649cd162`.
Target: Ghouls'n Ghosts SMS v1.2 -> MSX2 SCREEN 5, ASCII8, full Z80 ASM.
These changes do **not** assert gameplay equivalence or a reconstructed original ROM.

## Decision tree (executed 2026-12-16)

1. Search for GNG04-REPRISE-COMPLETE.zip and original SMS v1.2 locally and in ChatGPT Library:
   **BLOCKED** (both are **listed** under /SMS2MSX in Library, but authorized raw-byte
   materialization and ZIP read failed; none was available in the active runtime).
   This distinguishes discoverability from actual binary access. Existing DevEnv-v1.1.zip was
   unpacked, verified and its built-in z80asm/openMSX/Gearsystem smoke tests passed.
   Skip the full-game checksum comparison; do not invent a reference build.
2. Independent hardware branch: modify sprite SAT dispatch to accept poses
   75..80 (rather than only 75), including cached-pose colour refresh.
   Original renderer sizes: 507 / 512 bytes after extension; bank32 ink dispatcher: 89 / 256 bytes.
3. Preserve GNG04 fire pulse for pose75; preserve fixed colours for 78; for 76/77/79/80
   use original SMS per-scanline pixel indices -> live CRAM C2D0..C2DF -> 64B
   ink table in fixed bank32 at $8780..$87BF. Store palette-map copy from build.py bank17
   into bank32. Preserve all poses in player directory, including previously excluded magic poses.
4. **PASS synthetic openMSX MSX2 C-BIOS ASCII8** with two separately assembled synthetic
   cartridges, exercising all six dispatch paths, V9938 SCT and sprite patterns, and
   repeated cached call after live CRAM update; byte-for-byte VRAM checks passed.
   No original ROM needed for these constrained tests. See test_spell_renderer.py.
5. Next discrimination when v1.2 SMS ROM exists: build full ROM with
   `python3 games/GhoulsNGhosts/msx2/build.py GNG-v1.2.sms`; investigate
   `player_record` descriptor count/placement if a limit assertion fails;
   compare with GNG04 reference SHA; run `spells.py`, sprite SAT, frame-rate,
   six poses including four animated CRAM updates. Then qualify and correct
   Arthur skin/elder palettes against real SMS artwork, not guessed constants.

## Tests and limitations

Local command: `source /path/to/DevEnv-v1.1/activate.sh && python3 games/GhoulsNGhosts/msx2/tests/test_spell_renderer.py`.
Synthetic test cartridges SHA256:
- ink dispatch: `d21192f52f1018dd1c75c5f682cc6144cf6a6549451ef41ee62a7c423ff30feb`
- full SAT dispatcher: `37c0d0b2b7a63620b5ab3439ddb6ee92e9ef82a3d4d47fcf4191012725e5ab4d`

Tested: assembled 507B sprite hardware, 89B colour dispatcher; SAT enabled for all six poses,
colour animation after cache reuse, unchanged fire pulse, unchanged static pose78,
VRAM mask readback. **Not tested**: build with actual GNG source ROM, all pose records
under real game limits, player silhouettes/collisions, palette visual fidelity, music,
hardware MSX2, complete gameplay. Level of confidence: high for synthetic code paths,
not qualified for release.

## Reusable framework interface

`src/backend/msx2/sprite_ink_live.inc` is an ASM include that converts one SMS
pixel index per sprite scanline to a V9938 sprite-mode-2 colour byte. Configure
the four assembly-time constants `SMS2MSX_LIVE_CRAM_HI/LO` and
`SMS2MSX_LIVE_INK_HI/LO`, point HL at source byte rows, B to number of rows,
set the VDP SCT write address first, and call
`sms2msx_sprite_ink_live_rows`. This is a hardware conversion primitive,
not a GNG-specific pose scheduler. In GNG the 64-byte lookup resides at
$8780; that address is **not** a framework-wide allocation. The caller must
serialize VDP control/data accesses and maintain sprite-mode-2 scanline limits.
