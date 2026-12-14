import os
"""Pack only SMS pose payloads. Keep bank, address, byte count and pose order."""

from collections import Counter
from levels import offset, word


def reverse(data):
    return bytes(int(f"{v:08b}"[::-1], 2) for v in data)


def convert_pose(raw, inks, art=None):
    masks, colours, detail, accents = (bytearray() for _ in range(4))
    for pos in range(0, len(raw), 4):
        planes = raw[pos : pos + 4]
        pixels = [
            sum(((v >> x) & 1) << i for i, v in enumerate(planes))
            for x in range(7, -1, -1)
        ]
        # Keep outline holes. Separate highlights and the face from armour.
        row = [inks[p] if p > 1 else 0 for p in pixels]
        if art and pos // 4 in art:
            row = [c if p else 0 for p, c in zip(row, art[pos // 4])]
        votes = Counter(p for p in row if p)
        # On a tie keep the highlight instead of expanding a dark edge.
        base = max(votes, key=lambda k: (votes[k], k == 1, k == 3, k == 7), default=0)
        votes.pop(base, None)
        extra = max(
            votes, key=lambda p: votes[p] * (2 if p in (1, 7, 13) else 1), default=0
        )
        masks.append(sum(bool(p) << (7 - x) for x, p in enumerate(row)))
        colours.append(base)
        if 64 <= pos < 128:
            detail.append(
                sum((p == extra and p != 0) << (7 - x) for x, p in enumerate(row))
            )
            accents.append(extra)
    result = masks + reverse(masks) + colours + detail + reverse(detail) + accents
    assert len(result) <= len(raw) and len(detail) == 16
    return result.ljust(len(raw), b"\0")


def pack_poses(cart, rom, inks, archive=None):
    from import_arthur import load, map_rows

    art = load(archive, rom) if archive else None
    last = 0
    starts = sorted(
        (offset(rom[p + 2], word(rom, p)), n)
        for n, p in enumerate(range(0x3D6D, 0x3EB5, 4))
    )
    assert len(starts) == 82
    for start, n in starts:
        end = start + 2 + word(rom, start)
        assert start >= last and (
            0x18000 <= start < end <= 0x1BFEC
            or 0x1C200 <= start < end <= 0x1E6AC
            or 0x28000 <= start < end <= 0x2920C
        )
        cart[start + 2 : end] = convert_pose(
            rom[start + 2 : end],
            inks,
            map_rows(art[n], rom[start + 2 : end]) if art else None,
        )
        last = end


def static_layers(rom, tile_converter, cart, addresses, inks):
    """Compile the two SMS object lists into bank 17, indexed by even SMS ID."""
    from graphics import decode, parse

    lut = bytearray(512)
    data = bytearray()
    seen = {}
    for zone in (0, 1):
        loads = [
            (28, 0x1E6AC),
            (46, 0x2B78A),
            (56, 0x2B73B),
            (60, 0x29C80),
            (80, 0x2C000),
            (96, 0x29E6B),
            (120, 0x2AB2E if zone else 0x2C195),
            (124, 0x2C213),
            (132, 0x2AB96 if zone else 0x2A07D),
            (172, 0x2AEFC if zone else 0x2A4BF),
        ]
        for first, location in loads:
            raw = decode(rom, parse(rom, location)[1])
            assert len(raw) % 64 == 0 and first + len(raw) // 32 <= 256
            for i in range(0, len(raw), 64):
                pattern = first + i // 32
                if pattern == 44:
                    continue  # dynamic counter at 4580
                masks = bytearray()
                colours = bytearray()
                for j in (i, i + 32):
                    tile = raw[j : j + 32]
                    base = tile_converter(tile)[24:]
                    for y in range(8):
                        row = tile[4 * y : 4 * y + 4]
                        pixels = [
                            sum(((v >> x) & 1) << p for p, v in enumerate(row))
                            for x in range(7, -1, -1)
                        ]
                        mapped = [inks[zone][k] if k > 1 else 0 for k in pixels]
                        votes = Counter(
                            k for k in mapped if k and k != inks[zone][base[y]]
                        )
                        accent = max(votes, key=votes.get, default=0)
                        colours.append(accent)
                        masks.append(
                            sum(
                                (k == accent and k != 0) << (7 - x)
                                for x, k in enumerate(mapped)
                            )
                        )
                if pattern >= 60:
                    # Static enemies use SMS inks, independent of silver armour overrides.
                    live = inks[zone]
                    target = bytearray(live)
                    target[6:9] = bytes([2, 3, 3])
                    target[15] = 3
                    cell = raw[i:i+64]
                    # While a scrolling transfer owns the VDP, leave holes for dark
                    # contours instead of merging them into the dominant row ink.
                    base,masks,colours = coherent_pair(cell,target)
                    base = bytes(live.index(target[k]) for k in base)
                    if os.getenv("STUDY") and not zone and 0xb6 <= pattern <= 0xbc:
                        from study import rows
                        table = {None:0,(0,0,0):0,(36,0,0):0,(146,73,73):7,
                                 (182,73,36):7,(109,36,36):7,(219,182,109):8,
                                 (182,182,182):2,(255,255,219):1}
                        base,masks,colours = bytearray(),bytearray(),bytearray()
                        for y,line in enumerate(rows(f'zone0/{pattern:02X}.png')):
                            line=[table[p] for p in line]
                            votes=Counter(k for k in line if k)
                            primary=max(votes,key=lambda k:(k!=14,votes[k]),default=0)
                            votes.pop(primary,None)
                            secondary=next(iter(votes),0)
                            base.append(live.index(primary))
                            colours.append(secondary)
                            masks.append(sum(128>>x for x,v in enumerate(line) if v and v==secondary))
                            cart[addresses[location]+i+32*(y//8)+16+y%8]=sum(128>>x for x,v in enumerate(line) if v)
                    assert not ({9, 10, 15} & (set(colours) | {live[k] for k in base}))
                    start = addresses[location] + i
                    cart[start + 24 : start + 32] = base[:8]
                    cart[start + 56 : start + 64] = base[8:]
                if not any(masks):
                    continue
                entry = bytes(masks + colours)
                if entry not in seen:
                    seen[entry] = 0x8A00 + len(data)
                    data.extend(entry)
                pos = zone * 256 + pattern
                lut[pos : pos + 2] = seen[entry].to_bytes(2, "little")
    assert len(data) <= 0x1600
    return lut + data


def coherent_pair(raw, inks, outline=False):
    """Minimize false horizontal edges across both halves of a mode 2 cell."""
    paths = {(0, 0, (0,) * 8): (0, [])}
    previous = [0] * 8
    for i in range(0, 64, 4):
        pixels = [
            sum(((p >> x) & 1) << j for j, p in enumerate(raw[i : i + 4]))
            for x in range(7, -1, -1)
        ]
        row = [inks[p] if p > (0 if outline else 1) else 0 for p in pixels]
        ids = {inks[p]: p for p in pixels if p > (0 if outline else 1)}
        shared = [x for x, v in enumerate(row) if v and v == previous[x]]
        new = {}
        for base in ids or [0]:
            for accent in ids.keys() - {base} or [0]:
                shown = tuple(v if v in (0, accent) else base for v in row)
                # Account for the single-colour fallback under SAT pressure.
                error = sum((v != base) + 3 * (v != s) for v, s in zip(row, shown) if v)
                cost, path = min(
                    (
                        cost
                        + error
                        + sum(
                            2 * (base != old) + 5 * (shown[x] != last[x])
                            for x in shared
                        ),
                        path,
                    )
                    for (old, _, last), (cost, path) in paths.items()
                )
                mask = sum(
                    (v == accent and v != 0) << (7 - x) for x, v in enumerate(row)
                )
                new[base, accent, shown] = (
                    cost,
                    path + [(ids.get(base, 0), mask, accent)],
                )
        paths, previous = new, row
    return tuple(map(bytes, zip(*min(paths.values())[1])))
