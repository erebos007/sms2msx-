#!/usr/bin/env python3
"""Generic JSON-driven Gearsystem MCP scenario executor."""
from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import selectors
import subprocess
import time
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
BIN = ROOT / ".tools" / "gearsystem-3.9.25" / "gearsystem"
OUT = Path(os.environ.get("GEARSYSTEM_SCENARIO_ARTIFACT_DIR", "ci-artifacts/gearsystem-scenario")).resolve()


class MCP:
    def __init__(self):
        self.err = (OUT / "stderr.log").open("w", encoding="utf-8")
        self.p = subprocess.Popen(
            [str(BIN), "--mcp-stdio", "--headless", "--portable"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=self.err,
            text=True,
            encoding="utf-8",
            bufsize=1,
        )
        self.sel = selectors.DefaultSelector()
        self.sel.register(self.p.stdout, selectors.EVENT_READ)
        self.i = 1

    def call(self, method, params=None, timeout=30):
        i = self.i
        self.i += 1
        self.p.stdin.write(json.dumps({"jsonrpc": "2.0", "id": i, "method": method, "params": params or {}}) + "\n")
        self.p.stdin.flush()
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            if self.p.poll() is not None:
                raise RuntimeError(f"Gearsystem exited {self.p.returncode}")
            if not self.sel.select(max(0, end - time.monotonic())):
                break
            m = json.loads(self.p.stdout.readline())
            if m.get("id") != i:
                continue
            if "error" in m:
                raise RuntimeError(str(m["error"]))
            r = m.get("result", {})
            if r.get("isError"):
                raise RuntimeError(str(r))
            return r
        raise TimeoutError(method)

    def notify(self, method):
        self.p.stdin.write(json.dumps({"jsonrpc": "2.0", "method": method, "params": {}}) + "\n")
        self.p.stdin.flush()

    def close(self):
        self.sel.close()
        self.p.stdin.close()
        self.p.terminate()
        try:
            self.p.wait(timeout=5)
        except subprocess.TimeoutExpired:
            self.p.kill()
            self.p.wait()
        self.err.close()


def images(value, out, hashes):
    if isinstance(value, dict):
        if value.get("type") == "image" and isinstance(value.get("data"), str):
            try:
                data = base64.b64decode(value["data"])
                if data.startswith(b"\x89PNG\r\n\x1a\n"):
                    digest = hashlib.sha256(data).hexdigest()
                    path = OUT / f"screenshot-{len(out) + 1}.png"
                    path.write_bytes(data)
                    out.append(path.name)
                    hashes.append(digest)
            except Exception:
                pass
        for child in value.values():
            images(child, out, hashes)
    elif isinstance(value, list):
        for child in value:
            images(child, out, hashes)


def tool_call(client, name, arguments=None, timeout=30):
    return client.call(
        "tools/call",
        {"name": name, "arguments": arguments or {}},
        timeout=timeout,
    )


def tool_json(result):
    for block in result.get("content", []):
        raw = block.get("text")
        if isinstance(raw, str):
            try:
                value = json.loads(raw)
                if isinstance(value, dict):
                    return value
            except json.JSONDecodeError:
                continue
    return {}


def normalize_address(value):
    return str(value or "").upper().replace("0X", "").zfill(4)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--scenario", required=True, type=Path)
    parser.add_argument("--rom-metadata", required=True, type=Path)
    args = parser.parse_args()

    OUT.mkdir(parents=True, exist_ok=True)
    scenario = json.loads(args.scenario.read_text())
    metadata = json.loads(args.rom_metadata.read_text())
    if scenario["game_id"] != metadata["game_id"]:
        raise SystemExit("Scenario and staged ROM game_id differ")

    report = {
        "scenario_id": scenario["scenario_id"],
        "version": scenario.get("version", 1),
        "game_id": metadata["game_id"],
        "rom": metadata,
        "steps": [],
        "screenshots": [],
        "emulated_frames_stepped": 0,
        "debug_frames_requested": 0,
        "status": "running",
        "gameplay_validation": "not_evaluated",
        "assertions": [],
    }
    client = MCP()
    try:
        init = client.call(
            "initialize",
            {
                "protocolVersion": "2025-06-18",
                "capabilities": {},
                "clientInfo": {"name": "sms2msx-scenario-runner", "version": "0.2"},
            },
        )
        report["server_info"] = init.get("serverInfo", {})
        client.notify("notifications/initialized")
        tools = {item["name"] for item in client.call("tools/list").get("tools", [])}
        report["tool_count"] = len(tools)
        required = {"load_media", "debug_reset", "debug_step_frame", "controller_macro", "get_screenshot"}
        if not required <= tools:
            raise RuntimeError(f"Missing MCP tools: {sorted(required - tools)}")

        rom = Path(os.environ["GEARSYSTEM_TEST_ROM"]).resolve()
        tool_call(client, "load_media", {"file_path": str(rom)})
        tool_call(client, "debug_reset")
        hashes = []

        for index, step in enumerate(scenario["steps"], 1):
            kind = step["type"]
            entry = {"index": index, "type": kind, "label": step.get("label", "")}
            for field in ("frame_boundary", "video_frame_index"):
                if field in step:
                    entry[field] = step[field]

            if kind == "reset":
                entry["result"] = tool_call(client, "debug_reset")
            elif kind == "wait_frames":
                frames = int(step["frames"])
                entry["result"] = tool_call(
                    client, "debug_step_frame", {"frames": frames, "mode": "sync"}
                )
                report["emulated_frames_stepped"] += frames
            elif kind == "macro":
                commands = step["commands"]
                entry["result"] = tool_call(
                    client,
                    "controller_macro",
                    {"player": step.get("player", 1), "commands": commands},
                )
                report["emulated_frames_stepped"] += sum(
                    command.get("wait", 0) + (1 if "tap" in command else 0)
                    for command in commands
                )
            elif kind == "observe":
                entry["observations"] = {}
                for name in step["tools"]:
                    if name not in tools:
                        raise RuntimeError(f"Unavailable observation tool: {name}")
                    arguments = step.get("arguments", {}).get(name, {})
                    entry["observations"][name] = tool_call(client, name, arguments)
                    if name == "debug_step_frame":
                        requested = int(arguments.get("frames", 1))
                        report["debug_frames_requested"] += requested
                        entry["debug_frames_requested"] = entry.get("debug_frames_requested", 0) + requested
            elif kind == "continue_until_breakpoint":
                if "debug_continue" not in tools or "debug_get_status" not in tools:
                    raise RuntimeError("Gearsystem lacks debug_continue/debug_get_status")
                stop_on_any = bool(step.get("stop_on_any_breakpoint", False))
                target = normalize_address(step.get("address", ""))
                timeout_seconds = float(step.get("timeout_seconds", 12))
                poll_interval = float(step.get("poll_interval_seconds", 0.1))
                if target:
                    entry["target_address"] = target
                entry["stop_on_any_breakpoint"] = stop_on_any
                entry["reached"] = False
                entry["poll_count"] = 0
                press_button = step.get("press_button")
                button_pressed = False
                button_released = False
                if press_button:
                    if "controller_button" not in tools:
                        raise RuntimeError("Gearsystem lacks controller_button")
                    player = int(press_button.get("player", 1))
                    button = press_button["button"]
                    entry["button_press_result"] = tool_call(
                        client, "controller_button",
                        {"player": player, "button": button, "action": "press"},
                        timeout=5,
                    )
                    button_pressed = True
                release_after = float(step.get("release_button_after_seconds", 0.1))
                try:
                    entry["continue_result"] = tool_call(client, "debug_continue", timeout=5)
                    started = time.monotonic()
                    deadline = started + timeout_seconds
                    while time.monotonic() < deadline:
                        if button_pressed and not button_released and time.monotonic() - started >= release_after:
                            entry["button_release_result"] = tool_call(
                                client, "controller_button",
                                {"player": player, "button": button, "action": "release"},
                                timeout=5,
                            )
                            button_released = True
                        time.sleep(poll_interval)
                        status_result = tool_call(client, "debug_get_status", timeout=3)
                        status = tool_json(status_result)
                        raw_pc = status.get("pc", status.get("PC"))
                        pc = normalize_address(raw_pc) if raw_pc is not None else ""
                        entry["last_debug_status"] = status
                        entry["poll_count"] += 1
                        if status.get("at_breakpoint") and (stop_on_any or raw_pc is None or pc == target):
                            entry["reached"] = True
                            break
                        if status.get("paused") and (stop_on_any or pc == target):
                            entry["reached"] = True
                            break
                        if status.get("paused") and not status.get("at_breakpoint"):
                            break
                    if button_pressed and not button_released:
                        entry["button_release_result"] = tool_call(
                            client, "controller_button",
                            {"player": player, "button": button, "action": "release"},
                            timeout=5,
                        )
                        button_released = True
                    if not entry["reached"]:
                        entry["pause_result"] = tool_call(client, "debug_pause", timeout=5)
                except Exception as probe_error:
                    entry["probe_error"] = repr(probe_error)
                    if button_pressed and not button_released:
                        try:
                            entry["button_release_result"] = tool_call(
                                client, "controller_button",
                                {"player": player, "button": button, "action": "release"},
                                timeout=5,
                            )
                            button_released = True
                        except Exception as release_error:
                            entry["button_release_error"] = repr(release_error)
                    try:
                        entry["pause_result"] = tool_call(client, "debug_pause", timeout=5)
                    except Exception as pause_error:
                        entry["pause_error"] = repr(pause_error)

                entry["observations"] = {}
                for name in step.get(
                    "tools",
                    ["debug_get_status", "get_z80_status", "get_disassembly", "get_trace_log"],
                ):
                    if name not in tools:
                        entry["observations"][name] = {"unavailable": True}
                        continue
                    arguments = step.get("arguments", {}).get(name, {})
                    entry["observations"][name] = tool_call(client, name, arguments)

                if entry["reached"] and step.get("step_over", False):
                    z80 = tool_json(entry["observations"].get("get_z80_status", {}))
                    pc = normalize_address(z80.get("PC", ""))
                    hl = normalize_address(z80.get("HL", ""))
                    entry["pre_step_pc"] = pc
                    entry["pre_step_hl"] = hl
                    expected_hl = normalize_address(step.get("expected_hl", ""))
                    if pc == target and (not expected_hl.strip("0") or hl == expected_hl):
                        entry["step_over_result"] = tool_call(client, "debug_step_over", timeout=10)
                        entry["post_step_observations"] = {}
                        for name in step.get("post_step_tools", ["debug_get_status", "get_z80_status", "get_trace_log"]):
                            if name in tools:
                                arguments = step.get("post_step_arguments", {}).get(name, {})
                                entry["post_step_observations"][name] = tool_call(client, name, arguments)
                    else:
                        entry["step_over_skipped"] = "PC/HL did not match the expected call site state"
            elif kind == "capture":
                shot = tool_call(client, "get_screenshot")
                before = len(report["screenshots"])
                images(shot, report["screenshots"], hashes)
                entry["screenshot_files"] = report["screenshots"][before:]
                if not entry["screenshot_files"]:
                    raise RuntimeError(f"No PNG at checkpoint {entry['label']}")
            else:
                raise ValueError(f"Unknown scenario step type: {kind}")

            report["steps"].append(entry)

        report["screenshot_sha256"] = hashes
        report["status"] = "execution_completed"
        (OUT / "report.json").write_text(json.dumps(report, indent=2) + "\n")
        print(json.dumps(report, indent=2))
        return 0
    except Exception as error:
        report["status"] = "execution_failed"
        report["error"] = repr(error)
        (OUT / "report.json").write_text(json.dumps(report, indent=2) + "\n")
        raise
    finally:
        client.close()


if __name__ == "__main__":
    raise SystemExit(main())
