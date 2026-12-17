"""Conservative V9938 sprite-mode-2 SAT scanline admission model.

16x16, no magnification, end marker D8. Count even empty mask rows: this
models admission, not pixel occlusion, CC/EC behaviour or physical timing.
SAT entries are (Y, X, pattern, reserved); Y is one less than top.
"""


def admitted(entries, y, height=16, limit=8):
    return tuple(i for i, (sy, _, _, _) in enumerate(entries)
                 if (y - (sy + 1)) % 256 < height)[:limit]


def blocked_rows(entries, index, mask, inks, visible_height=192):
    sy = entries[index][0]
    result = []
    for r, (bits, ink) in enumerate(zip(mask, inks)):
        y = (sy + 1 + r) % 256
        if y < visible_height and bits and ink & 15 and index not in admitted(entries, y):
            result.append(r)
    return tuple(result)
