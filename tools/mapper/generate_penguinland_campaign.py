"""Pack SMS rounds into 16 KiB logical MegaROM banks."""
import argparse
import struct
import sys
from pathlib import Path

from generate_level01_bitmap import table
from generate_penguinland_title import convert, emit

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "re" / "penguinland"))
from extract_level01_classes_from_rom import CLASSES, round_record

FIRST = 1
LAST = 50
BANK = 12
ROUNDS_PER_BANK = 25


def fixed(data, size):
    if len(data) > size:
        raise ValueError(f"{len(data)} bytes exceed the {size}-byte round field")
    return bytes(data).ljust(size, b"\0")


def assets(rom, level, templates):
    record = round_record(rom, level)[3]
    spawns, animated = bytearray(), bytearray()
    for cell, code in enumerate(code for pair in record for code in (pair >> 4, pair & 15)):
        row, col = divmod(cell, 16)
        tiles = templates[code or 11]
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
    return metadata + record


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

    lines = ["SECTION CODE_3"]
    classes = [int(CLASSES[f"{code:X}"], 16) if code <= 10 else 0 for code in range(15)]
    emit(lines, "pl_campaign_templates", b"".join(
        templates.get(code, templates[11]) + bytes((classes[code],)) for code in range(15)
    ))
    # The fourth wall quad uses the atlas's horizontally flipped patterns.
    sms_wall_words = {25: 0x130, 29: 0x134, 33: 0x138, 82: 0x33C}
    first_sms_tile = {sms_wall_words[tiles[0]]: code
                      for code, tiles in templates.items() if code >= 11}
    wall = bytearray()
    for index in range(16):
        pointer = struct.unpack_from("<H", rom, 0x24A7 + 2 * index)[0]
        tile = struct.unpack_from("<H", rom, pointer)[0]
        wall.append(first_sms_tile[tile])
    emit(lines, "pl_campaign_wall_variants", wall)
    for first in range(FIRST, LAST + 1, ROUNDS_PER_BANK):
        bank = BANK + (first - FIRST) // ROUNDS_PER_BANK
        rounds = range(first, min(first + ROUNDS_PER_BANK, LAST + 1))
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
