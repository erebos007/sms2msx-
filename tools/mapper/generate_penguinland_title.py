"""Extract the export title from the original SMS ROM for SCREEN 5."""
import argparse
from pathlib import Path

from augment_level01_c0_assets import ROM_SHA, require
from generate_level01_play_palette import convert


def tile(data, index):
    planes = data[index * 32:index * 32 + 32]
    return [
        [sum(((planes[y * 4 + p] >> (7 - x)) & 1) << p for p in range(4))
         for x in range(8)]
        for y in range(8)
    ]


def pack(rows):
    return bytes(row[x] * 16 + row[x + 1]
                 for row in rows for x in range(0, len(row), 2))


def emit(out, label, data):
    out.extend((f"PUBLIC {label}", f"{label}:"))
    for offset in range(0, len(data), 24):
        out.append("    defb " + ",".join(map(str, data[offset:offset + 24])))


def build(rom, path):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    patterns = rom[0x1B19C:0x1B35C] + bytes(64) + rom[0x19C3C:0x1B19C]
    image = [[0] * 256 for _ in range(192)]
    for cell in range(768):
        address = 0x1B35C + 2 * cell
        word = int.from_bytes(rom[address:address + 2], "little")
        rows = tile(patterns, word & 0x1FF)
        if word & 0x400:
            rows.reverse()
        x, y = cell % 32 * 8, cell // 32 * 8
        for line, pixels in enumerate(rows):
            image[y + line][x:x + 8] = pixels[::-1] if word & 0x200 else pixels

    # Title_DrawRoundNumber overlays the two original decimal glyphs.
    for i, index in enumerate((4, 5)):
        for y, row in enumerate(tile(patterns, index), 168):
            x = 192 + i * 8
            image[y][x:x + 8] = row
    out = ["SECTION CODE_8"]
    emit(out, "pl_title_palette", convert(rom[0x492:0x4A2]))
    emit(out, "pl_title_upper", pack(image[:96]))
    for choice, top in enumerate((133, 149, 165)):
        rows = [row[64:80] for row in image[top:top + 16]]
        emit(out, f"pl_title_blank_{choice}", pack(rows))
        for index in range(4):
            for line, pixels in enumerate(tile(patterns, index)):
                row = rows[index // 2 * 8 + line]
                for x, pixel in enumerate(pixels, index % 2 * 8):
                    if pixel:
                        row[x] = pixel
        emit(out, f"pl_title_cursor_{choice}", pack(rows))
    emit(out, "pl_title_round_one", pack(tile(patterns, 5)))
    emit(out, "pl_title_round_two", pack(tile(patterns, 6)))
    emit(out, "pl_title_demo_inputs", rom[0x1FA90:0x1FC90])
    out.append("SECTION CODE_9")
    emit(out, "pl_title_lower", pack(image[96:]))
    path.write_text("\n".join(out) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.out)
