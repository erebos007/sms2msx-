# Gearsystem integration

## Role in SMS2MSX

Gearsystem is the shared reference execution and debugging environment for **all Sega Master System game ports**. It is not a Penguin Land-only tool and is not part of the MSX2 runtime.

Static reverse engineering and dynamic execution are complementary and must be iterated together:

1. Static analysis identifies candidate code, data, state variables and control-flow hypotheses.
2. A game-specific deterministic scenario is designed to distinguish competing hypotheses.
3. Gearsystem executes the original SMS ROM with frame-based controller input.
4. Runtime observations (memory, Z80 state, sprites, VDP, traces and captures) are correlated with static addresses and symbols.
5. The resulting behavior contract and scenario become regression material.
6. The original SMS behavior is compared with the MSX2 port, with hardware-specific tolerances documented.

The shared integration owns emulator installation, process/MCP lifecycle, deterministic input scheduling, frame stepping, evidence collection and metadata. Game modules own ROM-specific symbols, RAM maps, breakpoints, probes and expected behavior.

## Pinned runtime

- Gearsystem: 3.9.25
- Platform artifact: Ubuntu 24.04 x86-64 desktop build
- Official release: https://github.com/drhelius/Gearsystem/releases/tag/3.9.25
- Archive: `Gearsystem-3.9.25-desktop-ubuntu24.04-x64.zip`
- SHA-256: `a9c28d2d556c94d653fff5adb289268490595e623f3fb6dd1b2b991fb885afe6`
- Installation: `sh environment/install-gearsystem.sh`
- Executable: `.tools/gearsystem-3.9.25/gearsystem`

The installer downloads the official release archive, verifies SHA-256 and installs the executable into the checkout-local tool directory. CI caches this directory independently of z88dk and openMSX.

## MCP interface

Gearsystem embeds an MCP server. For an agent-controlled local session, launch:

```sh
.tools/gearsystem-3.9.25/gearsystem --mcp-stdio
```

For a headless service endpoint:

```sh
.tools/gearsystem-3.9.25/gearsystem --mcp-http --headless --portable --mcp-http-port 7777
```

The default HTTP endpoint is `http://127.0.0.1:7777/mcp`. Keep it bound to loopback unless bearer-token authentication is configured. Use a distinct port and portable directory for each independent emulator instance.

Relevant MCP tools include:

- Media/state: `load_media`, `get_media_info`, `debug_reset`, save/load state.
- Player input: `controller_button`, `controller_macro`, `get_input_state`.
- Time control: `debug_pause`, `debug_continue`, `debug_step_frame` (use synchronous frame stepping for dependent observations).
- Inspection: `read_memory`, `get_z80_status`, `get_disassembly`, `list_sprites`, `get_vdp_registers`, `get_vdp_status`.
- Evidence: `set_trace_log`, `get_trace_log`, `get_screenshot`, video recording.

Controller macros are ordered commands (`tap`, `press`, `release`, `wait`) with explicit frame counts. This is the preferred way to reproduce player input. Avoid wall-clock sleeps as a substitute for emulated frame counts.

## Reproducibility record

Every retained dynamic test result must record:

- Game and ROM SHA-256 (never assume a ROM is present in CI; copyrighted/user-supplied ROMs are not committed).
- Gearsystem version and platform artifact.
- Initial reset/save-state identity and any setup writes.
- Exact ordered input macro, player number and frame counts.
- Breakpoints, watches, trace filters and symbol-file hash.
- Frame numbers and outputs: memory/register snapshots, traces, sprite/VDP observations and captures.
- The scenario/test harness revision.

A run without these fields is exploratory evidence, not a fully reproducible regression.

## GitHub Actions

The pinned binary is installed and cached in the Linux CI jobs via `environment/install-gearsystem.sh`. The cache key includes the Gearsystem version. Do not rebuild SDL3 or Gearsystem from source on every runner when the official pinned Ubuntu artifact is available.

The current CI installation/version check proves that the runtime is present and executable. It does not, by itself, prove that a particular game's ROM was loaded or that gameplay input was exercised. A dynamic game regression must additionally provide its ROM as an authorized CI input and execute a recorded scenario through MCP.

## Evidence boundary

Gearsystem is the reference SMS emulator. openMSX remains the MSX2/V9938 execution environment. Emulator results are not physical hardware results.
