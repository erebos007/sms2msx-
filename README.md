# SMS2MSX

[Lire cette page en français](README.fr.md)

**Start a port** · [Developer tutorial (FR)](docs/TUTORIEL_PORTAGE.md) · [AI workflow (FR)](docs/PORTAGE_AGENT.md) · [Runtime contract (FR)](docs/FRAMEWORK_INPUTS.md)

**SMS2MSX** is a reusable conversion framework for porting Sega Master System games to MSX2. Penguin Land is the pilot port used to discover, design, implement and validate the reusable SMS2MSX framework. The framework is extracted incrementally from requirements proven by this real game, rather than designed around speculative abstractions.

## Project architecture

- **Porting a complete SMS game to MSX2/MSX2+ (SCREEN 5):** start with [docs/MOTEUR_SMS_VERS_MSX.md](docs/MOTEUR_SMS_VERS_MSX.md) (French).

- **Shared framework (repository root):** Z80 toolchain, openMSX runtime and machine profiles, MSX reference ROMs, build dependencies, generic tools/tests, reusable SMS2MSX core and MSX2/V9938 backend.
- **Per-game modules (`games/<GameName>/`):** game-specific reverse engineering, adapters, data extraction/conversion, assets, level-specific tests, research and checkpoints.

The root is the general SMS2MSX entry point. Penguin Land is both a game-specific module and the framework's engineering pilot: its concrete porting requirements drive the design of reusable components. Shared infrastructure must not be duplicated inside an individual game module.

## Hardware target

- Primary target: MSX2 systems with Yamaha V9938 and 128 KiB VRAM, including the Sony HB-F1.
- 64 KiB VRAM compatibility is secondary and must not constrain architecture, performance or fidelity.
- Preserve original Z80 routines as a comparison baseline where useful, but optimize or specialize when justified by measurements.

## Shared core architecture

1. **Game adapter** — game-specific data and behavior, isolated per port.
2. **SMS2MSX core** — memory/banking, abstract VDP, tiles, sprites, palette, PSG, input, interrupts and timing.
3. **MSX2 backend** — V9938 registers, ports and command engine.

## Framework development pilot: Penguin Land

The repository contains an initial V9938 backend and a development scaffold. The z88dk 2.5 build, ROM2 cartridge startup in openMSX 21.0, SCREEN 5 coordinate/HMMM probe, independent C-backend access to R#14 banks 0 and 2, and the full 64-command band0 byte comparison have passed in the Sony_HB-F1 emulator profile. These are emulator results, not physical hardware validation.

See [framework architecture and extraction principles](docs/FRAMEWORK_ARCHITECTURE.md), [game ports](games/README.md), [Penguin Land](games/PenguinLand/README.md), [Project status](docs/PROJECT_STATUS.md), [Session state](docs/SESSION_STATE.md), [Development environment](docs/DEVELOPMENT_ENVIRONMENT.md), and [Next-session handoff](NEXT_SESSION.md).

## Working conventions

- Code identifiers and commit messages use English. The porting tutorial and runtime contract are available in French.
- The English and French README files are maintained in parallel.
- See [AGENTS.md](AGENTS.md) for branch policy and authorization to publish or merge.
- Emulator and hardware results must distinguish observations, hypotheses and interpretations.
- A test is not reported as passing without a measured, reproducible result.
- Research journals and environment manifests are version-controlled.
