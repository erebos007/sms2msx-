#!/usr/bin/env python3
"""Convert SMS Level 1 metasprites into SCREEN 4 sprite patterns."""
import argparse
import struct
import sys
from collections import Counter
from itertools import combinations
from pathlib import Path

from augment_level01_c0_assets import ROM_SHA, require
from generate_level01_button2_bank3 import array


PLAYER_FRAMES = (1, 2, 7, 8, 9, 10, 0x11, 0x12, 0x0b, 0x0c, 0x0d, 0x0e,
                 0x0f, 0x10, 3, 4, 5, 6, 0x13, 0x14, 0x15, 0x16, *range(0x1b,0x29))


def pixels(rom, table, left, top, size, upload, first_tile, count):
    ptr = struct.unpack_from("<H", rom, table)[0]
    canvas = [bytearray(size) for _ in range(size)]
    for oy, ox, tile in struct.iter_unpack("bbB", rom[ptr+1:ptr+1+3*rom[ptr]]):
        if not (left <= ox <= left + size - 8 and top <= oy <= top + size - 8 and first_tile <= tile < first_tile + count):
            raise ValueError("unexpected idle sprite layout")
        offset = upload + (tile-first_tile)*32
        data = rom[offset:offset+32]
        for row in range(8):
            planes = data[row*4:row*4+4]
            for x in range(8):
                color = sum(((plane >> (7-x)) & 1) << i for i, plane in enumerate(planes))
                if color:
                    canvas[oy-top+row][ox-left+x] = color
    return canvas


def encode(canvas, x, y, color_map, layer_count=2, color_costs=None):
    masks = [bytearray(32), bytearray(32)]
    colors = [bytearray(16), bytearray(16)]
    for i, row in enumerate(canvas[y:y+16]):
        source_line = row[x:x+16]
        line = [color_map[color] for color in source_line]
        if color_costs is not None and any(bool(src) != bool(dst) for src, dst in zip(source_line, line)):
            raise ValueError("sprite palette changed opacity")
        counts = Counter(color for color in line if color)
        best = sorted(counts, key=lambda color: (-counts[color], color))[:layer_count]
        if not best:
            continue
        if color_costs is not None and len(counts) > layer_count:
            source = Counter(color for color in source_line if color)

            def error(candidate):
                return sum(weight * min(color_costs[color][index] for index in candidate)
                           for color, weight in source.items())

            best = min(combinations(counts, layer_count), key=error)
        for layer, color in enumerate(best):
            colors[layer][i] = color
        expected = [0, 0]
        for j, color in enumerate(line):
            if color:
                if color_costs is None:
                    layer = int(len(best) > 1 and color == best[1])
                else:
                    source_color = source_line[j]
                    layer = min(range(len(best)), key=lambda index: color_costs[source_color][best[index]])
                half = j // 8
                bit = 128 >> (j % 8)
                expected[half] |= bit
                masks[layer][i + 16 * half] |= bit
        for half, opaque in enumerate(expected):
            offset = i + 16 * half
            first, second = masks[0][offset], masks[1][offset]
            if (first | second) != opaque or first & second:
                raise ValueError("SCREEN 4 layers changed sprite coverage")
    return b"".join(masks), b"".join(colors)


