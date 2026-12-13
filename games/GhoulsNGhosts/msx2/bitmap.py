"""Pack the first two horizontal corridors from the same world data as levels.py."""

import struct
from levels import word, offset
from graphics import decode, parse
from sms_mode4 import flipped


def corridor(rom, zone, width):
    x, y, bank, meta, _, _, pb, pat = struct.unpack_from(
        "<HHBHHHBH", rom, word(rom, 0x4593 + 2 * zone)
    )

    def raw(b, p):
        return decode(rom, parse(rom, offset(b, p))[1])

    cells = raw(bank, meta)
    tiles = raw(pb, pat)
    rows = [bytearray() for _ in range(192)]
    for j in range(12):
        gy = y // 16 + j
        line = word(rom, 0x40ED + 2 * (gy // 4))
        for gx in range(x // 16, x // 16 + width // 16 + 1):
            page = word(rom, offset(7, line) + 2 * (gx // 16))
            idx = rom[offset(bank, page) + ((rom[0x4153 + gy] + gx % 16) & 255)]
            for q in range(4):
                name = word(cells, idx * 8 + 2 * q)
                start = (name & 255) * 32
                tile = flipped(tiles[start : start + 32], name >> 8)
                for py in range(8):
                    planes = tile[4 * py : 4 * py + 4]
                    pixels = [
                        sum(((v >> bit) & 1) << i for i, v in enumerate(planes))
                        for bit in range(7, -1, -1)
                    ]
                    # Palette 0, 2 and 15 are identical black in this corridor.
                    pixels = [0 if ink in (2, 15) else ink for ink in pixels]
                    rows[16 * j + 8 * (q // 2) + py].extend(
                        (a << 4) | b for a, b in zip(pixels[::2], pixels[1::2])
                    )
    initial = b"".join(r[4:132] for r in rows).ljust(32768, b"\0")
    strips = [b"".join(r[i : i + 8] for r in rows) for i in range(4, width // 2, 8)]
    return initial, strips


def landscape(rom):
    first, left = corridor(rom, 0, 2304)
    second, right = corridor(rom, 1, 1536)
    strips = left + right
    assert len(strips) == 240 and all(len(s) == 1536 for s in strips)
    # Ten whole 16x192 columns per bank, with no transfer across a boundary.
    return (
        first
        + second
        + b"".join(
            b"".join(strips[i : i + 10]).ljust(16384, b"\0") for i in range(0, 240, 10)
        )
    )
