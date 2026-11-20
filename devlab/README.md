## Chat image display rule (mandatory for successor sessions)

When showing a generated or captured image to the user, embed the verified file directly in the chat using Markdown image syntax, e.g. `![Capture openMSX](sandbox:/mnt/data/<verified-existing-file>.png)`. Verify the exact path exists in the current runtime first. Do not use an empty `<AsyncImage query="">`, do not provide only a download link, and do not merely mention a screenshot filename. A sandbox download link is not an inline image. If the image is not available, say so explicitly instead of pretending it was displayed.

For the SCREEN 4 smoke test, the actual openMSX capture was verified at `build/screen4-vram-bank-smoke.png`; the expected reference is `build/screen4-msx2-test-pack/EXPECTED_SCREEN.png`. The user explicitly complained that previous replies linked artifacts but did not render the images; always display inline when asked.

---

## DEVLAB MULTIPART PACKAGE — 2026-11-19 (uploaded by user)

The portable DevLab archive is now present on GitHub main as three binary parts under `devlab/package/`:
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.001` — Git blob b0ded5c40a5b75d4cc4fc61bcbc1726613e48d6b
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.002` — Git blob 86f6c986db274e2f44a3a8782cee78873a7e13e3
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.003` — Git blob 59b3e4947b3caaca3dcebf2d897b876f6d36bcd2

The GitHub file fetch endpoint confirms all three paths exist, but returns no decoded content for binary blobs. Do not treat an empty text response as an empty file. Reconstruct by downloading the three raw files in lexical order and concatenating their bytes (no separators), then verify the resulting archive SHA-256 against `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565` and expected size 69,616,072 bytes before extraction. The single-file archive name in the original installer is obsolete; use the multipart-aware installer. If a raw download fails (DNS/network or HTTP), ask the user for the three parts or a joined archive; do not rebuild toolchains manually.

After reconstruction: run `python3 devlab/package/install_devkit.py --workspace .`, source `.tools/sms2msx-env.sh`, then run `sh devlab/doctor.sh` and `sh devlab/validate-local.sh`. Record exact outcome; do not claim success until checks pass. Preserve the three uploaded source parts. Any package update must replace all three parts consistently and update hashes/manifest/docs.

---

 

## User-supplied Chimera gameplay captures

The user can supply Chimera project archives containing frame-indexed gameplay inputs and a frame counter, together with the MP4 corresponding to the same sequence. Successors should request a targeted capture whenever a controlled gameplay experiment would improve the investigation. Specify the start state, controls, exact hold/idle durations and target event; request both the Chimera archive and its associated MP4.

Preserve originals and SHA-256 hashes. Decode input columns only with the matching Chimera core schema, then correlate frame indices with the paired video. Reuse `tools/chimera_input_inspect.py`, `tools/chimera_to_gearsystem.py` and their tests rather than rebuilding this workflow.

# SMS2MSX DevLab

Reusable setup contract for each disposable engineering sandbox. Setup logic/manifests are tracked; installed binaries and caches are local.

## Layout
- `devlab/`: bootstrap, doctor, local validation.
- `environment/`: pinned installers.
- `tools/`: project scripts.
- `.tools/`: z88dk 2.5, openMSX 22.0, Gearsystem 3.9.25 and caches (ignored).
- `build/`: generated ROMs/maps/symbols/results (ignored).
- Original SMS ROMs, BIOS images, private dumps and user media: never commit.

## Gearsystem runtime

The pinned Linux release is the Ubuntu 24.04 x86-64 build and dynamically requires SDL3. Ensure that `libSDL3.so.0` resolves before treating Gearsystem as installed. The installer preserves the complete release payload (controller database, shaders and MCP hardware resources) and reports unresolved shared libraries. `devlab/doctor.sh` checks actual command execution and dynamic-library resolution, not only executable presence.

Gearsystem also offers an optional headless MCP interface. Its upstream documentation describes `--mcp-stdio --headless` and `--mcp-http --headless`; this is an alternative debugging interface, not a substitute for the pinned local executable validation. See [Gearsystem MCP documentation](https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md).



### Current sandbox result (2026-11-19)

The user-supplied Debian 13 packages for libsndio7.0, libsdl3-0 and libsdl3-image0 were extracted to a temporary library prefix and loaded through LD_LIBRARY_PATH; they were not installed system-wide with dpkg. Gearsystem 3.9.25 headless MCP initialization, tools listing and Penguin Land ROM load passed.

The supplied repository ZIP matches remote main HEAD b7011565325ed593dc673002fb3445c29f9b31fd but contains no .git metadata. The existing z88dk 2.5 and openMSX 22.0 installations were reused rather than rebuilt. On this checkout:
- sh devlab/validate-local.sh: PASS (27 Python files, 48 JSON files, 13 active Gearsystem scenarios, 24 unit tests).
- sh tools/validate-toolchain.sh: PASS (HMMM/asset geometry tests and MSX2/V9938 build probes).
- sh devlab/doctor.sh: PASS when SMS2MSX_TOOLS_ROOT, GEARSYSTEM_HOME and the temporary SDL3 LD_LIBRARY_PATH are supplied.

This is a validated session environment, not yet a persistent fresh-sandbox SDL3 bootstrap. A fresh DevLab must still provide SDL3 and satisfy doctor.sh without session-specific temporary paths.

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


### R#19 diagnostic validation (2026-11-19)

The SCREEN 4 R#19/HUD split diagnostic is documented in `docs/reports/SCREEN4_R19_HUD_SPLIT_DIAGNOSTIC_2026-11-19.md`. It builds as a 16 KiB ROM2 with z88dk 2.5 and passed openMSX 22.0 / C-BIOS MSX2 plus a user-reported physical test on a Panasonic A1-WSX (2026-11-19). It does not replace the BIOS IM 1 vector; it installs test hooks at H.KEYI/H.TIMI. Hook chaining, coexistence with resident software and PNT/tile/sprite workload stress remain pending.

For the existing sandbox, source `tools/env.sh` from the repository root, then set `GEARSYSTEM_HOME="$SMS2MSX_TOOLS_ROOT/gearsystem-3.9.25"` and prepend the supplied temporary SDL3 library directories to `LD_LIBRARY_PATH` (libsdl3-0, libsdl3-image0 and libsndio7.0 under `$SMS2MSX_TOOLS_ROOT/runtime-debs`). The `.tools/sms2msx-env.sh` helper uses `$0` to determine its root and is not the verified source entry point in an interactive shell. No system-wide package installation is needed.


### R#19 continuation handoff (2026-11-20)

The accepted baseline is openMSX 22.0 / C-BIOS MSX2 plus the user-reported Panasonic A1-WSX hardware PASS. No cross-model MSX2 certification campaign is planned. The next work is hook chaining and then bounded tile/PNT/sprite workload testing. The interrupted workspace on 2026-11-20 contained only generated PNG captures and no repository checkout or toolchain; do not reinstall pinned tools or assume those captures are passing results. See the top of `NEXT_SESSION.md` for exact source locations, test facts, capture hashes, stop conditions and the deterministic next-step plan.
