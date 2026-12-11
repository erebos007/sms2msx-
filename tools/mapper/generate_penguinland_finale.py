"""Extract the two screens, map patches and flying sprite from Ending_Sequence."""
import argparse
from pathlib import Path

from generate_penguinland_intro import bitmap, cell, indexed_palette, tile, word
from generate_penguinland_title import ROM_SHA, emit, require
from pack_frontend_bitmap import encode


def planes(rom, pos):
    decoded = []
    for _ in range(4):
        plane = bytearray()
        while (tag := rom[pos]) != 0:
            pos += 1
            count = tag & 127
            assert count, "invalid zero-count SMS plane run"
            if tag & 128:
                plane.extend(rom[pos:pos + count])
                pos += count
            else:
                plane.extend(bytes((rom[pos],)) * count)
                pos += 1
        decoded.append(plane)
        pos += 1
    assert len({len(plane) for plane in decoded}) == 1
    return bytes(value for pixel in zip(*decoded) for value in pixel)


def paint(image, patterns, palette, entries, x, y, columns):
    for i, entry in enumerate(entries):
        cell(image, patterns, palette, entry, x + (i % columns) * 8, y + (i // columns) * 8)


CREDIT_Y = 175


def paint_credit_line(footer, font, text, top):
    marks = {"&": (0, 24, 36, 24, 42, 36, 26, 0), ":": (0, 0, 24, 24, 0, 24, 24, 0)}
    glyphs = []
    for letter in text:
        if letter == " ":
            glyphs.append(([], 3))
            continue
        if letter in marks:
            rows = [[value & (128 >> pixel) for pixel in range(8)] for value in marks[letter]]
        else:
            glyph = ord(letter) - ord("A") + 17 if letter.isalpha() else int(letter) + 1
            rows = [[pixel == 1 for pixel in row] for row in tile(font, glyph)]
        columns = [x for x in range(8) if any(row[x] for row in rows)]
        left, right = min(columns), max(columns) + 1
        glyphs.append(([row[left:right] for row in rows], right - left + 1))
    x = (256 - sum(width for _, width in glyphs) + 1) // 2
    for rows, width in glyphs:
        for y, row in enumerate(rows, top):
            for column, ink in enumerate(row, x):
                if ink:
                    footer[y][column] = 0
        x += width


def build(rom, out):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    patterns = planes(rom, 0xEC10)
    name = planes(rom, 0xF94E)
    assert len(name) >= 1536
    palette = bytearray(rom[0xEC00:0xEC10] + rom[0x1CC0:0x1CD0])
    palette[16:19] = palette[:3]
    screen = [[palette[16]] * 256 for _ in range(192)]
    paint(screen, patterns, palette, [word(name, i * 2) for i in range(768)], 0, 0, 32)

    patches = []
    for source in (0xFB35, 0xFB55):
        patch = [[palette[16]] * 32 for _ in range(32)]
        paint(patch, patterns, palette, [word(rom, source + i * 2) for i in range(16)], 0, 0, 4)
        patches.append(patch)

    footer = [row.copy() for row in screen[CREDIT_Y:192]]
    font = rom[0x6363:0x68C3]
    paint_credit_line(footer, font, "MSX2 PORT", 0)
    paint_credit_line(footer, font, "EREBOS007 & CODEX 2026", 9)
    sprite = [[palette[16 + p] if p else None for p in row] for row in tile(patterns, 1)]
    first_palette, indices = indexed_palette([screen, sprite, *patches, footer], transparent=True)
    colors = sorted({indices[p] for row in sprite for p in row if p is not None})
    masks = bytes(sum((indices[p] == color) << (7 - x) for x, p in enumerate(row))
                  for color in colors for row in sprite)
    color_table = b"".join(bytes((color,)) * 16 for color in colors)

    second_palette = bytearray(palette)
    second_palette[:5] = rom[0xFB75:0xFB7A]
    second_palette[16] = second_palette[0]
    second = [[second_palette[0]] * 256 for _ in range(192)]
    paint(second, patterns, second_palette, [word(rom, 0xFB7A + i * 2) for i in range(180)], 80, 32, 12)
    last_palette, last_indices = indexed_palette([second])

    out_lines = ["SECTION CODE_9"]
    emit(out_lines, "pl_final_first", encode(bitmap(screen, indices)))
    emit(out_lines, "pl_final_palette", first_palette)
    emit(out_lines, "pl_final_patch_a", bitmap(patches[0], indices))
    emit(out_lines, "pl_final_patch_b", bitmap(patches[1], indices))
    emit(out_lines, "pl_final_credit", bitmap(footer, indices))
    emit(out_lines, "pl_final_patterns", masks)
    emit(out_lines, "pl_final_colors", color_table)
    assert 1 <= len(colors) <= 8
    for label, value in (("pl_final_credit_address", CREDIT_Y * 128),
                         ("pl_final_credit_size", len(footer) * 256 + 128),
                         ("pl_final_sprite_count", len(colors)),
                         ("pl_final_backdrop", indices[palette[16]]),
                         ("pl_final_last_backdrop", last_indices[second_palette[0]])):
        out_lines.extend((f"PUBLIC {label}", f"defc {label} = {value}"))
    emit(out_lines, "pl_final_last", encode(bitmap(second, last_indices)))
    emit(out_lines, "pl_final_last_palette", last_palette)
    out.write_text("\n".join(out_lines) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.out)
