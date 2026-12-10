#!/usr/bin/env python3
"""Pack SMS player poses for transparent SCREEN 5 blits."""
import argparse
import struct
from pathlib import Path

from augment_level01_c0_assets import ROM_SHA, require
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


def build(rom, out):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    palette = bytearray(rom[0x209A:0x20AA])
    palette[0], palette[10] = rom[0x1FCC0:0x1FCC2]
    def distance(a,b):
        return sum((((a >> bit)&3)-((b >> bit)&3))**2 for bit in (0,2,4))
    mapping = [0] + [min(range(1,16), key=lambda i:distance(color,palette[i]))
                     for color in rom[0x20AB:0x20BA]]
    table = struct.unpack_from("<H",rom,0x0938)[0]
    atlas = bytearray(128*160)
    rectangles = []
    for index, frame in enumerate(PLAYER_FRAMES):
        source = struct.unpack_from("<H",rom,table+2*frame)[0]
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
    lines = ["SECTION code_compiler", "PUBLIC pl_bitmap_pose_rects", "pl_bitmap_pose_rects:"]
    lines += ["    defb " + ",".join(map(str,rectangles[i:i+24])) for i in range(0,len(rectangles),24)]
    lines += ["SECTION CODE_6", "PUBLIC pl_bitmap_pose_stream", "pl_bitmap_pose_stream:"]
    encoded = compress(atlas)
    lines += ["    defb " + ",".join(map(str,encoded[i:i+24])) for i in range(0,len(encoded),24)]
    out.write_text("\n".join(lines)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.out)
