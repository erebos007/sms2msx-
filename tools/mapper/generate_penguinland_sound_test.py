"""Extract the hidden SMS sound test's two text rows and request list."""
import argparse
from pathlib import Path

from generate_penguinland_intro import bitmap, cell, indexed_palette, word
from generate_penguinland_title import ROM_SHA, emit, require
from pack_frontend_bitmap import encode


def build(rom, out):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    patterns = rom[0x6363:0x68C3]
    cram = bytearray(rom[0x492:0x4B2])
    cram[:5] = rom[0x49E0:0x49E5]
    cram[16] = cram[0]
    screen = [[cram[0]] * 256 for _ in range(192)]
    for i in range(10):
        cell(screen, patterns, cram, word(rom, 0x49E6 + i * 2), 88 + 8 * i, 64)

    labels = []
    requests = []
    for address in range(0x49FA, 0x4B59, 25):
        requests.append(rom[address])
        row = [[cram[0]] * 96 for _ in range(8)]
        for i in range(12):
            cell(row, patterns, cram, word(rom, address + 1 + i * 2), i * 8, 0)
        labels.append(row)
    assert len(requests) == 15 and requests[-1] == 0
    palette, indices = indexed_palette([screen, *labels])
    lines = ["SECTION CODE_15"]
    emit(lines, "pl_sound_test_screen", encode(bitmap(screen, indices)))
    emit(lines, "pl_sound_test_palette", palette)
    emit(lines, "pl_sound_test_labels", b"".join(bitmap(row, indices) for row in labels))
    emit(lines, "pl_sound_test_requests", bytes(requests))
    directions = {1: 1, 2: 5, 4: 7, 8: 3}
    lines.append("SECTION CODE_8")
    emit(lines, "pl_title_secret_sequence", bytes(directions[v] for v in rom[0x4BA8:0x4BB0]))
    out.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.out)
