"""Render the SMS round presentation and waiting screen into SCREEN 5 assets."""
import argparse
from collections import Counter
from pathlib import Path

from generate_penguinland_title import ROM_SHA, convert, emit, pack, require, tile
from pack_frontend_bitmap import encode


def word(data, offset):
    return int.from_bytes(data[offset:offset + 2], "little")


def signed(value):
    return value - 256 if value >= 128 else value


def place(image, rows, x, y, transparent=None):
    for line, row in enumerate(rows, y):
        for column, pixel in enumerate(row, x):
            if pixel != transparent:
                image[line][column] = pixel


def cell(image, patterns, cram, entry, x, y):
    rows = tile(patterns, entry & 511)
    if entry & 1024:
        rows.reverse()
    if entry & 512:
        rows = [row[::-1] for row in rows]
    palette = 16 if entry & 2048 else 0
    place(image, [[cram[palette + p] for p in row] for row in rows], x, y)


def sprite(rom, patterns, cram, table, frame, image, x, y):
    pos = word(rom, table + frame * 2)
    for i in range(rom[pos]):
        dy, dx, number = rom[pos + 1 + i * 3:pos + 4 + i * 3]
        rows = [[cram[16 + p] if p else None for p in row]
                for row in tile(patterns, number)]
        place(image, rows, x + signed(dx), y + signed(dy), None)


def indexed_palette(images, transparent=False):
    counts = Counter(pixel for image in images for row in image for pixel in row if pixel is not None)
    colors = [value for value, _ in counts.most_common(15 if transparent else 16)]
    palette = ([0] if transparent else []) + colors
    shift = int(transparent)

    def distance(a, b):
        return sum((((a >> bit) & 3) - ((b >> bit) & 3)) ** 2 for bit in (0, 2, 4))

    indices = {value: shift + min(range(len(colors)), key=lambda n: distance(value, colors[n]))
               for value in counts}
    indices[None] = 0
    return convert(bytes(palette).ljust(16, b"\0")), indices


def bitmap(image, indices):
    return pack([[indices[pixel] for pixel in row] for row in image])


def presentation(rom, out):
    cram = rom[0x1CB0:0x1CD0]
    patterns = rom[0x1D2F0:0x1E290].ljust(8192, b"\0") + rom[0x6363:0x68C3].ljust(0x600, b"\0") + rom[0x1CC70:0x1D2F0]
    screen = [[cram[0]] * 256 for _ in range(192)]
    for address, x, y, size in ((0x1CA7, 7, 9, 8), (0x1C97, 10, 11, 5),
                                 (0x1C9D, 12, 13, 3), (0x1CA1, 10, 15, 5)):
        for i in range(size):
            cell(screen, patterns, cram, (rom[address] << 8) | rom[address + i + 1], (x + i) * 8, y * 8)

    poses = []
    for frame in range(4):
        image = [[cram[0]] * 40 for _ in range(48)]
        sprite(rom, patterns, cram, 0x303B, frame, image, 20, 48)
        poses.append(image)
    messages = []
    for address in (0x1CB80, 0x1CBD0, 0x1CC20):
        message = [[cram[0]] * 160 for _ in range(16)]
        for y in range(2):
            for x in range(20):
                cell(message, patterns, cram, word(rom, address + y * 40 + x * 2), x * 8, y * 8)
        messages.append(message)
    alternate_poses = []
    for address in (0x3130, 0x318A):
        image = [[cram[0]] * 40 for _ in range(48)]
        sprite(rom, patterns, cram, address, 0, image, 20, 48)
        alternate_poses.append(image)
    digits = [[cram[0]] * 8 for _ in range(80)]
    for n in range(10):
        cell(digits, patterns, cram, 0x101 + n, 0, n * 8)
    palette, indices = indexed_palette([screen, *poses, *messages, *alternate_poses, digits])

    out.append("SECTION CODE_11")
    emit(out, "pl_intro_palette", palette)
    emit(out, "pl_intro_fill", bytes([indices[cram[0]] * 17]))
    emit(out, "pl_intro_labels", bitmap(screen[72:128], indices))
    for n, pose in enumerate(poses):
        emit(out, f"pl_intro_pose_{n}", bitmap(pose, indices))
    emit(out, "pl_intro_message", bitmap(messages[0], indices))
    emit(out, "pl_intro_digits", bitmap(digits, indices))
    out.append("SECTION CODE_9")
    for label, message, pose in zip(("clear", "over"), messages[1:], alternate_poses):
        emit(out, f"pl_intro_{label}_message", bitmap(message, indices))
        emit(out, f"pl_intro_{label}_pose", bitmap(pose, indices))


def waiting(rom, out):
    cram = rom[0x1E6E:0x1E8E]
    actor_patterns = rom[0x1E290:0x1FA90]
    patterns = actor_patterns.ljust(8192, b"\0") + rom[0x180DC:0x1963C]
    screen = [[cram[0]] * 256 for _ in range(192)]
    entries = [word(rom, 0x1963C + i * 2) for i in range(768)]
    animated = [(i, entry) for i, entry in enumerate(entries) if 0x140 <= entry & 511 < 0x144]
    for i, entry in enumerate(entries):
        cell(screen, patterns, cram, entry, i % 32 * 8, i // 32 * 8)

    # BgAnim_Upload copies four tiles into VRAM 2800h from SMS bank 5.
    scenery = []
    for frame in range(5):
        source = word(rom, 0x3AB6 + 2 * frame) + 0xC000
        tiles = rom[source:source + 128]
        image = [[0] * 8 for _ in range(8 * len(animated))]
        for n, (_, entry) in enumerate(animated):
            cell(image, tiles, cram, (entry & ~511) | ((entry & 511) - 0x140), 0, n * 8)
        scenery.append(image)
    actors = [[None] * 256 for _ in range(72)]
    for i in range(8):
        sprite(rom, actor_patterns, cram, 0x324F, i, actors, 16 + 32 * i, 40)
        sprite(rom, actor_patterns, cram, 0x3390, i, actors, 16 + 32 * i, 72)
    palette, indices = indexed_palette([screen, actors, *scenery], transparent=True)

    for name, bank, image in (("upper", 8, screen[:96]), ("lower", 8, screen[96:]),
                              ("actors", 10, actors)):
        out.append(f"SECTION CODE_{bank}")
        emit(out, f"pl_wait_{name}", encode(bitmap(image, indices)))
    out.append("SECTION CODE_8")
    emit(out, "pl_wait_palette", palette)
    out.append("SECTION CODE_11")
    assert len(animated) == 4
    emit(out, "pl_wait_bg_frames", b"".join(bitmap(frame, indices) for frame in scenery))
    emit(out, "pl_wait_bg_addresses", b"".join(
        ((i // 32 * 8) * 128 + (i % 32 * 4)).to_bytes(2, "little")
        for i, _ in animated
    ))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    rom = args.sms_rom.read_bytes()
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    lines = []
    presentation(rom, lines)
    waiting(rom, lines)
    args.out.write_text("\n".join(lines) + "\n")

