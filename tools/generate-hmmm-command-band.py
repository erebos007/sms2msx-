#!/usr/bin/env python3
"""Generate one 16-pixel SCREEN 5 HMMM band from the compact level tilemap.

Input tilemap: 32 x 110 little-endian 16-bit entries.
Output: 64 records of 15 bytes (V9938 R#32..R#46).
"""
from __future__ import annotations

import argparse
import hashlib
import struct
from pathlib import Path

WIDTH = 32
HEIGHT = 110
BANDS = HEIGHT // 2
RECORD_SIZE = 15
COMMANDS_PER_BAND = 64


def generate_band(tilemap: bytes, band: int) -> bytes:
    if len(tilemap) != WIDTH * HEIGHT * 2:
        raise ValueError(f"tilemap must be {WIDTH * HEIGHT * 2} bytes")
    if not 0 <= band < BANDS:
        raise ValueError(f"band must be in [0, {BANDS - 1}]")

    out = bytearray()
    for row in range(2):
        map_y = band * 2 + row
        for tile_x in range(WIDTH):
            raw_id = struct.unpack_from("<H", tilemap, (map_y * WIDTH + tile_x) * 2)[0]
            # Bit 12 carries map metadata; bits 0..11 hold the compact atlas index.
            pattern_id = raw_id & 0x0FFF
            if pattern_id >= 90:
                raise ValueError(f"invalid compact pattern id {pattern_id} at ({tile_x},{map_y})")

            sx = (pattern_id & 15) * 8
            sy = 256 + (pattern_id >> 4) * 8
            dx = tile_x * 8
            dy = (band & 15) * 16 + row * 8

            # Register byte order: SX, SY, DX, DY, NX, NY, CLR, ARG, CMD.
            out.extend((
                sx & 0xFF, sx >> 8,
                sy & 0xFF, sy >> 8,
                dx & 0xFF, dx >> 8,
                dy & 0xFF, dy >> 8,
                8, 0, 8, 0,
                0, 0, 0xD0,
            ))

    assert len(out) == COMMANDS_PER_BAND * RECORD_SIZE
    return bytes(out)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("tilemap", type=Path)
    parser.add_argument("band", type=int)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()

    data = generate_band(args.tilemap.read_bytes(), args.band)
    args.output.write_bytes(data)
    print(f"band={args.band} commands={COMMANDS_PER_BAND} bytes={len(data)}")
    print(f"sha256={hashlib.sha256(data).hexdigest()}")


if __name__ == "__main__":
    main()
