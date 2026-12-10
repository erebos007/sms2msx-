"""Extract editor tiles, toolbar and cursor from the SMS ROM."""
import argparse
from pathlib import Path

from generate_penguinland_intro import cell, word
from generate_penguinland_title import ROM_SHA, convert, emit, pack, require, tile
from pack_frontend_bitmap import encode


def build(rom, out):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    patterns = rom[0x1C000:0x1CA80]
    cram = rom[0x3B67:0x3B87]
    tiles = [tile(patterns, i) for i in range(11)]
    marker = tile(patterns, 11)
    toolbar = [[0] * 256 for _ in range(32)]
    # The toolbar uses background palette 0. Preserve tile flips.
    for i in range(128):
        entry = word(rom, 0x1CA80 + i * 2)
        cell(toolbar, patterns, list(range(16)) * 2, entry, i % 32 * 8, i // 32 * 8)
    for address in (0x7ED4, 0x7EE8):
        offset = (address - 0x7E00) // 2
        y, x = divmod(offset, 32)
        for digit in (0, 1):
            cell(toolbar, patterns, list(range(16)) * 2, 0x34 + digit,
                 (x + digit) * 8, y * 8)
    selection = []
    for y, x in zip(rom[0x3EEE:0x3F06:2], rom[0x3EEF:0x3F06:2]):
        selection.append([row[x:x + 8] for row in toolbar[y - 160:y - 152]])
    assert len(selection) == 12 and all(len(rows) == 8 for rows in selection)

    def cursor(rows):
        return pack([[1 if mask else pixel for mask, pixel in zip(bits, row)]
                     for bits, row in zip(marker, rows)])

    lines = ["SECTION CODE_14"]
    emit(lines, "pl_editor_palette", convert(cram[:16]))
    emit(lines, "pl_editor_tiles", b"".join(pack(rows) for rows in tiles))
    emit(lines, "pl_editor_cursor_tiles", b"".join(cursor(rows) for rows in tiles))
    emit(lines, "pl_editor_toolbar", encode(pack(toolbar)))
    emit(lines, "pl_editor_counter_tiles", b"".join(pack(tile(patterns, 0x34 + n)) for n in range(6)))
    emit(lines, "pl_editor_menu_tiles", b"".join(pack(rows) for rows in selection))
    emit(lines, "pl_editor_menu_cursor", b"".join(cursor(rows) for rows in selection))
    addresses = b"".join(((y + 32) * 128 + x // 2).to_bytes(2, "little")
                         for y, x in zip(rom[0x3EEE:0x3F06:2], rom[0x3EEF:0x3F06:2]))
    emit(lines, "pl_editor_menu_addresses", addresses)
    out.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.out)
