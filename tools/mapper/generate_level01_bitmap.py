#!/usr/bin/env python3
"""Build SCREEN 5 tiles from the same pattern/color bytes as SCREEN 4."""
import argparse
import re
from pathlib import Path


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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--terrain", type=Path, required=True)
    parser.add_argument("--postmap", type=Path, required=True)
    parser.add_argument("--ending", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    bitmap = pack(table(args.terrain, "level01_patterns"), table(args.terrain, "level01_colors"))
    bitmap += pack((args.postmap / "postmap_patterns.bin").read_bytes(),
                   (args.postmap / "postmap_colors.bin").read_bytes())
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
