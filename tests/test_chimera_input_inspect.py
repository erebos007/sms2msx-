import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from tools.chimera_input_inspect import MovieFormatError, inspect_project


class ChimeraInputInspectTests(unittest.TestCase):
    def project(self, root, columns, rows):
        path = root / "sample.chimeraProject"
        with zipfile.ZipFile(path, "w") as archive:
            archive.writestr("project.json", json.dumps({
                "settings": {"system": "sms"}, "inputs": {"columns": columns}}))
            archive.writestr("input.input", "\n".join(rows) + "\n")
        return path

    def core(self, root):
        path = root / "waterbox.config"
        path.write_text(json.dumps({
            "machineSetting": "system",
            "machines": [{
                "id": "SMS", "when": ["sms"],
                "input": {"axes": [
                    {"name": "P1 X", "min": 0, "max": 65535, "neutral": 32768},
                    {"name": "P1 Y", "min": 0, "max": 65535, "neutral": 32768}],
                    "buttons": ["P1 Button 1", "P1 Button 2"]}}]}), encoding="utf-8")
        return path

    def test_axes_and_press_release_transitions(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            p = self.project(root, [["Power"], ["P1 X", "P1 Y", "P1 Button 1", "P1 Button 2"]],
                             ["|.| 32768,0,..|", "|.| 123, -4,1.|", "|.| 123,-4,..|"])
            data = inspect_project(p, self.core(root), events_only=True)
            self.assertEqual(data["frame_count"], 3)
            self.assertEqual(data["button_transitions"], [
                {"frame": 1, "group": 1, "control": "P1 Button 1", "pressed": True, "raw": "1"},
                {"frame": 2, "group": 1, "control": "P1 Button 1", "pressed": False, "raw": "."}])

    def test_comma_button_mnemonic_is_not_an_axis_delimiter(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            p = self.project(root, [["P1 X", "P1 Button"]], ["|100,,|"])
            c = root / "core.json"
            c.write_text(json.dumps({"input": {
                "axes": [{"name": "P1 X", "min": 0, "max": 65535, "neutral": 32768}],
                "buttons": ["P1 Button"]}}), encoding="utf-8")
            self.assertEqual(inspect_project(p, c, True)["button_transitions"][0]["raw"], ",")

    def test_rejects_button_width_mismatch(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            p = self.project(root, [["P1 Button 1", "P1 Button 2"]], ["|1|"])
            with self.assertRaises(MovieFormatError):
                inspect_project(p, self.core(root))

    def test_rejects_non_numeric_axis(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            p = self.project(root, [["P1 X", "P1 Button"]], ["|bad,1|"])
            c = root / "core.json"
            c.write_text(json.dumps({"input": {
                "axes": [{"name": "P1 X", "min": 0, "max": 65535, "neutral": 32768}]}}),
                encoding="utf-8")
            with self.assertRaises(MovieFormatError):
                inspect_project(p, c)


if __name__ == "__main__":
    unittest.main()
