#!/usr/bin/env python3
"""Verify ROM byte evidence for Penguin Land SMS terrain-attribute reader.
Never extracts copyrighted resources or mutates the source ROM.
"""
import argparse
import hashlib
import json
from pathlib import Path

EXPECTED_SHA256 = '4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
SIGNATURES = {
    'vdpcmd_reader_04f9': (0x04F9, '7b d3 bf 7a d3 bf f5 f1 db be c9'),
    'terrain_attribute_reader_0744': (0x0744, '79 fe c0 38 02 af c9 cd 66 07 54 5d 13 cd f9 04 e6 f0 fe e0 c0 32 a6 c2 3a 9c c1 b7 3a a6 c2 c8 af c9'),
    'name_table_addr_0766': (0x0766, '21 00 38 3a 5b c1 81 38 04 fe e0 38 02 c6 20 16 00 e6 f8 87 cb 12 87 cb 12 87 cb 12 5f 19 78 e6 f8 0f 0f 5f 16 00 19 c9'),
    'player_terrain_classes_0d44': (0x0D44, 'cd a6 07 21 81 c2 7e 23 b6 e6 e0 ca 9e 0e cd 44 07 e6 f0 fe b0 ca 9e 0e'),
    'egg_tile_animation_class_1547': (0x1547, 'cd 44 07 e6 f0 fe c0 20 0e 3e 01 32 a2 c2 7d e6 bc 6f 22 a3 c2'),
}

def verify(rom):
    actual_sha = hashlib.sha256(rom).hexdigest()
    checks = {name: rom[ofs:ofs + len(bytes.fromhex(data))] == bytes.fromhex(data)
              for name, (ofs, data) in SIGNATURES.items()}
    calls = [i for i in range(len(rom)-2) if rom[i:i+3] == bytes.fromhex('cd 44 07')]
    checks['size_128KiB'] = len(rom) == 131072
    checks['sha256'] = actual_sha == EXPECTED_SHA256
    checks['attribute_reader_has_20_literal_calls'] = len(calls) == 20
    return {'sha256': actual_sha, 'size': len(rom), 'pass': all(checks.values()),
            'checks': checks, 'call_0744_offsets': [f'0x{x:05X}' for x in calls]}

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('rom', type=Path)
    args = parser.parse_args()
    result = verify(args.rom.read_bytes())
    print(json.dumps(result, indent=2))
    raise SystemExit(0 if result['pass'] else 1)
