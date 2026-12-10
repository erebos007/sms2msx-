#!/usr/bin/env python3
"""Build SCREEN 5 tiles with full SMS palette indices."""
import argparse
import base64
import csv
import io
import re
import zipfile
from pathlib import Path

from extract_level01_postmap import ROM_SHA, convert_tiles, require


def table(path, name):
    lines = path.read_text().split(f"{name}:\n", 1)[1]
    result = []
    for line in lines.splitlines():
        match = re.fullmatch(r"\s*defb ([0-9,]+)", line)
        if not match:
            break
        result.extend(map(int, match[1].split(",")))
    return bytes(result)


def pack(patterns, colors):
    if len(patterns) != len(colors) or len(patterns) % 8:
        raise ValueError("unmatched SCREEN 4 pattern and color planes")
    data = bytearray()
    for pattern, color in zip(patterns, colors):
        high, low = color >> 4, color & 15
        row = [high if pattern & (128 >> pixel) else low for pixel in range(8)]
        data.extend((row[i] << 4) | row[i+1] for i in range(0, 8, 2))
    return data


def terrain_bitmap(rom, asset_bundle):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    # Round_Setup copies patterns 100h..158h from the start of SMS bank 5.
    packed, _ = convert_tiles(rom[0x14000:0x14000 + 0x59 * 32])
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(asset_bundle.read_bytes()))) as assets:
        metadata = assets.read("level01_pattern_index.csv").decode()
    base = [None] * 90
    for row in csv.DictReader(io.StringIO(metadata)):
        index = int(row["compact_id"])
        tile = int(row["source_sms_tile_id"]) - 0x100
        orientation = row["orientation"]
        if not 0 <= tile < 0x59 or orientation not in ("normal", "hflip"):
            raise ValueError(f"unsupported terrain pattern {row}")
        pixels = packed[tile * 32:(tile + 1) * 32]
        if orientation == "hflip":
            pixels = bytes(
                ((byte & 15) << 4) | (byte >> 4)
                for y in range(0, 32, 4)
                for byte in reversed(pixels[y:y + 4])
            )
        base[index] = pixels
    # Keep the cartridge's existing tile IDs used by the collision/map data.
    return bytearray(b"".join(base) + packed[0x20 * 32:0x30 * 32] + packed[0x1C * 32:0x20 * 32])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--asset-b64", type=Path, required=True)
    parser.add_argument("--postmap", type=Path, required=True)
    parser.add_argument("--ending", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    bitmap = terrain_bitmap(args.sms_rom.read_bytes(), args.asset_b64)
    bitmap += (args.postmap / "postmap_bitmap.bin").read_bytes()
    ending_patterns = table(args.ending, "ending_patterns")
    ending_colors = table(args.ending, "ending_colors")
    first = int(re.search(r"defc ending_first_vram = (\d+)", args.ending.read_text())[1]) // 8
    del bitmap[first * 32:]
    bitmap += pack(ending_patterns, ending_colors)
    if len(bitmap) > 8192:
        raise ValueError("bitmap atlas exceeds 256 tiles")
    bitmap.extend(bytes(8192-len(bitmap)))
    lines = ["SECTION CODE_1", "PUBLIC pl_bitmap_tiles", "pl_bitmap_tiles:"]
    for i in range(0, len(bitmap), 24):
        lines.append("    defb " + ",".join(map(str, bitmap[i:i+24])))
    args.out.write_text("\n".join(lines)+"\n")


if __name__ == "__main__":
    main()
