# Next-session handoff

Last updated: 2026-11-13
Repository: https://github.com/erebos007/sms2msx-
Authoritative branch: main

## Project architecture — authoritative

SMS2MSX is a reusable Master System-to-MSX2 conversion framework. The repository and Library root are the shared entry points. Penguin Land is the engineering pilot: we use its concrete porting needs and measurements to discover, design and validate shared framework capabilities incrementally. It is a game-specific module, but not merely a downstream consumer. Avoid speculative abstractions; promote code to the shared core/backend when its game-independent behavior is demonstrated. Do not compromise performance or fidelity to force generalization.

Shared at project root:
- z88dk toolchain and build dependencies.
- openMSX binary, machine profiles and shared MSX BIOS/ROM sets.
- Reusable SMS2MSX core and MSX2/V9938 backend.
- Generic CPU, memory, VDP tests and cross-game research.
- Generic tools, build scripts and environment manifests.

Per game under games/<GameName>/ in GitHub and /SMS2MSX/<GameName>/ in Library:
- Game ROM analysis/disassembly and research journals.
- Game adapter and game-specific code.
- Extracted graphics/audio/data, maps, atlases and conversion configuration.
- Level-specific rendering/transfer tests, captures and checkpoints.

Do not move or duplicate shared openMSX/z88dk/BIOS/dependency assets into PenguinLand.

## Read first

1. README.md — project model and architecture.
2. docs/REPOSITORY_MAP.md — shared/per-game boundary and directory contract.
3. docs/SESSION_STATE.md — exact technical recovery point.
4. docs/PROJECT_STATUS.md — verified implementation/test status.
5. docs/DEVELOPMENT_ENVIRONMENT.md — pinned toolchain setup.
6. games/PenguinLand/README.md — game-specific scope and research pointers.
7. This file — latest handoff and next actions.

## Library state — corrected organization

Canonical root: /SMS2MSX/

Shared locations:
- /SMS2MSX/Runtime/openMSX/openMSX_21.0/ — official openMSX 21.0 archive and Sony_HB-F1 profile data.
- /SMS2MSX/Reference_ROMs/ — shared MSX system ROM archive and Sony HB-F1 BIOS files.
- /SMS2MSX/Dependencies/ — shared dependency package directory (currently empty).
- /SMS2MSX/Toolchain/z88dk/ — intended z88dk source/build location (currently empty).
- /SMS2MSX/Hardware_Tests/ — generic VDP/VRAM captures and reports.
- /SMS2MSX/Archives/ — general archive holding area.

Game-specific:
- /SMS2MSX/PenguinLand/ — Penguin Land journals, checkpoints, game-specific test assets and ROM analysis.
- Its Runtime/ subfolder contains game-specific runtime/test bundles; the shared openMSX binary and machine BIOS were moved out.

Some shared files remain directly at /SMS2MSX/ because the current Library interface refuses individual file moves:
- z88dk-src-2.5.tgz (58,950,343 bytes).
- bison_3.8.2+dfsg-1+b2_amd64.deb (1,169,636 bytes).
- flex_2.6.4-8.2+b4_amd64.deb (423,136 bytes).
- libmodern-perl-perl_1.20241001-1_all.deb (11,896 bytes).
- msxsyssrc20260412.zip (4,038,257 bytes; contents not yet identified).
- generic VDP/VRAM reports, screenshots, captures and test archives.

These are shared assets despite remaining at the root. Do not move them into PenguinLand. The folder-level moves completed:
- /Projects/SMS2MSX_PenguinLand -> /SMS2MSX/PenguinLand.
- PenguinLand/Reference_ROMs -> /SMS2MSX/Reference_ROMs.
- PenguinLand/Runtime/openMSX_21.0 -> /SMS2MSX/Runtime/openMSX/openMSX_21.0.
- Runtime/Dependencies -> /SMS2MSX/Dependencies.

The empty /SMS2MSX/Runtime/z88dk-source directory is a leftover from the initial mistaken layout; remove it only after checking it remains empty. /SMS2MSX/Toolchain/z88dk/ is currently an empty placeholder. No files were deleted during the moves.

## z88dk and dependency recovery — GitHub Release established

