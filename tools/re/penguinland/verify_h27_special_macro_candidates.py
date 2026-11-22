#!/usr/bin/env python3
"""Audit SMS Level01 class40/80/A0 macro-neighbor preconditions.

Optional local Gearsystem input log files may be supplied to verify H27's
no-injection navigation claims. These are logs, not emulated ROM assets.
"""
import argparse,hashlib,json
from pathlib import Path

ROM_SHA="4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
MAP_SHA="7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f"
ATTR={0:0,1:0x20,2:0x40,3:0x60,4:0x80,5:0xA0,6:0xC0,7:0xE0,8:0,9:0x70,10:0}

def analyze(rom):
    assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()==ROM_SHA
    record=rom[0x10000:0x10000+440]
    assert hashlib.sha256(record).hexdigest()==MAP_SHA
    codes=[v for byte in record for v in (byte>>4,byte&15)]
    assert len(codes)==16*55
    def val(x,y):return ATTR[codes[y*16+x]] if 0<=x<16 and 0<=y<55 else None
    found=[]
    for y in range(55):
        for x in range(16):
            cls=val(x,y)
            if cls not in (0x40,0x80,0xA0):continue
            l,r,u=val(x-1,y),val(x+1,y),val(x,y-1)
            found.append({'xy':[x,y],'class':f'{cls:02X}',
                          'left':None if l is None else f'{l:02X}',
                          'right':None if r is None else f'{r:02X}',
                          'above':None if u is None else f'{u:02X}',
                          'nonempty_horizontal_neighbor':l not in (None,0) or r not in (None,0)})
    assert len(found)==15 and sum(x['class']=='40' for x in found)==13
    targets={(tuple(x['xy']),x['class']):x for x in found}
    assert targets[((9,9),'40')]['nonempty_horizontal_neighbor'] is False
    assert targets[((6,22),'40')]['left']==targets[((6,22),'40')]['right']=='20'
    for k in (((5,33),'40'),((7,33),'40'),((9,36),'A0'),((11,36),'80')):
        assert targets[k]['left']==targets[k]['right']=='20'
    assert targets[((9,36),'A0')]['above']==targets[((11,36),'80')]['above']=='00'
    return found

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('rom',type=Path)
    p.add_argument('--right-log',type=Path)
    p.add_argument('--y128-log',type=Path)
    args=p.parse_args()
    found=analyze(args.rom.read_bytes())
    if args.right_log:
        t=args.right_log.read_text()
        for token in ("'C421': 1","'C290': '3AA4'","'x': 154.5, 'y': 128.0"):
            assert token in t,token
    if args.y128_log:
        t=args.y128_log.read_text()
        for token in ("'x': 196.0, 'y': 144.0","'C290': '3C20'"):
            assert token in t,token
    print("PASS: original ROM hash/map, 13 class40 + unique 80/A0, optional H27 natural traces")
    print(json.dumps(found,indent=2))

if __name__=='__main__':main()
