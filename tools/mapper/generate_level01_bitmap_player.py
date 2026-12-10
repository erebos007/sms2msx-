#!/usr/bin/env python3
"""Pack SMS player poses for transparent SCREEN 5 blits."""
import argparse
import struct
from pathlib import Path

from augment_level01_c0_assets import ROM_SHA, require
from generate_level01_bitmap import table as terrain_table
from extract_level01_postmap import convert_tiles
from generate_level01_sprite_art import PLAYER_FRAMES, pixels


def compress(data):
    out = bytearray()
    position = 0
    while position != len(data):
        start = position
        zero = data[position] == 0
        while position != len(data) and position-start < 127 and (data[position] == 0) == zero:
            position += 1
        out.append(position-start | (0x80 if zero else 0))
        if not zero:
            out.extend(data[start:position])
    out.append(0)
    return out


def build(rom, terrain, out):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    palette = bytearray(rom[0x209A:0x20AA])
    palette[0], palette[10] = rom[0x1FCC0:0x1FCC2]
    def distance(a,b):
        return sum((((a >> bit)&3)-((b >> bit)&3))**2 for bit in (0,2,4))
    mapping = [0] + [min(range(1,16), key=lambda i:distance(color,palette[i]))
                     for color in rom[0x20AB:0x20BA]]
    pose_table = struct.unpack_from("<H",rom,0x0938)[0]
    atlas = bytearray(128*160)
    rectangles = []
    for index, frame in enumerate(PLAYER_FRAMES):
        source = struct.unpack_from("<H",rom,pose_table+2*frame)[0]
        pose = pixels(rom,0x1452,-12,-24,32,0x4000+source,4,8)
        opaque = [(x,y) for y,row in enumerate(pose) for x,value in enumerate(row) if value]
        left, top = min(x for x,y in opaque), min(y for x,y in opaque)
        right, bottom = max(x for x,y in opaque)+1, max(y for x,y in opaque)+1
        rectangles.extend((left,top,right-left,bottom-top))
        offset = 32*(index//8)*128+16*(index%8)
        for y,row in enumerate(pose):
            for x in range(0,32,2):
                atlas[offset+y*128+x//2] = mapping[row[x]]*16+mapping[row[x+1]]
    # Original TIME metasprite and digits, including their black outlines.
    # The last four 32x32 pose slots leave x128..255, y480..511 free.
    if len(PLAYER_FRAMES) > 36:
        raise ValueError("player poses overlap the HUD atlas")
    glyphs = [(128, 32, pixels(rom, 0x2C28, -16, -8, 32, 0x14E20, 0x10, 0xCC))]
    glyphs.extend(
        (160 + digit * 8, 8, pixels(rom, 0x2C37 + digit * 2, -4, -8, 16, 0x14E20, 0x10, 0xCC))
        for digit in range(10)
    )
    for left, width, glyph in glyphs:
        for y, row in enumerate(glyph[:8], start=128):
            for x in range(0, width, 2):
                first, second = row[x:x+2]
                if first > 2 or second > 2:
                    raise ValueError("unexpected SMS HUD color")
                atlas[y * 128 + (left + x) // 2] = first * 16 + second
    # SMS BgAnim_Upload supplies four consecutive tiles for each frame.
    for phase in range(6):
        start = 0x14B20 + phase * 128
        frame, _ = convert_tiles(rom[start:start + 128])
        for tile in range(4):
            for row in range(8):
                offset = (144 + 8 * (tile // 2) + row) * 128 + 64 + phase * 8 + 4 * (tile % 2)
                source = tile * 32 + row * 4
                atlas[offset:offset + 4] = frame[source:source + 4]

    lines = ["SECTION code_compiler", "PUBLIC pl_bitmap_pose_rects", "pl_bitmap_pose_rects:"]
    lines += ["    defb " + ",".join(map(str,rectangles[i:i+24])) for i in range(0,len(rectangles),24)]
    for level in (1, 2):
        world = terrain_table(terrain, f"level{level:02d}_world")
        positions = [pos for pos, tile in enumerate(world) if tile == 41]
        covered = set()
        symbol = f"pl_bitmap_anim_level{level}"
        lines += [f"PUBLIC {symbol}", f"{symbol}:", f"    defb {len(positions)}"]
        for pos in positions:
            group = (pos, pos + 1, pos + 32, pos + 33)
            if pos % 32 >= 31 or tuple(world[i] for i in group) != (41, 42, 43, 44):
                raise ValueError(f"incomplete animated terrain at {pos}")
            covered.update(group)
            lines += [f"    defw {pos // 32 * 8}", f"    defb {pos % 32 * 8}"]
        if covered != {i for i, tile in enumerate(world) if 41 <= tile <= 44 or 86 <= tile <= 89}:
            raise ValueError(f"unsupported animated terrain in level {level}")

    lines += ["SECTION CODE_6", "PUBLIC pl_bitmap_pose_stream", "pl_bitmap_pose_stream:"]
    encoded = compress(atlas)
    lines += ["    defb " + ",".join(map(str,encoded[i:i+24])) for i in range(0,len(encoded),24)]
    out.write_text("\n".join(lines)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--terrain", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.terrain, args.out)
