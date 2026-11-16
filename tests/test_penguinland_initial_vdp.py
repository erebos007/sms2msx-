import importlib.util
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "extract" / "penguinland_initial_vdp.py"
SPEC = importlib.util.spec_from_file_location("penguinland_initial_vdp", SCRIPT)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class InitialVDPExtractionTests(unittest.TestCase):
    def test_banked_cpu_address_mapping(self):
        self.assertEqual(MODULE.cpu_to_physical(6, 0x80DC), 0x180DC)
        self.assertEqual(MODULE.cpu_to_physical(6, 0x963C), 0x1963C)
        self.assertEqual(MODULE.cpu_to_physical(7, 0xA290), 0x1E290)
        self.assertEqual(MODULE.cpu_to_physical(7, 0xBCC0), 0x1FCC0)
        self.assertEqual(MODULE.cpu_to_physical(1, 0x45E2), 0x045E2)

    def test_bank_zero_fixed_address_and_cram_destination(self):
        # The fixed 0000h..3FFFh window maps directly to physical bank 0.
        initial_cram = next(block for block in MODULE.BLOCKS if block[0] == "initial_cram.bin")
        self.assertEqual(initial_cram[3], 0x1E6E)
        # CRAM address zero is not a VRAM destination.
        self.assertIsNone(initial_cram[5])
        for name, expected in (
            ("palette_0492.bin", 0x0492),
            ("palette_1CB0.bin", 0x1CB0),
            ("palette_209A.bin", 0x209A),
            ("palette_3B67.bin", 0x3B67),
            ("palette_45E2.bin", 0x45E2),
        ):
            block = next(item for item in MODULE.BLOCKS if item[0] == name)
            self.assertEqual(block[3], expected)
        banked = next(block for block in MODULE.BLOCKS if block[0] == "palette_45E2.bin")
        mapping_note = MODULE.BANKED_CRAM_MAPPING_NOTES["palette_45E2.bin"]
        self.assertEqual(mapping_note["confidence"], "high_runtime_mapping_confirmed")
        self.assertEqual(mapping_note["page1_mapper_segments_8k"], ["02", "03"])
        self.assertIn("call", mapping_note["runtime_confirmation"])

    def test_rejects_invalid_bank_or_window(self):
        with self.assertRaises(ValueError):
            MODULE.cpu_to_physical(8, 0x8000)
        with self.assertRaises(ValueError):
            MODULE.cpu_to_physical(6, 0x2000)

    def test_manifest_verification(self):
        expected = {
            "source_rom": {"filename": "original.sms", "sha256": "abc"},
            "blocks": [{"sha256": "def"}],
            "unresolved_cram_sources": [{"physical_rom_offset": None}],
            "initial_name_table_analysis": {"entry_count": 768},
            "partial_vram_image": {"sha256": "123"},
        }
        actual = dict(expected)
        actual["source_rom"] = {"filename": "input.sms", "sha256": "abc"}
        MODULE.verify_manifest(actual, expected)
        changed = dict(actual)
        changed["unresolved_cram_sources"] = [{"physical_rom_offset": "0x45E2"}]
        with self.assertRaises(SystemExit):
            MODULE.verify_manifest(changed, expected)

    def test_name_table_summary(self):
        import struct
        words = [256] * 768
        words[0] |= 0x0200
        words[1] |= 0x0400
        result = MODULE.inspect_name_table(struct.pack("<768H", *words))
        self.assertEqual(result["entry_count"], 768)
        self.assertEqual(result["unique_pattern_ids"], 1)
        self.assertEqual(result["minimum_pattern_id"], 256)
        self.assertEqual(result["maximum_pattern_id"], 256)
        self.assertEqual(result["hflip_entries"], 1)
        self.assertEqual(result["vflip_entries"], 1)
        self.assertEqual(result["palette_bit_entries"], 0)
        self.assertEqual(result["priority_bit_entries"], 0)


if __name__ == "__main__":
    unittest.main()
