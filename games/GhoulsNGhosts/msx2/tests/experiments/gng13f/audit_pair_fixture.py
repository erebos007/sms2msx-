"""Independent per-cell transparent composition for injected pair fixture."""
from pathlib import Path
import sys


def pixel(data, x, y):
    value = data[128*y+x//2]
    return value & 15 if x & 1 else value >> 4


def audit(prefix):
    def load(extension):
        return Path(str(prefix)+extension).read_bytes()

    rows = load('.fixture').decode().splitlines()
    assert rows[-1] == 'PASS'
    cells = [tuple(map(int, row.split()[1:])) for row in rows if row.startswith('cell ')]
    assert len(cells) == 16
    _, mask, used, records = rows[-2].split()
    assert int(mask) == 0x8a24 and int(used) == 16
    assert bytes.fromhex(records) == bytes(value for y, x, _ in cells for value in (x, y+1))
    before, after, restored = load('.before'), load('.after'), load('.restored')
    assert len(before) == len(after) == len(restored) == 24576
    atlas = load('.atlas')
    assert len(atlas) == 4096
    expected = bytearray(before)
    for y, x, tile in cells:
        index = (tile-0x78) & 0xfe
        sx, sy = (index*4) % 256, (index*4)//256*16
        for dy in range(16):
            for dx in range(8):
                colour = pixel(atlas, sx+dx, sy+dy)
                if not colour:
                    continue
                i = 128*(y+1+dy)+(x+dx)//2
                if (x+dx)&1:
                    expected[i] = (expected[i]&240)|colour
                else:
                    expected[i] = (expected[i]&15)|(colour<<4)
    assert after == expected
    assert restored == before
    print('PASS 16 cells, five merged pairs, exact visible pixels and complete restoration')


if __name__ == '__main__':
    audit(Path(sys.argv[1]))
