# Offline DevLab corrected bundle — 2026-11-21

The **validated isolated-Bison path fix** is packaged as `SMS2MSX_DevLab_OFFLINE_2026-11-21_PATHFIX.zip`, persisted in the user's Library at `/SMS2MSX/Archives/` (not in this Git repository).

- ZIP size: **74,469,061 bytes**
- SHA-256: `572620e176b3b0a356433791a99a1a70b89a29b34fb04820032f53fb4d94a0a0`
- Contents: original nine pinned archive payloads (z88dk 2.5 source, openMSX 22.0, Gearsystem 3.9.25, isolated Debian deps), corrected `installer/install_devkit.py`, manifest, SHA256 manifest and README.
- Fix: explicit extracted `bison_*/usr/bin`, `flex_*/usr/bin` and `BISON_PKGDATADIR` mapping, carried through generated environment; Bison parser-skeleton smoke-test; mandatory `z88dk-z80asm` and `z88dk-appmake` checks in addition to `zcc`.
- **Clean offline preflight performed:** archive checksums PASS 9/9, packages extracted successfully, Bison/Flex invocation PASS and test parser generated successfully. ZIP CRC and all internal SHA-256 manifest entries verified.
- **Not yet claimed:** completed z88dk source build and full devlab/validate-local.sh. A partial prior compilation is not an installation PASS.
- Normal use: extract ZIP outside repository; run `python3 installer/install_devkit.py --workspace /path/to/current/checkout --verify-dependencies-only`, followed by the same command without that option to build tools. Do not use `--force` unless needed.
- The archived GitHub multipart DevLab (2026-11-19) remains the historical pinned payload; its wrapper cannot automatically resolve a file in the personal Library. Future sessions should prefer the new corrected Library bundle when accessible; never overwrite the latest checkout with handoff source files.
- No GitHub Actions were started.

---

# SMS2MSX DevLab portable package

## Purpose

This is the pinned, offline-capable development tool bundle for disposable Linux x86-64 sandboxes. It avoids reliance on DNS/APT/GitHub for the tool payload itself once the archive has been obtained.

## Contents

- z88dk 2.5 source archive (built locally with native sccz80; SDCC intentionally disabled)
- openMSX 22.0 Linux x86-64 release
- Gearsystem 3.9.25 complete Linux x86-64 release
- SDL3 3.2.10, SDL3_image 3.2.4 and libsndio Debian packages
- Bison, Flex and Modern::Perl Debian packages
- Python installer, embedded SHA-256 manifest

MSXgl is intentionally excluded: the current SMS2MSX source/build does not consume it. Add it only when a concrete project dependency is introduced.

ROMs, BIOS images, private dumps, Chimera archives, MP4 captures and generated build outputs are excluded.

## Install in a fresh sandbox

From the SMS2MSX repository root:

```sh
python3 devlab/package/install_devkit.py --workspace .
. .tools/sms2msx-env.sh
sh devlab/doctor.sh
sh devlab/validate-local.sh
```

The archive is uploaded as three binary GitHub files in this directory, with the `_MULTIPART.tar.xz.001/.002/.003` suffixes. The installer downloads all three in order, concatenates their bytes without separators and verifies SHA-256 `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565` (69,616,072 bytes) before extraction. If DNS/network retrieval fails, ask the user for the three parts or a joined archive and pass the joined archive with `--bundle`.

The embedded installer unpacks Debian payloads into `.tools/runtime-debs`; it does not run `dpkg -i`, modify the system package database or require root. The host must provide a Debian/Ubuntu-compatible x86-64 baseline with GCC/G++, make, Perl, Python 3, cmake, dpkg-deb, tar and unzip, plus standard graphics/audio runtime libraries. It never attempts APT network access.

z88dk is compiled from the pinned source payload. First build can take several minutes depending on sandbox CPU. Installed tools and build caches remain under ignored `.tools/`.

## Updating the package

Whenever tool versions, required runtime libraries, helper tools or configuration change:

1. Update the embedded payload and installer.
2. Rebuild the archive and calculate SHA-256.
3. Test extraction/install in a clean workspace and run doctor/local validation.
4. Replace the archive and manifest in GitHub in the same change.
5. Update this document, `NEXT_SESSION.md`, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md` and `devlab/README.md` with version, hash and validation results.

Every successor must attempt to retrieve this package from GitHub before reconstructing tools manually. If retrieval fails, ask the user for this exact package; do not silently fall back to network installers or recreate tools.
