#!/usr/bin/env python3
"""Compile a Chimera movie into a frame-accurate Gearsystem MCP scenario.

The matching core waterbox.config is mandatory. The generated scenario drives
SMS pad buttons only; analog source samples are retained in a sidecar JSON.
Non-pad analog devices and console-level controls are rejected when active,
because Gearsystem's controller_macro API cannot represent them faithfully.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools.chimera_input_inspect import MovieFormatError, inspect_project

BUTTON_RE = re.compile(r"^P([12]) (Up|Down|Left|Right|Button 1|Button 2)$")
BUTTON_MAP = {"Up":"up", "Down":"down", "Left":"left", "Right":"right",
              "Button 1":"1", "Button 2":"2"}


class ConversionError(ValueError):
    pass


def _read_project(path: Path) -> dict[str, Any]:
    with zipfile.ZipFile(path) as archive:
        return json.loads(archive.read("project.json"))


def _machine(config: dict[str, Any], project: dict[str, Any]) -> dict[str, Any]:
    machines = config.get("machines")
    if not isinstance(machines, list):
        raise ConversionError("core config must declare machines[]")
    setting = config.get("machineSetting")
    selected = project.get("settings", {}).get(setting) if isinstance(setting, str) else None
    matches = [m for m in machines if isinstance(m, dict)
               and isinstance(m.get("input"), dict)
               and (not isinstance(m.get("when"), list) or selected in m["when"])]
    if len(matches) != 1:
        raise ConversionError(f"cannot select unique core machine for {setting}={selected!r}")
    return matches[0]


def compile_movie(project_path: Path, core_config_path: Path, game_id: str,
                  scenario_id: str | None = None) -> tuple[dict[str, Any], dict[str, Any]]:
    parsed = inspect_project(project_path, core_config_path, events_only=False)
    project = _read_project(project_path)
    config = json.loads(core_config_path.read_text(encoding="utf-8"))
    machine = _machine(config, project)
    columns = parsed["columns"]
    settings = project.get("settings", {})
    if settings.get("system") != "sms":
        raise ConversionError("this compiler currently targets SMS projects only")
    if len(columns) < 2 or len(columns) > 3:
        raise ConversionError(f"expected console + P1 [+ P2] groups, got {len(columns)}")

    axes_by_name = {a["name"]: a for a in machine["input"].get("axes", [])}
    analog_frames = []
    active_axis_names = set()
    for frame in parsed["frames"]:
        samples = {}
        for group in frame["groups"]:
            for name, data in group["axes"].items():
                samples[name] = data["value"]
                if data["value"] != data.get("neutral", axes_by_name[name].get("neutral", 32768)):
                    active_axis_names.add(name)
        analog_frames.append({"frame": frame["frame"], "axes": samples})

    for port in (1, 2):
        device = settings.get(f"port{port}", "pad")
        relevant = [n for n in active_axis_names if n.startswith(f"P{port} ")]
        if device != "pad" and relevant:
            raise ConversionError(
                f"P{port} is configured as {device!r}, but controller_macro cannot encode "
                f"active analog axes: {', '.join(sorted(relevant))}"
            )

    previous: dict[tuple[int, str], bool] = {}
    transitions: dict[int, list[tuple[int, str, bool]]] = {}
    for frame in parsed["frames"]:
        frame_index = frame["frame"]
        for group_index, group in enumerate(frame["groups"]):
            for name, state in group["buttons"].items():
                pressed = state["pressed"]
                key = (group_index, name)
                if previous.get(key, False) != pressed:
                    if group_index == 0:
                        raise ConversionError(
                            f"frame {frame_index}: active console control {name!r} "
                            "cannot be represented by controller_macro"
                        )
                    match = BUTTON_RE.fullmatch(name)
                    if not match:
                        raise ConversionError(f"frame {frame_index}: unsupported active control {name!r}")
                    player = int(match.group(1))
                    if player != group_index:
                        raise ConversionError(f"column group {group_index} contains mismatched {name!r}")
                    transitions.setdefault(frame_index, []).append(
                        (player, BUTTON_MAP[match.group(2)], pressed))
                previous[key] = pressed

    steps = []
    cursor = 0
    for frame_index in sorted(transitions):
        gap = frame_index - cursor
        if gap:
            steps.append({"type":"wait_frames", "frames":gap,
                          "label":f"advance to Chimera frame {frame_index}"})
        steps.append({
            "type": "capture",
            "label": f"before-input-frame-{frame_index}",
            "frame_boundary": frame_index,
            "video_frame_index": frame_index - 1 if frame_index > 0 else None,
        })
        changes = sorted(transitions[frame_index], key=lambda x:(x[2], x[0], x[1]))
        commands = []
        for player, button, pressed in changes:
            command = {"press" if pressed else "release":button}
            if player != 1:
                command["player"] = player
            commands.append(command)
        steps.append({"type":"macro", "label":f"apply Chimera input at frame {frame_index}",
                      "player":1, "commands":commands})
        cursor = frame_index
    tail = parsed["frame_count"] - cursor
    if tail:
        steps.append({"type":"wait_frames", "frames":tail,
                      "label":"finish terminal input frame range"})
    steps.append({
        "type": "capture",
        "label": "after-final-movie-frame",
        "frame_boundary": parsed["frame_count"],
        "video_frame_index": None,
    })

    source_hash = hashlib.sha256(project_path.read_bytes()).hexdigest()
    scenario = {
        "schema_version":1, "game_id":game_id,
        "scenario_id":scenario_id or f"{game_id}-chimera-import", "version":1,
        "purpose":"Frame-accurate replay compiled from a Chimera TAS movie. Execution is not a gameplay assertion.",
        "frame_alignment":{
            "assumption":"debug_reset leaves the emulator immediately before movie frame 0; wait N advances N frames before applying input at index N",
            "verification":"not yet verified by a Gearsystem replay; compare the frame counter and START01 video checkpoints"
        },
        "source_movie":{
            "filename":project_path.name, "sha256":source_hash,
            "frame_count":parsed["frame_count"],
            "frame_indexing":"zero-based; each input row applies during its indexed frame",
            "core":parsed.get("core"), "system":parsed.get("system")
        },
        "steps":steps
    }
    analog = {
        "format":"Chimera analog input sidecar", "source_movie":scenario["source_movie"],
        "project_settings":settings, "axis_declarations":list(axes_by_name.values()),
        "device_policy":"Raw samples preserved. Active non-pad analog devices are rejected by this compiler.",
        "frames":analog_frames
    }
    return scenario, analog


def main() -> int:
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("project", type=Path)
    ap.add_argument("--core-config", required=True, type=Path)
    ap.add_argument("--game-id", required=True)
    ap.add_argument("--scenario-id")
    ap.add_argument("--output", required=True, type=Path)
    ap.add_argument("--analog-output", type=Path)
    args=ap.parse_args()
    try:
        scenario, analog=compile_movie(args.project,args.core_config,args.game_id,args.scenario_id)
    except (MovieFormatError,ConversionError,OSError,json.JSONDecodeError,zipfile.BadZipFile) as exc:
        print(f"conversion error: {exc}",file=sys.stderr)
        return 2
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(scenario,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    analog_path=args.analog_output or args.output.with_suffix(".analog.json")
    analog_path.parent.mkdir(parents=True,exist_ok=True)
    analog_path.write_text(json.dumps(analog,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    print(json.dumps({"scenario":str(args.output),"analog_sidecar":str(analog_path),
                      "frame_count":scenario["source_movie"]["frame_count"],
                      "scenario_steps":len(scenario["steps"]),
                      "status":"compiled_not_executed"},indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
