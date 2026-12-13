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
                    # Keep the SMS lightning cycle on 15. Move grey to 2 so OR 1|2 gives armour on 3.
                    pixels = [
                        0 if ink == 2 else 2 if ink == 3 else ink for ink in pixels
                    ]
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
        # Cache the first 160 rows of the initial viewport in VRAM page 1.
        # Each column references the longest matching 32-line prefix.
        base = 0 if x < 144 else 144
        count, source = max(
            (k, i)
            for i in range(16)
            for k in range(6)
            if strip[: 256 * k] == strips[base + i][: 256 * k]
        )
        entry = 33 * 16384 + 0x3000 + x * 16
        cart[entry + 12 : entry + 14] = bytes((source * 16, count))
        for part in range(count, 6):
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
    # Verify both the cache references and CPU transfers.
    for x, strip in enumerate(strips):
        entry = 33 * 16384 + 0x3000 + x * 16
        source, count = cart[entry + 12 : entry + 14]
        view = first if x < 144 else second
        assert strip[: count * 256] == b"".join(
            view[y * 128 + source // 2 : y * 128 + source // 2 + 8]
            for y in range(count * 32)
        )
        for part in range(count, 6):
            pos = entry + 2 * part
            bank, high = cart[pos : pos + 2]
            start = bank * 16384 + (high - 128) * 256
            assert cart[start : start + 256] == strip[part * 256 : part * 256 + 256]
    print("unique SCREEN 5 blocks", len(index), "free slots", len(slots))
