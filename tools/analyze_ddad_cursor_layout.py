#!/usr/bin/env python3
"""Reconstruct selector-81 template copies and the DDAD service record.

This is a static layout simulation, not a runtime memory capture.
Usage: python3 tools/analyze_ddad_cursor_layout.py /path/to/Penguin-Land.sms
"""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path

EXPECTED_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
COPY_SIGNATURE = bytes.fromhex(
    "08 60 69 46 23 C5 E5 DD E1 01 09 00 ED B0 "
    "3E 20 12 13 3E 01 12 13 AF 12 13 12 13 12 "
    "E5 21 12 00 19 EB E1 13"
)

def u16(data: bytes, offset: int) -> int:
    return int.from_bytes(data[offset:offset + 2], "little")

def simulate_copy(rom: bytes, template: int, destination: int):
    """Simulate 585Eh zero-fill and 535Fh copy for a selected template."""
    memory = bytearray(0x10000)
    memory[0xDD06:0xDE2A] = bytes(0xDE2A - 0xDD06)
    count = rom[template]
    entries = []
    de = destination
    for index in range(count):
        source = template + 1 + index * 9
        payload = rom[source:source + 9]
        if len(payload) != 9:
            raise ValueError(f"Truncated template record at ROM offset 0x{source:04X}")
        memory[de:de + 9] = payload
        memory[de + 9:de + 14] = bytes((0x20, 0x01, 0, 0, 0))
        entries.append({
            "index": index,
            "source": f"{source:04X}",
            "destination": f"{de:04X}",
            "bytes": payload.hex(" ").upper(),
        })
        # After five trailer stores DE points at record+13; +0x12 and INC DE
        # therefore advance exactly 0x20 bytes to the next service-record base.
        de += 0x20
    return memory, entries

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rom", type=Path)
    parser.add_argument("--allow-other-rom", action="store_true",
                        help="skip the pinned ROM hash requirement")
    args = parser.parse_args()
    rom = args.rom.read_bytes()
    digest = hashlib.sha256(rom).hexdigest()
    if not args.allow_other_rom and digest != EXPECTED_SHA256:
        raise SystemExit(f"ROM SHA-256 mismatch: {digest}")
    if rom[0x535F:0x535F + len(COPY_SIGNATURE)] != COPY_SIGNATURE:
        raise SystemExit("535Fh copy-loop signature mismatch")

    families = {
        "A": {"table": 0x522A, "destination": 0xDD4D,
              "service_base": 0xDD4D, "service_count": 6},
        "B": {"table": 0x5280, "destination": 0xDD0D,
              "service_base": 0xDD0D, "service_count": 9},
    }
    result = {
        "rom_sha256": digest,
        "analysis_scope": "conditional static simulation of selector 81h only; not a runtime capture",
        "copy_stride": "0x20",
        "service_stride": "0x20",
        "families": {},
    }
    for name, cfg in families.items():
        table = cfg["table"]
        template = u16(rom, table)
        setup = u16(rom, table + 0x2A)
        if setup != 0x52D6:
            raise SystemExit(f"Unexpected selector-81 setup for family {name}: {setup:04X}")
        memory, entries = simulate_copy(rom, template, cfg["destination"])
        service_records = []
        for index in range(cfg["service_count"]):
            base = cfg["service_base"] + index * 0x20
            service_records.append({
                "index": index,
                "base": f"{base:04X}",
                "active_bit7": bool(memory[base] & 0x80),
                "bytes_00_08": memory[base:base + 9].hex(" ").upper(),
                "cursor_bytes_03_04": memory[base + 3:base + 5].hex(" ").upper(),
                "cursor_word": f"{u16(memory, base + 3):04X}",
            })
        special = 0xDDAD
        result["families"][name] = {
            "selector": "81",
            "template": f"{template:04X}",
            "template_count": rom[template],
            "setup": f"{setup:04X}",
            "destination": f"{cfg['destination']:04X}",
            "copied_entries": entries,
            "service_records": service_records,
            "DDAD": {
                "bytes_00_0F": memory[special:special + 16].hex(" ").upper(),
                "active_bit7": bool(memory[special] & 0x80),
                "cursor_bytes_03_04": memory[special + 3:special + 5].hex(" ").upper(),
                "cursor_word": f"{u16(memory, special + 3):04X}",
            },
        }
    print(json.dumps(result, indent=2))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
