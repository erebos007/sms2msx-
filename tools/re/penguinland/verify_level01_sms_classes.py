#!/usr/bin/env python3
"""Audit original SMS Level 01 macrocell attribute classes from a v10 checkpoint.
No ROM/game assets are emitted. The reconstructed map is not a live VRAM trace.
Usage: python3 verify_level01_sms_classes.py original.sms CHECKPOINT_v10_2026-11-12.zip
"""
import argparse,hashlib,io,json,struct,zipfile
from collections import Counter,defaultdict
from pathlib import Path
ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
SMS_SHA='084bfb7393ef44785f1469590df3fa534d9616040ad5ca5aaf4d4986b233784e'
COMPACT_SHA='d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7'
EXPECTED={'0':(0,424),'1':(0x20,405),'2':(0x40,13),'3':(0x60,18),
          '4':(0x80,1),'5':(0xA0,1),'6':(0xC0,8),'7':(0xE0,1),
          '8':(0,2),'9':(0x70,3),'A':(0,4)}
COUNTS={0:1720,0x20:1620,0x40:52,0x60:72,0x70:12,0x80:4,0xA0:4,0xC0:32,0xE0:4}
def analyze(rom_file,archive):
    rom=rom_file.read_bytes()
    assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()==ROM_SHA,"ROM mismatch"
    with zipfile.ZipFile(archive) as root:
        with zipfile.ZipFile(io.BytesIO(root.read('PenguinLand_SMS_full_levels_v1.zip'))) as z:
            prefix='PenguinLand_SMS_full_levels_v1/level_01/'
            raw=z.read(prefix+'tilemap_32x110_le.bin')
            rows=z.read(prefix+'map_codes_16x55.txt').decode().strip().splitlines()
            manifest=json.loads(z.read('PenguinLand_SMS_full_levels_v1/manifest.json'))
        with zipfile.ZipFile(io.BytesIO(root.read('PenguinLand_Level1_V9938_runtime_assets_v1.zip'))) as z:
            compact=z.read('level01_tilemap_v9938_compact.bin')
            meta=json.loads(z.read('level01_v9938_assets_manifest.json'))
    assert hashlib.sha256(raw).hexdigest()==SMS_SHA and len(raw)==7040
    assert hashlib.sha256(compact).hexdigest()==COMPACT_SHA and len(compact)==7040
    assert manifest['rom_sha256']==ROM_SHA and meta['source_map_sha256']==SMS_SHA
    assert len(rows)==55 and all(len(row)==16 for row in rows)
    words=struct.unpack('<3520H',raw); converted=struct.unpack('<3520H',compact)
    counts=Counter((w>>8)&0xF0 for w in words)
    assert counts==COUNTS,counts
    bycode=defaultdict(Counter)
    for my,row in enumerate(rows):
        for mx,code in enumerate(row):
            values={((words[(my*2+dy)*32+mx*2+dx]>>8)&0xF0)
                    for dy in range(2) for dx in range(2)}
            assert len(values)==1,(mx,my,values)
            bycode[code][values.pop()]+=1
    mapped={k:(next(iter(v)),sum(v.values())) for k,v in bycode.items()}
    assert mapped==EXPECTED,(mapped,EXPECTED)
    assert sum(bool(w&0x1000) for w in words)==12
    assert sum(bool(w&0x1000) for w in converted)==12
    return {'status':'PASS','rom_sha256':ROM_SHA,'sms_map_sha256':SMS_SHA,
      'compact_map_sha256':COMPACT_SHA,
      'cells_by_attribute':{f'{k:02X}':v for k,v in sorted(counts.items())},
      'macrocode_to_attribute':{code:{'attribute':f'{cls:02X}','macrocells':n}
           for code,(cls,n) in sorted(mapped.items())},
      'limitations':['Offline reconstructed map, not a live VDP capture',
         'Code 0 is a seeded visual approximation rather than a runtime LD A,R outcome',
         'Class-to-collision semantics still require original game code/trace validation']}
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('rom',type=Path);p.add_argument('checkpoint',type=Path)
    a=p.parse_args()
    print(json.dumps(analyze(a.rom,a.checkpoint),indent=2))
