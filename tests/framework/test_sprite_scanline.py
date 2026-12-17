"""Independent host qualification; no game ROM, emulator or private assets."""
import random
import unittest
from sprite_scanline import admitted, blocked_rows


def raster(entries, height, limit):
    """Independent oracle: expand each sprite to rows, then fill slots."""
    rows = [[] for _ in range(256)]
    for i, (sy, _, _, _) in enumerate(entries):
        top = (sy + 1) & 255
        for offset in range(height):
            row = rows[(top + offset) & 255]
            if len(row) < limit:
                row.append(i)
    return [tuple(row) for row in rows]


class ScanlineTests(unittest.TestCase):
    def test_priority_and_empty_mask_slots(self):
        sat = [(31, 8*i, 4*i, 0) for i in range(10)]
        self.assertEqual(admitted(sat, 32), tuple(range(8)))
        self.assertEqual(admitted(sat, 47), tuple(range(8)))
        self.assertEqual(admitted(sat, 48), ())
        self.assertEqual(blocked_rows(sat, 8, bytes([255]*16), bytes([1]*16)), tuple(range(16)))
        self.assertEqual(blocked_rows(sat, 8, bytes(16), bytes([1]*16)), ())
        self.assertEqual(blocked_rows(sat, 8, bytes([255]*16), bytes([0x80]*16)), ())
        self.assertEqual(blocked_rows(sat, 7, bytes([255]*16), bytes([1]*16)), ())

    def test_wrap_and_active_height(self):
        sat = [(250, 0, 0, 0)]*9
        for y in (251, 255, 0, 10):
            self.assertEqual(admitted(sat, y), tuple(range(8)))
        for y in (11, 250):
            self.assertEqual(admitted(sat, y), ())
        self.assertEqual(blocked_rows(sat, 8, [255]*16, [1]*16), tuple(range(5,16)))
        sat = [(189, 0, 0, 0)]*9
        self.assertEqual(blocked_rows(sat, 8, [1]*16, [1]*16), (0,1))
        self.assertEqual(blocked_rows(sat, 8, [1]*16, [1]*16, 212), tuple(range(16)))

    def test_sparse_masks_and_sct_low_nibble(self):
        sat = [(63,0,0,0)]*9
        self.assertEqual(blocked_rows(sat, 8, [0,1,1,1], [1,0,0x82,0x40]), (2,))

    def test_exhaustive_single_sprite_y(self):
        for sy in range(256):
            # API consumes parsed entries (caller strips D8 terminator).
            if sy == 216:
                continue
            sat = [(sy,0,0,0)]
            expected = raster(sat, 16, 8)
            self.assertEqual([admitted(sat,y) for y in range(256)], expected)

    def test_randomized_independent_raster(self):
        rng = random.Random(9938)
        for _ in range(400):
            n = rng.randrange(33)
            sat = [(rng.choice([y for y in range(256) if y != 216]), rng.randrange(256), 4*i, 0)
                   for i in range(n)]
            height = rng.choice((8,16,32))
            limit = rng.choice((4,8))
            expected = raster(sat,height,limit)
            self.assertEqual([admitted(sat,y,height,limit) for y in range(256)], expected)
            if n:
                # blocked_rows is specifically 16x16, first eight.
                expected = raster(sat,16,8)
                idx = rng.randrange(n)
                mask = [rng.randrange(2) for _ in range(16)]
                inks = [rng.randrange(256) for _ in range(16)]
                active = rng.choice((192,212))
                top = (sat[idx][0]+1)&255
                want = tuple(r for r in range(16) if mask[r] and inks[r]&15
                             and (top+r)&255 < active and idx not in expected[(top+r)&255])
                self.assertEqual(blocked_rows(sat,idx,mask,inks,active), want)


if __name__ == '__main__':
    unittest.main()
