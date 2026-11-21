#!/usr/bin/env python3
"""Classify raw CALL 0744h byte patterns in pinned Penguin Land USA/EU ROM.

This is byte-level evidence, not a reachable-code disassembler.
It rejects wrong ROMs and emits no copyrighted binary assets.
"""
import argparse
import hashlib
import json
import struct
from collections import Counter
from pathlib import Path

EXPECTED_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
CALL = bytes.fromhex("cd 44 07")
CALLS = {
    0x07AA: ("paired_player_probe", "store C283/C281", "probe"),
    0x07B7: ("paired_player_probe", "store C282", "probe"),
    0x07E6: ("paired_direction_probe", "store C283/C281", "probe"),
    0x07F3: ("paired_direction_probe", "store C282", "probe"),
    0x0D52: ("player", "AND F0; compare B0; branch on equality", "F0"),
    0x0E78: ("player", "AND E0; branch on zero", "E0"),
    0x107F: ("player_state", "AND E0; compare 40; branch on non-equality", "E0"),
    0x10D0: ("player_state", "AND E0; branch on zero", "E0"),
    0x10DB: ("player_state", "AND E0; branch on zero", "E0"),
    0x11D8: ("player_state", "AND F0; return if B0, conditionally if E0", "F0"),
    0x1323: ("player_state", "AND E0; conditional call if nonzero", "E0"),
    0x1547: ("secondary_actor", "AND F0; compare C0; event C2A2/C2A3", "F0"),
    0x15B5: ("secondary_actor", "AND E0; zero velocities if nonzero", "E0"),
    0x168E: ("secondary_actor", "AND E0; branch on zero", "E0"),
    0x1699: ("secondary_actor", "AND E0; branch on zero", "E0"),
    0x16DA: ("secondary_actor", "AND F0; return if 00 or 90", "F0"),
    0x1755: ("secondary_actor", "AND E0; conditional call if nonzero", "E0"),
    0x1777: ("secondary_actor", "AND E0; conditional call if nonzero", "E0"),
    0x191D: ("secondary_actor", "AND E0; branch on nonzero", "E0"),
    0x1A30: ("secondary_actor", "AND E0; branch on nonzero", "E0"),
}
FOLLOW = {
    0x07AA:"22 83 c2 32 81 c2", 0x07B7:"32 82 c2",
    0x07E6:"22 83 c2 32 81 c2", 0x07F3:"32 82 c2",
    0x0D52:"e6 f0 fe b0 ca 9e 0e", 0x0E78:"e6 e0 28 05",
    0x107F:"e6 e0 fe 40 20 13", 0x10D0:"e6 e0 28 11",
    0x10DB:"e6 e0 28 06", 0x11D8:"e6 f0 fe b0 c8 fe e0",
    0x1323:"e6 e0 cc 82 0a", 0x1547:"e6 f0 fe c0 20 0e 3e 01 32 a2 c2",
    0x15B5:"e6 e0 28 0d", 0x168E:"e6 e0 28 10",
    0x1699:"e6 e0 28 05", 0x16DA:"e6 f0 c8 fe 90 c8",
    0x1755:"e6 e0 c4 e1 0a", 0x1777:"e6 e0 c4 d9 0a",
    0x191D:"e6 e0 20 1e", 0x1A30:"e6 e0 20 14",
}

def analyze(rom):
    digest=hashlib.sha256(rom).hexdigest()
    if len(rom)!=131072 or digest!=EXPECTED_SHA256:
        raise ValueError(f"wrong ROM size/hash: {len(rom)} / {digest}")
    sites=[i for i in range(len(rom)-2) if rom[i:i+3]==CALL]
    assert sites==sorted(CALLS), f"CALL inventory changed: {sites}"
    for addr, signature in FOLLOW.items():
        b=bytes.fromhex(signature)
        assert rom[addr:addr+3]==CALL and rom[addr+3:addr+3+len(b)]==b, hex(addr)
    initial=rom[0x1963C:0x19C3C]
    words=struct.unpack("<768H", initial)
    counts={f"0x{k:02X}":v for k,v in sorted(Counter((w>>8)&0xF0 for w in words).items())}
    return {
        "rom_sha256":digest,"status":"PASS",
        "checks":{"call_sites":len(sites),"post_call_signatures":len(FOLLOW),
                  "initial_name_table_words":len(words)},
        "raw_call_sites_not_proven_reachable":[
            {"physical_offset":f"0x{a:04X}","group":CALLS[a][0],
             "observation":CALLS[a][1],"mask":CALLS[a][2]} for a in sites],
        "initial_name_table_at_rom_0x1963C":{
            "sha256":hashlib.sha256(initial).hexdigest(),
            "high_nibble_counts":counts,
            "qualification":"initial screen, not verified active Round 01 terrain"},
        "design_caveat":"SMS name entry high-byte nibble is word bits 12..15; &0x0FFF discards these"
    }

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("rom",type=Path)
    args=ap.parse_args()
    print(json.dumps(analyze(args.rom.read_bytes()),indent=2))

if __name__=="__main__":
    main()
