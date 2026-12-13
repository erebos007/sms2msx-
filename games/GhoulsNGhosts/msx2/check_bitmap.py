"""Verify the displayed bitmap after a flip, before sprite composition."""


def check_page(cart, x, page, registers, pixels):
    assert page in (2, 3) and registers[0] == 6 and registers[2] == ((page << 5) | 31)
    assert x % 16 == 8 and (8 <= x <= 2040 or 2312 <= x <= 3576)

    def address(i):
        bank, slot = divmod(x // 16 + i, 10)
        return (36 + bank) * 16384 + slot * 1536

    expected = b"".join(
        cart[k : k + 8]
        for y in range(192)
        for i in range(16)
        for k in (address(i) + 8 * y,)
    )
    assert len(pixels) == len(expected) == 24576
    if pixels != expected:
        pos = next(i for i, (a, b) in enumerate(zip(pixels, expected)) if a != b)
        raise AssertionError(
            f"Page {page}, camera {x}, byte {pos}: {pixels[pos]:02x} != {expected[pos]:02x}"
        )
