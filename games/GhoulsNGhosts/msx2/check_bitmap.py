"""Verify the displayed bitmap after a flip, before sprite composition."""


def check_page(cart, x, page, registers, pixels):
    assert page in (2, 3) and registers[0] == 6 and registers[2] == ((page << 5) | 31)
    assert x % 16 == 8 and (8 <= x <= 2040 or 2312 <= x <= 3576)

    expected = read_page(cart, x)
    # SMS 5E7C writes two rows in three phases. Compare complete pages
    # to the terrain plus one of those phases, never mask arbitrary pixels.
    for left, top in ((608, 112), (1648, 144)):
        start = max(0, x - left) // 2
        stop = min(16, x + 256 - left) // 2
        if start >= stop:
            continue
        tile = cart[17 * 16384 + 0x1F00 : 17 * 16384 + 0x1F80]
        for rows in ((tile[:64], tile[64:]), (tile[:64], tile[:64]), (None, tile[:64])):
            stage = bytearray(expected)
            for section, block in enumerate(rows):
                if block is None:
                    continue
                for y in range(8):
                    at = (top + 8 * section + y) * 128 + (left - x) // 2 + start
                    stage[at : at + stop - start] = block[y * 8 + start : y * 8 + stop]
            if pixels == stage:
                return (left, rows[0] is not None and rows[1] == tile[64:])
    assert len(pixels) == len(expected) == 24576
    if pixels != expected:
        pos = next(i for i, (a, b) in enumerate(zip(pixels, expected)) if a != b)
        raise AssertionError(
            f"Page {page}, camera {x}, byte {pos}: {pixels[pos]:02x} != {expected[pos]:02x}"
        )


def read_page(cart, x):
    """Reconstruct independently of the cache and its transfer decisions."""
    assert len(cart) in (512 * 1024, 1024 * 1024)

    def address(i, y):
        entry = 17 * 16384 + 8192 + (x // 16 + i) * 32 + 2 * (y // 16)
        bank, slot = cart[entry : entry + 2]
        assert bank < 32 and slot < 128
        return bank * 16384 + slot * 128 + 8 * (y % 16)

    return b"".join(
        cart[k : k + 8] for y in range(192) for i in range(16) for k in (address(i, y),)
    )


CAPTURE_SIZE = 36934


def normalize_pair_backups(state, backup):
    """Expand a merged 18x16 saved rectangle into its two original slots."""
    used = state[0]
    mask = int.from_bytes(state[30:32], 'little')
    if not used:
        return backup
    assert mask >> used == 0 and not mask & 1 and not mask & (mask << 1)
    normalized = bytearray(backup)
    for second in range(1, used):
        if not mask & (1 << second):
            continue
        first = second - 1
        rx, ry = state[32+2*first:34+2*first]
        lx, ly = state[32+2*second:34+2*second]
        assert rx == lx+8 and ry == ly
        for y in range(16):
            src = y*128+8*first
            dst = y*128+8*second
            normalized[src:src+5] = backup[src+4:src+9]
            normalized[dst:dst+5] = backup[src:src+5]
    return normalized


def check_capture(cart, block, bitmap_pairs=False):
    """Restore the background under recorded blits, then compare every byte."""
    assert len(block) == CAPTURE_SIZE
    page = block[0]
    origin = int.from_bytes(block[1:3], "little")
    pixels = bytearray(block[6:24582])
    state = block[24582:24646]
    backup = block[24646:26694]
    if bitmap_pairs:
        backup = normalize_pair_backups(state, backup)
    saved = block[26694:]
    assert state[0] <= 16
    for j in reversed(range(state[0])):
        dx, dy = state[32 + 2 * j : 34 + 2 * j]
        for y in range(16):
            at = (dy + y) * 128 + dx // 2
            src = y * 128 + 8 * j
            pixels[at : at + 5] = backup[src : src + 5]
    if state[0x15]:
        for xbyte, top, height in [(8, 1, 80), (120, 65, 16)]:
            for row in range(height):
                off = 128 * row + (xbyte ^ (64 if page == 3 else 0))
                start = 128 * (top + row) + xbyte
                pixels[start : start + 4] = saved[off : off + 4]
    return check_page(cart, origin, page, block[3:6], pixels)
