# Game ports

Each supported Sega Master System game has an independent subdirectory. Shared infrastructure must remain in the SMS2MSX project root.

## Directory contract

- games/<GameName>/ — game-specific adapter, data, analysis, generated assets, tests and checkpoints.
- src/ — reusable SMS2MSX core and MSX hardware backends.
- environment/ — shared compiler, emulator and dependencies.
- tools/ — generic tooling and runners.
- tests/ — shared backend, memory and platform regression tests.
- docs/research/ — cross-game or hardware/backend research.

A game module may depend on shared facilities but must not vendor or fork them without a documented technical reason.

## Current ports

- [Penguin Land](PenguinLand/README.md) — pilot port used to derive and validate the shared framework.

## SMS research

- [Ghouls ’n Ghosts v1.2](GhoulsNGhosts/README.md) — reproducible Z80 analysis and validation with a locally supplied ROM. No MSX2 build target.
