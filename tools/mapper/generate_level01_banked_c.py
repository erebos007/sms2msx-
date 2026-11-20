#!/usr/bin/env python3
"""Generate a 3,520-byte Level01 ROM bank-3 C fixture from tracked original data.

This test uses *converted visual PNT indices*, not inferred SMS collision flags.
"""
import argparse
import base64
import binascii
import hashlib
import io
from pathlib import Path
import zipfile

EXPECTED_SHA = '181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4'

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--source',type=Path,required=True)
    p.add_argument('--out',type=Path,required=True)
    args=p.parse_args()
    with zipfile.ZipFile(io.BytesIO(base64.b64decode(args.source.read_bytes()))) as z:
        compact=z.read('level01_tilemap_v9938_compact.bin')
    assert len(compact)==7040, len(compact)
    # Existing SCREEN4/G3 packer rejects pattern values >=90.
    indices=[int.from_bytes(compact[i:i+2], 'little') & 0x0fff
             for i in range(0,len(compact),2)]
    assert len(indices)==3520 and all(0<=i<90 for i in indices)
    world=bytes(indices)
    digest=hashlib.sha256(world).hexdigest()
    assert digest==EXPECTED_SHA, (digest,EXPECTED_SHA)
    crc=binascii.crc_hqx(world,0xffff)
    source=['#pragma bank 3','static const unsigned char level01_world[3520] = {']
    for pos in range(0,len(world),24):
        source.append('  '+','.join(f'0x{x:02x}' for x in world[pos:pos+24])+',')
    source+=['};','unsigned int sms_level01_crc(void) {',
             '  unsigned int crc=0xffff;',
             '  unsigned int i; unsigned char j;',
             '  for (i=0;i<3520;++i) {',
             '    crc ^= (unsigned int)level01_world[i]<<8;',
             '    for (j=0;j<8;++j) {',
             '      if (crc & 0x8000) crc=(unsigned int)((crc<<1)^0x1021);',
             '      else crc<<=1;',
             '    }',
             '  }',
             '  return crc;',
             '}']
    args.out.parent.mkdir(parents=True,exist_ok=True)
    args.out.write_text('\n'.join(source)+'\n')
    print(f'Level01 PNT: bytes={len(world)} SHA-256={digest}, CRC-16/CCITT-FALSE={crc:04X}')
if __name__=='__main__': main()
