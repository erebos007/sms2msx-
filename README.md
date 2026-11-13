# SMS2MSX

[Lire cette page en français](README.fr.md)

Port of **Penguin Land (Sega Master System)** to **MSX2**, with a reusable architecture intended to support other SMS games.

## Goals

- Primary target: MSX2 systems with a V9938 and 128 KiB of VRAM, including the Sony HB-F1.
- Preserve the original Z80 code where doing so reduces risk and effort; this is a design preference, not an absolute constraint.
- Separate game-specific adaptation, the SMS2MSX core, and the MSX2/V9938 backend.
- Keep an unmodified reference implementation for comparison and regression testing.
- Measure rendering and transfer costs before committing to the graphics architecture.

## Intended architecture

1. **Game adapter** — Penguin Land data and game-specific behavior.
2. **SMS2MSX core** — memory and banking, abstract VDP, tiles, sprites, palette, PSG, input, interrupts, and timing.
3. **MSX2 backend** — V9938 registers, ports, and command engine.

## Current baseline

The repository contains a working development scaffold and an initial V9938 backend. The z88dk 2.5 build, ROM2 cartridge startup in openMSX 21.0, SCREEN 5 coordinate/HMMM probe, independent C-backend access to R#14 banks 0 and 2, and the full 64-command band0 byte comparison have passed in the Sony_HB-F1 emulator profile. These are emulator results, not physical hardware validation.

See [Project status](docs/PROJECT_STATUS.md), [Session state](docs/SESSION_STATE.md), [Development environment](docs/DEVELOPMENT_ENVIRONMENT.md), and [Next-session handoff](NEXT_SESSION.md). Repository layout and continuity rules: [Repository map](docs/REPOSITORY_MAP.md).

## Working conventions

- All project code, technical documentation, comments, filenames, and commit messages use English.
- The two README files are maintained in parallel: [English](README.md) · [Français](README.fr.md).
- All integration commits are made directly on `main`. No working branches or pull requests are created unless explicitly requested.
- Emulator and hardware results must distinguish observations, hypotheses, and interpretations.
- A test is not reported as passing without a measured, reproducible result.
- Research journals and environment manifests are version-controlled.
