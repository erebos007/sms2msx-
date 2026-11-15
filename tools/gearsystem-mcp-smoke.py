#!/usr/bin/env python3
"""Exercise Gearsystem's real MCP stdio server inside a CI runner."""

from __future__ import annotations

import base64
import json
import hashlib
import os
import re
import selectors
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_BINARY = ROOT / ".tools" / "gearsystem-3.9.25" / "gearsystem"
OUT = Path(os.environ.get("GEARSYSTEM_MCP_ARTIFACT_DIR", "ci-artifacts/gearsystem-mcp")).resolve()
REQUIRED_TOOLS = {
    "load_media", "controller_macro", "debug_step_frame", "get_screenshot",
    "read_memory", "get_z80_status", "get_vdp_registers",
}


class MCPProcess:
    def __init__(self, binary: Path, timeout: float = 20.0) -> None:
        self.timeout = timeout
        self.stderr_file = (OUT / "gearsystem-stderr.log").open("w", encoding="utf-8")
        self.process = subprocess.Popen(
            [str(binary), "--mcp-stdio", "--headless", "--portable"],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.stderr_file,
            text=True, encoding="utf-8", bufsize=1,
        )
        assert self.process.stdin is not None and self.process.stdout is not None
        self.selector = selectors.DefaultSelector()
        self.selector.register(self.process.stdout, selectors.EVENT_READ)
        self.next_id = 1

    def request(self, method: str, params: dict[str, Any] | None = None) -> dict[str, Any]:
        request_id = self.next_id
        self.next_id += 1
        assert self.process.stdin is not None
        self.process.stdin.write(json.dumps({
            "jsonrpc": "2.0", "id": request_id, "method": method, "params": params or {},
        }, separators=(",", ":")) + "\n")
        self.process.stdin.flush()
        deadline = time.monotonic() + self.timeout
        while time.monotonic() < deadline:
            if self.process.poll() is not None:
                raise RuntimeError(f"Gearsystem exited with code {self.process.returncode}")
            events = self.selector.select(timeout=max(0.0, deadline - time.monotonic()))
            if not events:
                break
            line = self.process.stdout.readline()
            if not line:
                continue
            try:
                message = json.loads(line)
            except json.JSONDecodeError as exc:
                raise RuntimeError(f"Unexpected stdout from MCP server: {line[:300]!r}") from exc
            if message.get("id") == request_id:
                if "error" in message:
                    raise RuntimeError(f"MCP {method} failed: {message['error']}")
                result = message.get("result", {})
                if result.get("isError"):
                    raise RuntimeError(f"MCP tool {method} returned isError: {result}")
                return result
        raise TimeoutError(f"Timed out waiting for MCP method {method}")

    def notify(self, method: str) -> None:
        assert self.process.stdin is not None
        self.process.stdin.write(json.dumps({
            "jsonrpc": "2.0", "method": method, "params": {},
        }) + "\n")
        self.process.stdin.flush()

    def close(self) -> None:
        self.selector.close()
        self.stderr_file.close()
        if self.process.stdin:
            self.process.stdin.close()
        try:
            self.process.terminate()
            self.process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            self.process.kill()
            self.process.wait(timeout=5)


def save_png_payloads(value: Any, files: list[str]) -> None:
    if isinstance(value, dict):
        if value.get("type") == "image" and isinstance(value.get("data"), str):
            raw = base64.b64decode(value["data"])
            if raw.startswith(b"\x89PNG\r\n\x1a\n"):
                target = OUT / f"screenshot-{len(files) + 1}.png"
                target.write_bytes(raw)
                files.append(str(target))
        for child in value.values():
            save_png_payloads(child, files)
    elif isinstance(value, list):
        for child in value:
            save_png_payloads(child, files)
    elif isinstance(value, str) and len(value) > 100:
        # Gearsystem may return a bare base64 PNG or embed it in a text/data URI.
        candidates = [value]
        if "base64," in value:
            candidates.append(value.split("base64,", 1)[1].strip())
        candidates.extend(re.findall(r"[A-Za-z0-9+/=]{200,}", value))
        for candidate in candidates:
            try:
                raw = base64.b64decode(candidate, validate=True)
                if raw.startswith(b"\x89PNG\r\n\x1a\n"):
                    target = OUT / f"screenshot-{len(files) + 1}.png"
                    target.write_bytes(raw)
                    files.append(str(target))
                    break
            except Exception:
                continue


