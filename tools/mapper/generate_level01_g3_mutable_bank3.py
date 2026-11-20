#!/usr/bin/env python3
"""Generate bank3 Level01/G3 resources with a one-time mutable RAM mirror copy.

This preserves the pure read-only graphics/PNT generator and its ABI.
"""
import argparse
from pathlib import Path
import subprocess
import sys

parser=argparse.ArgumentParser()
parser.add_argument('--assets',type=Path,required=True)
parser.add_argument('--out',type=Path,required=True)
args=parser.parse_args()
base=Path(__file__).with_name('generate_level01_g3_bank3.py')
subprocess.run([sys.executable,str(base),'--assets',str(args.assets),'--out',str(args.out)],check=True)
with args.out.open('a') as source:
    source.write('''
void sms_banked_copy_world(uint8_t *dst) {
 uint16_t i;
 for(i=0;i<3520;++i) dst[i]=level01_world[i];
}
''')
