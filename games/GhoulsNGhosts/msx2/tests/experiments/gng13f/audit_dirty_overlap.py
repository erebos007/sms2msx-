"""Estimate static dirty geometry for HMMM from actual scroll requests.

The target page must contain the clean previous origin. Mutable terrain and
the actual VDP command duration are excluded from this geometric estimate.
"""
from collections import Counter
from pathlib import Path
import struct
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3]))
from check_bitmap import read_page


def bounds(old, new, dx, top, height, columns=15):
    dirty = []
    for column in range(columns):
        left = dx // 2 + column * 8
        if any(old[y*128+left:y*128+left+8] != new[y*128+left:y*128+left+8]
               for y in range(top, top+height)):
            dirty.append(column)
    return dirty


def audit(cart, path):
    counts = Counter()
    for line in path.read_text().splitlines():
        tick, origin, target, cached, descriptor = line.split()
        origin, target, cached = map(int, (origin, target, cached))
        sx, sy, dx, dy, width, height, ink, arg, op = struct.unpack('<6H3B', bytes.fromhex(descriptor))
        assert width == 240 and sx in (0, 16) and dx in (0, 16) and sx != dx
        sy %= 256
        assert sy == dy % 256 and sy % 16 == height % 16 == 0
        counts['stripes'] += 1
        counts['original_bytes'] += width*height//2
        old_origin = 2*origin-target
        if not cached or cached != old_origin & 255:
            continue
        if not (8 <= old_origin <= 2040 or 2312 <= old_origin <= 3576):
            continue
        old, new = read_page(cart, old_origin), read_page(cart, target)
        dirty = bounds(old, new, dx, sy, height)
        extent = dirty[-1]-dirty[0]+1 if dirty else 0
        counts['eligible_stripes'] += 1
        counts['eligible_original_bytes'] += width*height//2
        counts['bounding_bytes'] += extent*8*height
        counts['exact_column_bytes'] += len(dirty)*8*height
        counts['empty_stripes'] += not dirty
    print(path.name, dict(counts))


if __name__ == '__main__':
    cart = Path(sys.argv[1]).read_bytes()
    for name in sys.argv[2:]:
        audit(cart, Path(name))