def build(rom, out, patterns_c, gangow_spawns, bonus_spawns):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"re"/"penguinland"))
    from extract_level01_classes_from_rom import round_record
    gangow_tables, bonus_tables = [], []
    native_gangow = gangow_spawns.suffix == ".asm"
    if native_gangow:
        gangow_tables.append("SECTION CODE_7")
    native_bonus = bonus_spawns.suffix == ".asm"
    if native_bonus:
        bonus_tables.append("SECTION CODE_5")
    for level in (1, 2):
        _, _, _, record = round_record(rom, level)
        spawns = bytearray()
        for row in range(55):
            for col in range(16):
                pair = record[row*8+col//2]
                code = (pair if col&1 else pair>>4)&15
                if code>=8:
                    spawns.extend((row, 16*col+8, code))
        if native_gangow:
            label = f"_pl_gangow_round{level}"
            spawns.append(0xFF)
            gangow_tables.extend((f"PUBLIC {label}", f"{label}:"))
            for offset in range(0, len(spawns), 24):
                values = ",".join(str(value) for value in spawns[offset:offset+24])
                gangow_tables.append(f"    defb {values}")
        else:
            gangow_tables.extend(array(f"level{level:02d}_gangow_spawns", spawns))
        bonus_count=rom[0xA864+level-1]
        bonus_start=struct.unpack_from("<H",rom,0xA800+2*(level-1))[0]
        bonuses=bytearray()
        for row,x,state in struct.iter_unpack("BBB",rom[bonus_start:bonus_start+3*bonus_count]):
            if not 0x36 <= state <= 0x3B:
                raise ValueError(f"unexpected round {level} bonus state {state:02x}")
            if native_bonus:
                bonuses.extend((row, x, state))
            elif state == 0x3A:
                bonuses.extend((row, x))
        if native_bonus:
            label = f"pl_bonus_round{level}"
            bonuses.append(0xFF)
            bonus_tables.extend((f"PUBLIC {label}", f"{label}:"))
            for offset in range(0, len(bonuses), 24):
                values = ",".join(str(value) for value in bonuses[offset:offset+24])
                bonus_tables.append(f"    defb {values}")
        else:
            bonus_tables.extend(array(f"level{level:02d}_bonus_spawns", bonuses))
    gangow_spawns.write_text("\n".join(gangow_tables) + "\n")
    if native_bonus:
        bonus_tables.extend(("SECTION code_compiler", "PUBLIC pl_bonus_curve", "pl_bonus_curve:"))
        curve = rom[0x43A3:0x4425]
        for offset in range(0, len(curve), 24):
            bonus_tables.append("    defb " + ",".join(map(str, curve[offset:offset+24])))
    bonus_spawns.write_text("\n".join(bonus_tables) + "\n")
    palette = list(rom[0x209A:0x20AA])
    palette[0], palette[10] = rom[0x1FCC0:0x1FCC2]
    def distance(a, b):
        return sum((((a >> shift) & 3) - ((b >> shift) & 3))**2 for shift in (0, 2, 4))
    sms_sprite_colors = [0, *rom[0x20AB:0x20BA]]
    color_costs = [[distance(color, target) for target in palette]
                   for color in sms_sprite_colors]
    colors_map = [0] + [min(range(1, 16), key=costs.__getitem__)
                        for costs in color_costs[1:]]
    native_costs = color_costs if out.suffix == ".asm" else None
    # Gfx_FrameUpdates reads the pointer at 0938h, then indexes the
    # normal-mode upload table by Penguin.frame. Frame 0 is not an
    # idle pose: Penguin_Init selects 1, and Walk adds the facing bit
    # to the idle frame (1 for left, 2 for right).
    upload_table = struct.unpack_from("<H", rom, 0x0938)[0]
    poses = []
    # The first two distinct walking poses are the 07h and 09h entries
    # of Penguin_Walk's table at 1471h, plus the right-facing bit.
    for frame in PLAYER_FRAMES:
        address = struct.unpack_from("<H", rom, upload_table + frame * 2)[0]
        if not 0x8000 <= address <= 0xBF00:
            raise ValueError("penguin pattern upload outside SMS bank 3")
        poses.append(pixels(rom, 0x1452, -12, -24, 32, 0xC000 + address - 0x8000, 4, 8))
    egg_frame = ((0x50 + 2) & 0x1C) // 4 + 1
    egg_upload = struct.unpack_from("<H", rom, 0x0926 + egg_frame * 2)[0]
    egg = pixels(rom, 0x1843, -8, -17, 16, 0xC000 + egg_upload - 0x8000, 12, 4)
    rolling_egg = [
        pixels(rom, 0x1843, -8, -17, 16,
               0x4000+struct.unpack_from("<H",rom,0x0926+frame*2)[0],12,4)
        for frame in range(1,9)
    ]
    field_images = [
        pixels(rom, descriptor, -8, -8, 16, 0x14E20, 0x10, 2)
        for descriptor in (0x1858, 0x185A)
    ]
    # Round_TimedSpawn descriptors 2C97h and 2C9Fh use the same
    # bank-5 upload as the Force Field, at tile A8h and above.
    birds = [
        pixels(rom, descriptor, -12, -24, 32, 0x14E20, 0x10, 0xCC)
        for descriptor in range(0x2C97, 0x2C9F, 2)
    ]
    brick = pixels(rom, 0x2C9F, -8, -8, 16, 0x14E20, 0x10, 0xCC)
    gangows = [
        pixels(rom, descriptor, -16, -24, 32, 0x14E20, 0x10, 0xCC)
        for descriptor in range(0x2C73, 0x2C97, 2)
    ]
    rock = pixels(rom, 0x2EF9, -8, -17, 16, 0x14E20, 0x10, 0xCC)
    bombs = [
        pixels(rom, descriptor, -8, -32, 32, 0x14E20, 0x10, 0xCC)
        for descriptor in (0x2FEC, 0x2FEE)
    ]
    moving_block = pixels(rom, 0x1AE4, -8, -17, 16, 0x14E20, 0x10, 0xCC)
    bonus = pixels(rom, 0x4391, -8, -4, 16, 0x14E20, 0x10, 0xCC)
    bonus_variants = [
        pixels(rom, descriptor, left, top, 16, 0x14E20, 0x10, 0xCC)
        for descriptor, left, top in ((0x4370,-8,-8),(0x437F,-8,-8),(0x4388,-8,-8),
                                      (0x4391,-8,-4),(0x439A,-8,-4))
    ]
    special_bonus = [pixels(rom, descriptor, -16, -12, 32, 0x14E20, 0x10, 0xCC)
                     for descriptor in (0x433A, 0x433C)]
    miss_egg = pixels(rom, 0x2B5A, -16, -16, 32, 0x14E20, 0x10, 0xCC)
    ending_bears = [
        pixels(rom, descriptor, -8, -16, 16, 0x17440, 0x40, 24)
        for descriptor in (*range(0x3792,0x379a,2),*range(0x37c1,0x37c9,2))
    ]
    time_label = pixels(rom, 0x2C28, -16, -8, 32, 0x14E20, 0x10, 0xCC)
    time_digits = [
        pixels(rom, descriptor, -4, -8, 16, 0x14E20, 0x10, 0xCC)
        for descriptor in range(0x2C37,0x2C4B,2)
    ]
    # SMS HUD uses color 1 for the strokes and color 2 for the outline.
    # The MSX SAT adds an opaque backing under the white strokes.
    clock_colors = [0, 1] + [0] * 14 if out.suffix == ".asm" else colors_map
    palettes, layers = {}, {}
    atlas = bytearray()

    def metadata_array(name, values):
        if out.suffix != ".asm":
            return array(name, values)
        lines = [f"PUBLIC _{name}", f"_{name}:"]
        for offset in range(0, len(values), 24):
            data = ",".join(str(value) for value in values[offset:offset+24])
            lines.append(f"    defb {data}")
        return lines

    def sprite_table(number, images):
        color_ids, indices = [], []

        def append_layers(pattern, lines, count=2, skip_blank=True):
            for i in range(count):
                mask, color = pattern[i*32:(i+1)*32], lines[i*16:(i+1)*16]
                if skip_blank and not any(mask):
                    indices.append(65535 if number==4 else 255)
                    color_ids.append(255)
                    continue
                if mask not in layers:
                    if len(layers)==(512 if number==4 else 255):
                        raise ValueError("sprite pattern catalogue exceeds its index width")
                    layers[mask] = len(layers)
                    atlas.extend(mask)
                indices.append(layers[mask])
                color_ids.append(palettes.setdefault(color, len(palettes)))
                if color_ids[-1] >= (512 if number==4 else 255):
                    raise ValueError("sprite palette catalogue exceeds its index width")

        def append_large(images, skip_blank=True):
            for image in images:
                for x, y in ((0,0),(16,0),(0,16),(16,16)):
                    append_layers(*encode(image,x,y,colors_map,color_costs=native_costs), skip_blank=skip_blank)

        append_large(images)
        if number!=4 and 255 in indices:
            raise ValueError("direct player SAT packing requires four populated layers per band")
        player_descriptors = [
            value for mask, color in zip(indices, color_ids)
            for value in (mask & 255, mask >> 8, color & 255, color >> 8)
        ]
        if number==0:
            append_layers(*encode(egg,0,0,colors_map,color_costs=native_costs))
            for field in field_images:
                masks, lines = encode(field, 0, 0, colors_map)
                if not any(masks[:32]) or any(masks[32:]):
                    raise ValueError("unexpected Force Field palette layers")
                append_layers(masks, lines, count=1)
            append_large(birds)
            append_layers(*encode(brick,0,0,colors_map,color_costs=native_costs))
            append_layers(*encode(rock,0,0,colors_map,color_costs=native_costs))
            for bomb in bombs:
                for y in (0,16):
                    append_layers(*encode(bomb,0,y,colors_map,color_costs=native_costs))
            append_layers(*encode(moving_block,0,0,colors_map,color_costs=native_costs))
            append_large(gangows)
            append_layers(*encode(bonus,0,0,colors_map,color_costs=native_costs))
            for bear in ending_bears:
                append_layers(*encode(bear,0,0,colors_map,color_costs=native_costs))
            for x in (0,16):
                append_layers(*encode(time_label,x,0,clock_colors,1),count=1)
            for digit in time_digits:
                append_layers(*encode(digit,0,0,clock_colors,1),count=1)
            for egg_image in rolling_egg:
                append_layers(*encode(egg_image,0,0,colors_map,color_costs=native_costs))
            if out.suffix == ".asm":
                assert len(indices) == 256
                for variant in bonus_variants:
                    append_layers(*encode(variant,0,0,colors_map,color_costs=native_costs))
        tables = metadata_array(f"pl_sprite_color_ids_{number}", [index&255 for index in color_ids])
        tables.extend(metadata_array(f"pl_sprite_indices_{number}", [index&255 for index in indices]))
        if number==4:
            tables.extend(metadata_array("pl_sprite_player_mask_high", [index>>8 for index in indices]))
            tables.extend(metadata_array("pl_sprite_player_color_high", [index>>8 for index in color_ids]))
        if out.suffix == ".asm":
            tables.extend(metadata_array(f"pl_player_pose_{number}", player_descriptors))
            if number == 0:
                actor_layers = [value for pair in zip(indices, color_ids) for value in pair]
                tables.extend(metadata_array("pl_actor_layers", actor_layers))
            if number == 4:
                indices.clear()
                color_ids.clear()
                append_large(special_bonus)
                tables.extend(("PUBLIC pl_miss_egg_layer",
                               f"defc pl_miss_egg_layer = {len(indices)}"))
                for x in (0, 16):
                    append_layers(*encode(miss_egg, x, 0, colors_map, color_costs=native_costs))
                special_layers = [
                    value for mask, color in zip(indices, color_ids)
                    for value in (mask & 255, mask >> 8, color & 255, color >> 8)
                ]
                tables.extend(metadata_array("pl_special_bonus_layers", special_layers))
        return tables

    # Two player poses per logical index table. All tables share a ROM catalogue.
    metadata = ["SECTION CODE_2"] if out.suffix == ".asm" else []
    for number, group in enumerate(((0,2),(1,3),(4,6),(5,7))):
        metadata.extend(sprite_table(number, [poses[i] for i in group]))
    metadata.extend(sprite_table(4, poses[8:]))
    if out.suffix == ".asm":
        backing = (bytes([255] * 9 + [0] * 7)) * 2
        panel = layers.get(backing)
        if panel is None:
            panel = len(layers)
            if panel >= 512:
                raise ValueError("clock backing exceeds sprite mask catalogue")
            layers[backing] = panel
            atlas.extend(backing)
        color = palettes.setdefault(bytes([2] * 9 + [0] * 7), len(palettes))
        metadata.extend(metadata_array("pl_clock_backdrop",
                                       [panel & 255, panel >> 8, color & 255, color >> 8]))
    metadata.extend(metadata_array("pl_sprite_palettes", b"".join(palettes)))
    if out.suffix != ".asm":
        metadata.extend([
            "static const uint8_t * const pl_sprite_color_ids[] = {",
            "    pl_sprite_color_ids_0,pl_sprite_color_ids_1,pl_sprite_color_ids_2,pl_sprite_color_ids_3,",
            "};",
            "static const uint8_t * const pl_sprite_indices[] = {",
            "    pl_sprite_indices_0,pl_sprite_indices_1,pl_sprite_indices_2,pl_sprite_indices_3,",
            "};",
        ])
    out.write_text("\n".join(metadata) + "\n")
    if patterns_c.suffix == ".asm":
        data = ["SECTION CODE_5", "PUBLIC _pl_sprite_masks", "_pl_sprite_masks:"]
        for offset in range(0, len(atlas), 24):
            values = ",".join(str(value) for value in atlas[offset:offset+24])
            data.append(f"    defb {values}")
        # D8h is reserved by the V9938. Record the safe shift direction
        # and distinguish masks that need a separate bottom row.
        edges = []
        for offset in range(0, len(atlas), 32):
            top = atlas[offset] | atlas[offset + 16]
            bottom = atlas[offset + 15] | atlas[offset + 31]
            edges.append(2 if top and bottom else int(bool(bottom)))
        data.extend(("SECTION code_compiler", "PUBLIC pl_sprite_edge_flags", "pl_sprite_edge_flags:"))
        for offset in range(0, len(edges), 24):
            data.append("    defb " + ",".join(map(str, edges[offset:offset + 24])))
        patterns_c.write_text("\n".join(data) + "\n")
    else:
        definition = array("pl_sprite_masks", atlas)
        definition[0] = definition[0].removeprefix("static ")
        patterns_c.write_text("\n".join([
            "#pragma bank 5", "#include <stdint.h>", *definition
        ]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--patterns-c", type=Path, required=True)
    parser.add_argument("--gangow-spawns", type=Path, required=True)
    parser.add_argument("--bonus-spawns", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.out, args.patterns_c, args.gangow_spawns,
          args.bonus_spawns)
