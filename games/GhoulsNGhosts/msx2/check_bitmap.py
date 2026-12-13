"""Verify the displayed bitmap after a flip, before sprite composition."""


def check_page(cart, x, page, registers, pixels):
    assert page in (2, 3) and registers[0] == 6 and registers[2] == ((page << 5) | 31)
    assert x % 16 == 8 and (8 <= x <= 2040 or 2312 <= x <= 3576)

    def address(i, y):
        entry = 33 * 16384 + 0x3000 + (x // 16 + i) * 16
        source, count = cart[entry + 12 : entry + 14]
        if y < count * 32:
            return (32 if x < 2312 else 34) * 16384 + 128 * y + source // 2
        entry += 2 * (y // 32)
        bank, high = cart[entry : entry + 2]
        return bank * 16384 + (high - 128) * 256 + 8 * (y % 32)

    expected = b"".join(
        cart[k : k + 8] for y in range(192) for i in range(16) for k in (address(i, y),)
    )
    assert len(pixels) == len(expected) == 24576
    if pixels != expected:
        pos = next(i for i, (a, b) in enumerate(zip(pixels, expected)) if a != b)
        raise AssertionError(
            f"Page {page}, camera {x}, byte {pos}: {pixels[pos]:02x} != {expected[pos]:02x}"
        )
