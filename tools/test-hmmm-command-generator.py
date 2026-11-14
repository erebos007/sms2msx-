#!/usr/bin/env python3
"""Host-side structural regression tests for the SCREEN 5 HMMM band generator."""
from __future__ import annotations

import importlib.util
import struct
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
SPEC = importlib.util.spec_from_file_location(
    "hmmm_band_generator", HERE / "generate-hmmm-command-band.py"
)
assert SPEC and SPEC.loader
GENERATOR = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(GENERATOR)


def synthetic_tilemap() -> bytes:
    entries = bytearray()
    for y in range(GENERATOR.HEIGHT):
        for x in range(GENERATOR.WIDTH):
            pattern_id = (y * GENERATOR.WIDTH + x) % 90
            metadata = 0x1000 if (x + y) & 1 else 0
            entries.extend(struct.pack("<H", pattern_id | metadata))
    return bytes(entries)


class HmmmBandGeneratorTests(unittest.TestCase):
    def test_all_55_bands_have_exact_record_geometry_and_coverage(self) -> None:
        tilemap = synthetic_tilemap()
        full_stream = bytearray()

        for band in range(GENERATOR.BANDS):
            output = GENERATOR.generate_band(tilemap, band)
            self.assertEqual(len(output), 64 * 15)
            full_stream.extend(output)

            covered: set[tuple[int, int]] = set()
            for index in range(64):
                row, tile_x = divmod(index, GENERATOR.WIDTH)
                offset = index * GENERATOR.RECORD_SIZE
                sx, sy, dx, dy, nx, ny, color, arg, command = struct.unpack_from(
                    "<HHHHHHBBB", output, offset
                )

                raw_id = struct.unpack_from(
                    "<H", tilemap, ((band * 2 + row) * GENERATOR.WIDTH + tile_x) * 2
                )[0]
                pattern_id = raw_id & 0x0FFF
                self.assertEqual(sx, (pattern_id & 15) * 8)
                self.assertEqual(sy, 256 + (pattern_id >> 4) * 8)
                self.assertEqual(dx, tile_x * 8)
                self.assertEqual(dy, (band & 15) * 16 + row * 8)
                self.assertEqual((nx, ny, color, arg, command), (8, 8, 0, 0, 0xD0))
                self.assertLessEqual(sx + nx, 128)
                self.assertGreaterEqual(sy, 256)
                self.assertLessEqual(sy + ny, 304)

                for y in range(dy, dy + ny):
                    for x in range(dx, dx + nx):
                        self.assertNotIn((x, y), covered)
                        covered.add((x, y))

            self.assertEqual(len(covered), 256 * 16)
            self.assertEqual(min(y for _, y in covered), (band & 15) * 16)
            self.assertEqual(max(y for _, y in covered), (band & 15) * 16 + 15)

        self.assertEqual(len(full_stream), 55 * 64 * 15)

    def test_bit_12_metadata_does_not_change_pattern_index(self) -> None:
        plain = bytes(GENERATOR.WIDTH * GENERATOR.HEIGHT * 2)
        tagged = bytearray(plain)
        for offset in range(0, len(tagged), 2):
            tagged[offset + 1] |= 0x10
        self.assertEqual(
            GENERATOR.generate_band(plain, 0),
            GENERATOR.generate_band(bytes(tagged), 0),
        )

    def test_invalid_band_is_rejected(self) -> None:
        tilemap = synthetic_tilemap()
        for band in (-1, GENERATOR.BANDS):
            with self.assertRaises(ValueError):
                GENERATOR.generate_band(tilemap, band)

    def test_invalid_tilemap_size_is_rejected(self) -> None:
        with self.assertRaises(ValueError):
            GENERATOR.generate_band(b"short", 0)

    def test_pattern_index_outside_atlas_is_rejected(self) -> None:
        tilemap = bytearray(synthetic_tilemap())
        struct.pack_into("<H", tilemap, 0, 90)
        with self.assertRaises(ValueError):
            GENERATOR.generate_band(bytes(tilemap), 0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