The user uploaded the pinned development assets to the public GitHub Release [environment-2026.11.13](https://github.com/erebos007/sms2msx-/releases/tag/environment-2026.11.13). The Release API was inspected and confirmed all six assets are uploaded. z88dk (58,950,343 bytes) and openMSX (10,061,071 bytes) have the expected SHA-256 digests; four Debian packages (Bison, Flex, libmodern-perl-perl and m4) are also present.

The repository bootstrap was updated on main:
- environment/manifest.json now records Release URLs and SHA-256 values for all six assets.
- environment/install-z88dk.sh downloads the pinned archive automatically when it is not cached, then verifies SHA-256 before extraction/build.
- environment/install-openmsx.sh uses the project Release mirror first, official upstream as fallback, and verifies SHA-256.
- docs/DEVELOPMENT_ENVIRONMENT.md documents the Release-based recovery path.

Important: this confirms the Release metadata and published asset digests, not a fresh download/build in this session. The system dependency installer still uses Debian/Ubuntu APT for the complete dependency closure; the four uploaded .deb files are retained as pinned recovery assets. BIOS/system ROMs remain user-provided and are not in the Release.

## GitHub organization completed in this pass

- Added games/README.md and games/PenguinLand/README.md.
- Rewrote docs/REPOSITORY_MAP.md to specify the shared/per-game boundary.
- Updated README.md and README.fr.md to describe SMS2MSX as a multi-game framework.
- Moved game-specific band0 and Level 1 research from docs/research/ into games/PenguinLand/research/:
  - BAND0_HMMM_VALIDATION_v2.md
  - LEVEL01_55_BAND_COMMAND_AUDIT.md
  - LEVEL01_RUNTIME_HMMM_BAND_GENERATION.md
  - band0_hmmm_validation_v2.json
- Updated SESSION_STATE and PROJECT_STATUS links.
- Updated DEVELOPMENT_ENVIRONMENT and environment/manifest.json with shared Library paths and the corrected z88dk availability state.

## Automated CI added — 2026-11-13

- Added `.github/workflows/toolchain-ci.yml`: Ubuntu 22.04 x86-64 runner installs dependencies, downloads and SHA-256 verifies pinned z88dk 2.5 and openMSX 21.0 assets from the project Release, verifies installation, compiles Z80/MSX2/V9938 smoke-test ROMs, and uploads logs/ROMs as a 30-day artifact.
- Workflow supports push-to-main path filters and manual dispatch from GitHub Actions.
- Added explicit `m4` to `environment/install-dependencies.sh`.
- `tools/validate-toolchain.sh` now runs the openMSX boot stage only when `SMS2MSX_RUN_OPENMSX=1`. CI sets it to 0 because the proprietary/user-provided BIOS archive is intentionally not part of GitHub. Emulator boot remains a separate validation requirement.
- The workflow has been committed but **has not yet been observed running**. Next action: GitHub repository → Actions → SMS2MSX Toolchain CI → Run workflow on `main`; inspect job result and download its artifact. Do not report CI as passing until an actual run succeeds.
- Current limitations: the workflow validates the Linux x86-64 toolchain and compilation, not physical hardware or BIOS-dependent emulator startup.

## Current technical baseline

- Primary target: MSX2 with V9938 and 128 KiB VRAM, Sony HB-F1 reference.
- z88dk 2.5 / openMSX 21.0 are the pinned baseline.
- V9938 SCREEN 5 configuration uses R#8=08h for the Sony HB-F1 128 KiB VRAM organization.
- The SCREEN 5 coordinate/HMMM probe, C-backend R#14 bank 0/2 isolation and full 64-command band0 byte comparison have previously passed in openMSX 21.0 / Sony_HB-F1.
- No physical hardware validation is claimed.
- The 55-band runtime stream is not yet fully validated. A prior experimental ROM capture was invalid due to page-3 RAM slot mapping; do not interpret its FF captures as VDP results.
- Philips NMS 8250 mapper probe is implemented but not yet built/run.

## Ordered next actions

1. **Validate Release-based bootstrap.** Run environment/install-dependencies.sh, then install-z88dk.sh and install-openmsx.sh from a clean checkout/cache. Confirm downloaded SHA-256 values and inspect build logs.
2. Inspect the four retained .deb packages and compare their package versions with the installed APT versions; determine whether an explicit offline dependency path is worthwhile.
3. Restore the pinned toolchain under checkout-local .tools/ and run sh tools/validate-toolchain.sh.
4. Run the generic VDP tests and the Philips mapper probe; preserve raw logs, ROM hashes and captures.
5. Resume Penguin Land-specific work in games/PenguinLand: resolve page-3 RAM mapping, validate the 55-band runtime HMMM stream and measure command scheduling.
6. Continue the ROM control/input trace from research journal v28; do not infer variable semantics without tracing writers and consumers.
7. Update SESSION_STATE, PROJECT_STATUS, relevant research and this handoff at each session closeout.

## Session protocol

- Read this handoff before doing work.
- Inspect current main and the Library inventory; do not assume paths or container state persist.
- Commit directly to main unless the user explicitly requests branches/PRs.
- Code, comments, filenames, technical docs and commit messages are English.
- Record exact commands, measured outcomes, checksums and raw artifact locations.
- Distinguish emulator evidence from physical hardware evidence.
- Never claim an archive was restored, a test passed or a migration completed without checking it.


## Latest environment recovery closeout

- User published the pinned z88dk/openMSX archives and four dependency .deb files in Release environment-2026.11.13. Release metadata and asset SHA-256 digests were checked against the expected values.
- Updated manifest and z88dk/openMSX installers to retrieve assets automatically from the Release with checksum validation; openMSX retains upstream fallback.
- Updated development environment documentation. No fresh download, dependency installation, z88dk compilation or emulator regression test has yet been run after these changes.
- Latest commits from this recovery pass: manifest `0bfb9e1`, z88dk installer `7631ea1`, openMSX installer `987f820`, environment docs `df5e070`.

## Latest organization pass closeout

- Confirmed the intended development model with the user: SMS2MSX root is the general multi-game framework; PenguinLand is a game-specific subdirectory and the engineering pilot from which reusable framework components are derived. Shared toolchain/runtime/dependencies/BIOS/backend/tests remain common. Generalize incrementally from proven PenguinLand requirements, not speculatively.
- Library folder moves completed: shared openMSX archive/profile data now live at /SMS2MSX/Runtime/openMSX/openMSX_21.0/; shared system ROMs at /SMS2MSX/Reference_ROMs/; the prior Dependencies folder at /SMS2MSX/Dependencies/. The former /Projects/SMS2MSX_PenguinLand/ is /SMS2MSX/PenguinLand/.
- GitHub structure added: games/README.md and games/PenguinLand/README.md. Four game-specific research files moved under games/PenguinLand/research/. Shared backend research remains under docs/research/.
- README.md and README.fr.md now describe the multi-game framework. docs/REPOSITORY_MAP.md defines the scope boundary. docs/SESSION_STATE.md and docs/PROJECT_STATUS.md reflect the organization.
- Latest verified GitHub main HEAD at closeout: 74c82d01a18d17405b64421ad8ecfe20c20b2876.
- No source code or build scripts were changed in this pass; no build or emulator test was run.
- Remaining Library limitation: individual source archive and Debian package files cannot currently be moved or materialized through the Files interface. They remain at /SMS2MSX/ root as shared resources, which is semantically correct; the Toolchain/z88dk/ and Dependencies/ folders are organizational placeholders until the files can be moved.


## Latest page-3 RAM mapping work — 2026-11-13

The next concrete task is to resolve the invalid 55-band diagnostic capture, where page 3 was observed mapped to expanded slot 3.0 instead of main RAM slot 3.3. A standalone probe has been committed:
- `tests/memory/page3_slot_probe.c` calls BIOS ENASLT (0024h) with slot ID 8Fh / address C000h to select slot 3.3.
- It relocates SP to BFF0h in page 2 before remapping page 3, avoiding loss of the active stack.
- It records RSLREG and SLTTBL[3] shadow at FCC8h, verifies two complementary patterns in C000h page-3 RAM, and publishes a 21-byte result block.
- Run with `sh tools/run-page3-slot-probe.sh`; capture is in `tests/memory/capture_page3_slot_probe.tcl`.
- The ROM2 compile is now part of `tools/validate-toolchain.sh`.

The diagnostic has **not yet been compiled or run**. Latest CI run #10 (`43520911598`) failed during the z88dk build stage before validation; do not claim the new probe compiled. Do not spend time debugging z88dk itself. First obtain a working pinned toolchain/runner, compile and run this isolated probe on openMSX Sony_HB-F1, inspect the raw 21-byte block and SLTTBL shadow, then apply the validated remap to the 55-band runtime ROM. Resume HMMM timing and ring-buffer validation only after CPU-port capture is reliable.
