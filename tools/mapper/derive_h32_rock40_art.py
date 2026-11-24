#!/usr/bin/env python3
"""Convert H32 033C..033F rock-cleared SMS namewords to local SCREEN4/G3 tiles.

Commercial SMS ROM is an input only: no ROM or derived bytes are checked into Git.
Mode4 bit9 horizontal flip must be applied BEFORE G3 two-colour approximation.
"""
import argparse
import hashlib
import json
from pathlib import Path

ROM_SHA = '4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
BACKGROUND_SHA = '78a4940099de08124a670fdcf787f0526967c8a1cef03092880c2219801c6d77'
H32_WORDS = (0x033c, 0x033d, 0x033e, 0x033f)
BITMAP_SHA = 'f1b28b95f332bc172c9eb2c97088f8ee10c7a26e5f35d10e59d6178d195ea657'
COLORS_SHA = '9c2cc1284b770fc36fe8d388e3008d3227b52fa12cf120cde18f8a4ab31c1e74'

def sha(data):
    return hashlib.sha256(data).hexdigest()

def convert(rom):
    if len(rom) != 131072 or sha(rom) != ROM_SHA:
        raise ValueError('Original private SMS ROM size/SHA mismatch')
    background = rom[0x180dc:0x180dc + 5472]
    if sha(background) != BACKGROUND_SHA:
        raise ValueError('SMS background source SHA mismatch')
    patterns, colors = bytearray(), bytearray()
    loss = 0
    for word in H32_WORDS:
        if not (word & 0x0200) or (word & 0x1c00):
            raise ValueError('Unhandled SMS flip/palette/priority flags')
        tile = word & 0x01ff
        if not 0x100 <= tile < 0x100 + len(background) // 32:
            raise ValueError('Source pattern out of bounds')
        data = background[(tile - 0x100) * 32:(tile - 0x100 + 1) * 32]
        for row in range(8):
            pixels = []
            for byte in data[row * 4:row * 4 + 4]:
                pixels.extend((byte >> 4, byte & 15))
            pixels.reverse()
            counts = {v: pixels.count(v) for v in set(pixels)}
            ranked = sorted(counts, key=lambda color: (-counts[color], color))
            bg = ranked[0]
            fg = ranked[1] if len(ranked) > 1 else bg
            loss += sum(n for color, n in counts.items() if color not in (bg, fg))
            patterns.append(sum(0x80 >> i for i, value in enumerate(pixels)
                                if fg != bg and value == fg))
            colors.append((fg << 4) | bg)
    if sha(patterns) != BITMAP_SHA or sha(colors) != COLORS_SHA:
        raise AssertionError('H32 asset conversion regression')
    return bytes(patterns), bytes(colors), loss

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--sms-rom', type=Path, required=True)
    ap.add_argument('--out', type=Path, required=True)
    a = ap.parse_args()
    bitmap, colors, loss = convert(a.sms_rom.read_bytes())
    a.out.mkdir(parents=True, exist_ok=True)
    (a.out / 'h32_rock_removed_patterns.bin').write_bytes(bitmap)
    (a.out / 'h32_rock_removed_colors.bin').write_bytes(colors)
    manifest = {'source_rom_sha256': ROM_SHA,
                'source_sms_namewords': [f'{w:04X}' for w in H32_WORDS],
                'tiles': 4, 'horizontal_flip': True,
                'screen4_bitmap_sha256': sha(bitmap),
                'screen4_color_sha256': sha(colors),
                'lossy_source_pixels': loss, 'msx_pattern_ids': None,
                'note': 'Atlas IDs must be allocated during bank3 integration'}
    (a.out / 'h32_rock_removed_manifest.json').write_text(
        json.dumps(manifest, indent=2) + '\n')
    print(json.dumps(manifest, indent=2))

if __name__ == '__main__':
    main()
