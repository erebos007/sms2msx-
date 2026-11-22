#!/usr/bin/env python3
"""Validate H28 route against the private original SMS ROM; not a Gearsystem replay."""
import hashlib
import sys
from pathlib import Path
if len(sys.argv)!=2:
    raise SystemExit('usage: verify_h28_source.py <private SMS ROM>')
rom=Path(sys.argv[1]).read_bytes()
assert len(rom)==131072
assert hashlib.sha256(rom).hexdigest()=='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
spans={
 0x1525:'fd 46 08 fd 4e 06 c5 cd a6 07 e6 e0 c1 ca ee 15',
 0x15ee:'dd 21 c0 c4 06 03 dd 7e 01 b7 28 06 cd ee 0b da 5e 15',
 0x1600:'11 40 00 dd 19 10 ed fd 6e 07 fd 7e 08 d6 08 67 22 8c c2 fd 36 01 13',
}
for address,h in spans.items():
    raw=bytes.fromhex(h)
    assert rom[address:address+len(raw)]==raw, hex(address)
print('PASS H28 byte-exact 1525/1532 JP Z, actor-slot 15EE and state13 writer 1613')