"""Pack later SMS rounds into 16 KiB logical MegaROM banks."""
import argparse
import struct
import sys
from pathlib import Path

from generate_level01_bitmap import table
from generate_penguinland_title import convert, emit

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "re" / "penguinland"))
from extract_level01_classes_from_rom import CLASSES, round_record

FIRST = 3
LAST = 50
BANK = 15


def fixed(data, size):
    if len(data) > size:
        raise ValueError(f"{len(data)} bytes exceed the {size}-byte round field")
    return bytes(data).ljust(size, b"\0")


def assets(rom, level, templates):
    record = round_record(rom, level)[3]
    world = bytearray(3520)
    classes, spawns, animated = bytearray(), bytearray(), bytearray()
    for cell, code in enumerate(code for pair in record for code in (pair >> 4, pair & 15)):
        row, col = divmod(cell, 16)
        dest = row * 64 + col * 2
        tiles = templates[code if code else 11 + ((cell ^ (cell >> 3)) & 3)]
        world[dest:dest + 2], world[dest + 32:dest + 34] = tiles[:2], tiles[2:]
        classes.append(int(CLASSES[f"{code:X}"], 16))
        if code >= 8:
            spawns.extend((row, 16 * col + 8, code))
        if tiles[0] == 41:
            assert tiles == bytes((41, 42, 43, 44))
            animated.extend(struct.pack("<HB", row * 16, col * 16))

    count = rom[0xA864 + level - 1]
    pointer = struct.unpack_from("<H", rom, 0xA800 + 2 * (level - 1))[0]
    bonuses = rom[pointer:pointer + 3 * count]
    assert all(0x36 <= state <= 0x3B for _, _, state in struct.iter_unpack("BBB", bonuses))
    cram = bytearray(rom[0x209A:0x20AA])
    position = 0x1FCC0 + 3 * level
    cram[0], cram[10] = rom[position:position + 2]
    metadata = (convert(cram) + fixed(spawns + b"\xff", 52) + fixed(bonuses + b"\xff", 49)
                + fixed(bytes((len(animated) // 3,)) + animated, 64))
    return world + metadata + classes


def build(rom, terrain, out):
    world = table(terrain, "level01_world")
    record = round_record(rom, 1)[3]
    templates = {}
    snow = set()
    for cell, code in enumerate(code for pair in record for code in (pair >> 4, pair & 15)):
        dest = cell // 16 * 64 + cell % 16 * 2
        tiles = world[dest:dest + 2] + world[dest + 32:dest + 34]
        if code:
            assert templates.setdefault(code, tiles) == tiles
        else:
            snow.add(tiles)
    assert len(snow) == 4 and len(templates) == 10
    templates.update(enumerate(sorted(snow), 11))

    lines = []
    for first in range(FIRST, LAST + 1, 3):
        bank = BANK + (first - FIRST) // 3
        rounds = range(first, min(first + 3, LAST + 1))
        lines.append(f"SECTION CODE_{bank}")
        lines.append("    defw " + ",".join(f"campaign_round_{level}" for level in rounds))
        for level in rounds:
            emit(lines, f"campaign_round_{level}", assets(rom, level, templates))
    out.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--terrain", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.terrain, args.out)
