"""Pack the extra ASCII8 windows for the general SCREEN 5 renderer."""

import struct
import os
import re
import subprocess
from pathlib import Path
from graphics import decode, parse
from levels import offset, word
from atlas import atlas, hud
from bitmap_pair_patch import patch_painter


def packed(raw):
    for i in range(0, len(raw), 4):
        planes = raw[i : i + 4]
        pixels = [
            sum(((p >> bit) & 1) << k for k, p in enumerate(planes))
            for bit in range(7, -1, -1)
        ]
        yield from ((a << 4) | b for a, b in zip(pixels[::2], pixels[1::2]))


def patterns(rom, zone):
    vram = bytearray(16384)

    def load(pos, bank, ptr):
        raw = decode(rom, parse(rom, offset(bank, ptr))[1])
        assert pos + len(raw) <= len(vram)
        vram[pos : pos + len(raw)] = raw
        return pos + len(raw)

    record = word(rom, 0x4593 + 2 * zone)
    load(8192, rom[record + 11], word(rom, record + 12))
    for directory in (0xD70, 0xDC8):
        dest, ptr = struct.unpack_from("<HH", rom, directory + 4 * zone)
        dest &= 16383
        for index in rom[ptr : rom.index(255, ptr)]:
            dest = load(dest, *struct.unpack_from("<BH", rom, 0xEDB + 3 * index))
    return vram


def assemble(out, name, source=None, defines=()):
    src = out / (name + ".asm")
    prefix = "defc WIDE=1\n" if source else ""
    src.write_text(
        prefix + Path(__file__).with_name((source or name) + ".asm").read_text()
    )
    subprocess.run(["z88dk-z80asm", "-b", "-m", *defines, str(src)], check=True)
    return src.with_suffix(".bin").read_bytes()


