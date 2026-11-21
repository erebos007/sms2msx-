#!/usr/bin/env python3
"""Validate Button2 real Level01 source macrocells against private SMS ROM.

No ROM or derived copyrighted map is published. Caller supplies own ROM.
"""
from __future__ import annotations
import base64
import hashlib
import io
from pathlib import Path
import struct
import sys
import zipfile

ROM_SHA = '4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
RECORD_SHA = '7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f'
COMPACT_SHA = 'd2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7'


def verify(rom: bytes, compact: bytes) -> None:
    assert len(rom) == 131072 and hashlib.sha256(rom).hexdigest() == ROM_SHA
    assert len(compact) == 7040 and hashlib.sha256(compact).hexdigest() == COMPACT_SHA
    level = rom[0x10000:0x101b8]
    assert hashlib.sha256(level).hexdigest() == RECORD_SHA
    # code and graphical pattern tuples are from the original descriptor
    # pointer tables and verified compact MSX2 atlas (not generic solidity).
    cases = [(11, 36, 4, 0x80, (13,14,15,16)),
             (9, 36, 5, 0xA0, (17,18,19,20)),
             (5, 33, 2, 0x40, (5,6,7,8))]
    for mx, my, code, klass, expected in cases:
        k = my*16 + mx
        packed = level[k//2]
        actual_code = packed >> 4 if not (k&1) else packed&15
        assert actual_code == code, (mx, my, actual_code)
        ptr = struct.unpack_from('<H', rom, 0x242B + 2*code)[0]
        words = struct.unpack_from('<4H', rom, ptr)
        assert all(((w>>8)&0xF0)==klass for w in words)
        tiles = tuple(struct.unpack_from('<H',compact,
               (((my*2+dy)*32+(mx*2+dx))*2))[0]
               for dy,dx in ((0,0),(0,1),(1,0),(1,1)))
        assert tiles == expected, (mx,my,tiles,expected)
        print(f'PASS SMS macro ({mx},{my}) class {klass:02X} -> WORLD ({2*mx},{2*my}) visual {tiles}')


def main() -> None:
    if len(sys.argv)!=2:
        raise SystemExit(f'usage: {sys.argv[0]} private_original_sms_rom')
    root=Path(__file__).resolve().parents[1]
    asset_b64=(root/'games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64').read_bytes()
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(asset_b64))) as archive:
        compact=archive.read('level01_tilemap_v9938_compact.bin')
    verify(Path(sys.argv[1]).read_bytes(),compact)


if __name__=='__main__':main()