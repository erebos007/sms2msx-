#!/usr/bin/env python3
"""Start Gearsystem as an MCP stdio server and verify its advertised tools."""

from __future__ import annotations

import json
import os
import selectors
import subprocess
import sys
import time
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_BINARY = ROOT / ".tools" / "gearsystem-3.9.25" / "gearsystem"
REQUIRED_TOOLS = {
    "load_media",
    "controller_macro",
    "debug_step_frame",
    "get_screenshot",
    "read_memory",
    "get_z80_status",
    "get_vdp_registers",
}


class MCPProcess:
    def __init__(self, binary: Path, timeout: float = 10.0) -> None:
        self.timeout = timeout
        self.process = subprocess.Popen(
            [str(binary), "--mcp-stdio", "--headless", "--portable"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            encoding="utf-8",
            bufsize=1,
        )
        assert self.process.stdin is not None
        assert self.process.stdout is not None
        self.selector = selectors.DefaultSelector()
        self.selector.register(self.process.stdout, selectors.EVENT_READ)

    def send(self, message: dict[str, Any]) -> None:
        assert self.process.stdin is not None
        self.process.stdin.write(json.dumps(message, separators=(",", ":")) + "\n")
        self.process.stdin.flush()

    def receive(self, expected_id: int) -> dict[str, Any]:
        deadline = time.monotonic() + self.timeout
        while time.monotonic() < deadline:
            if self.process.poll() is not None:
                raise RuntimeError(f"Gearsystem exited early with code {self.process.returncode}")
            events = self.selector.select(timeout=max(0.0, deadline - time.monotonic()))
            if not events:
                break
            line = self.process.stdout.readline()
            if not line:
                continue
            try:
                message = json.loads(line)
            except json.JSONDecodeError as exc:
                raise RuntimeError(f"Non-JSON data on MCP stdout: {line[:300]!r}") from exc
            if message.get("id") == expected_id:
                if "error" in message:
                    raise RuntimeError(f"MCP error: {message['error']}")
                return message
        raise TimeoutError(f"Timed out waiting for MCP response id={expected_id}")

    def close(self) -> None:
        self.selector.close()
        if self.process.stdin:
            self.process.stdin.close()
        try:
            self.process.terminate()
            self.process.wait(timeout=3)
        except subprocess.TimeoutExpired:
            self.process.kill()
            self.process.wait(timeout=3)


def main() -> int:
    binary = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else DEFAULT_BINARY
    if not binary.is_file() or not os.access(binary, os.X_OK):
        print(f"Gearsystem executable missing or not executable: {binary}", file=sys.stderr)
        return 2

    client = MCPProcess(binary)
    try:
        client.send({
            "jsonrpc": "2.0",
            "id": 1,
            "method": "initialize",
            "params": {
                "protocolVersion": "2025-06-18",
                "capabilities": {},
                "clientInfo": {"name": "sms2msx-mcp-smoke", "version": "1.0.0"},
            },
        })
        initialized = client.receive(1)
        server_info = initialized.get("result", {}).get("serverInfo", {})
        client.send({"jsonrpc": "2.0", "method": "notifications/initialized", "params": {}})
        client.send({"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}})
        result = client.receive(2).get("result", {})
        tools = result.get("tools", [])
        names = {tool.get("name") for tool in tools}
        missing = sorted(REQUIRED_TOOLS - names)
        if missing:
            raise RuntimeError(f"Gearsystem MCP is missing required tools: {', '.join(missing)}")
        print(json.dumps({
            "status": "ok",
            "binary": str(binary),
            "server_info": server_info,
            "tool_count": len(tools),
            "required_tools": sorted(REQUIRED_TOOLS),
        }, indent=2))
        return 0
    finally:
        client.close()


if __name__ == "__main__":
    raise SystemExit(main())