def main() -> int:
    binary = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else DEFAULT_BINARY
    if not binary.is_file() or not os.access(binary, os.X_OK):
        raise SystemExit(f"Gearsystem executable missing/not executable: {binary}")
    OUT.mkdir(parents=True, exist_ok=True)
    client = MCPProcess(binary)
    report: dict[str, Any] = {"binary": str(binary), "checks": {}, "screenshots": []}
    try:
        init = client.request("initialize", {
            "protocolVersion": "2025-06-18", "capabilities": {},
            "clientInfo": {"name": "sms2msx-ci", "version": "1.0.0"},
        })
        report["server_info"] = init.get("serverInfo", {})
        client.notify("notifications/initialized")

        listing = client.request("tools/list")
        tools = listing.get("tools", [])
        (OUT / "tools-list.json").write_text(json.dumps(tools, indent=2), encoding="utf-8")
        by_name = {tool.get("name"): tool for tool in tools}
        missing = sorted(REQUIRED_TOOLS - set(by_name))
        if missing:
            raise RuntimeError(f"Missing Gearsystem MCP tools: {missing}")
        report["checks"]["initialize"] = "passed"
        report["checks"]["tools_list"] = "passed"
        report["tool_count"] = len(tools)

        # Prefer the authorized game ROM staged by the Actions workflow. Never copy
        # that copyrighted input into the uploaded artifact directory.
        supplied_rom = os.environ.get("GEARSYSTEM_TEST_ROM")
        if supplied_rom:
            rom_path = Path(supplied_rom).resolve()
            if not rom_path.is_file():
                raise RuntimeError(f"Configured Gearsystem test ROM is missing: {rom_path}")
            actual_sha256 = hashlib.sha256(rom_path.read_bytes()).hexdigest()
            expected_sha256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
            if actual_sha256 != expected_sha256:
                raise RuntimeError(f"Penguin Land ROM SHA-256 mismatch: {actual_sha256}")
            rom_info = {
                "source": "authorized GitHub Actions secret",
                "filename": rom_path.name,
                "size_bytes": rom_path.stat().st_size,
                "sha256": actual_sha256,
                "sha256_verified": True,
            }
        else:
            # Fallback: original, redistributable 32 KiB SMS smoke ROM.
            rom_path = OUT / "sms2msx-smoke.sms"
            generated = subprocess.run(
                [sys.executable, str(ROOT / "tests" / "gearsystem" / "generate_smoke_rom.py"), str(rom_path)],
                check=True, capture_output=True, text=True,
            )
            rom_info = json.loads(generated.stdout)
            rom_info["source"] = "generated synthetic smoke ROM"
            rom_info["sha256_verified"] = hashlib.sha256(rom_path.read_bytes()).hexdigest() == rom_info["sha256"]
            if not rom_info["sha256_verified"]:
                raise RuntimeError("Generated SMS smoke ROM SHA-256 verification failed")
        report["rom"] = rom_info
        load = client.request("tools/call", {
            "name": "load_media", "arguments": {"file_path": str(rom_path)},
        })
        report["checks"]["load_media"] = "passed"
        media = client.request("tools/call", {"name": "get_media_info", "arguments": {}})
        report["media_info"] = media

        reset = client.request("tools/call", {"name": "debug_reset", "arguments": {}})
        report["checks"]["reset"] = "passed"
        # Capture the reset screen, then let the title/boot sequence advance for
        # three emulated seconds before applying a small exploratory input macro.
        report["captures"] = []
        def capture(stage: str) -> None:
            shot = client.request("tools/call", {"name": "get_screenshot", "arguments": {}})
            response_path = OUT / f"screenshot-{stage}-response.json"
            response_path.write_text(json.dumps(shot, indent=2), encoding="utf-8")
            before = len(report["screenshots"])
            save_png_payloads(shot, report["screenshots"])
            report["captures"].append({
                "stage": stage,
                "png_files": report["screenshots"][before:],
            })
            if len(report["screenshots"]) == before:
                raise RuntimeError(f"Gearsystem did not return a decodable PNG at stage {stage}")

        capture("after-reset")
        step = client.request("tools/call", {
            "name": "debug_step_frame", "arguments": {"frames": 180, "mode": "sync"},
        })
        report["checks"]["frame_step"] = "passed"
        report["frame_step_result"] = step
        capture("after-180-frames")

        macro = client.request("tools/call", {
            "name": "controller_macro",
            "arguments": {"player": 1, "commands": [
                {"tap": "1"}, {"wait": 5}, {"press": "right"},
                {"wait": 5}, {"release": "right"}, {"wait": 1},
            ]},
        })
        report["checks"]["controller_macro"] = "passed"
        report["controller_macro_result"] = macro
        capture("after-controller-macro")
        report["checks"]["screenshot_call"] = "passed"
        report["checks"]["png_extracted"] = bool(report["screenshots"])
        report["status"] = "passed" if report["screenshots"] else "failed"
        if not report["screenshots"]:
            raise RuntimeError("Gearsystem screenshot call did not yield a decodable PNG payload")
        (OUT / "report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
        print(json.dumps(report, indent=2))
        return 0 if report["screenshots"] else 1
    except Exception as exc:
        report["status"] = "failed"
        report["error"] = repr(exc)
        (OUT / "report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
        raise
    finally:
        client.close()


if __name__ == "__main__":
    raise SystemExit(main())
