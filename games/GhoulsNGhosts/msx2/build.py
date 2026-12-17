"""Build the two native cartridges from the verified SMS reassembly."""

from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory
import sys, subprocess, hashlib, struct, re, os

root = Path(__file__).resolve().parents[3]
here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent))
from graphics import discover, decode

archive = sys.argv[3] if len(sys.argv) == 4 and sys.argv[2] == "--arthur" else None
full = sys.argv[2:] == ["--all"]
if not __debug__ or (len(sys.argv) != 2 and not full and not archive):
    sys.exit(
        "Usage: python3 games/GhoulsNGhosts/msx2/build.py GNG-v1.2.sms [--all | --arthur ZIP] (without -O)"
    )
rom = Path(sys.argv[1]).read_bytes()
if (
    hashlib.sha256(rom).hexdigest()
    != "19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb"
):
    sys.exit("v1.2 required")
out = root / "build/gng"
out.mkdir(parents=True, exist_ok=True)
sys.path.insert(0, str(root / "tools"))
from sms_mode4 import convert, flipped, nearest_inks

from levels import word, offset

sprite_map = list(range(16))
ink_maps = bytearray()
for zone in range(22):
    record = word(rom, 0x4593 + 2 * zone)
    bank = rom[record + 4]
    start = offset(bank, word(rom, record + 9))
    ink_maps.extend(nearest_inks(rom[start : start + 32]))


def block(offset):
    from graphics import parse

    return decode(rom, parse(rom, offset)[1])


def game_tile(raw):
    # Keep the dominant ink local to the row. The second mask preserves accents.
    tile = bytearray(convert(raw, sprite_map))
    for y in range(8):
        planes = raw[4 * y : 4 * y + 4]
        pixels = Counter(
            sum(((p >> bit) & 1) << i for i, p in enumerate(planes))
            for bit in range(7, -1, -1)
        )
        pixels.pop(0, None)
        pixels.pop(1, None)
        if pixels:
            tile[24 + y] = max(pixels, key=pixels.get)
    return tile


def title():
    # B9AC: two SMS pattern sets, flipped names and the eight text runs.
    names = bytearray(b"\x00\x01" * 768)
    names[192:832] = block(0x13676)
    raw = block(0x17249) + block(0x135FE)
    font = block(0x2DD5D)
    for i in range(8):
        a = offset(9, word(rom, offset(9, 0xBA0D + 2 * i)))
        pos = word(rom, a) - 0x7800
        for glyph in rom[a + 2 : rom.index(255, a + 2)]:
            names[pos] = glyph
            pos += 2
    for pos, glyph in [(5, 66), (20, 66), (23, 2), (24, 1), (25, 1)]:
        names[2 * pos] = glyph
    ids = {}
    table = bytearray()
    for tile, attr in zip(names[::2], names[1::2]):
        src = raw if attr & 8 else font
        data = flipped(src[tile * 32 : tile * 32 + 32], attr)
        pixels = []
        for y in range(8):
            for x in range(7, -1, -1):
                v = sum(((data[4 * y + j] >> x) & 1) << j for j in range(4))
                # One palette. Reserve 13 for the red outline, 14 for white.
                pixels.append(
                    (2 if v == 13 else v)
                    if attr & 8
                    else {0: 0, 1: 0, 14: 14, 15: 13}[v]
                )
        packed = bytes(a * 16 + b for a, b in zip(pixels[::2], pixels[1::2]))
        table.extend(struct.pack("<H", ids.setdefault(packed, 0x8800 + 32 * len(ids))))
    asm = out / "title.asm"
    asm.write_text((here / "title.asm").read_text())
    subprocess.run(["z88dk-z80asm", "-b", str(asm)], check=True)
    code = asm.with_suffix(".bin").read_bytes()
    assert 0x2300 < len(code) <= 0x2400 and len(table) == 1536
    result = code[:512] + table + b"".join(ids)
    assert len(result) <= 0x2300
    result = (result + code[len(result) :]).ljust(0x2400, b"\0")
    glyphs = font + block(0x2E4D4)
    assert len(glyphs) == 120 * 32
    # The portrait and multiplication sign at 753E have mirrored right halves.
    for i in range(0x7540, 0x754E, 4):
        assert rom[i + 1] == 3
        j = 32 * rom[i]
        glyphs += flipped(glyphs[j : j + 32], 2)
    for i in range(0, len(glyphs), 4):
        pixels = [
            sum(((glyphs[i + j] >> x) & 1) << j for j in range(4))
            for x in range(7, -1, -1)
        ]
        result += bytes(a * 16 + b for a, b in zip(pixels[::2], pixels[1::2]))
    assert len(result) <= 16384
    return result


