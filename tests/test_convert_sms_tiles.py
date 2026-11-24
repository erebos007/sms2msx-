import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


CONVERTER = Path(__file__).resolve().parents[1] / "tools/extract/convert_sms_tiles.py"


class ConvertSmsTilesTest(unittest.TestCase):
    def test_plane_order_pixel_order_and_screen4_validation(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "sms.bin"
            output = Path(directory) / "msx2.bin"
            # Original test rows with indices 0,1,2,4,8,15,0,15 and 0,9 alternating.
            source.write_bytes(bytes.fromhex("4525150d") + bytes(28)
                               + bytes.fromhex("55000055") * 8)
            command = [sys.executable, str(CONVERTER), str(source), str(output)]
            result = subprocess.run(command, check=True, capture_output=True)
            packed = bytes.fromhex("01248f0f") + bytes(28) + bytes([9]) * 32
            self.assertEqual(output.read_bytes(), packed)
            report = json.loads(result.stdout)
            self.assertEqual(report["tile_count"], 2)
            self.assertEqual(report["screen4_rows_over_two_colors"], [{"tile": 0, "row": 0}])

            result = subprocess.run([*command, "--require-screen4"], capture_output=True)
            self.assertEqual(result.returncode, 2)
            self.assertIn(b"tile 0, row 0", result.stderr)
            self.assertEqual(output.read_bytes(), packed)

            source.write_bytes(bytes.fromhex("55000055") * 8)
            subprocess.run([*command, "--require-screen4"], check=True, capture_output=True)
            self.assertEqual(output.read_bytes(), bytes([9]) * 32)

            source.write_bytes(b"\x00" * 31)
            result = subprocess.run(command, capture_output=True)
            self.assertEqual(result.returncode, 2)
            self.assertIn(b"32-byte", result.stderr)
