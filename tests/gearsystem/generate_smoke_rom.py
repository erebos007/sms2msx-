#!/usr/bin/env python3
"""Generate a tiny original SMS ROM for Gearsystem CI smoke tests.

The ROM loops forever, samples controller port $DC and stores the last value at
RAM address $C000. It contains no copyrighted game code or assets.
"""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

SIZE = 32 * 1024
HEADER_OFFSET = 0x7FF0


def build_rom() -> bytes:
    rom = bytearray([0xFF] * SIZE)

    # Reset vector jumps to a small polling loop at $0100.
    rom[0x0000:0x0003] = bytes((0xC3, 0x00, 0x01))
    code = bytes((
        0xF3,                   # DI
        0x31, 0xF0, 0xDF,       # LD SP,$DFF0
        0xAF,                   # XOR A
        0x32, 0x00, 0xC0,       # LD ($C000),A
        0xDB, 0xDC,             # loop: IN A,($DC) - controller 1
        0x32, 0x00, 0xC0,       # LD ($C000),A
        0xC3, 0x08, 0x01,       # JP loop
    ))
    rom[0x0100:0x0100 + len(code)] = code

    # Sega 16-byte ROM header at $7FF0: signature, reserved, checksum,
    # product code, version, and region/size (export region, 32 KiB).
    rom[HEADER_OFFSET:HEADER_OFFSET + 16] = b"TMR SEGA" + bytes(8)
    checksum = sum(rom[:HEADER_OFFSET]) + sum(rom[HEADER_OFFSET + 16:])
    rom[HEADER_OFFSET + 10:HEADER_OFFSET + 12] = (checksum & 0xFFFF).to_bytes(2, "little")
    rom[HEADER_OFFSET + 15] = 0x42
    return bytes(rom)


def main() -> int:
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("sms2msx-smoke.sms")
    data = build_rom()
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)
    print(json.dumps({
        "path": str(target.resolve()),
        "size": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
    }, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
