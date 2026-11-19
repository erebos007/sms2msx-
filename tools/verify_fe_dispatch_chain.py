#!/usr/bin/env python3
r"""Static verifier for Penguin Land's FE event -> runtime template selector path.

Usage: python3 verify_fe_dispatch_chain.py "/path/to/Penguin Land (USA, Europe).sms"
No emulator or hardware execution is performed.
"""
from __future__ import annotations
import hashlib
import json
import sys
from pathlib import Path

EXPECTED_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
SIGNATURES = {
    "DD00_zero_pool_loop": (0x50D8, bytes.fromhex("3A 00 DD B7 CA 04 51 DD 21 0D DD 06")),
    "DD00_nonzero_special_slot": (0x50E5, bytes.fromhex("C5 3E 04 B8 28 10")),
    "DD00_nonzero_special_handler": (0x50FB, bytes.fromhex("DD CB 00 7E C4 96 53 18 EE")),
    "DD00_zero_special_slot": (0x5104, bytes.fromhex("DD 21 4D DD 06 06 C5 3E 03 B8 28 10")),
    "DD00_zero_special_handler": (0x5120, bytes.fromhex("DD CB 00 7E C4 A4 58 18 EE")),
    "58A4_timer_and_58CD_call": (0x58A4, bytes.fromhex("DD 34 0B DD 7E 0A DD 96 0B CC CD 58")),
    "58CD_cursor_load_and_dispatch_test": (0x58CD, bytes.fromhex("DD 5E 03 DD 56 04 1A 13 FE E0 D2 F7 58")),
    "DD00_nonzero_parser_call": (0x5396, bytes.fromhex("DD 34 0B DD 7E 0A DD 96 0B 20 0F CD BE 53")),
    "53BE_cursor_load_and_dispatch_test": (0x53BE, bytes.fromhex("DD 5E 03 DD 56 04 1A 13 FE E0 D2 E2 53")),
    "53E2_dispatch_bridge": (0x53E2, bytes.fromhex("21 E8 53 C3 4C 56")),
    "dispatcher": (0x5649, bytes.fromhex("21 5F 56 E5 D6 F0 DA D1 56 21 63 56 87 4F 06 00 09 4E 23 66 69 E9")),
    "FE_table_entry": (0x567F, bytes.fromhex("9A 56")),
    "FE_gate": (0x569A, bytes.fromhex("3A 01 DD B7 C8 1A 32 02 DD C3 D2 51")),
    "F6_F9_dispatch_table": (0x566F, bytes.fromhex("33 57 46 58 18 58 33 58")),
    "F6_unconditional_target_loader": (0x5733, bytes.fromhex("EB 5E 23 56 1B C9")),
    "F7_counted_loop_handler": (0x5846, bytes.fromhex("1A 13 C6 16 4F 06 00 DD E5 E1 09 7E B7 20 02 1A 77 13 35 C2 33 57 13 C9")),
    "F8_stream_call_handler": (0x5818, bytes.fromhex("1A 4F 13 1A 47 C5 DD E5 E1 DD 35 09 DD 4E 09 DD 35 09 06 00 09 72 2B 73 D1 1B C9")),
    "F9_stream_return_handler": (0x5833, bytes.fromhex("DD E5 E1 DD 4E 09 06 00 09 5E 23 56 DD 34 09 DD 34 09 C9")),
    "selector_51D2_fallback_gate": (0x51D2, bytes.fromhex("3A 02 DD CB 7F CA 5E 58 FE 97 D2 5E 58 D6 81")),
    "selector_585E_fallback_preserves_registers": (0x585E, bytes.fromhex("E5 D5 C5 21 06 DD 11 07 DD 01 23 01 36 00 ED B0 C1 D1 E1")),
    "template_5D04_record_4_cursor": (0x5D20, bytes.fromhex("80 E0 02 7F 5B 00 00 00 00")),
    "common_cursor_storeback": (0x55DF, bytes.fromhex("DD 73 03 DD 72 04")),
}


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    path = Path(sys.argv[1])
    rom = path.read_bytes()
    digest = hashlib.sha256(rom).hexdigest()
    checks = {}
    for name, (offset, expected) in SIGNATURES.items():
        actual = rom[offset:offset + len(expected)]
        checks[name] = {
            "offset": f"0x{offset:04X}",
            "pass": actual == expected,
            "expected": expected.hex(" ").upper(),
            "actual": actual.hex(" ").upper(),
        }

    # Both DD00 configurations route their special record to DDADh.
    dd00_zero = 0xDD4D + (6 - 3) * 0x20
    dd00_nonzero = 0xDD0D + (9 - 4) * 0x20
    checks["special_record_address_converges"] = {
        "dd00_zero": hex(dd00_zero),
        "dd00_nonzero": hex(dd00_nonzero),
        "pass": dd00_zero == dd00_nonzero == 0xDDAD,
    }

    # Bounded scan of direct absolute stores to DD01h (A, BC, DE, HL, SP forms).
    direct_store_patterns = [
        bytes.fromhex("32 01 DD"),       # LD (nn),A
        bytes.fromhex("22 01 DD"),       # LD (nn),HL
        bytes.fromhex("ED 43 01 DD"),    # LD (nn),BC
        bytes.fromhex("ED 53 01 DD"),    # LD (nn),DE
        bytes.fromhex("ED 63 01 DD"),    # LD (nn),HL
        bytes.fromhex("ED 73 01 DD"),    # LD (nn),SP
    ]
    direct_hits = []
    for signature in direct_store_patterns:
        start = 0
        while True:
            pos = rom.find(signature, start)
            if pos < 0:
                break
            direct_hits.append(f"0x{pos:04X}")
            start = pos + 1
    checks["direct_absolute_DD01_writers"] = {"hits": direct_hits, "pass": not direct_hits}

    # Candidate special-stream blocks for template selectors 81h-85h and 95h.
    # Their boundaries are the next distinct stream cursor or the next template.
    stream_blocks = [
        (0x5B7F, 0x5BE0), (0x5BE0, 0x5C14), (0x5C14, 0x5C71),
        (0x5C71, 0x5C94), (0x5C94, 0x5CB2), (0x5CB2, 0x5CCD),
    ]
    fe_hits = [
        f"0x{offset:04X}"
        for start, end in stream_blocks
        for offset in range(start, end)
        if rom[offset] == 0xFE
    ]
    checks["candidate_special_stream_blocks_no_FE"] = {
        "blocks": [[hex(a), hex(b)] for a, b in stream_blocks],
        "FE_hits": fe_hits,
        "pass": not fe_hits,
    }

    report = {
        "rom_sha256": digest,
        "expected_sha256": EXPECTED_SHA256,
        "rom_hash_pass": digest == EXPECTED_SHA256,
        "checks": checks,
    }
    print(json.dumps(report, indent=2))
    passed = report["rom_hash_pass"] and all(item.get("pass", False) for item in checks.values())
    return 0 if passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
