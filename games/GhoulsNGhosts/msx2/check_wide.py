"""Reconstruct the SCREEN 5 viewport directly from the SMS name table."""


def check_view(cart, zone, data):
    assert len(data) == 27394
    x, y = data[:2]
    names = data[2:1794]
    screen = data[1794:]
    base = (32 + zone) * 16384
    inks = cart[0x80600 + zone * 16 : 0x80610 + zone * 16]
    lut = bytes(a * 16 + b for a in inks for b in inks)
    errors = []
    for row in range(25):
        for col in range(32):
            i = (row + y // 8) % 28 * 64 + (col + x // 8) % 32
            flags = names[i + 32]
            tile = names[i] + 256 * (flags & 1)
            for line in range(8):
                src = base + tile * 32 + (7 - line if flags & 4 else line) * 4
                pixels = cart[src : src + 4]
                if flags & 2:
                    pixels = bytes((a >> 4) | ((a & 15) << 4) for a in reversed(pixels))
                if flags & 8:
                    pixels = pixels.translate(lut)
                dst = (row * 8 + line) * 128 + col * 4
                if screen[dst : dst + 4] != pixels:
                    errors.append(
                        (
                            row,
                            col,
                            tile,
                            flags,
                            pixels.hex(),
                            screen[dst : dst + 4].hex(),
                        )
                    )
                    break
    return errors
