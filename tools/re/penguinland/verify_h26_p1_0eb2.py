#!/usr/bin/env python3
"""Verify original-ROM Gearsystem CPU breakpoint C15B/C421 snapshot."""
import argparse
import hashlib
import json
from pathlib import Path

SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('original_sms_rom',type=Path)
    parser.add_argument('breakpoint_snapshot_json',type=Path)
    args=parser.parse_args()
    rom=args.original_sms_rom.read_bytes()
    snap=json.loads(args.breakpoint_snapshot_json.read_text())
    assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()==SHA
    assert snap['frame']==1497 and snap['cpu']['PC']=='0EB2'
    assert snap['cpu']['IY']=='C400' and snap['state']==2
    assert snap['c114']==0x20
    assert snap['c15b']==0 and snap['iy_21']==0
    assert snap['step']['frames_executed']==0
    assert snap['step']['success'] is False
    assert bytes(rom[0x0EB2:0x0EB8]).hex()=='fd7e08e6f047'
    print('PASS: original-ROM CPU PC=0EB2, live C15B=00 C421=00, player state02 Button2 edge20')

if __name__=='__main__':
    main()
