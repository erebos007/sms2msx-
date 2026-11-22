#!/usr/bin/env python3
"""Verify original SMS second-Chimera PC0EB2 P1 memory snapshot from Gearsystem."""
import argparse,hashlib,json
from pathlib import Path
ROM='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
MOVIE='ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2'
CK='ed33ec9c48625a523a5be14383b4596746f03fd70af3437860b9473c2f6be979'
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('rom',type=Path)
p.add_argument('chimera',type=Path)
p.add_argument('snapshot',type=Path)
a=p.parse_args()
r=a.rom.read_bytes();m=a.chimera.read_bytes();j=json.loads(a.snapshot.read_text())
assert len(r)==131072 and hashlib.sha256(r).hexdigest()==j['rom_sha256']==ROM
assert hashlib.sha256(m).hexdigest()==j['movie_sha256']==MOVIE
assert r[0x0EB2:0x0EB8].hex()=='fd7e08e6f047'
assert j['checkpoint_sha256']==CK
assert j['frame']==2808 and j['cpu']['PC']=='0EB2' and j['cpu']['IY']=='C400'
assert j['state']==2 and j['c114']==0x20
assert j['c15b']==0 and j['iy_21']==0
assert j['x_8_8']==0x7A40 and j['y_8_8']==0x5000
assert j['c19c']==4
assert j['pre_frame']['words']=={'3A98':'2104','3A9A':'2105','3AD8':'2106','3ADA':'2107'}
assert j['step']['frames_executed']==0 and j['step']['success'] is False
print('PASS: live second Chimera original Z80 0EB2, C15B=00, IY+21=00, C19C=04 at frame2808')