def extend(cart, rom, out, ink_maps, arthur=None):
    assert len(cart) == 524288
    cart.extend(b"\xff" * 524288)

    def put(bank, addr, data):
        assert 0x8000 <= addr <= 0xC000 - len(data)
        start = bank * 16384 + addr - 0x8000
        cart[start : start + len(data)] = data

    code = assemble(out, "wide")
    assert len(code) <= 0x381, "wide worker overlaps lance pair helper"
    engine = assemble(out, "sprites16")
    assert len(engine) <= 0x200
    # These entry points are used by the separately assembled pair helper.
    symbols = dict(re.findall(r"^(\w+)\s*= \$([0-9A-Fa-f]+)",
                              (out / "sprites16.map").read_text(), re.M))
    assert all(int(symbols[k], 16) == a for k, a in
               (("patterns", 0x85a2), ("page", 0x85a4), ("cell", 0x85ab)))
    lance_fast = os.environ.get("GNG_LANCE_FAST", "0")
    assert lance_fast in ("0", "1")
    lance_direct = os.environ.get("GNG_LANCE_DIRECT", "0")
    assert lance_direct in ("0", "1")
    lance_defines = ("-DGNG_LANCE_FAST=1",) if lance_fast == "1" or lance_direct == "1" else ()
    if lance_direct == "1":
        assert int(symbols["blank"], 16) == 0x85E4
        lance_defines += ("-DGNG_LANCE_DIRECT=1",)
    pair = assemble(out, "lance_pair", defines=lance_defines)
    assert len(pair) <= 0x7f
    put(32, 0x8381, pair)
    put(32, 0x8600, ink_maps)
    put(32, 0x8400, engine)
    put(32, 0x8780, cart[17*16384+0x9c0:17*16384+0xa00])
    fire = assemble(out, "fire_inks")
    assert len(fire) <= 0xc2, "fire dispatcher overlaps lance compatibility check"
    put(32, 0x9f00, fire)
    compat = assemble(out, "lance_compat", defines=lance_defines)
    assert len(compat) <= 0x3e
    put(32, 0x9fc2, compat)
    if arthur is not None:
        charge = assemble(out, "charge_pose")
        assert len(charge) <= 0x40
        put(32, 0x87c0, charge)
    else:
        # Same call site, no private-art alternate records.
        put(32, 0x87c0, bytes.fromhex("3a17c3c9"))
    pack_players(cart, rom, put, arthur)
    admission = assemble(out, "actor_admission")
    assert len(admission) <= 0x100
    put(33, 0xB000, admission)
    put(33, 0xB100, actor_bounds(cart))
    plant = assemble(out, "plant_rows")
    assert len(plant) <= 0x200
    put(33, 0xB500, plant)
    put(33, 0xB700, plant_tiles(rom, 0))
    put(33, 0xBB00, plant_tiles(rom, 1))
    put(32, 0x8000, code)
    put(32, 0x9000, bytes(range(256)))
    # The upper ASCII8 window changes with the tile bank. Keep every
    # palette translation in the fixed 8000-9FFF window.
    pages = {}
    for zone in range(2, 22):
        lut = ink_maps[zone * 16 : zone * 16 + 16]
        page = pages.setdefault(bytes(lut), 0x91 + len(pages))
        assert page < 0x9F
        put(32, 0x8760 + zone, bytes([page]))
        put(
            32,
            page * 256,
            bytes((lut[i >> 4] << 4) | lut[i & 15] for i in range(256)),
        )
        put(32 + zone, 0x8000, bytes(packed(patterns(rom, zone))))
    painter = assemble(out, "paint_wide", "paint")
    painter_symbols = dict(re.findall(r"^(\w+)\s*= \$([0-9A-Fa-f]+)",
        (out / "paint_wide.map").read_text(), re.M))
    assert int(painter_symbols["wait_ce"], 16) == 0xA406
    assert int(painter_symbols["erase"], 16) == 0xA469
    assert len(painter) <= 0x800
    residency = os.environ.get("GNG_BITMAP_RESIDENCY", "0")
    assert residency in ("0", "1")
    pair = os.environ.get("GNG_BITMAP_PAIR", "0")
    assert pair in ("0", "1")
    if residency == "1":
        assert len(painter) <= 0x500, "painter overlaps residency helper"
        assert int(painter_symbols["draw"], 16) == 0xA4B6
        assert int(painter_symbols["filter_only"], 16) == 0xA544
        helper = assemble(out, "bitmap_residency")
        assert len(helper) <= 0x100, "residency worker exceeds A900 slot"
        painter = bytearray(painter)
        assert painter[0xB6:0xB9] == bytes.fromhex("cd69a4")
        painter[0xB6:0xB9] = bytes.fromhex("c300a9")
        put(33, 0xA900, helper)
    if pair == "1":
        # The worker is linked against this painter ABI. Keep the optional
        # profile explicit until every mode has been requalified.
        expected = {"visible": 0xA5B3, "advance": 0xA640, "send": 0xA41B,
                    "init": 0xA45D, "erase": 0xA469, "wait_ce": 0xA406}
        assert all(int(painter_symbols[key], 16) == addr for key, addr in expected.items())
        assert len(painter) <= 0x600, "painter overlaps bitmap pair worker"
        helper = assemble(out, "bitmap_pair")
        assert len(helper) <= 0x600
        pair_symbols = dict(re.findall(r"^(\w+)\s*= \$([0-9A-Fa-f]+)",
            (out / "bitmap_pair.map").read_text(), re.M))
        painter = patch_painter(painter, int(pair_symbols["pair_entry"], 16),
                                int(pair_symbols["erase_entry"], 16))
        put(33, 0xAA00, helper)
    put(33, 0xA400, painter)
    stripe = int(os.environ.get("GNG_SCROLL_STRIPE", "0"))
    profile = os.environ.get("GNG_SCROLL_PROFILE", "")
    adapt = os.environ.get("GNG_SCROLL_ADAPT", "")
    if adapt:
        assert stripe and os.environ.get("GNG_SCROLL_OVERLAP") == "1" and not profile, "adapt requires overlap and excludes profile"
        threshold, short, long = map(int, adapt.split(","))
        assert 1 <= threshold <= 127 and 8 <= short < long <= 96 and short % 8 == long % 8 == 0
    if profile:
        assert stripe and os.environ.get("GNG_SCROLL_OVERLAP") == "1", "profile requires overlap"
        heights = [int(n) for n in profile.split(",")]
        assert sum(heights) == 192 and all(8 <= n <= 96 and n % 8 == 0 for n in heights)
        sizes = [0] * 192
        row = 0
        for n in heights:
            sizes[row] = n
            row += n
    if stripe:
        assert stripe in (8, 16, 32, 48, 64, 96)
        assert len(painter) <= 0x400, "painter overlaps stripe worker"
        symbols = dict(re.findall(r"^(\w+)\s*= \$([0-9A-Fa-f]+)",
            (out / "gng-ascii8-s5-bitmap.map").read_text(), re.M))
        names = ("part", "cached", "front", "command", "ce_status", "issue", "adjust")
        src = out / "scroll_stripes.asm"
        src.write_text(f"defc STRIPE={stripe}\n" +
            ("defc GNG_SCROLL_OVERLAP=1\n" if os.environ.get("GNG_SCROLL_OVERLAP") == "1" else "") + "".join(
            f"defc {name}=${symbols[name]}\n" for name in names)
            + ("defc GNG_SCROLL_PROFILE=1\n" if profile else "")
            + (f"defc GNG_SCROLL_ADAPT=1\ndefc ADAPT_THRESHOLD={threshold}\ndefc ADAPT_SHORT={short}\ndefc ADAPT_LONG={long}\n" if adapt else "")
            + Path(__file__).with_name("scroll_stripes.asm").read_text()
            + ("\nstripe_sizes:\n    defb " + ",".join(map(str, sizes)) + "\n" if profile else ""))
        subprocess.run(["z88dk-z80asm", "-b", "-m", str(src)], check=True)
        code = src.with_suffix(".bin").read_bytes()
        assert len(code) <= (0x100 if residency == "1" else 0x200 if pair == "1" else 0x800)
        put(33, 0xA800, code)
    for zone in (0, 1):
        put(33, 0x8000 + zone * 0x1200, atlas(rom, zone) + hud(rom))


