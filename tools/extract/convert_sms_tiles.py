#!/usr/bin/env python3
"""Convert raw SMS Mode 4 tiles into packed MSX2 4-bpp pixel data."""

import argparse
import hashlib
import json
from pathlib import Path

TILE_BYTES = 32
ROW_BYTES = 4


def convert_tiles(source: bytes) -> tuple[bytes, list[tuple[int, int]]]:
    """Return packed pixels and the (tile, row) pairs that exceed two colors."""
    if not source or len(source) % TILE_BYTES:
        raise ValueError("expected a non-empty sequence of 32-byte SMS Mode 4 tiles")

    packed = bytearray()
    screen4_conflicts = []
    for offset in range(0, len(source), ROW_BYTES):
        planes = source[offset:offset + ROW_BYTES]
        pixels = [
            sum(((plane >> bit) & 1) << index for index, plane in enumerate(planes))
            for bit in range(7, -1, -1)
        ]
        packed.extend((pixels[x] << 4) | pixels[x + 1] for x in range(0, 8, 2))
        if len(set(pixels)) > 2:
            screen4_conflicts.append(divmod(offset // ROW_BYTES, 8))
    return bytes(packed), screen4_conflicts


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="Output is 32 bytes per tile, with the left pixel in the high nibble. "
               "It is intermediate data for bitmap assets or SCREEN 4 conversion. "
               "Palette and tilemap attributes are handled separately. "
               "The JSON report uses zero-based tile and row numbers.",
    )
    parser.add_argument("source", type=Path, help="raw SMS Mode 4 patterns, 32 bytes per tile")
    parser.add_argument("output", type=Path, help="tile-major packed MSX2 pixels")
    parser.add_argument("--require-screen4", action="store_true",
                        help="reject any tile row that needs more than two colors")
    args = parser.parse_args()

    try:
        if args.output.exists() and args.source.samefile(args.output):
            parser.error("source and output must be different files")
        source = args.source.read_bytes()
        packed, conflicts = convert_tiles(source)
        if args.require_screen4 and conflicts:
            tile, row = conflicts[0]
            parser.error(f"{len(conflicts)} rows exceed two colors; first at tile {tile}, row {row}")
        args.output.write_bytes(packed)
    except (OSError, ValueError) as error:
        parser.error(str(error))

    print(json.dumps({
        "tile_count": len(source) // TILE_BYTES,
        "source_sha256": hashlib.sha256(source).hexdigest(),
        "output_sha256": hashlib.sha256(packed).hexdigest(),
        "screen4_rows_over_two_colors": [
            {"tile": tile, "row": row} for tile, row in conflicts
        ],
    }, indent=2))


if __name__ == "__main__":
    main()
