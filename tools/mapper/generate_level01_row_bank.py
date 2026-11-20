#!/usr/bin/env python3
"""Generate the immutable Level01 32x110 world in ROM bank 3.

The logical world stays read-only here. A future mutable RAM mirror/overlay
will be required for true Penguin Land brick destruction.
"""
import argparse
import base64
import hashlib
import io
from pathlib import Path
import zipfile

EXPECTED = '181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, required=True)
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args()
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(args.source.read_bytes()))) as bundle:
        tilemap = bundle.read('level01_tilemap_v9938_compact.bin')
    if len(tilemap) != 7040:
        raise ValueError('Expected exactly 7040 source tilemap bytes')
    tiles = [int.from_bytes(tilemap[i:i+2], 'little') & 0x0FFF
             for i in range(0, len(tilemap), 2)]
    if len(tiles) != 3520 or max(tiles) >= 90:
        raise ValueError('Unexpected tile indices/level geometry')
    world = bytes(tiles)
    digest = hashlib.sha256(world).hexdigest()
    if digest != EXPECTED:
        raise ValueError('Level01 source PNT SHA-256 mismatch: ' + digest)
    lines = ['#include <stdint.h>', '#pragma bank 3',
             'static const unsigned char level01_rom_world[3520] = {']
    for i in range(0, len(world), 24):
        lines.append(' ' + ','.join(f'0x{v:02x}' for v in world[i:i+24]) + ',')
    lines.extend(['};', 'extern unsigned char banked_world_row;',
                  'extern unsigned char row_buffer[32];',
                  'void sms_banked_stage_row(void) {',
                  ' unsigned int i; unsigned int offset=(unsigned int)banked_world_row*32u;',
                  ' for(i=0;i<32;++i) row_buffer[i]=(banked_world_row<110)?level01_rom_world[offset+i]:0;',
                  '}'])
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text('\n'.join(lines) + '\n')
    print('Level01 bank3 PNT:', len(world), 'bytes; SHA-256', digest)


if __name__ == '__main__':
    main()
