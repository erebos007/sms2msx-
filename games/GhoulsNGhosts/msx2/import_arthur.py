"""Align the supplied indexed BIN crops to the SMS object table, not to ZIP order."""

import csv, io, struct, zipfile
from levels import word


def load(path, rom):
    # Matched by bounding box and maximum silhouette intersection.
    order = list(range(82))
    order[10:20] = [*range(11, 20), 10]
    order[27:30] = [29, 27, 28]
    order[40:43] = [42, 40, 41]
    order[60:62] = [61, 60]
    order[73:81] = [79, 80, *range(73, 79)]
    assert sorted(order) == list(range(82))
    result = {}
    with zipfile.ZipFile(path) as z:
        records = list(
            csv.DictReader(io.StringIO(z.read("sprites_index.csv").decode()))
        )
        pal = z.read("pal/arthur.pal")
        assert len(records) == 82 and len(pal) == 32
        # The ZIP's bright entries include the white matte. SMS outline
        # and transparency are authoritative. Map silver to the level greys.
        assert pal[24:26] == bytes([0x44, 4])
        colours = [1] * 11 + [8, 2, 7, 14, 14]
        for n, index in enumerate(order):
            rec = records[index]
            assert int(rec["id"]) == index
            data = z.read(rec["filename_bin"])
            width = int(rec["width"])
            assert 2 * len(data) == width * int(rec["height"])
            image = {
                (i % width, i // width): int(ch, 16) for i, ch in enumerate(data.hex())
            }
            fg = [k for k, v in image.items() if v >= 10]
            x0 = min(x for x, y in fg)
            y0 = min(y for x, y in fg)
            p = word(rom, 0x3A7B + 2 * n)
            q = word(rom, p)
            pos = {}
            for j in range(rom[q]):
                x, y = struct.unpack_from("bb", rom, q + 1 + 2 * j)
                for r in range(16):
                    pos[8 * rom[p + 2 + j] + r] = (x, y + r)
            result[n] = (image, colours, pos, x0, y0)
    return result


def map_rows(entry, raw):
    image, colours, pos, x0, y0 = entry
    used = []
    for r, (x, y) in pos.items():
        for k in range(8):
            if any(raw[4 * r + p] & (128 >> k) for p in range(4)):
                used.append((x + k, y))
    dx = x0 - min(x for x, y in used)
    dy = y0 - min(y for x, y in used)
    assert all((x + dx, y + dy) in image for x, y in used)
    return {
        r: [colours[image.get((x + k + dx, y + dy), 0)] for k in range(8)]
        for r, (x, y) in pos.items()
    }
