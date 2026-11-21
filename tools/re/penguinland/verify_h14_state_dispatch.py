#!/usr/bin/env python3
"""Original SMS ROM proof: 1234h player gate is state 05h, not state 04h."""
import argparse
import hashlib
from pathlib import Path
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('rom',type=Path)
r=p.parse_args().rom.read_bytes()
assert len(r)==131072
assert hashlib.sha256(r).hexdigest()=='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
def handler(s):
    return int.from_bytes(r[0x1B5C+2*s:0x1B5E+2*s],'little')
assert handler(4)==0x1202
assert handler(5)==0x122C
assert handler(0x13)==0x162B
assert r[0x122C:0x1234]==bytes.fromhex('3a 14 c1 cb 67 c2 62 0e')
assert r[0x1234:0x124C]==bytes.fromhex('cd cb 07 3a 81 c2 e6 e0 c4 d9 0a cd 6e 0a cd 82 0a dd 21 40 c4 cd ee 0b')
assert r[0x162B:0x1643]==bytes.fromhex('cd cb 07 e6 e0 c4 d9 0a cd de 17 cd 6e 0a cd 82 0a dd 21 00 c4 cd ee 0b')
print('PASS: ROM identity, dispatch 04/05/13, exact code 1234 and 162B')
