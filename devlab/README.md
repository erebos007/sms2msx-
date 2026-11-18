# SMS2MSX DevLab

Reusable setup contract for each disposable engineering sandbox. Setup logic/manifests are tracked; installed binaries and caches are local.

## Layout
- `devlab/`: bootstrap, doctor, local validation.
- `environment/`: pinned installers.
- `tools/`: project scripts.
- `.tools/`: z88dk 2.5, openMSX 22.0, Gearsystem 3.9.25 and caches (ignored).
- `build/`: generated ROMs/maps/symbols/results (ignored).
- Original SMS ROMs, BIOS images, private dumps and user media: never commit.

## Fresh Debian/Ubuntu x86-64 sandbox

```sh
sudo sh environment/install-dependencies.sh
# GH_TOKEN only if the private z88dk release asset is not already cached
sh environment/install-z88dk.sh
sh environment/install-openmsx.sh
sh environment/install-gearsystem.sh
sh devlab/doctor.sh
```

Or run `sh devlab/bootstrap.sh` after OS dependencies are installed. `sudo sh devlab/bootstrap.sh --system-deps` includes the package step. BIOS/system ROMs remain user-provided; see `environment/install-system-roms.sh`.

## Local-first gate

Run `sh devlab/validate-local.sh` before Actions. It checks Python syntax, JSON, active Gearsystem frame bounds (<=900), emulator-independent unit tests and ignore rules. It needs Python only and does not claim emulator/build validation. Then run only the relevant focused test.

## Actions budget

Fix scripts, paths, JSON, frame limits and report parsing locally. Run locally if the emulator and authorized ROM are available. Use Actions only for hosted emulator/private-ROM staging requirements, and batch observations. Gearsystem's known-good `debug_step_frame` ceiling is 900 frames/request; split longer waits. The historical `penguinland-enemy-timer-long-idle-probe-v1.json` is obsolete and excluded from active validation.

## Successor protocol

Startup: `git status --short`, `git log -1 --oneline`, `sh devlab/doctor.sh`, `sh devlab/validate-local.sh`; then read NEXT_SESSION.md, docs/SESSION_STATE.md, docs/PROJECT_STATUS.md and the active game decision tree.

Closeout: update handoff, session state, project status and technical reports. Persist methods, outcomes, hashes, tool versions, artifact/run IDs and unresolved questions—not sandbox paths. Never commit `.tools/`, `build/`, caches, ROMs, BIOS, private dumps or user media.
