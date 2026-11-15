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
    "list_memory_areas", "get_input_state", "set_trace_log", "get_trace_log",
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


def save_png_payloads(value: Any, files: list[str], seen: set[str]) -> bool:
    def save(raw: bytes) -> bool:
        if not raw.startswith(b"\x89PNG\r\n\x1a\n"):
            return False
        digest = hashlib.sha256(raw).hexdigest()
        if digest not in seen:
            seen.add(digest)
            target = OUT / f"screenshot-{len(files) + 1}.png"
            target.write_bytes(raw)
            files.append(str(target))
        return True

    found = False
    if isinstance(value, dict):
        if value.get("type") == "image" and isinstance(value.get("data"), str):
            try:
                found = save(base64.b64decode(value["data"])) or found
            except Exception:
                pass
        for child in value.values():
            found = save_png_payloads(child, files, seen) or found
    elif isinstance(value, list):
        for child in value:
            found = save_png_payloads(child, files, seen) or found
    elif isinstance(value, str) and len(value) > 100:
        # Gearsystem may return a bare base64 PNG or embed it in a text/data URI.
        candidates = [value]
        if "base64," in value:
            candidates.append(value.split("base64,", 1)[1].strip())
        candidates.extend(re.findall(r"[A-Za-z0-9+/=]{200,}", value))
        for candidate in candidates:
            try:
                raw = base64.b64decode(candidate, validate=True)
            except Exception:
                continue
            if save(raw):
                found = True
                break
    return found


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

        # ROM selection and integrity verification are centralized in the
        # manifest-driven staging step. Never copy copyrighted ROM bytes to artifacts.
        supplied_rom = os.environ.get("GEARSYSTEM_TEST_ROM")
        metadata_file = os.environ.get("GEARSYSTEM_ROM_METADATA")
        if not supplied_rom or not metadata_file:
            raise RuntimeError("GEARSYSTEM_TEST_ROM and GEARSYSTEM_ROM_METADATA must be set by the staging step")
        rom_path = Path(supplied_rom).resolve()
        metadata_path = Path(metadata_file).resolve()
        if not rom_path.is_file() or not metadata_path.is_file():
            raise RuntimeError("Staged ROM or its metadata file is missing")
        rom_info = json.loads(metadata_path.read_text(encoding="utf-8"))
        actual_sha256 = hashlib.sha256(rom_path.read_bytes()).hexdigest()
        if actual_sha256 != rom_info.get("sha256") or not rom_info.get("sha256_verified"):
            raise RuntimeError(f"Staged ROM integrity mismatch: {actual_sha256}")
        if rom_path.stat().st_size != rom_info.get("size_bytes"):
            raise RuntimeError("Staged ROM size does not match registry metadata")
        report["game_id"] = rom_info.get("game_id")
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
        screenshot_hashes: set[str] = set()
        report["memory_areas"] = client.request("tools/call", {
            "name": "list_memory_areas", "arguments": {},
        })
        report["input_state_after_reset"] = client.request("tools/call", {
            "name": "get_input_state", "arguments": {},
        })
        trace_start = client.request("tools/call", {
            "name": "set_trace_log", "arguments": {
                "enabled": True, "output": "memory", "memory_size": "100K",
                "filters": ["input.reads", "input.changes"],
            },
        })
        report["trace_start"] = trace_start
        def capture(stage: str) -> None:
            shot = client.request("tools/call", {"name": "get_screenshot", "arguments": {}})
            response_path = OUT / f"screenshot-{stage}-response.json"
            response_path.write_text(json.dumps(shot, indent=2), encoding="utf-8")
            before = len(report["screenshots"])
            png_valid = save_png_payloads(shot, report["screenshots"], screenshot_hashes)
            report["captures"].append({
                "stage": stage,
                "png_payload_valid": png_valid,
                "new_png_files": report["screenshots"][before:],
                "unique_png_count": len(report["screenshots"]),
            })
            if not png_valid:
                raise RuntimeError(f"Gearsystem did not return a decodable PNG at stage {stage}")

        warmup = client.request("tools/call", {
            "name": "debug_step_frame", "arguments": {"frames": 1, "mode": "sync"},
        })
        report["post_reset_warmup"] = warmup
        capture("after-reset-one-frame")
        step = client.request("tools/call", {
            "name": "debug_step_frame", "arguments": {"frames": 180, "mode": "sync"},
        })
        report["checks"]["frame_step"] = "passed"
        report["frame_step_result"] = step
        report["z80_after_180_frames"] = client.request("tools/call", {
            "name": "get_z80_status", "arguments": {},
        })
        report["vdp_after_180_frames"] = client.request("tools/call", {
            "name": "get_vdp_registers", "arguments": {},
        })
        capture("after-180-frames")

        if rom_info.get("kind") == "synthetic_fixture":
            # The fixture samples active-low SMS port $DC into RAM $C000.
            # Hold each button across frame stepping, then verify both the
            # effective controller state and the game-visible RAM sample.
            area_text = next(
                item["text"] for item in report["memory_areas"].get("content", [])
                if item.get("type") == "text"
            )
            areas = json.loads(area_text)["areas"]
            ram_area = next(area for area in areas if area["name"] == "RAM" and area["size"] >= 0x2000)
            report["synthetic_ram_area"] = ram_area

            def sample_controller_ram(label: str) -> None:
                report.setdefault("controller_ram_samples", {})[label] = client.request(
                    "tools/call", {
                        "name": "read_memory",
                        "arguments": {"area": ram_area["id"], "offset": "0000", "size": 1},
                    },
                )

            press_right = client.request("tools/call", {
                "name": "controller_macro",
                "arguments": {"player": 1, "commands": [{"press": "right"}, {"wait": 5}]},
            })
            report["right_press_macro"] = press_right
            report["input_state_right_held"] = client.request("tools/call", {
                "name": "get_input_state", "arguments": {},
            })
            sample_controller_ram("right_held")
            report["trace_right_held"] = client.request("tools/call", {
                "name": "get_trace_log", "arguments": {"count": 1000},
            })

            release_right = client.request("tools/call", {
                "name": "controller_macro",
                "arguments": {"player": 1, "commands": [{"release": "right"}, {"wait": 2}]},
            })
            report["right_release_macro"] = release_right
            sample_controller_ram("right_released")

            press_button1 = client.request("tools/call", {
                "name": "controller_macro",
                "arguments": {"player": 1, "commands": [{"press": "1"}, {"wait": 5}]},
            })
            report["button1_press_macro"] = press_button1
            report["input_state_button1_held"] = client.request("tools/call", {
                "name": "get_input_state", "arguments": {},
            })
            sample_controller_ram("button1_held")
            report["z80_button1_held"] = client.request("tools/call", {
                "name": "get_z80_status", "arguments": {},
            })
            report["trace_button1_held"] = client.request("tools/call", {
                "name": "get_trace_log", "arguments": {"count": 1000},
            })

            release_button1 = client.request("tools/call", {
                "name": "controller_macro",
                "arguments": {"player": 1, "commands": [{"release": "1"}, {"wait": 2}]},
            })
            report["button1_release_macro"] = release_button1
            sample_controller_ram("button1_released")
            report["input_state_after_macro"] = client.request("tools/call", {
                "name": "get_input_state", "arguments": {},
            })
            report["trace_after_macro"] = client.request("tools/call", {
                "name": "get_trace_log", "arguments": {"count": 1000},
            })
            capture("after-controller-macro")

            def parse_tool_json(result: dict[str, Any]) -> dict[str, Any]:
                for item in result.get("content", []):
                    if item.get("type") == "text":
                        try:
                            return json.loads(item["text"])
                        except json.JSONDecodeError:
                            continue
                raise RuntimeError("Gearsystem tool response did not contain JSON text")

            ram = {
                label: int(parse_tool_json(result)["data"], 16)
                for label, result in report["controller_ram_samples"].items()
            }
            right_state = parse_tool_json(report["input_state_right_held"])
            button1_state = parse_tool_json(report["input_state_button1_held"])
            released_state = parse_tool_json(report["input_state_after_macro"])
            right_trace = parse_tool_json(report["trace_right_held"])["lines"]
            button1_trace = parse_tool_json(report["trace_button1_held"])["lines"]
            assert ram == {
                "right_held": 0xF7, "right_released": 0xFF,
                "button1_held": 0xEF, "button1_released": 0xFF,
            }, f"Unexpected synthetic RAM input samples: {ram}"
            assert "right" in right_state["players"][0]["pressed"], right_state
            assert "1" in button1_state["players"][0]["pressed"], button1_state
            assert not released_state["players"][0]["pressed"], released_state
            assert any("-> $F7 " in line for line in right_trace), "No right-button port read observed"
            assert any("-> $EF " in line for line in button1_trace), "No button-1 port read observed"
            report["synthetic_input_verification"] = {
                "port": "$DC",
                "ram_address": "$C000",
                "samples": {key: f"${value:02X}" for key, value in ram.items()},
                "trace_right_reads": len(right_trace),
                "trace_button1_reads": len(button1_trace),
                "assertions": "passed",
            }
            report["checks"]["controller_macro"] = "passed"
            report["checks"]["controller_input_to_ram"] = "passed"
        else:
            report["checks"]["controller_macro"] = "not_run_game_profile_required"
            report["input_state_after_macro"] = client.request("tools/call", {
                "name": "get_input_state", "arguments": {},
            })
            report["trace_after_macro"] = client.request("tools/call", {
                "name": "get_trace_log", "arguments": {"count": 1000},
            })
        client.request("tools/call", {
            "name": "set_trace_log", "arguments": {"enabled": False},
        })
        report["screenshot_sha256"] = sorted(screenshot_hashes)
        report["checks"]["screenshot_call"] = "passed"
        report["checks"]["png_extracted"] = bool(report["screenshots"])
        report["checks"]["screenshot_payloads_deduplicated"] = len(report["screenshots"]) == len(screenshot_hashes)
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
