# Penguin Land port

This directory contains the Penguin Land-specific implementation and research for the Sega Master System port. Penguin Land is also the engineering pilot from which SMS2MSX's reusable architecture is being derived and validated.

## Scope

- Penguin Land ROM analysis, disassembly notes and data-flow findings.
- Game-specific data extraction and conversion.
- Penguin Land game adapter and runtime integration.
- Level-specific rendering schedules, tilemaps, atlases and generated command streams.
- Game-specific regression tests, emulator captures and checkpoints.

## Relationship to SMS2MSX development

Use concrete requirements and measurements from this port to identify reusable framework capabilities. When a component is proven to be game-independent, promote it into the shared SMS2MSX core/backend and add generic tests there. Keep game-specific policies, data and exceptions in this module. Avoid speculative generalization and do not degrade the pilot port's performance or fidelity merely to force an abstraction.

## Shared SMS2MSX facilities

Do not duplicate the shared toolchain, emulator, BIOS sets, MSX2/V9938 backend or generic VDP tests here. They belong to the project root:

- src/backend/msx2/ — reusable MSX2/V9938 backend.
- environment/ — shared build environment and pinned tool versions.
- tools/ — generic build and test runners.
- tests/vdp/ and tests/memory/ — generic hardware/backend tests.
- docs/research/ — findings applicable to the shared backend or MSX hardware.

## Assets and ROM provenance

- [Original ROM asset inventory and extraction gaps](ASSET_INVENTORY.md)
- [Level 1 HMMM atlas layout and byte-exact compact-pack mapping](assets/level01_hmmm_atlas_layout_manifest.json)
- [Level 1 initial VDP extraction hashes](assets/initial_vdp_extraction_manifest.json)
- [Level 1 V9938 runtime layouts and scheduler contract](runtime/README.md)
- [Gearsystem scenario registry and observations](scenarios/README.md)

## Current game-specific research

- [Band0 HMMM validation v2](research/BAND0_HMMM_VALIDATION_v2.md)
- [55-band command audit](research/LEVEL01_55_BAND_COMMAND_AUDIT.md)
- [Runtime HMMM band generation](research/LEVEL01_RUNTIME_HMMM_BAND_GENERATION.md)
- [Level 1 55-band HMMM runtime probe](research/LEVEL01_55_BAND_RUNTIME_PROBE.md)
- [CPU-stream scrolling validation and runtime extraction](research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md)

The detailed Penguin Land research journal, source ROM checkpoints and large raw captures are retained in the user Library under SMS2MSX/PenguinLand/. Consult NEXT_SESSION.md for the exact current journal/checkpoint version and continuity instructions.

## Porting constraints

The primary target remains MSX2 with 128 KiB VRAM. Compatibility with 64 KiB VRAM is secondary and must not force architectural compromises or reduce rendering performance/fidelity. Preserve original Z80 routines as a comparison baseline where useful, but optimize or specialize when measurements justify it.


## Current V9938 runtime evidence — 2026-11-14

The actual Level 1 90-pattern bank and compact tilemap pass the corrected
55-band HMMM scheduler probe on C-BIOS_MSX2_64K / openMSX 22.0:
3,520 commands, 112,640 destination bytes compared, zero mismatches.
The scheduler is in runtime/level01_stream.c; its contract and measured
four-command-per-frame baseline are documented in runtime/README.md.

The earlier 55-band probe report had a tilemap byte-stride error in its
verification path and is superseded by the corrected report. Eight HMMM
commands per pump call caused 184 VBlank overruns in 440 calls. Four commands
per VBlank-synchronized pump call produced zero HMMM-batch overruns.

The compact source archive is preserved in the private repository as a
base64 fixture under assets/. Standalone HMMM-band and CPU-stream scanline
rendering components exist, but neither is connected to a complete playable
game loop. Physical MSX2 hardware validation remains outstanding.


## Shared SMS-to-MSX engine

The original SMS code running on the shared engine (title and rounds, MSX2 and MSX2+) lives in [moteur/](moteur/LISEZMOI.md). It does not depend on the other experiments in this directory.

## Porting guide review

See [Penguin Land SMS-to-MSX2 porting guide review](../../docs/research/PENGUIN_LAND_PORTING_GUIDE_REVIEW_2026-11-15.md) for the technical audit and recommendations.
