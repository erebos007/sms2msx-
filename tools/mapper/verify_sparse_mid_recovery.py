#!/usr/bin/env python3
"""Independent first-half PNT diagnostic: detect one-frame mixed row state."""
import argparse
from pathlib import Path
import hashlib
p=argparse.ArgumentParser()
p.add_argument('--assets',type=Path,required=True)
p.add_argument('--capture-dir',type=Path,required=True)
a=p.parse_args()
m=(a.capture_dir/'intermediate_meta.bin').read_bytes()
pnt=(a.capture_dir/'intermediate_pnt.bin').read_bytes()
assert len(m)==4 and m[0]==0x6c,(len(m),m.hex())
assert len(pnt)==1024,len(pnt)
slot=m[3]
assert 0<=slot<32
# In this deterministic fixture the original 17 edits happen on world row 45,
# which is resident in the 32x32 PNT ring. This is a diagnostic of a known
# intermediate state, not an assertion about future generic worlds.
world=(a.assets/'screen4_g3_pnt_world.bin').read_bytes()
original=world[45*32:46*32]
expected=bytearray(original)
expected[:17]=bytes(0x60+x for x in range(17))
got=pnt[slot*32:(slot+1)*32]
assert slot==45%32,(slot,m.hex())
assert got[:16]==expected[:16],('updated prefix',got.hex())
assert got[16]==original[16] and original[16]!=expected[16],('old tail',got.hex())
assert got[17:]==expected[17:],('untouched tail',got.hex())
print('PASS intermediate PNT: 16 edits visible, x16 stale until next VBlank')
print('world row 45, ring slot',slot,'camera row',m[2])
print('SHA256 snapshot',hashlib.sha256(pnt).hexdigest())
print('original byte16',hex(original[16]),'expected',hex(expected[16]),'observed',hex(got[16]))