target = bytearray([255]) * 524288
target[16384 : len(rom)] = rom[16384:]
target[16 * 16384 : 17 * 16384] = rom[:16384]
logo = title()
gaps = []
addresses = {}
pos = 18 * 16384
for j, (o, end, items) in enumerate(discover(rom)):
    raw = decode(rom, items)
    if o == 0x13676:
        struct.pack_into(
            "<BHBHH",
            target,
            17 * 16384 + j * 8,
            o // 16384,
            0x8000 + o % 16384,
            30,
            0x8000,
            0,
        )
        continue
    if pos % 16384 + len(raw) > 16384:
        gaps.append((pos, (pos + 16383) & ~16383))
        pos = gaps[-1][1]
    assert pos + len(raw) <= len(target)
    struct.pack_into(
        "<BHBHH",
        target,
        17 * 16384 + j * 8,
        o // 16384 if o >= 32768 else 0,
        o if o < 32768 else 32768 + o % 16384,
        pos // 16384,
        32768 + pos % 16384,
        len(items),
    )
    addresses[o] = pos
    target[pos : pos + len(raw)] = b"".join(
        game_tile(raw[i : i + 32]) for i in range(0, len(raw), 32)
    )
    pos += len(raw)
assert pos <= 30 * 16384 and 8 * (j + 1) < 0x500
# Preserve the FF sentinel after the last 8-byte directory entry.
gaps.extend(
    [
        (17 * 16384 + 8192, 18 * 16384),
        (pos, 30 * 16384),
        (30 * 16384 + len(logo), 31 * 16384),
    ]
)
target[30 * 16384 : 30 * 16384 + len(logo)] = logo
print("asset end", hex(pos))


# SCREEN 4 has no flip flags. Reserve IDs 192..255 above the normal
# 192-tile background. Store the commonest mirror variants in bank 31.

