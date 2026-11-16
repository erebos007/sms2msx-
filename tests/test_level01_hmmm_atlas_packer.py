import importlib.util
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "extract" / "pack_level01_hmmm_atlas.py"
SPEC = importlib.util.spec_from_file_location("pack_level01_hmmm_atlas", SCRIPT)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class Level01HMMMAtlasPackerTests(unittest.TestCase):
    def test_compact_to_atlas_round_trip(self):
        compact = bytes((i * 37 + 11) & 0xFF for i in range(MODULE.COMPACT_SIZE))
        atlas = MODULE.pack_atlas(compact)
        self.assertEqual(len(atlas), 6144)
        self.assertEqual(MODULE.unpack_atlas(atlas), compact)

    def test_full_scanline_stride_and_right_half_padding(self):
        compact = bytes([0xA5]) * MODULE.COMPACT_SIZE
        atlas = MODULE.pack_atlas(compact)
        for y in range(48):
            self.assertEqual(atlas[y * 128 + 64:(y + 1) * 128], bytes(64))

    def test_six_unused_tile_slots_are_zero(self):
        compact = bytes([0x5A]) * MODULE.COMPACT_SIZE
        atlas = MODULE.pack_atlas(compact)
        for pattern_id in range(90, 96):
            tile_x = pattern_id % 16
            tile_y = pattern_id // 16
            for row in range(8):
                start = (tile_y * 8 + row) * 128 + tile_x * 4
                self.assertEqual(atlas[start:start + 4], bytes(4))

    def test_rejects_wrong_input_sizes(self):
        with self.assertRaises(ValueError):
            MODULE.pack_atlas(b"short")
        with self.assertRaises(ValueError):
            MODULE.unpack_atlas(b"short")


if __name__ == "__main__":
    unittest.main()
