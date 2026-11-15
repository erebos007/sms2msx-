# Gearsystem GitHub Actions laboratory — 2026-11-15

## Project purpose and hierarchy

Gearsystem is an enabling tool, not a project deliverable in its own right.

1. **Primary deliverable:** a faithful Penguin Land port to MSX2.
2. **Engineering objective:** recover Penguin Land's observable behavior through static and dynamic reverse engineering, then implement and validate the port.
3. **Long-term objective:** turn proven, game-independent knowledge and components into an SMS-to-MSX2 engine/framework that makes subsequent ports faster and easier.
4. **Supporting objective:** provide a persistent, reproducible SMS execution/debugging laboratory through GitHub Actions.

All Gearsystem execution for this project is to happen in GitHub Actions. Do not depend on a local Gearsystem process, a ChatGPT-session-local MCP connection, or an interactive MCP server surviving between sessions.

## CI architecture

Workflow: `.github/workflows/gearsystem-mcp-lab.yml`

- Trigger: manual `workflow_dispatch` or relevant pushes to `main`.
- Runner: `ubuntu-24.04`.
- Runtime: pinned Gearsystem 3.9.25 official Ubuntu 24.04 x64 release.
- Installation: `environment/install-gearsystem.sh`, SHA-256 verified.
- MCP transport: Gearsystem's embedded stdio MCP server, launched as a child process of the test harness.
- Evidence: console log, tool catalog, MCP call response, PNG screenshot(s), and machine-readable `report.json`.
- Artifact: `gearsystem-mcp-<run_id>-<attempt>`, retained for 30 days.

The harness is `tools/gearsystem-mcp-smoke.py`. It initializes MCP, lists tools, verifies the required dynamic-debugging surface, advances one emulated frame, requests a screenshot and extracts PNG image data when present.

The first smoke stage does not require or load a ROM. It validates the emulator/MCP control and capture path in a clean runner. A subsequent stage must load a redistributable homebrew SMS ROM, execute deterministic player input, and verify that PNG artifacts are valid and inspectable. Never commit the copyrighted Penguin Land ROM.

## Running and retrieving a test

1. Open the repository's **Actions** tab.
2. Select **Gearsystem MCP Lab**.
3. Use **Run workflow** on `main`; enter a short purpose if desired.
4. Wait for the run to finish.
5. Download the `gearsystem-mcp-<run_id>-<attempt>` artifact.
6. Inspect `report.json`, `console.log`, `tools-list.json`, `screenshot-response.json` and the PNG file.

Relevant workflow runs are also discoverable through the repository's GitHub Actions API. The assistant can inspect run metadata, job steps/logs and download artifacts when the connected GitHub integration exposes those operations.

## Critical execution model: batch orchestration, not a persistent remote debugger

A GitHub-hosted runner is ephemeral. The MCP server exists only for the duration of its workflow job. It is not a persistent endpoint that a later ChatGPT session can connect to.

Therefore, cross-session continuity is achieved by storing the *experiment definition* and *all evidence* in Git:
- game-specific scenario definitions, startup state machines, ROM hash expectations, symbols, RAM maps and assertions live under `games/<GameName>/`;
- shared MCP client, action scheduler, frame controller, evidence normalizer and artifact packaging live under `tools/`;
- each Actions run records the exact commit, ROM SHA-256, Gearsystem version, scenario revision, input events, emulated frame numbers, observations and output hashes.

A future generic scenario runner will interpret a checked-in or workflow-supplied scenario, execute it entirely inside the runner, and publish the result. This avoids needing an interactive cloud connection to the MCP process.

A live remote MCP endpoint hosted by a runner is deliberately not part of this design: GitHub runners are short-lived, inbound access is not a stable service, and exposing an emulator debugger remotely would introduce unnecessary security and lifecycle problems.

## Current proof level

The first Actions workflow and harness have been committed, but the following must not be claimed until a workflow run is observed:

- Gearsystem starts successfully on the runner;
- MCP initialization and `tools/list` succeed;
- the frame-step call succeeds;
- `get_screenshot` returns image bytes that can be decoded as PNG;
- the artifact is uploaded and can be retrieved.

Even after those checks pass, no game-specific gameplay automation is proven until an authorized ROM is loaded and a deterministic boot/gameplay scenario is executed.

## Next implementation steps

1. Observe the first `Gearsystem MCP Lab` Actions run and repair actual protocol/runner issues.
2. Confirm the screenshot PNG and download/inspect the artifact.
3. Add a generic declarative scenario runner: reset/load, frame waits, button macros, observation checkpoints, bounded timeouts, assertions and event log.
4. Add game-specific boot/menu state machines and predicates under `games/PenguinLand/`.
5. Validate with a legally redistributable homebrew SMS ROM in CI.
6. Run the original Penguin Land ROM only in an authorized environment; preserve ROM hash and do not publish the copyrighted binary.
7. Use Gearsystem results to guide static Z80 analysis and then compare the MSX2 implementation under openMSX.

## Upstream references

- Gearsystem MCP documentation: https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md
- Gearsystem 3.9.25 release: https://github.com/drhelius/Gearsystem/releases/tag/3.9.25


## CI follow-up — installer correction

The initial Gearsystem MCP Lab run failed in the installer after a successful download and matching SHA-256. The archive's binary did not match the installer's filename/permission assumption. The installer was changed to locate a case-insensitive gearsystem filename without requiring the ZIP executable bit, then copy and chmod it. Verify the next Actions run before proceeding to MCP transport validation.


## SDL3 runner dependency

The Gearsystem executable requires `libSDL3.so.0`, absent from stock Ubuntu 24.04. We now build SDL3 3.4.20 from its pinned upstream commit and install it under `.tools/sdl3-3.4.20/`. A shared composite action installs dependencies, builds/caches SDL3, exports `LD_LIBRARY_PATH`, then installs/verifies Gearsystem. See `.github/actions/setup-gearsystem/action.yml` and `environment/install-sdl3.sh`.


## MCP test evolution — synthetic ROM

The first no-ROM MCP test proved initialize and tools/list but correctly failed on frame stepping and screenshot because Gearsystem reported "No media loaded". Artifact 14174825654 was retrieved and inspected; its screenshot response contained that explicit error and no PNG.

The smoke harness now generates a self-authored 32 KiB SMS ROM with a Sega header and a simple controller-port polling loop (port $DC -> RAM $C000), verifies its SHA-256, loads it through MCP, resets, advances frames, runs a deterministic controller macro, and requests a screenshot. This is an infrastructure test ROM, not a game or a replacement for the Penguin Land investigation.

Run 43746455565 was the latest observed run and was still in the SDL3/Gearsystem provisioning step. Poll it and verify the ROM load, macro and PNG artifact before marking the full MCP path as passed.
