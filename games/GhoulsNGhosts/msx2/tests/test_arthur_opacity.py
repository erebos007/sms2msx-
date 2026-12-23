"""Synthetic SMS pose descriptor: coverage is independent of quantized inks."""
import struct
import sys
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(HERE), str(HERE.parent), str(HERE.parents[2] / "tools")]
from wide import player_record


def fixture(pose, row, base, accent=0, accent_ink=0):
    rom = bytearray(0x10000)
    p, q, start = 0x3000, 0x3100, 0x8000
    struct.pack_into("<H", rom, 0x3A7B + 2 * pose, p)
    struct.pack_into("<HB", rom, 0x3D6D + 4 * pose, start, 2)
    struct.pack_into("<H", rom, p, q)
    rom[q:q + 3] = bytes([1, 0, 0])
    struct.pack_into("<H", rom, start, 64)
    planes = bytes(sum(((v >> n) & 1) << (7 - x) for x, v in enumerate(row))
                   for n in range(4))
    rom[start + 2:start + 66] = planes * 16
    cart = bytearray(rom)
    cart[start + 2:start + 66] = (bytes([base]) * 16 + bytes(16)
                                 + bytes([2 | (accent_ink << 4)]) * 16
                                 + bytes([accent]) * 16)
    return cart, rom


def pixels(record, mirror):
    count = record[1]
    result = {}
    for i in range(count):
        y, x = struct.unpack_from("bb", record, 2 + i * 2)
        x += -8 if mirror else 0
        start = 2 + 2 * count + 32 * i
        for r in range(16):
            c = record[2 + 34 * count + 16 * i + r]
            mask = record[start + r] * 256 + record[start + 16 + r]
            for k in range(16):
                if mask & (0x8000 >> k):
                    assert 0 < c < 16
                    assert (x + k, y + r) not in result
                    result[x + k, y + r] = c
    return result


class ArthurOpacity(unittest.TestCase):
    def test_original_coverage(self):
        # Index 1 is an opaque contour. Converted base drops it; the
        # deliberately spurious accent on source index 0 must also disappear.
        row = [0, 1, 1, 2, 2, 2, 0, 1]
        for pose in (0, 63, 64, 69, 70, 71, 74):
            for mirror in (False, True):
                with self.subTest(pose=pose, mirror=mirror):
                    cart, rom = fixture(pose, row, 0x1C, 0x80, 14)
                    actual = pixels(player_record(cart, rom, pose, mirror, False), mirror)
                    expected = {(-1 - x if mirror else x, y)
                                for x, v in enumerate(row) if v for y in range(16)}
                    self.assertEqual(set(actual), expected)
                    for x, v in enumerate(row):
                        if v == 1:
                            self.assertEqual(actual[-1 - x if mirror else x, 0], 12)

    def test_missing_quantized_fill(self):
        row = [0, 2, 2, 0, 2, 0, 0, 0]
        cart, rom = fixture(0, row, 0)
        actual = pixels(player_record(cart, rom, 0, False, False), False)
        self.assertEqual(actual, {(x, y): 12 for x in (1, 2, 4) for y in range(16)})

    def test_native_indices_unchanged(self):
        row = [0, 1, 1, 2, 2, 2, 0, 1]
        cart, rom = fixture(0, row, 0)
        actual = pixels(player_record(cart, rom, 0, False, True), False)
        self.assertEqual(actual, {(x, y): v for x, v in enumerate(row) if v for y in range(16)})


if __name__ == "__main__":
    unittest.main()
