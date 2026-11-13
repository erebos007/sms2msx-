# Penguin Land port

This directory contains only the game-specific implementation and research for the Sega Master System version of Penguin Land.

## Scope

- Penguin Land ROM analysis, disassembly notes and data-flow findings.
- Game-specific data extraction and conversion.
- Penguin Land game adapter and runtime integration.
- Level-specific rendering schedules, tilemaps, atlases and generated command streams.
- Game-specific regression tests, emulator captures and checkpoints.

## Shared SMS2MSX facilities

Do not duplicate the shared toolchain, emulator, BIOS sets, MSX2/V9938 backend or generic VDP tests here. They belong to the project root:

- src/backend/msx2/ — reusable MSX2/V9938 backend.
- environment/ — shared build environment and pinned tool versions.
- tools/ — generic build and test runners.
- tests/vdp/ and tests/memory/ — generic hardware/backend tests.
- docs/research/ — findings applicable to the shared backend or MSX hardware.

## Current game-specific research

- [Band0 HMMM validation v2](research/BAND0_HMMM_VALIDATION_v2.md)
- [55-band command audit](research/LEVEL01_55_BAND_COMMAND_AUDIT.md)
- [Runtime HMMM band generation](research/LEVEL01_RUNTIME_HMMM_BAND_GENERATION.md)

The detailed Penguin Land research journal, source ROM checkpoints and large raw captures are retained in the user Library under SMS2MSX/PenguinLand/. Consult NEXT_SESSION.md for the exact current journal/checkpoint version and continuity instructions.

## Porting constraints

The primary target remains MSX2 with 128 KiB VRAM. Compatibility with 64 KiB VRAM is secondary and must not force architectural compromises or reduce rendering performance/fidelity. Preserve original Z80 routines as a comparison baseline where useful, but optimize or specialize when measurements justify it.
