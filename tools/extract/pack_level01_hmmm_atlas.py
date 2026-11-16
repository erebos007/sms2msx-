#!/usr/bin/env python3
"""Pack the Level 1 compact tile-major patterns into the SCREEN 5 HMMM atlas.

The compact input is 90 contiguous 8x8 4bpp patterns (32 bytes each).
The output is a 256-pixel-wide SCREEN 5 VRAM slab with 128 bytes per scanline.
Patterns occupy the left 128 pixels as a 16x6 tile grid; the right half and
the six unused slots in the final tile row are zero-filled.
"""
from __future__ import annotations

import argparse
import hashlib
from pathlib import Path

PATTERN_COUNT = 90
TILE_COLUMNS = 16
TILE_ROWS = 6
TILE_WIDTH = 8
TILE_HEIGHT = 8
BYTES_PER_TILE_ROW = 4
BYTES_PER_PATTERN = 32
SCREEN5_BYTES_PER_SCANLINE = 128
COMPACT_SIZE = PATTERN_COUNT * BYTES_PER_PATTERN
ATLAS_SIZE = TILE_ROWS * TILE_HEIGHT * SCREEN5_BYTES_PER_SCANLINE

EXPECTED_COMPACT_SHA256 = "1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b"
EXPECTED_ATLAS_SHA256 = "d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def pack_atlas(compact: bytes) -> bytes:
    if len(compact) != COMPACT_SIZE:
        raise ValueError(f"compact pattern pack must be {COMPACT_SIZE} bytes")
    atlas = bytearray(ATLAS_SIZE)
    for pattern_id in range(PATTERN_COUNT):
        tile_x = pattern_id % TILE_COLUMNS
        tile_y = pattern_id // TILE_COLUMNS
        for row in range(TILE_HEIGHT):
            source = pattern_id * BYTES_PER_PATTERN + row * BYTES_PER_TILE_ROW
            destination = (
                (tile_y * TILE_HEIGHT + row) * SCREEN5_BYTES_PER_SCANLINE
                + tile_x * BYTES_PER_TILE_ROW
            )
            atlas[destination:destination + BYTES_PER_TILE_ROW] = (
                compact[source:source + BYTES_PER_TILE_ROW]
            )
    return bytes(atlas)


def unpack_atlas(atlas: bytes) -> bytes:
    if len(atlas) != ATLAS_SIZE:
        raise ValueError(f"HMMM atlas must be {ATLAS_SIZE} bytes")
    compact = bytearray(COMPACT_SIZE)
    for pattern_id in range(PATTERN_COUNT):
        tile_x = pattern_id % TILE_COLUMNS
        tile_y = pattern_id // TILE_COLUMNS
        for row in range(TILE_HEIGHT):
            source = (
                (tile_y * TILE_HEIGHT + row) * SCREEN5_BYTES_PER_SCANLINE
                + tile_x * BYTES_PER_TILE_ROW
            )
            destination = pattern_id * BYTES_PER_PATTERN + row * BYTES_PER_TILE_ROW
            compact[destination:destination + BYTES_PER_TILE_ROW] = (
                atlas[source:source + BYTES_PER_TILE_ROW]
            )
    return bytes(compact)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("compact_patterns", type=Path)
    parser.add_argument("output_atlas", type=Path)
    args = parser.parse_args()

    compact = args.compact_patterns.read_bytes()
    compact_hash = sha256(compact)
    if compact_hash != EXPECTED_COMPACT_SHA256:
        raise SystemExit(
            f"compact input SHA-256 mismatch: expected {EXPECTED_COMPACT_SHA256}, got {compact_hash}"
        )

    atlas = pack_atlas(compact)
    atlas_hash = sha256(atlas)
    if atlas_hash != EXPECTED_ATLAS_SHA256:
        raise SystemExit(
            f"packed atlas SHA-256 mismatch: expected {EXPECTED_ATLAS_SHA256}, got {atlas_hash}"
        )
    if unpack_atlas(atlas) != compact:
        raise SystemExit("internal error: unpacked atlas does not reproduce compact input")

    args.output_atlas.parent.mkdir(parents=True, exist_ok=True)
    args.output_atlas.write_bytes(atlas)
    print(f"PASS: {PATTERN_COUNT}/{PATTERN_COUNT} patterns packed and round-trip verified")
    print(f"compact_sha256={compact_hash}")
    print(f"atlas_sha256={atlas_hash}")
    print(f"atlas_bytes={len(atlas)} stride={SCREEN5_BYTES_PER_SCANLINE} tile_grid={TILE_COLUMNS}x{TILE_ROWS}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
