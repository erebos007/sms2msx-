#!/usr/bin/env python3
"""Convert the seven Level 1 post-map bands into local SCREEN 4 assets."""

import argparse
import json
import struct
import sys
from pathlib import Path

from augment_level01_c0_assets import ROM_SHA, convert_g3, digest, require

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "extract"))
from convert_sms_tiles import convert_tiles


def build(rom, output):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    # Round_Setup loads 101 patterns from bank 5 A7A0h to VRAM 6B20h.
    patterns = rom[0x167A0:0x17440]
    # Scroll_Update streams seven 16-pixel bands from bank 5 B740h.
    words = struct.unpack("<448H", rom[0x17740:0x17AC0])
    if words[-64:] != (0xFFFF,) * 64 or 0xFFFF in words[:-64]:
        raise ValueError("unexpected blank sentinel layout")
    packed = bytearray(32)
    ids = {bytes(32): 0}
    tilemap = bytearray()
    classes = bytearray()
    for word in words:
        classes.append((word >> 8) & 0xF0)
        if word == 0xFFFF:
            # The last band consists of sentinel entries. The port uses
            # a blank tile for them and retains the original logical class.
            tilemap.append(0)
            continue
        tile = (word & 0x1FF) - 0x159
        if not 0 <= tile < 101 or word & 0xF800:
            raise ValueError(f"unsupported post-map entry {word:04x}")
        sms = patterns[tile * 32:(tile + 1) * 32]
        pixels, _ = convert_tiles(sms)
        rows = [pixels[i:i + 4] for i in range(0, 32, 4)]
        if word & 0x0400:
            rows.reverse()
        if word & 0x0200:
            rows = [bytes(((b & 0x0F) << 4) | (b >> 4) for b in row[::-1]) for row in rows]
        oriented = b"".join(rows)
        if oriented not in ids:
            ids[oriented] = len(ids)
            packed.extend(oriented)
        tilemap.append(ids[oriented])

    if len(ids) + 110 > 256:
        raise ValueError("post-map atlas exceeds the currently available SCREEN 4 tile IDs")
    section_size = len(ids) * 8
    patterns, colors, lossy_pixels = convert_g3(packed)
    # One section is sufficient. The SCREEN 4 uploader mirrors it into each third.
    assets = {
        "postmap_pnt.bin": tilemap,
        "postmap_classes.bin": classes,
        "postmap_patterns.bin": patterns[:section_size],
        "postmap_bitmap.bin": packed,
        "postmap_colors.bin": colors[:section_size],
    }
    output.mkdir(parents=True, exist_ok=True)
    for name, data in assets.items():
        (output / name).write_bytes(data)
    report = {
        "rom_sha256": ROM_SHA,
        "width_tiles": 32,
        "height_tiles": 14,
        "first_world_tile_row": 110,
        "first_sms_map_row": 0x37,
        "last_sms_map_row": 0x3D,
        "pattern_count": len(ids),
        "atlas_pixels_discarded": lossy_pixels,
        "blank_sentinel_entries": words.count(0xFFFF),
        "assets_sha256": {name: digest(data) for name, data in assets.items()},
    }
    (output / "postmap_manifest.json").write_text(json.dumps(report, indent=2) + "\n")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    print(json.dumps(build(args.sms_rom.read_bytes(), args.out), indent=2))
