"""Convert one SMS tile into SCREEN 4 patterns, colours and mode 2 sprite rows."""

import collections


def convert(raw, sprite_map):
    if len(raw) != 32 or len(sprite_map) != 16:
        raise ValueError("Expected 32 bytes and 16 palette entries")
    patterns, colors, masks = [], [], []
    inks = []
    for i in range(0, 32, 4):
        pixels = [
            sum(((raw[i + j] >> k) & 1) << j for j in range(4))
            for k in range(7, -1, -1)
        ]
        lit = collections.Counter(v for v in pixels if v > 1)
        idx = lit.most_common(1)[0][0] if lit else 0
        inks.append(sprite_map[idx])
        common = [v for v, n in collections.Counter(pixels).most_common()]
        bg = 0 if 0 in common else common[0]
        fg = next((v for v in common if v != bg), bg)
        patterns.append(sum((v != bg) << (7 - k) for k, v in enumerate(pixels)))
        colors.append((fg << 4) | bg)
        masks.append(sum((v > 1) << (7 - k) for k, v in enumerate(pixels)))
    return bytes(patterns + colors + masks + inks)


def nearest_inks(palette):
    """Match sprite inks to visible SCREEN 4 colours using SMS RGB222 distance."""
    if len(palette) != 32:
        raise ValueError("Expected both 16-colour palettes")

    def distance(a, b):
        return sum((((a >> i) & 3) - ((b >> i) & 3)) ** 2 for i in (0, 2, 4))

    visible = [i for i in range(1, 16) if palette[i] & 63]
    if not visible:
        visible = [1]
    return bytes(
        [0]
        + [min(visible, key=lambda i: distance(palette[i], v)) for v in palette[17:]]
    )


def flipped(raw, flags):
    """Apply the horizontal and vertical bits in the high byte of an SMS name."""
    if len(raw) != 32:
        raise ValueError("Expected one SMS tile")
    if flags & 4:
        raw = b"".join(raw[i : i + 4] for i in range(28, -1, -4))
    if flags & 2:
        raw = bytes(int(f"{v:08b}"[::-1], 2) for v in raw)
    return raw
