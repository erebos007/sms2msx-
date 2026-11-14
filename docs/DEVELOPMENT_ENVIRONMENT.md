# SMS2MSX — Development environment

## Pinned environment

The project uses a deliberately pinned Linux x86-64 environment:

| Component | Version | Installation |
|---|---:|---|
| z88dk | 2.5 | Build from the exact archived source tarball |
| Boost headers | 1.79.0 | Pinned source archive; supplied ahead of system headers for SDCC |
| openMSX | 21.0 | Official Linux x86-64 binary archive |
| Xvfb | Distribution package | Headless emulator runs |
| Bison / Flex | 3.8.2 / 2.6.4 in the previous build | Distribution packages |
| Modern::Perl | Distribution Perl module | Distribution package |

The authoritative versions and hashes are in `environment/manifest.json`.

## Directory layout

The installation is local to the checkout and is excluded from Git:

```text
.tools/
  boost-1.79.0/\n  z88dk-2.5/
  openmsx-21.0/
  openmsx-user/
    systemroms/
environment/
  cache/
    z88dk-src-2.5.tgz
    openmsx-21.0-linux-x86_64-bin.zip
    MSX_System_Roms_and_Bios.zip
```

Override paths with `Z88DK_HOME`, `OPENMSX_HOME`, `OPENMSX_SYSTEM_DATA`, `OPENMSX_USER_DATA`, or `SMS2MSX_TOOLS_ROOT`.

## Rebuilding the environment

On Debian 13 / Ubuntu x86-64:

1. Install system dependencies:
   `sudo sh environment/install-dependencies.sh`
2. Install z88dk (the installer downloads and verifies Boost 1.79.0 headers and the pinned z88dk archive when they are not cached):
   `sh environment/install-z88dk.sh`
4. Install openMSX 21.0 (project Release mirror first, official upstream URL as fallback):
   `sh environment/install-openmsx.sh`
5. Place the user-provided `MSX_System_Roms_and_Bios.zip` in `environment/cache/`, or set `MSX_ROM_ARCHIVE`, then run:
   `sh environment/install-system-roms.sh`
6. Verify and execute smoke tests:
   `sh environment/verify-environment.sh`

The convenience entry point is `sudo sh environment/setup.sh`. It installs OS packages and then runs all installation and verification steps. The setup is idempotent when the pinned archives are present.

### Pinned release assets

The project-owned binary assets are retained in the GitHub Release:
[SMS2MSX Development Environment 2026.11.13](https://github.com/erebos007/sms2msx-/releases/tag/environment-2026.11.13).

- Boost 1.79.0 source archive: downloaded automatically by `install-z88dk.sh`; SHA-256 is checked before extraction. Its headers take precedence over system Boost headers while building SDCC.\n- z88dk 2.5 source archive: downloaded automatically by `install-z88dk.sh`; SHA-256 is checked before extraction/build.
- openMSX 21.0 Linux x86-64 archive: downloaded from the project Release first, with the official upstream release as fallback; SHA-256 is checked.
- Bison 3.8.2, Flex 2.6.4, Modern::Perl and m4 Debian packages are retained as Release assets. The standard dependency installer currently uses Debian/Ubuntu APT to resolve and install the full system dependency set; the Release packages provide durable pinned copies for recovery/offline preparation.
- Asset URLs and checksums are recorded in `environment/manifest.json`.

MSX system ROMs remain user-provided and are not committed to Git or the Release. Place `MSX_System_Roms_and_Bios.zip` in `environment/cache/`, or set `MSX_ROM_ARCHIVE`. The installer verifies the pinned archive hash and extracted ROM hashes.

## Automated toolchain validation

GitHub Actions rebuilds the pinned development toolchain on an Ubuntu 22.04 x86-64 runner and compiles the Z80/MSX2/V9938 smoke-test ROMs:

- Workflow: `.github/workflows/toolchain-ci.yml`
- Trigger: push to `main` affecting environment, tools, source, tests, game code or the workflow itself; also supports manual dispatch.
- The workflow downloads z88dk and openMSX from the project Release and enforces their pinned SHA-256 values.
- Build logs and generated smoke-test ROMs are uploaded as a 30-day workflow artifact.
- Emulator boot is deliberately excluded from this job because the MSX BIOS ROMs are user-provided and are not published with the repository. A separate ROM-equipped emulator test can be added without putting BIOS files in GitHub.

To run it manually, open the repository's **Actions** tab, select **SMS2MSX Toolchain CI**, then choose **Run workflow** on `main`.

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

The official openMSX 21.0 binary has been extracted and checked on Debian 13 x86-64. Its `ldd` output has no missing shared libraries. Both `Philips_NMS_8250` and `Sony_HB-F1` profiles have started headlessly under Xvfb with the matching user ROMs.

ALSA warnings in a headless container are expected when no audio device is exposed; they do not prevent emulator startup.

## Scope and safety

- The environment is local to the checkout; generated binaries, caches, BIOS files and user state are not committed.
- Do not replace the host glibc to accommodate a newer openMSX snapshot.
- Do not silently upgrade z88dk or openMSX: toolchain changes require explicit regression runs.
- BIOS ROMs remain user-supplied and outside the repository.


## Library inventory correction — 2026-11-13

The z88dk 2.5 archive is in the user Library at `/SMS2MSX/z88dk-src-2.5.tgz` (58,950,343 bytes); the three packages listed in the manifest are also present under `/SMS2MSX/`. The recovery-gap paragraph above is obsolete with respect to Library availability. The current Files interface did not authorize raw-byte materialization, so checksum verification, archive inspection and dependency closure are still pending. See [next-session handoff](../NEXT_SESSION.md).
