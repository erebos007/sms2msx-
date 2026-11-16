#!/usr/bin/env python3
"""Inspect a Chimera project using its matching core waterbox.config.

The project names columns but does not distinguish axes from buttons.
Axes are signed decimal fields followed by commas; buttons occupy one byte:
'.' is released and any other byte is pressed. Mnemonics are not semantic IDs.
"""
from __future__ import annotations
import argparse
import json
import re
import sys
import zipfile
from pathlib import Path

_AXIS = re.compile(r" *[+-]?[0-9]+\Z")


class MovieFormatError(ValueError):
    pass


def _json(path: Path) -> dict:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise MovieFormatError(f"cannot read JSON {path}: {exc}") from exc
    if not isinstance(value, dict):
        raise MovieFormatError(f"{path}: expected JSON object")
    return value


def _project(path: Path):
    try:
        with zipfile.ZipFile(path) as archive:
            members = set(archive.namelist())
            if not {"project.json", "input.input"} <= members:
                raise MovieFormatError("archive must contain project.json and input.input")
            project = json.loads(archive.read("project.json"))
            text = archive.read("input.input").decode("utf-8")
    except (OSError, zipfile.BadZipFile, UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise MovieFormatError(f"cannot read Chimera project: {exc}") from exc
    inputs = project.get("inputs") if isinstance(project, dict) else None
    columns = inputs.get("columns") if isinstance(inputs, dict) else None
    if not isinstance(columns, list) or not columns or any(
        not isinstance(g, list) or any(not isinstance(n, str) for n in g) for g in columns
    ):
        raise MovieFormatError("project.json inputs.columns missing or malformed")
    rows = text.splitlines()
    if not rows:
        raise MovieFormatError("input.input has no rows")
    return project, rows


def _machine(config: dict, project: dict):
    machines = config.get("machines")
    if not isinstance(machines, list):
        if isinstance(config.get("input"), dict):
            return {"id": "default", "input": config["input"]}
        raise MovieFormatError("core config has no machines[] or input")
    setting = config.get("machineSetting")
    value = project.get("settings", {}).get(setting) if isinstance(setting, str) else None
    found = [m for m in machines if isinstance(m, dict) and isinstance(m.get("input"), dict)
             and (not isinstance(m.get("when"), list) or value in m["when"])]
    if len(found) != 1:
        raise MovieFormatError(f"cannot select one core machine for {setting}={value!r}")
    return found[0]


def _group(payload: str, names: list[str], axes: dict, frame: int, group: int):
    axis_names = [n for n in names if n in axes]
    button_names = [n for n in names if n not in axes]
    if names != axis_names + button_names:
        raise MovieFormatError(f"frame {frame}, group {group}: axes must precede buttons")
    cursor = 0
    parsed_axes = {}
    for name in axis_names:
        end = payload.find(",", cursor)
        if end < 0:
            raise MovieFormatError(f"frame {frame}, group {group}: missing comma after {name}")
        raw = payload[cursor:end]
        if not _AXIS.fullmatch(raw):
            raise MovieFormatError(f"frame {frame}, group {group}, axis {name}: {raw!r}")
        decl = axes[name]
        parsed_axes[name] = {"value": int(raw.strip()), "min": decl.get("min"),
                             "max": decl.get("max"), "neutral": decl.get("neutral")}
        cursor = end + 1
    mask = payload[cursor:]
    if len(mask) != len(button_names):
        raise MovieFormatError(f"frame {frame}, group {group}: button-width mismatch")
    buttons = {n: {"pressed": c != ".", "raw": c} for n, c in zip(button_names, mask)}
    return {"axes": parsed_axes, "buttons": buttons}


def inspect_project(project_path: Path, core_config_path: Path, events_only: bool = False):
    project, rows = _project(project_path)
    config = _json(core_config_path)
    machine = _machine(config, project)
    declarations = machine.get("input", {}).get("axes", [])
    if not isinstance(declarations, list):
        raise MovieFormatError("core input.axes must be a list")
    axes = {}
    for axis in declarations:
        if not isinstance(axis, dict) or not isinstance(axis.get("name"), str):
            raise MovieFormatError("every axis declaration needs a name")
        axes[axis["name"]] = axis
    columns = project["inputs"]["columns"]
    frames = []
    for frame, line in enumerate(rows):
        if not line.startswith("|") or not line.endswith("|"):
            raise MovieFormatError(f"frame {frame}: missing outer delimiters")
        groups = line[1:-1].split("|")
        if len(groups) != len(columns):
            raise MovieFormatError(f"frame {frame}: input group count mismatch")
        frames.append([_group(p, n, axes, frame, i)
                       for i, (p, n) in enumerate(zip(groups, columns))])
    output = {"format": "Chimera input.input",
              "frame_indexing": "zero-based input-line index",
              "frame_count": len(rows), "core": project.get("core"),
              "machine": machine.get("id"),
              "system": project.get("settings", {}).get("system"),
              "columns": columns}
    if events_only:
        events, previous = [], {}
        for frame, groups in enumerate(frames):
            for gi, group in enumerate(groups):
                for name, state in group["buttons"].items():
                    key, pressed = (gi, name), state["pressed"]
                    if previous.get(key, False) != pressed:
                        events.append({"frame": frame, "group": gi, "control": name,
                                       "pressed": pressed, "raw": state["raw"]})
                    previous[key] = pressed
        output["button_transitions"] = events
    else:
        output["frames"] = [{"frame": i, "groups": row} for i, row in enumerate(frames)]
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("--core-config", required=True, type=Path,
                        help="matching core waterbox.config JSON")
    parser.add_argument("--events-only", action="store_true")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    try:
        result = inspect_project(args.project, args.core_config, args.events_only)
    except MovieFormatError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2
    text = json.dumps(result, indent=2, ensure_ascii=False) + "\n"
    if args.output:
        args.output.write_text(text, encoding="utf-8")
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
