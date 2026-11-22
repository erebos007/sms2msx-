#!/usr/bin/env python3
"""Hash-gated verification of SMS egg state12 zero-class and actor gates."""
import hashlib
import sys
from pathlib import Path
if len(sys.argv)!=2:
    raise SystemExit('usage: verify_h25_source.py private-original.sms')
rom=Path(sys.argv[1]).read_bytes()
assert len(rom)==131072
assert hashlib.sha256(rom).hexdigest()=='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
spans={
  0x14f0:'dd 21 80 c5 dd 7e 01 fe 32 c2 25 15',
  0x1502:'cd 37 0c d2 25 15 dd 7e 33 b7 c2 5e 15',
  0x150f:'dd 6e 0f dd 66 10 fd 5e 07 fd 56 08 19 fd 75 07 fd 74 08 c3 5e 15',
  0x1525:'fd 46 08 fd 4e 06 c5 cd a6 07 e6 e0 c1 ca ee 15',
  0x15ee:'dd 21 c0 c4 06 03 dd 7e 01 b7 28 06 cd ee 0b da 5e 15',
  0x1600:'11 40 00 dd 19 10 ed fd 6e 07 fd 7e 08 d6 08 67 22 8c c2 fd 36 01 13',
}
for address,signature in spans.items():
    expected=bytes.fromhex(signature)
    assert rom[address:address+len(expected)]==expected,hex(address)
record=rom[0x10000:0x101b8]
assert len(record)==440
assert hashlib.sha256(record).hexdigest()=='7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f'
# Macro (x=6,y=5) has code1 (class20), the same block targeted at SMS
# name-table 3A98 by original natural H22/H23.
macro_index=5*16+6
byte=record[macro_index//2]
code=(byte>>4) if not(macro_index&1) else (byte&0x0f)
assert code==1,code
print('PASS ROM H08 prefilter + H25 zero-branch 1525, actor pool 15EE, state13 writer 1613, macro (6,5)')