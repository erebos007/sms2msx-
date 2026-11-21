#!/usr/bin/env python3
"""Check original SMS 14F0h egg state-12 actor prefilter, without exporting ROM."""
import argparse
import hashlib
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("rom", type=Path)
r = parser.parse_args().rom.read_bytes()
assert len(r) == 131072
assert hashlib.sha256(r).hexdigest() == "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
signatures = {
    0x14F0: "dd 21 80 c5 dd 7e 01 fe 32 c2 25 15 fd 46 08 fd 4e 06 cd 37 0c d2 25 15 dd 7e 33 b7 c2 5e 15 dd 6e 0f dd 66 10 fd 5e 07 fd 56 08 19 fd 75 07 fd 74 08 c3 5e 15",
    0x0C37: "61 69 cd 9d 0c cd 88 0c d0 60 68 cd b4 0c cd 88 0c c9",
    0x1525: "fd 46 08 fd 4e 06 c5 cd a6 07 e6 e0 c1 ca ee 15",
}
for address, expected_hex in signatures.items():
    expected = bytes.fromhex(expected_hex)
    assert r[address:address + len(expected)] == expected, hex(address)

def prefilter(actor_state_32, point_inside, field_33, egg_x_8_8, actor_vx_8_8):
    """Branch model only; 16-bit unsigned wrapping matches Z80 ADD HL,DE."""
    if not actor_state_32 or not point_inside:
        return "terrain_probes", egg_x_8_8
    if field_33:
        return "continue_155E", egg_x_8_8
    return "continue_155E", (egg_x_8_8 + actor_vx_8_8) & 0xFFFF

vectors = [
    (False, False, 0, 0x1200, 0x0080, ("terrain_probes", 0x1200)),
    (False, True, 0, 0x1200, 0x0080, ("terrain_probes", 0x1200)),
    (True, False, 0, 0x1200, 0x0080, ("terrain_probes", 0x1200)),
    (True, True, 1, 0x1200, 0x0080, ("continue_155E", 0x1200)),
    (True, True, 0, 0x1200, 0x0080, ("continue_155E", 0x1280)),
    (True, True, 0, 0xFFFF, 0x0002, ("continue_155E", 0x0001)),
]
for row in vectors:
    assert prefilter(*row[:5]) == row[5], row
print("PASS: original ROM SHA, 3 exact Z80 spans, 6 synthetic branch vectors")
