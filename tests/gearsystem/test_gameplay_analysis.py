import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from analyze_gearsystem_gameplay import analyze


def sprite_payload(x, y):
    positions = [
        (x, y), (x + 8, y), (x + 16, y),
        (x, y + 8), (x + 8, y + 8), (x + 16, y + 8),
        (x, y + 16), (x + 8, y + 16),
    ]
    return {
        "sprites": [
            {"index": i, "pattern": 4 + i, "x": sx, "y": sy}
            for i, (sx, sy) in enumerate(positions)
        ] + [{"index": 8, "pattern": 20, "x": 200, "y": 100}],
    }


def report(scenario_id, checkpoints):
    steps = []
    for label, (x, y) in checkpoints.items():
        steps.append({
            "label": label,
            "observations": {
                "list_sprites": {
                    "content": [{"type": "text", "text": json.dumps(sprite_payload(x, y))}]
                }
            },
        })
    return {"scenario_id": scenario_id, "steps": steps}


class GameplayAnalysisTests(unittest.TestCase):
    def setUp(self):
        self.controls = report("controls", {
            "sprite-list-before-gameplay-button-1": (124, 57),
            "sprite-list-after-gameplay-button-1-4-frames": (124, 51),
            "sprite-list-after-gameplay-button-1-30-frames": (124, 51),
            "sprite-list-before-gameplay-button-2": (124, 57),
            "sprite-list-after-gameplay-button-2-4-frames": (124, 57),
            "sprite-list-after-gameplay-button-2-30-frames": (124, 57),
        })
        self.direction = report("direction", {
            "sprite-list-left-probe-baseline": (124, 57),
            "sprite-list-after-left-30-frames-held": (102, 57),
            "sprite-list-after-left-release-30-frames": (94, 57),
            "sprite-list-right-probe-baseline": (124, 57),
            "sprite-list-after-right-30-frames-held": (145, 57),
            "sprite-list-after-right-release-30-frames": (154, 57),
        })

    def test_observed_controls_and_coasting_are_partial_pass(self):
        result = analyze(self.controls, self.direction)
        self.assertEqual(result["gameplay_validation"], "partial")
        statuses = {item["id"]: item["status"] for item in result["assertions"]}
        self.assertEqual(statuses["button1_vertical_response"], "pass")
        self.assertEqual(statuses["left_direction"], "pass")
        self.assertEqual(statuses["left_release_coasting"], "pass")
        self.assertEqual(statuses["right_direction"], "pass")
        self.assertEqual(statuses["right_release_coasting"], "pass")
        self.assertEqual(statuses["button2_dig_terrain_mutation"], "not_evaluated")

    def test_reversed_direction_fails(self):
        self.direction["steps"][1]["observations"]["list_sprites"]["content"][0]["text"] = json.dumps(sprite_payload(130, 57))
        result = analyze(self.controls, self.direction)
        self.assertEqual(result["gameplay_validation"], "fail")
        self.assertEqual(
            next(x for x in result["assertions"] if x["id"] == "left_direction")["status"],
            "fail",
        )

    def test_missing_player_sprite_signature_is_rejected(self):
        self.controls["steps"][0]["observations"]["list_sprites"]["content"][0]["text"] = json.dumps({"sprites": []})
        with self.assertRaises(ValueError):
            analyze(self.controls, self.direction)


if __name__ == "__main__":
    unittest.main()
