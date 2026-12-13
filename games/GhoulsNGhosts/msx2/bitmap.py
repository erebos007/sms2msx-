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
    return first, second, strips


def pack(cart, panorama, gaps):
    """Reuse only declared free ranges, never infer holes from byte values."""
    first, second, strips = panorama
    assert len(cart) == 32 * 16384
    cart.extend(first + second)
    # Reserve B000..BFFF of bank 33 for the existing transfer index.
    gaps = gaps + [
        (33 * 16384 + 8192, 33 * 16384 + 12288),
        (35 * 16384 + 8192, 36 * 16384),
    ]
    slots = [
        p for start, end in gaps for p in range((start + 255) & ~255, end - 255, 256)
    ]
    assert len(slots) == len(set(slots))
    index = {}
    for x, strip in enumerate(strips):
        for part in range(6):
            block = strip[part * 256 : part * 256 + 256]
            if block not in index:
                assert slots, "No free 256-byte transfer slot"
                start = slots.pop()
                if start < 32 * 16384:
                    assert cart[start : start + 256] == bytes([255]) * 256
                cart[start : start + 256] = block
                bank, slot = divmod(start // 256, 64)
                index[block] = bytes([bank, 128 + slot])
            pos = 33 * 16384 + 0x3000 + x * 16 + part * 2
            cart[pos : pos + 2] = index[block]
    # Read back every entry using the Z80 addressing convention.
    for x, strip in enumerate(strips):
        for part in range(6):
            pos = 33 * 16384 + 0x3000 + x * 16 + part * 2
            bank, high = cart[pos : pos + 2]
            start = bank * 16384 + (high - 128) * 256
            assert cart[start : start + 256] == strip[part * 256 : part * 256 + 256]
    print("unique SCREEN 5 blocks", len(index), "free slots", len(slots))
