#!/usr/bin/env python3
"""Dump the initial sprite descriptors for Penguin Land (SMS).

The original ROM is supplied externally and is not stored in this repository.
Addresses and descriptor stepping are based on the audited Z80 renderer at 0694h.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import sys
from pathlib import Path

EXPECTED_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
ACTORS = (
    ("Penguin / player", 0xC400, 0x50, 0x88, 0x1452),
    ("Egg / objective candidate", 0xC440, 0x50, 0xB8, 0x1843),
)

def dump_actor(rom: bytes, name: str, actor_base: int, origin_y: int, origin_x: int, descriptor_ptr: int) -> dict:
    frame_ptr = int.from_bytes(rom[descriptor_ptr:descriptor_ptr + 2], "little")
    if frame_ptr + 1 >= len(rom):
        raise ValueError(f"frame descriptor pointer {frame_ptr:04X}h is out of range")
    count = rom[frame_ptr]
    data_start = frame_ptr + 1
    if data_start + 3 * count + 1 > len(rom):
        raise ValueError(f"frame descriptor at {frame_ptr:04X}h is truncated")
    sprites = []
    for i in range(count):
        # Renderer 0694h: Y is byte 0 of each 3-byte entry; X is byte 2.
        # The following stream byte is emitted as the sprite pattern number.
        yoff = rom[data_start + 3 * i]
        xoff = rom[data_start + 3 * i + 2]
        pattern = rom[data_start + 3 * i + 3]
        sprites.append({
            "index": i,
            "y_offset": yoff if yoff < 128 else yoff - 256,
            "x_offset": xoff if xoff < 128 else xoff - 256,
            "y": (origin_y + yoff) & 0xFF,
            "x": (origin_x + xoff) & 0xFF,
            "pattern": f"{pattern:02X}",
        })
    return {
        "name": name,
        "actor_base": f"{actor_base:04X}h",
        "origin_y": origin_y,
        "origin_x": origin_x,
        "descriptor_pointer": f"{descriptor_ptr:04X}h",
        "frame0_pointer": f"{frame_ptr:04X}h",
        "sprite_count": count,
        "sprites": sprites,
    }

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rom", type=Path, help="External original Penguin Land SMS ROM")
    parser.add_argument("--json", type=Path, help="Optional JSON output path")
    args = parser.parse_args()
    rom = args.rom.read_bytes()
    sha = hashlib.sha256(rom).hexdigest()
    if sha != EXPECTED_SHA256:
        print(f"ROM SHA-256 mismatch: {sha}", file=sys.stderr)
        return 1
    result = {
        "rom_size": len(rom),
        "rom_sha256": sha,
        "axis_mapping": {
            "IY+6": "Y (C300h -> VDP sprite Y table at 3F00h)",
            "IY+8": "X (C360h -> VDP sprite X/pattern table at 3F80h)",
        },
        "actors": [dump_actor(rom, name, base, y, x, descriptor) for name, base, y, x, descriptor in ACTORS],
    }
    rendered = json.dumps(result, indent=2)
    print(rendered)
    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(rendered + "\n", encoding="utf-8")
    return 0

if __name__ == "__main__":
    sys.exit(main())
