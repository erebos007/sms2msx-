# Penguin Land Level 1 — interactive MSX2 preview (2026-11-21)

This is **not** the completed Penguin Land game. It demonstrates actual Level 1 G3 graphics, a movable 16×16 stand-in penguin, jumping, provisional tile collisions and vertically scrolling PNT in the shared SMS2MSX runtime.

Controls: keyboard **Left / Right**, **Space** to jump; joystick port 1 directions/button 1. No HUD.

Machine: MSX2 with V9938, 128 KiB VRAM; tested in openMSX 22.0 generic C-BIOS MSX2 reference machine. MegaROM mapping `ASCII8` or `ASCII16` must match the ROM file.

The tile solidity table, actor animation and physics parameters are provisional, not reconstructed values from the SMS code. Egg, Cameel, tile interactions, sound and level completion are not implemented. Display palette and silhouette are temporary. See `docs/reports/PENGUINLAND_LEVEL01_INTERACTIVE_PREVIEW_2026-11-21.md`.

To reproduce from repository root, source the existing DevLab env or provide `SMS2MSX_TOOLS_ROOT`, `Z88DK_HOME` and `OPENMSX_HOME`; invoke:

```sh
SMS2MSX_PLAYABLE_MAPPERS='ASCII8 ASCII16' sh tools/mapper/build_level01_playable.sh
```

After boot, use the supplied `capture_penguin_playable.tcl` and `capture_penguin_jump.tcl` scripts under openMSX and verify traces with `python3 tools/mapper/verify_level01_playable.py <capture_dir>`.
