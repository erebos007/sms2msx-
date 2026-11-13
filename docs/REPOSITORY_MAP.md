# Repository map and continuity protocol

## Project model

SMS2MSX is a reusable Master System-to-MSX2 conversion framework. The repository root is the common entry point and owns all cross-game infrastructure. Each game port is isolated below games/<GameName>/. Penguin Land is the engineering pilot: real porting requirements and measurements from it drive the incremental design and validation of reusable framework components. This is a bottom-up process, not a speculative generic engine designed in advance.

```text
.
├── README.md / README.fr.md
├── NEXT_SESSION.md
├── docs/
│   ├── SESSION_STATE.md
│   ├── PROJECT_STATUS.md
│   ├── DEVELOPMENT_ENVIRONMENT.md
│   └── research/                 # shared MSX2/V9938/backend findings
├── environment/                  # shared pinned toolchain setup
├── tools/                        # shared scripts and runners
├── src/
│   └── backend/msx2/             # reusable MSX2/V9938 backend
├── tests/
│   ├── cpu/                      # generic Z80/compiler smoke tests
│   ├── memory/                   # generic MSX memory/mapper tests
│   └── vdp/                      # generic VDP/V9938 tests
├── games/
│   ├── README.md
│   └── PenguinLand/
│       ├── README.md
│       └── research/             # game/level-specific research
├── assets/                       # shared framework assets only
└── build/                        # generated; ignored
```

## Scope boundary

| Shared at repository root | Per-game under games/<GameName>/ |
|---|---|
| z88dk and build configuration | Original game ROM analysis/disassembly |
| openMSX binary, machine profiles and user ROMs | Game adapter and game-specific Z80/C code |
| OS build dependencies | Extracted game data, maps, tiles and palettes |
| MSX2/V9938 backend | Game-specific conversion pipeline/configuration |
| Generic CPU, memory and VDP tests | Level-specific rendering/transfer tests |
| Cross-game architecture research | Per-game research journals and checkpoints |

The root is not a Penguin Land workspace, but Penguin Land is more than a passive consumer: it is the pilot used to build the framework. Promote a routine or subsystem into shared code when its behavior is understood and its reusability is demonstrated. Keep game-specific behavior/data in the game module. Do not move shared openMSX/z88dk/BIOS/dependency assets into its game directory. Preserve performance and fidelity; do not impose abstractions without measured or concrete benefit.

## Library organization

Canonical Library root: /SMS2MSX/.

- Runtime/openMSX/openMSX_21.0/ — shared openMSX distribution and profile data.
- Reference_ROMs/ — shared MSX BIOS/ROM sets used by emulator profiles.
- Toolchain/z88dk/ — intended home for shared z88dk source/build assets.
- Dependencies/ — shared OS build dependency packages.
- Hardware_Tests/ — generic VDP/VRAM and hardware characterization captures.
- PenguinLand/ — only Penguin Land-specific source, analysis, captures and checkpoints.

Some top-level source archives and Debian packages remain directly under /SMS2MSX/ because the current Library interface rejects their individual move operations. This is an organizational limitation, not a reason to classify them as game-specific. Preserve their current paths until a supported move is available.

## Source-of-truth hierarchy

1. Git main: executable source, build scripts, canonical technical docs and reproducible test assets.
2. Project Library: original source archives, BIOS/ROM sets, large raw captures, checkpoints and research journals.
3. NEXT_SESSION.md: exact handoff, current blockers and ordered next actions.
4. Chat history: context only; never the sole storage location for an implementation decision or test result.

## Session startup

1. Read NEXT_SESSION.md.
2. Read docs/SESSION_STATE.md and docs/PROJECT_STATUS.md.
3. Inspect latest commit and working tree before edits.
4. Confirm exact Library archive paths/versions in the handoff.
5. Check environment with sh environment/verify-environment.sh; do not assume a previous container's .tools/ survives.
6. Continue the listed next action; do not redo completed tests unless regression or environment changes justify it.

## Session closeout

1. Run relevant tests and capture raw outputs.
2. Commit source and documentation changes to main.
3. Update session state, project status and research journal.
4. Update NEXT_SESSION.md with completed work, exact commit SHA, tests, artifacts, unresolved questions and ordered next actions.
5. Ensure README links and bilingual README consistency remain intact.
6. Report clearly what was changed, what was actually tested, and what remains unverified.
