"""Audit routing on the two stage-one replays, before and after the SMS SAT hook."""

from collections import Counter

CAPTURE = """
set pending 0
debug set_bp 0xec48 {$ticks>0 && [debug read memory 0xe760]} {
 set pending 1
 foreach {a size} {0xc06b 1 0xe777 1 0xc03b 1 0xc200 192} {
  puts -nonewline $satlog [debug read_block memory $a $size]
 }
}
debug set_bp 0x3ce {$pending} {
 set pending 0
 puts -nonewline $satlog [debug read_block memory 0xc200 192]
 foreach {a size} {0x1e00 128 0x1c00 512 0x4000 2048} {
  puts -nonewline $satlog [debug read_block VRAM $a $size]
 }
 foreach {a size} {0xe790 1 0xe7b0 32 0xc317 1 0xe78d 1} {
  puts -nonewline $satlog [debug read_block memory $a $size]
 }
}
"""


def cells(data):
    for i in range(0, 192, 3):
        y, x, k = data[i : i + 3]
        if y == 208:
            break
        yield y, x, k


def audit(data, cart):
    stride = 3110
    assert data and len(data) % stride == 0
    totals = Counter()
    for pos in range(0, len(data), stride):
        frame = data[pos : pos + stride]
        zone, dx, dy = frame[:3]
        kept = Counter(cells(frame[195:387]))
        count = frame[3075]
        assert count <= 16
        blits = Counter(
            zip(frame[3076 : 3076 + 2 * count : 2], frame[3077 : 3077 + 2 * count : 2])
        )
        pose, cached = frame[-2:]
        if cached != 255 and frame[195] != 208:
            npose = pose & 127
            keys = {pose}
            if npose < 22 or npose == 81:
                keys.add(pose + (82 if npose < 22 else 23))
            assert cached in keys
            entry = 0x80800 + 4 * cached
            bank, lo, hi = cart[entry : entry + 3]
            off = bank * 8192 + (hi - 160) * 256 + lo
            n = cart[off + 1]
            start = off + 2 + 2 * n
            assert frame[1027 : 1027 + 32 * n] == cart[start : start + 32 * n], (
                pos,
                pose,
                n,
            )
            assert frame[515 : 515 + 16 * n] == cart[start + 32 * n : start + 48 * n], (
                pos,
                pose,
                n,
            )
            totals["player frames"] += 1
        slots = Counter()
        for i in range(32):
            y, x, pattern = frame[387 + 4 * i : 390 + 4 * i]
            if y == 216:
                break
            mask = 1027 + pattern * 8
            ink = 515 + 16 * i
            # A compact 16x16 slot can carry two source 8x16 cells.
            for half in (0, 1):
                if any(frame[mask + half*16 + r] and frame[ink + r] & 15
                       for r in range(16)):
                    slots[y, (x + 8*half) % 256] += 1
        for y, x, k in cells(frame[3:195]):
            if k < 28 or 44 <= k < 60 or y >= 191:
                continue
            if not kept[y, x, k]:
                assert 120 <= k < (210 if zone else 248), (pos, zone, k)
                left = (x + dx - 8) % 256
                if left >= 247 and x < 16:
                    if left <= 248:
                        totals["clipped"] += 1
                        continue
                    left = 0
                assert blits[left, y + 1], (pos, left, y, k, blits)
                blits[left, y + 1] -= 1
                totals["bitmap"] += 1
                continue
            kept[y, x, k] -= 1
            key = ((y + (dy & 7)) % 256, (x + dx - 8) % 256)
            if slots[key]:
                slots[key] -= 1
                totals["hardware"] += 1
            else:
                totals["missing"] += 1
    print("SAT16", dict(totals))
    assert totals["hardware"] and not totals["missing"]
