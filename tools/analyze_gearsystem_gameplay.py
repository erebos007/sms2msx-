#!/usr/bin/env python3
"""Analyze deterministic Penguin Land player-sprite observations from Gearsystem."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any


PLAYER_PATTERNS = list(range(4, 12))


def player_bbox(report: dict[str, Any], label: str) -> dict[str, Any]:
    step = next((item for item in report.get("steps", []) if item.get("label") == label), None)
    if step is None:
        raise ValueError(f"Missing scenario step: {label}")
    result = step.get("observations", {}).get("list_sprites")
    if not result:
        raise ValueError(f"Missing list_sprites observation at: {label}")
    blocks = result.get("content", [])
    raw = next((block.get("text") for block in blocks if isinstance(block.get("text"), str)), None)
    if raw is None:
        raise ValueError(f"No textual sprite payload at: {label}")
    payload = json.loads(raw)
    sprites = payload.get("sprites", [])
    if len(sprites) < 8:
        raise ValueError(f"Expected at least 8 sprites at {label}, got {len(sprites)}")
    player = sprites[:8]
    patterns = [int(sprite["pattern"]) for sprite in player]
    indices = [int(sprite["index"]) for sprite in player]
    if patterns != PLAYER_PATTERNS or indices != list(range(8)):
        raise ValueError(
            f"Player sprite signature changed at {label}: indices={indices}, patterns={patterns}"
        )
    xs = [int(sprite["x"]) for sprite in player]
    ys = [int(sprite["y"]) for sprite in player]
    bbox = {
        "x": min(xs),
        "y": min(ys),
        "width": max(xs) + 8 - min(xs),
        "height": max(ys) + 8 - min(ys),
    }
    if bbox["width"] != 24 or bbox["height"] != 24:
        raise ValueError(f"Unexpected player sprite bounds at {label}: {bbox}")
    return {"label": label, "bbox": bbox, "sprite_indices": indices, "patterns": patterns, "total_sprites": len(sprites)}


def assertion(name: str, passed: bool, observed: Any, expected: str) -> dict[str, Any]:
    return {
        "id": name,
        "status": "pass" if passed else "fail",
        "expected": expected,
        "observed": observed,
    }


def analyze(controls: dict[str, Any], direction: dict[str, Any]) -> dict[str, Any]:
    c = {
        "button1_baseline": player_bbox(controls, "sprite-list-before-gameplay-button-1"),
        "button1_after_4": player_bbox(controls, "sprite-list-after-gameplay-button-1-4-frames"),
        "button1_after_30": player_bbox(controls, "sprite-list-after-gameplay-button-1-30-frames"),
        "button2_baseline": player_bbox(controls, "sprite-list-before-gameplay-button-2"),
        "button2_after_4": player_bbox(controls, "sprite-list-after-gameplay-button-2-4-frames"),
        "button2_after_30": player_bbox(controls, "sprite-list-after-gameplay-button-2-30-frames"),
    }
    d = {
        "left_baseline": player_bbox(direction, "sprite-list-left-probe-baseline"),
        "left_held": player_bbox(direction, "sprite-list-after-left-30-frames-held"),
        "left_released": player_bbox(direction, "sprite-list-after-left-release-30-frames"),
        "right_baseline": player_bbox(direction, "sprite-list-right-probe-baseline"),
        "right_held": player_bbox(direction, "sprite-list-after-right-30-frames-held"),
        "right_released": player_bbox(direction, "sprite-list-after-right-release-30-frames"),
    }
    cb = {k: v["bbox"] for k, v in c.items()}
    db = {k: v["bbox"] for k, v in d.items()}
    assertions = [
        assertion(
            "player_sprite_cluster_signature",
            all(v["patterns"] == PLAYER_PATTERNS and v["bbox"]["width"] == 24 and v["bbox"]["height"] == 24 for v in [*c.values(), *d.values()]),
            {"patterns": PLAYER_PATTERNS, "bbox_size": [24, 24]},
            "Sprites 0..7 use patterns 4..11 and form a 24x24-pixel bounding box at every checkpoint",
        ),
        assertion(
            "button1_vertical_response",
            cb["button1_after_4"]["y"] < cb["button1_baseline"]["y"]
            and cb["button1_after_30"]["y"] < cb["button1_baseline"]["y"]
            and cb["button1_after_4"]["x"] == cb["button1_baseline"]["x"]
            and cb["button1_after_30"]["x"] == cb["button1_baseline"]["x"],
            {"baseline": cb["button1_baseline"], "after_4_frames": cb["button1_after_4"], "after_30_frames": cb["button1_after_30"]},
            "Button 1 moves the player sprite upward without changing X within 4 and 30 frames",
        ),
        assertion(
            "left_direction",
            db["left_held"]["x"] < db["left_baseline"]["x"],
            {"baseline": db["left_baseline"], "held_30_frames": db["left_held"]},
            "30-frame Left hold decreases player X",
        ),
        assertion(
            "left_release_coasting",
            db["left_released"]["x"] < db["left_held"]["x"],
            {"held_30_frames": db["left_held"], "released_30_frames": db["left_released"]},
            "After Left release, player continues moving left",
        ),
        assertion(
            "right_direction",
            db["right_held"]["x"] > db["right_baseline"]["x"],
            {"baseline": db["right_baseline"], "held_30_frames": db["right_held"]},
            "30-frame Right hold increases player X",
        ),
        assertion(
            "right_release_coasting",
            db["right_released"]["x"] > db["right_held"]["x"],
            {"held_30_frames": db["right_held"], "released_30_frames": db["right_released"]},
            "After Right release, player continues moving right",
        ),
        {
            "id": "button2_dig_terrain_mutation",
            "status": "not_evaluated",
            "expected": "A tile at the target dig coordinate changes after Button 2",
            "observed": {
                "baseline": cb["button2_baseline"],
                "after_4_frames": cb["button2_after_4"],
                "after_30_frames": cb["button2_after_30"],
            },
            "reason": "The current scenario records player sprites but not the relevant terrain/VRAM cell.",
        },
    ]
    failed = any(item["status"] == "fail" for item in assertions)
    unevaluated = any(item["status"] == "not_evaluated" for item in assertions)
    overall = "fail" if failed else "partial" if unevaluated else "pass"
    return {
        "analysis": "penguinland-gameplay-sprite-observations",
        "version": 1,
        "controls_scenario": controls.get("scenario_id"),
        "direction_scenario": direction.get("scenario_id"),
        "player_sprite_signature": {"indices": list(range(8)), "patterns": PLAYER_PATTERNS, "bbox_pixels": [24, 24]},
        "measurements": {"controls": c, "directions": d},
        "assertions": assertions,
        "gameplay_validation": overall,
        "limitations": [
            "Button 2 digging is not asserted until a terrain/VRAM mutation is observed.",
            "Coordinates are frame-sampled emulator sprite coordinates, not cycle-level timing measurements.",
        ],
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--controls-report", required=True, type=Path)
    parser.add_argument("--direction-report", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    result = analyze(json.loads(args.controls_report.read_text()), json.loads(args.direction_report.read_text()))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    return 1 if result["gameplay_validation"] == "fail" else 0


if __name__ == "__main__":
    raise SystemExit(main())
