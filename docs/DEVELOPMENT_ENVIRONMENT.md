# SMS2MSX — Development environment

## Session DevLab

Use the tracked [SMS2MSX DevLab](../devlab/README.md) to reconstruct a fresh disposable sandbox. Run `sh devlab/validate-local.sh` before Actions and `sh devlab/doctor.sh` to verify pinned executables. Reserve Actions for hosted emulator execution and authorized ROM staging.


## Pinned environment

The project uses a deliberately pinned Linux x86-64 environment:

| Component | Version | Installation |
|---|---:|---|
| z88dk | 2.5 | Build from the exact archived source tarball |
| openMSX | 22.0 | Official Linux x86-64 prebuilt binary archive |
| Xvfb | Distribution package | Headless emulator runs |
| Bison / Flex | 3.8.2 / 2.6.4 in the previous build | Distribution packages |
| Modern::Perl | Distribution Perl module | Distribution package |

The authoritative versions and hashes are in `environment/manifest.json`.

The SMS2MSX build uses z88dk's native `sccz80` compiler. The optional patched SDCC compiler (`z88dk-zsdcc`) is not built by the standard installer.

## Directory layout

The installation is local to the checkout and is excluded from Git:

```text
.tools/
  z88dk-2.5/
  openmsx-22.0/
  openmsx-user/
    systemroms/
environment/
  cache/
    z88dk-src-2.5.tgz
    openmsx-22.0-linux-x86_64-bin.zip
    MSX_System_Roms_and_Bios.zip
```

Override paths with `Z88DK_HOME`, `OPENMSX_HOME`, `OPENMSX_SYSTEM_DATA`, `OPENMSX_USER_DATA`, or `SMS2MSX_TOOLS_ROOT`.

## Rebuilding the environment

On Ubuntu 24.04 x86-64 (the CI runner) or a compatible Debian/Ubuntu system:

1. Install system dependencies:
   `sudo sh environment/install-dependencies.sh`
2. Install z88dk (the installer downloads and verifies the pinned z88dk archive when it is not cached):
   `sh environment/install-z88dk.sh`
4. Install openMSX 22.0 (official upstream prebuilt binary; SHA-256 verified):
   `sh environment/install-openmsx.sh`
5. Place the user-provided `MSX_System_Roms_and_Bios.zip` in `environment/cache/`, or set `MSX_ROM_ARCHIVE`, then run:
   `sh environment/install-system-roms.sh`
6. Verify and execute smoke tests:
   `sh environment/verify-environment.sh`

The convenience entry point is `sudo sh environment/setup.sh`. It installs OS packages and then runs all installation and verification steps. The setup is idempotent when the pinned archives are present.

### SDCC is intentionally excluded

z88dk 2.5's root Makefile tests `BUILD_SDCC` with GNU make `ifdef`. Setting `BUILD_SDCC=0` still enables the SDCC build because the variable is defined; the build then attempts an SVN checkout of SDCC revision 16639. The installer therefore explicitly unsets both `BUILD_SDCC` and `BUILD_SDCC_HTTP`. This follows z88dk's installation instructions, which say to omit `BUILD_SDCC=1` when zsdcc is not required. Do not add Subversion or Boost solely to support this optional compiler. If SMS2MSX later adopts zsdcc, add a separate, explicit and pinned SDCC build path.

### Pinned release assets

