#!/usr/bin/env python3
"""Convert the level-one ending panel and digits from the private SMS ROM."""

import argparse
import json
import struct
import sys
from pathlib import Path

from augment_level01_c0_assets import ROM_SHA, convert_g3, require
from generate_level01_button2_bank3 import array

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"extract"))
from convert_sms_tiles import convert_tiles


def build(rom,postmap,output):
    require(rom,131072,ROM_SHA,"original SMS ROM")
    first=110+json.loads(postmap.read_text())["pattern_count"]
    words=list(struct.unpack_from("<110H",rom,0x18000))
    # Ending_Draw's level-1 score award and the TIME label.
    for offset in (0x3922,0x3945):
        size=6 if offset==0x3922 else 5
        words.extend(0x100+tile for tile in rom[offset+1:offset+1+size])
    words.extend(range(0x144,0x14e))
    ids,packed,tiles={},bytearray(),bytearray()
    for word in words:
        if word&0xfc00 or not 0x100<=(word&0x1ff)<=0x158:
            raise ValueError(f"unhandled ending panel tile {word:04x}")
        if word not in ids:
            source=0x14000+32*((word&0x1ff)-0x100)
            pixels,_=convert_tiles(rom[source:source+32])
            if word&0x200:
                pixels=bytes(((b&15)<<4)|(b>>4)
                    for y in range(0,32,4) for b in pixels[y:y+4][::-1])
            ids[word]=first+len(ids)
            packed.extend(pixels)
        tiles.append(ids[word])
    if first+len(ids)>256:
        raise ValueError("ending panel exceeds the SCREEN 4 tile atlas")
    patterns,colors,_=convert_g3(packed)
    size=len(ids)*8
    tables = (("ending_panel", tiles[:110]), ("ending_score", tiles[110:116]),
              ("ending_time", tiles[116:121]), ("ending_digits", tiles[121:]),
              ("ending_patterns", patterns[:size]), ("ending_colors", colors[:size]))
    if output.suffix == ".asm":
        lines = ["SECTION CODE_1", "PUBLIC ending_first_vram",
                 f"defc ending_first_vram = {first * 8}"]
        for name, data in tables:
            lines.extend((f"PUBLIC {name}", f"{name}:"))
            for offset in range(0, len(data), 24):
                values = ",".join(str(value) for value in data[offset:offset+24])
                lines.append(f"    defb {values}")
            lines.extend((f"PUBLIC {name}_end", f"{name}_end:"))
    else:
        lines = [f"#define PL_ENDING_FIRST_TILE {first}U"]
        for name, data in tables:
            lines.extend(array(name, data))
    output.write_text("\n".join(lines)+"\n")


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom",required=True,type=Path)
    parser.add_argument("--postmap",required=True,type=Path)
    parser.add_argument("--out",required=True,type=Path)
    args=parser.parse_args()
    build(args.sms_rom.read_bytes(),args.postmap,args.out)