def player_record(cart, rom, pose, mirror, native):
    """Compose the SMS cells before splitting them into V9938 colour planes."""
    t = 0x3D6D + 4 * pose
    start = offset(rom[t + 2], word(rom, t))
    size = word(rom, start) // 4
    data = cart[start + 2 : start + 2 + 4 * size]
    p = word(rom, 0x3A7B + 2 * pose)
    q = word(rom, p)
    pixels = {}
    # First directory stores target inks; keep the existing special-form
    # palette policy but map original pixels before any row reduction.
    special = None
    # Corridor palette slot 12 is explicitly set to black by sprite_inks
    # (bitmap.asm). Unlike slot 0, it is opaque in sprite mode 2.
    opaque_corridor = not native and pose < 75
    if not native and 64 <= pose <= 69:
        special = (0, 12, 1, 8, 7, 13, 2, 7)
    elif not native and 71 <= pose <= 74:
        special = (0, 12, 1, 8, 7, 13, 2, 14)
    first = None
    for j in reversed(range(rom[q])):
        x, y = struct.unpack_from("bb", rom, q + 1 + 2 * j)
        tile = rom[p + 2 + j]
        if first is None:
            first = (x if not mirror else -8 - x, y, tile)
        for r in range(16):
            i = tile * 8 + r
            assert i < size
            ink = data[2 * size + i]
            for k in range(8):
                bit = 128 >> k
                c = ink & 15 if data[i] & bit else 0
                if data[3 * size + i] & bit and ink >> 4:
                    c = ink >> 4
                if native or opaque_corridor:
                    source_ink = sum(
                        ((rom[start + 2 + i * 4 + n] & bit) != 0) << n for n in range(4)
                    )
                    if native:
                        c = source_ink
                    else:
                        # Coverage belongs to the original SMS planes, not
                        # to the reduced target masks. Only index 0 is clear.
                        if not source_ink:
                            continue
                        if special is not None:
                            assert source_ink < len(special), (pose, source_ink)
                            c = special[source_ink]
                        if source_ink == 1 or not c:
                            c = 12
                if c:
                    pixels.setdefault((-1 - x - k if mirror else x + k, y + r), c)
    if not pixels:
        return b""
    attrs, masks, colours = bytearray(), bytearray(), bytearray()
    # Stack the main body vertically. Retain the extremities of wide poses.
    for top in sorted({y // 16 * 16 for x, y in pixels}, key=lambda y: abs(y + 24)):
        xs = [x for x, y in pixels if top <= y < top + 16]
        while xs:
            left = min(xs)
            xs = [x for x in xs if x >= left + 16]
            rows = [
                [pixels.get((left + x, top + y), 0) for x in range(16)]
                for y in range(16)
            ]
            inks = [
                sorted(set(row) - {0}, key=lambda c: (-row.count(c), c)) for row in rows
            ]
            # At most two inks per half on a line. Each additional
            # 16-pixel strip costs two SAT slots even on transparent lines.
            for layer in range(min(2, max(map(len, inks)))):
                attrs.extend(((top - first[1]) % 256, (left - first[0]) % 256))
                lines = []
                for row, palette in zip(rows, inks):
                    c = palette[layer] if layer < len(palette) else 0
                    colours.append(c)
                    lines.append(
                        sum(
                            32768 >> x
                            for x, v in enumerate(row)
                            if v and (v == c or (layer == 0 and v not in palette[:2]))
                        )
                    )
                masks.extend(v >> 8 for v in lines)
                masks.extend(v & 255 for v in lines)
    count = len(attrs) // 2
    assert 0 < count <= 16, (pose, count)
    return bytes([first[2], count]) + attrs + masks + colours


def pack_players(cart, rom, put, arthur=None):
    directory = bytearray(2048)
    bank, addr = 108, 0xA000
    for key in range(512):
        pose = key & 127
        flash = key < 256 and 82 <= pose <= 104 and arthur is not None
        if flash:
            pose = pose - 82 if pose < 104 else 81
            record = arthur.record(pose, key & 128, flash=True)
        elif pose >= 82:
            continue
        elif arthur is not None and key < 256 and pose in arthur.mapping:
            record = arthur.record(pose, key & 128)
        else:
            record = player_record(cart, rom, pose, key & 128, key >= 256 or pose in (76, 77, 79, 80))
        if not record:
            continue
        if addr + len(record) > 0xC000:
            bank, addr = bank + 1, 0xA000
        assert bank < 128
        put(bank // 2, addr - 8192 * (1 - bank % 2), record)
        # Only the original descriptor cells belong to the composite.
        # Other SMS actors may also use patterns <28 (e.g. spell effects).
        ptr = word(rom, 0x3A7B + 2 * pose)
        cells = rom[word(rom, ptr)]
        assert 0 < cells <= 28
        struct.pack_into("<BHB", directory, key * 4, bank, addr, cells)
        addr += len(record)
    put(32, 0x8800, directory)


def actor_bounds(cart):
    """Worst geometric player occupancy over all presentation variants."""
    table = bytearray(1024)
    def record(key):
        bank, lo, hi, cells = cart[0x80800+4*key:0x80804+4*key]
        if not bank:
            return None
        p = bank*8192+(hi-160)*256+lo
        first, slots = cart[p:p+2]
        ys = cart[p+2:p+2+2*slots:2]
        peak = max(sum((y-r)%256 < 16 for r in ys) for y in range(256))
        return cells, first, slots, peak
    for key in range(256):
        pose = key & 127
        if pose >= 82:
            continue
        normal = record(key)
        if normal is None:
            continue
        variants = [normal]
        if pose < 22 or pose == 81:
            flash = record(key + (82 if pose < 22 else 23))
            if flash is not None:
                variants.append(flash)
        if any(v[:2] != normal[:2] for v in variants):
            continue
        table[4*key:4*key+4] = bytes((*normal[:2], max(v[2] for v in variants),
                                    max(v[3] for v in variants)))
    return bytes(table)


def plant_tiles(rom, zone=0):
    """Standing and death/terrain plant names for each bitmap corridor."""
    vram = patterns(rom, zone)
    # SMS Mode 4 name attribute bit 0 is pattern index bit 8.
    raw = (vram[0x193*32:0x1aa*32] + vram[0x130*32:0x134*32]
           + vram[0x139*32:0x13c*32])
    # Same ink policy as bitmap.corridor.
    lut = [0, 1, 0, 2, 1, 5, 6, 7, 8, 9, 10, 11, 12, 0 if zone == 0 else 13, 14, 15]
    return bytes((lut[v >> 4] << 4) | lut[v & 15] for v in packed(raw))