extra = 31 * 16384
cursor = extra + 0x140
seen = {}
for zone in range(22):
    _, _, bank, meta, _, _, patbank, pat = struct.unpack_from(
        "<HHBHHHBH", rom, word(rom, 0x4593 + 2 * zone)
    )
    key = offset(bank, meta), offset(patbank, pat)
    if key not in seen:
        seen[key] = cursor
        names = block(key[0])
        source = block(key[1])
        freq = Counter(
            (n, f & 6)
            for n, f in zip(names[::2], names[1::2])
            if f & 6 and f & 1 and n * 32 < len(source)
        )
        variants = freq.most_common(64) if max(names[::2]) < 192 else []
        target[cursor] = len(variants)
        cursor += 1
        for (n, flags), _ in variants:
            tile = source[n * 32 : n * 32 + 32]
            target[cursor : cursor + 18] = (
                bytes([n, 251 + flags // 2])
                + convert(flipped(tile, flags), sprite_map)[:16]
            )
            cursor += 18
    struct.pack_into("<H", target, extra + 256 + zone * 2, 0x8000 + seen[key] - extra)
assert cursor <= len(rom) * 2
print("mirror end", hex(cursor))


def jp(a):
    return bytes([195, a & 255, a >> 8])


def apply(image, sym):
    patches = []

    def patch(o, data):
        t = o + 16 * 16384 if o < 16384 else o
        assert all(t + len(data) <= a or t >= b for a, b in patches), hex(o)
        patches.append((t, t + len(data)))
        image[t : t + len(data)] = data

    def redirect(o, name):
        patch(o, jp(sym[name]))

    def call(o, name):
        patch(o, b"\xcd" + jp(sym[name])[1:])

    # RST 00 and RST 30 replace two-byte SMS data and PSG outputs.
    # The interrupt prologue and epilogue resume at instruction boundaries.
    for o, name in {
        0: "putbyte",
        8: "setde",
        48: "psg",
        56: "int_entry",
        0x449: "save_map",
        0x460: "restore_map",
        0x28E: "setbc",
        0x2E8: "clear_vram",
        0x60D: "screen_enable",
        0x623: "fillwords",
        0x6DE: "dynamic",
        0x7DF: "loadblock",
        0x924: "palette",
        0x9C1: "sprites",
        0x9E6: "sms2msx_game_tick",
        0x7F50: "sprites",
        0x8426: "silence",
        0x3EC6: "world_column",
        0x3CE: "int_end",
    }.items():
        redirect(o, name)
    for o in [0x1B, 0x3C2, 0x3CB, 0x643, 0x78A, 0x7B9, 0x4867, 0x48A3]:
        assert rom[o : o + 3] == bytes([0x32, 0xFF, 0xFF])
        call(o, "switch")
    call(0x44A3, "load_mirrors")
    patch(0x734, b"\x3a" + jp(sym["current"])[1:])
    patch(0x207, bytes(3))
    patch(0x20C, bytes(3))
    for o in [0x269, 0x341, 0x41D, 0x432]:
        patch(o, b"\xc9")
    if bitmap:
        # Restore the cached page after pause or either equipment menu.
        for site in (0x7035, 0x66B7):
            assert rom[site : site + 3] == bytes.fromhex("cd0806")
            patch(site, bytes.fromhex("cd66fa"))
    if adaptive:
        assert rom[0xB7A:0xB7D] == bytes.fromhex("cd6f76")
        assert rom[0xBB3:0xBB7] == bytes.fromhex("efcd8c0c")
        patch(0xB7A, bytes.fromhex("cd60fa"))
        assert rom[0x29A1:0x29A6] == bytes.fromhex("3a35c1b7c0")
        patch(0x29A1, jp(0xFAE0))
        assert rom[0xBB2] == 0xD7
        patch(0xBB2, bytes(1))
        patch(0xBB3, bytes.fromhex("cd63fa00"))
        # Apply the same deadline to the casting loop. Only the palette
        # selectors read the presentation counter. IX+10 still times the spell.
        for site in (0x35FF, 0x362D, 0x36E8):
            assert rom[site:site+3] == bytes.fromhex("dd7e10")
            patch(site, struct.pack("<BH", 0xCD, 0xFADA if site == 0x35FF else 0xFAF7))
        assert rom[0xBD1:0xBD6] == bytes.fromhex("d7efcd8c0c")
        patch(0xBD1, bytes.fromhex("cd63fa0000"))
    patch(0x37C, jp(0x399))
    patch(0x3A9, jp(0x3B0))
    for o in [0x3F01, 0x7A0]:
        call(o, "sethl")
        patch(o + 3, bytes(3))
    for o in [
        0x299,
        0x2AA,
        0x2BB,
        0x2C1,
        0x2D6,
        0x631,
        0x636,
        0x65A,
        0x65F,
        0x7A7,
        0x7AB,
        0x3F0C,
        0x3F14,
        0x71C2,
        0x71C5,
        0x762C,
        0x7634,
        0x27A03,
        0x27A09,
    ]:
        assert rom[o : o + 2] == b"\xd3\xbe", hex(o)
        patch(o, b"\xc7\0")
    redirect(0x6BA, "contiguous")
    redirect(0x6C4, "pairs")
    # Only decoded PSG instructions in bank 02, never byte matches in data.
    for o in [
        0x81CA,
        0x829B,
        0x8543,
        0x854D,
        0x856A,
        0x866E,
        0x86FC,
        0x879E,
        0x87A7,
        0x87B7,
        0x882B,
    ]:
        assert rom[o : o + 2] == b"\xd3\x7f"
        patch(o, b"\xf7\0")
    return image


from bitmap import landscape, pack

panorama = landscape(rom)
for small, bitmap, adaptive in [
    (s, b, a)
    for b, a in [(False, False), (False, True), (True, True)]
    for s in (False, True)
    if full or (s and b)
]:
    name = "gng-ascii8" if small else "gng-ascii16"
    mode = "defc BITMAP=1\n" if bitmap else ""
    if bitmap:
        if small:
            mode += "defc WIDE=1\n"
        name += "-s5"
    elif adaptive:
        name += "-s4"
    asm = out / (name + ".asm")
    source = here.joinpath("port.asm").read_text()
    asm.write_text(mode + ("defc SMALLBANK=1\n" if small else "") + source)
    subprocess.run(["z88dk-z80asm", "-b", "-m", str(asm)], cwd=root, check=True)
    sym = {
        k: int(v, 16)
        for k, v in re.findall(
            r"^(\w+)\s*= \$([a-fA-F0-9]+)", asm.with_suffix(".map").read_text(), re.M
        )
    }
    data = asm.with_suffix(".bin").read_bytes()
    cart = apply(target.copy(), sym)
    mirrors = out / (name + "-mirrors.asm")
    mirrors.write_text(
        mode
        + f"defc write8={sym['write8']}\n"
        + here.joinpath("mirrors.asm").read_text()
    )
    subprocess.run(["z88dk-z80asm", "-b", str(mirrors)], cwd=root, check=True)
    code = mirrors.with_suffix(".bin").read_bytes()
    assert len(code) <= 256
    cart[extra : extra + len(code)] = code
    n = sym["blob"] - 16384
    assert sym["erase_now"] == 0xe7d8 and sym["paint_jump"] == 0xe7f5 and sym["blob"] - sym["paint_src"] <= 48
    assert len(data) - n <= 0x700
    cart[: len(data)] = data
    table = n + 0xF00
    for i in range(64):
        col = [0, 2, 5, 7]
        cart[table + i] = 16 * col[i & 3] + col[i >> 4]
        cart[table + 256 + i] = col[i >> 2 & 3]
    cart[n + 0x1100 : n + 0x1100 + len(ink_maps)] = ink_maps
    assert len(cart) == 524288 and cart[:2] == b"AB"
    if adaptive:
        pacing = out / (name + "-pacing.asm")
        cap = int(os.environ.get("GNG_PRESENT_CAP", "6"))
        assert 0 <= cap <= 6
        debt = int(os.environ.get("GNG_FRAME_DEBT", "6"))
        assert 1 <= debt <= 16
        pacing.write_text(mode + (f"defc GNG_PRESENT_CAP={cap}\n" if cap != 6 else "")
                          + (f"defc GNG_FRAME_DEBT={debt}\n" if debt != 6 else "")
                          + here.joinpath("pacing.asm").read_text())
        subprocess.run(["z88dk-z80asm", "-b", str(pacing)], cwd=root, check=True)
        pace = pacing.with_suffix(".bin").read_bytes()
        assert len(pace) <= 160
        cart[n + 0x1260 : n + 0x1260 + len(pace)] = pace
    if bitmap:
        # Reserve a maximum of 28 base patterns per player upload.
        for ptr in range(0x3D6D, 0x3EB5, 4):
            addr = offset(rom[ptr + 2], word(rom, ptr))
            assert word(rom, addr) <= 28 * 32
        # Reserve index 3 for sprite blue and keep the original flash at 15.
        for zone in (0, 1):
            record = word(rom, 0x4593 + 2 * zone)
            pal = offset(rom[record + 4], word(rom, record + 9))
            assert rom[pal] == rom[pal + 2] == rom[pal + 15] == 0
            ink = n + 0x1100 + 16 * zone
            for k in range(16):
                if cart[ink + k] == 3:
                    cart[ink + k] = 2
            assert rom[pal + 13] == (0 if zone == 0 else 3)
            cart[ink + 5] = 13
            cart[ink + 8] = 12
            cart[ink + 6 : ink + 8] = bytes([11, 3])
        from pose import pack_poses, static_layers

        pose_inks = cart[n + 0x1100 : n + 0x1110]
        # 2A0A exchanges the two armour shades after the initial palette upload.
        assert pose_inks[6:8] == bytes([11, 3])
        # Keep the same sprite palette with or without the optional crops.
        pose_inks[7] = 2
        for i in (0x1100, 0x1110):
            cart[n + i + 7] = 2
            cart[n + i + 8] = 3
            cart[n + i + 15] = 11
        spells = pack_poses(cart, rom, pose_inks,
                            None if os.environ.get("GNG_SPRITE_CONVERTER") else archive)
        # Source outline 1 is masked out. Reuse its lookup slot for opaque contours.
        for i in (0x1100, 0x1110):
            cart[n + i + 1] = 14
        details = out / (name + "-details.asm")
        details.write_text((here / "details.asm").read_text())
        subprocess.run(["z88dk-z80asm", "-b", str(details)], check=True)
        worker17 = details.with_suffix(".bin").read_bytes()
        assert len(worker17) <= 0x300
        aux = static_layers(
            rom,
            game_tile,
            cart,
            addresses,
            [cart[n + i : n + i + 16] for i in (0x1100, 0x1110)],
        )
        bank17 = 17 * 16384
        cart[bank17 + 0x500 : bank17 + 0x500 + len(worker17)] = worker17
        cart[bank17 + 0x800 : bank17 + 0x800 + len(aux)] = aux
        if small:
            assert sym["paint_bank"] == 0xE7E5
        chest = out / (name + "-chest.asm")
        chest.write_text(("defc WIDE=1\n" if small else "") + (here / "chest.asm").read_text())
        subprocess.run(["z88dk-z80asm", "-b", str(chest)], check=True)
        chest_code = chest.with_suffix(".bin").read_bytes()
        assert len(chest_code) <= 256
        assert len(aux) <= 0x1440, hex(len(aux))
        assert 8 * (j + 1) < 0x3A0  # keep the directory sentinel
        for address, rows in spells.items():
            pos17 = bank17 + address
            cart[pos17:pos17 + len(rows)] = rows
        # SMS BBGGRR -> stable sprite inks. Leave index 15 to lightning.
        spell_map = bytearray([12] * 64)
        for colour, ink in {
            1: 7, 2: 7, 3: 13, 5: 7, 6: 7, 11: 6, 15: 5, 16: 3,
            27: 8, 32: 3, 42: 2, 47: 8, 48: 3, 53: 11, 54: 11,
            56: 3, 58: 4, 60: 3, 61: 4, 63: 1,
        }.items():
            spell_map[colour] = ink
        cart[bank17+0x9C0:bank17+0xA00] = spell_map
        cart[bank17 + 0x1D00 : bank17 + 0x1D00 + len(chest_code)] = chest_code
        tiles = block(0x10000)
        pair = bytearray()
        for top in (0, 2, 4, 6):
            for y in range(8):
                for tile in (top, top + 1):
                    i = 32 * tile + 4 * y
                    pixels = [
                        (0, 0, 1, 8, 7)[
                            sum(((tiles[i + j] >> x) & 1) << j for j in range(4))
                        ]
                        for x in range(7, -1, -1)
                    ]
                    pair.extend(16 * a + b for a, b in zip(pixels[::2], pixels[1::2]))
        cart[bank17 + 0x1F00 : bank17 + 0x2000] = pair
        terrain = block(0x104FA)
        restore = bytearray()
        for tile in (0, 0x11, 0x38):
            for y in range(8):
                i = 32 * tile + 4 * y
                pixels = [
                    sum(((terrain[i + j] >> x) & 1) << j for j in range(4))
                    for x in range(7, -1, -1)
                ]
                pixels = [{2: 0, 3: 2, 13: 0}.get(v, v) for v in pixels]
                restore.extend(
                    bytes(16 * a + b for a, b in zip(pixels[::2], pixels[1::2])) * 2
                )
        cart[bank17 + 0x1E00 : bank17 + 0x1EC0] = restore
        layers = out / (name + "-layers.asm")
        layers.write_text(
            f"defc switch={sym['switch']}\ndefc unpacked={sym['unpacked']}\n"
            + here.joinpath("layers.asm").read_text()
        )
        subprocess.run(["z88dk-z80asm", "-b", str(layers)], cwd=root, check=True)
        layer_code = layers.with_suffix(".bin").read_bytes()
        assert len(layer_code) <= 448
        assert layer_code[192:256] == bytes(64)
        cart[table + 64 : table + 256] = layer_code[:192]
        cart[table + 320 : table + 64 + len(layer_code)] = layer_code[256:]
        assert cursor <= extra + 0x2000
        worker = out / (name + "-bitmap.asm")
        stripe = int(os.environ.get("GNG_SCROLL_STRIPE", "0")) if small else 0
        assert stripe in (0, 8, 16, 32, 48, 64, 96)
        overlap = stripe and os.environ.get("GNG_SCROLL_OVERLAP") == "1"
        worker.write_text(
            (f"defc GNG_SCROLL_STRIPE={stripe}\n" if stripe else "")
            + (f"defc GNG_SCROLL_OVERLAP=1\ndefc paint_bank={sym['paint_bank']}\n" if overlap else "")
            + f"defc switch={sym['switch']}\ndefc current={sym['current']}\n"
            + here.joinpath("bitmap.asm").read_text()
        )
        subprocess.run(["z88dk-z80asm", "-b", "-m", str(worker)], cwd=root, check=True)
        data5 = worker.with_suffix(".bin").read_bytes()
        assert len(data5) <= 992
        cart[extra + 8192 : extra + 8192 + len(data5)] = data5
        # The bootstrap copies 1300h bytes following blob. Only its tail
        # beyond the copy is available once bank 0 is mapped at 8000h.
        from atlas import atlas, hud
        painter=out/'paint.asm'
        painter.write_text((here/'paint.asm').read_text())
        subprocess.run(['z88dk-z80asm','-b',str(painter)],check=True)
        code=painter.with_suffix('.bin').read_bytes()
        assert len(code)<=1024
        cart[extra+0x2400:extra+0x2400+len(code)]=code
        cart[extra+0x2800:extra+0x3300]=atlas(rom)+hud(rom)
        pack(
            cart,
            panorama,
            gaps
            + [
                (n + 0x1300, 16384),
                (cursor, extra + 8192),
                (extra + 0x3300, 32 * 16384),
            ],
        )
        assert len(cart) == 512 * 1024
    if bitmap and small:
        from wide import extend
        arthur = None
        converter = os.environ.get("GNG_SPRITE_CONVERTER")
        if converter:
            assert archive, "GNG_SPRITE_CONVERTER requires --arthur ZIP"
            from arthur_rgb import ArthurRGB
            arthur = ArthurRGB(rom, archive, converter)
        extend(cart, rom, out, ink_maps, arthur)
    path = asm.with_suffix(".rom")
    # openMSX may still have the previous cartridge memory-mapped.
    with TemporaryDirectory(dir=path.parent) as stage:
        candidate = Path(stage) / path.name
        candidate.write_bytes(cart)
        candidate.replace(path)
    print(path, hex(len(data)), hashlib.sha256(cart).hexdigest())