The project-owned binary assets are retained in the GitHub Release:
[SMS2MSX Development Environment 2026.11.13](https://github.com/erebos007/sms2msx-/releases/tag/environment-2026.11.13).

- z88dk 2.5 source archive: downloaded automatically by `install-z88dk.sh`; SHA-256 is checked before extraction/build.
- openMSX 22.0 Linux x86-64 archive: downloaded from the official upstream release; SHA-256 is checked.
- Bison 3.8.2, Flex 2.6.4, Modern::Perl and m4 Debian packages are retained as Release assets. The standard dependency installer currently uses Debian/Ubuntu APT to resolve and install the full system dependency set; the Release packages provide durable pinned copies for recovery/offline preparation.
- Asset URLs and checksums are recorded in `environment/manifest.json`.

MSX system ROMs remain user-provided and are not committed to Git or the Release. Place `MSX_System_Roms_and_Bios.zip` in `environment/cache/`, or set `MSX_ROM_ARCHIVE`. The installer verifies the pinned archive hash and extracted ROM hashes.

## Automated toolchain validation

GitHub Actions rebuilds the pinned development toolchain on an Ubuntu 24.04 x86-64 runner and compiles the Z80/MSX2/V9938 smoke-test ROMs:

- Workflow: `.github/workflows/toolchain-ci.yml`
- Trigger: push to `main` affecting environment, tools, source, tests, game code or the workflow itself; also supports manual dispatch.
- The workflow downloads z88dk and openMSX from the project Release and enforces their pinned SHA-256 values.
- Build logs and generated smoke-test ROMs are uploaded as a 30-day workflow artifact.
- Emulator boot is deliberately excluded from this job because the MSX BIOS ROMs are user-provided and are not published with the repository. A separate ROM-equipped emulator test can be added without putting BIOS files in GitHub.

To run it manually, open the repository's **Actions** tab, select **SMS2MSX Toolchain CI**, then choose **Run workflow** on `main`.


## Gearsystem — reference SMS emulator

Gearsystem 3.9.25 is part of the shared development environment, not a Penguin Land-only dependency. It is installed from the official Ubuntu 24.04 x86-64 release archive with SHA-256 verification by:

```sh
sh environment/install-gearsystem.sh
.tools/gearsystem-3.9.25/gearsystem --version
```

GitHub Actions caches this runtime independently from z88dk and openMSX in the Toolchain CI, ROM Build and openMSX Diagnostics jobs. The installer does not build SDL3 or Gearsystem from source.

Gearsystem's embedded MCP server is the automation/debugging interface. It supports headless execution, ordered controller macros with explicit frame counts, synchronous frame stepping, memory/register/sprite/VDP inspection, trace capture and screenshots. See [Gearsystem integration](GEARSYSTEM_INTEGRATION.md) for the shared workflow and evidence requirements.

The CI install/version check validates runtime availability only. A gameplay regression additionally requires an authorized original SMS ROM input and a deterministic game-specific scenario. Do not claim that a ROM was executed merely because Gearsystem was installed.

## Environment activation

From the repository root:

```sh
. tools/env.sh
```

The environment variables and paths are derived from the checkout. No global PATH or system library modifications are performed.

## Reproducible validation

```sh
sh tools/validate-toolchain.sh
sh tools/run-screen5-probe.sh
sh tools/run-bank-isolation-probe.sh
sh tools/run-mapper-probe.sh
```

The toolchain validator checks the Z80 assembler byte-for-byte, compiles MSX2 ROM2 images (including the mapper diagnostic), checks 16 KiB ROM sizes, and starts the Sony HB-F1 profile when its BIOS files are installed.

The Philips mapper probe additionally requires the NMS 8250 ROM set. Its raw capture and JSON report are written under `build/`.

## openMSX runtime notes

The official openMSX 22.0 binary is pinned by SHA-256. CI records its runtime library resolution and executes `openmsx --version` on Ubuntu 24.04. Machine-profile boot validation remains a separate step requiring the user-provided BIOS ROMs.

ALSA warnings in a headless container are expected when no audio device is exposed; they do not prevent emulator startup.

## Scope and safety

- The environment is local to the checkout; generated binaries, caches, BIOS files and user state are not committed.
- Do not replace the host glibc to accommodate a newer openMSX snapshot.
- Do not silently upgrade z88dk or openMSX: toolchain changes require explicit regression runs.
- BIOS ROMs remain user-supplied and outside the repository.


## Library inventory correction — 2026-11-13

The z88dk 2.5 archive is in the user Library at `/SMS2MSX/z88dk-src-2.5.tgz` (58,950,343 bytes); the three packages listed in the manifest are also present under `/SMS2MSX/`. The recovery-gap paragraph above is obsolete with respect to Library availability. The current Files interface did not authorize raw-byte materialization, so checksum verification, archive inspection and dependency closure are still pending. See [next-session handoff](../NEXT_SESSION.md).
