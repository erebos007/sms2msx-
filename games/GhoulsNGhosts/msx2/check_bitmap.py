"""Verify the displayed bitmap after a flip, before sprite composition."""


def check_page(cart, x, page, registers, pixels):
    assert page in (2, 3) and registers[0] == 6 and registers[2] == ((page << 5) | 31)
    assert x % 16 == 8 and (8 <= x <= 2040 or 2312 <= x <= 3576)

    expected = read_page(cart, x)
    assert len(pixels) == len(expected) == 24576
    if pixels != expected:
        pos = next(i for i, (a, b) in enumerate(zip(pixels, expected)) if a != b)
        raise AssertionError(
            f"Page {page}, camera {x}, byte {pos}: {pixels[pos]:02x} != {expected[pos]:02x}"
        )


def read_page(cart, x):
    """Reconstruct independently of the cache and its transfer decisions."""
    assert len(cart) == 512 * 1024

    def address(i, y):
        entry = 17 * 16384 + 8192 + (x // 16 + i) * 32 + 2 * (y // 16)
        bank, slot = cart[entry : entry + 2]
        assert bank < 32 and slot < 128
        return bank * 16384 + slot * 128 + 8 * (y % 16)

    return b"".join(
        cart[k : k + 8] for y in range(192) for i in range(16) for k in (address(i, y),)
    )
