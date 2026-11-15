#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

echo "[SMS2MSX] Installing/verifying the pinned Gearsystem runtime..."
sh environment/install-gearsystem.sh

echo "[SMS2MSX] Performing a real MCP stdio handshake and tool discovery..."
python3 tools/gearsystem-mcp-smoke.py

echo
echo "Gearsystem MCP is installed and its stdio endpoint passed the smoke test."
echo "Workspace configuration: .vscode/mcp.json"
echo "Open this repository in an MCP-capable VS Code agent and enable the 'gearsystem' server."
echo "The client will launch Gearsystem on demand; no ROM is loaded automatically."
