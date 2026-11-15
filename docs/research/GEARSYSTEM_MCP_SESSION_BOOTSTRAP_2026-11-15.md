# Gearsystem MCP session bootstrap — 2026-11-15

## Purpose and project hierarchy

Gearsystem is infrastructure serving the SMS2MSX mission; it is not a project deliverable in its own right.

1. Primary deliverable: a faithful Penguin Land port to MSX2.
2. Engineering objective: recover Penguin Land's observable behavior through static and dynamic reverse engineering, then implement and validate the port.
3. Long-term objective: turn proven, game-independent knowledge and components into an SMS-to-MSX2 porting engine/framework that makes subsequent ports faster and easier.
4. Supporting objective: make the original SMS execution/debugging laboratory repeatably available to agents and CI.

The shared Gearsystem integration must remain game-agnostic. Penguin Land boot flows, symbols, RAM maps, predicates and scenarios remain under `games/PenguinLand/`.

## What this repository now provides

- Pinned Gearsystem 3.9.25 Ubuntu 24.04 x64 installer and SHA-256 verification.
- Workspace MCP configuration at `.vscode/mcp.json` using the stdio transport.
- One-command setup entry point: `sh tools/setup-gearsystem-mcp.sh`.
- A real stdio MCP handshake smoke test: `python3 tools/gearsystem-mcp-smoke.py`.
- CI execution of that smoke test after installing/caching Gearsystem.

The workspace configuration starts a separate headless Gearsystem process for the MCP client. The ROM is deliberately not hard-coded or loaded automatically; a game-specific scenario calls `load_media` with its authorized ROM path.

## Local agent setup

From the repository root:

```sh
sh tools/setup-gearsystem-mcp.sh
```

Open the repository as a workspace in VS Code with an MCP-capable agent extension. The checked-in `.vscode/mcp.json` declares the Gearsystem server using stdio. If the editor does not discover it immediately, reload the window and enable the server in the agent's tools list.

The executable command is equivalent to:

```sh
.tools/gearsystem-3.9.25/gearsystem --mcp-stdio --headless --portable
```

The MCP client owns the subprocess lifecycle. Do not start a second Gearsystem process on the same workspace unless a separate instance/portable directory is intentionally required.

For Codex CLI, a local user can register the same executable with the Codex MCP command after setup; this is a client-side configuration and is not performed by CI. Verify registration with `codex mcp list`. The exact command should be adapted to the installed Codex CLI version.

## Current ChatGPT session boundary

A Gearsystem MCP server running in a shell, CI job, or on a developer workstation is not automatically connected to a ChatGPT web conversation. This session's available tool inventory does not currently expose Gearsystem as a callable MCP tool, nor does it provide a way to register a new local stdio server dynamically.

ChatGPT custom MCP connections require a separately configured, reachable MCP endpoint and user-authorized connection. A loopback-only endpoint such as `http://127.0.0.1:7777/mcp` is not reachable by a cloud-hosted ChatGPT session. Do not expose Gearsystem to the public internet or disable its authentication merely to work around this boundary. A future remote bridge would require deliberate authenticated deployment, access control, and user approval.

Therefore:
- Local Codex/VS Code MCP connectivity is supported by the workspace configuration.
- CI MCP connectivity is tested by the workflow smoke test.
- Direct tool availability in a ChatGPT conversation remains dependent on the ChatGPT client/connection environment and is not claimed by these repository changes.

## MCP smoke-test contract

The smoke test launches Gearsystem using stdio, negotiates MCP initialization, sends `notifications/initialized`, calls `tools/list`, and checks for the minimum dynamic-analysis surface:

- `load_media`
- `controller_macro`
- `debug_step_frame`
- `get_screenshot`
- `read_memory`
- `get_z80_status`
- `get_vdp_registers`

This proves that the executable starts and its MCP server completes a real protocol handshake and advertises the required tools. It does **not** yet prove:
- successful ROM loading;
- player input execution;
- frame stepping against a live game;
- screenshot payload delivery/decoding;
- vision inspection of a captured screenshot.

Those remain subsequent integration tests. The next increment should use a redistributable homebrew SMS ROM (never the copyrighted Penguin Land ROM) to validate `load_media`, a deterministic controller macro, frame stepping and PNG artifact preservation.

## Upstream protocol facts

Gearsystem documents:
- stdio as its recommended transport, where the MCP client launches the emulator process;
- HTTP at `http://127.0.0.1:7777/mcp` by default;
- headless mode for MCP servers without a display;
- isolated emulator instances for independent agents;
- a tool router as an optional context-reduction mode.

For shared SMS2MSX automation, use stdio when the agent can launch local processes. Use HTTP only when a separately managed long-lived process is genuinely needed. Do not expose the HTTP listener beyond loopback without its bearer-token protection.

Upstream reference: https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md
