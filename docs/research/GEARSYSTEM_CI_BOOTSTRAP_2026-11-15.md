# Gearsystem CI bootstrap — 2026-11-15

## Verified upstream facts

- Upstream latest release inspected through GitHub Releases API: Gearsystem 3.9.25, published 2026-11-15.
- Ubuntu 24.04 x86-64 desktop artifact exists: `Gearsystem-3.9.25-desktop-ubuntu24.04-x64.zip`.
- Release asset SHA-256: `a9c28d2d556c94d653fff5adb289268490595e623f3fb6dd1b2b991fb885afe6`.
- Official MCP documentation confirms headless mode with MCP transport and tools for loading media, controller macros, frame stepping, memory/CPU/VDP/sprite inspection and trace capture.

Sources:
- https://github.com/drhelius/Gearsystem/releases/tag/3.9.25
- https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md

## Integration decision

Use the official Ubuntu 24.04 x64 release artifact rather than compiling Gearsystem and SDL3 on every GitHub Actions runner. Install into `.tools/gearsystem-3.9.25/`, verify the published SHA-256 and cache the executable independently from z88dk/openMSX.

The MCP server is the canonical automation boundary. Controller macros and frame stepping provide deterministic emulated-time input; memory, CPU, sprites, VDP, trace and screenshot tools provide observations.

## Evidence status

This document records upstream verification and the integration design. Until a GitHub Actions run completes with the new installer, CI installation is not yet validated. Until an authorized SMS ROM is loaded and a controller macro is executed, no gameplay automation test is claimed.
