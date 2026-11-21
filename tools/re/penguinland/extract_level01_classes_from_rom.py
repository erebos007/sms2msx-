#!/usr/bin/env python3
"""Recover Level 01 SMS macrocell classes from an exact ROM, with source hashes.
No source ROM/map bytes are exported. Classes are not physical collision rules.
"""
import argparse,hashlib,json,struct
from collections import Counter
from pathlib import Path
ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
RECORD_SHA='7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f'
COUNTS={'0':424,'1':405,'2':13,'3':18,'4':1,'5':1,'6':8,'7':1,'8':2,'9':3,'A':4}
CLASSES={'0':'00','1':'20','2':'40','3':'60','4':'80','5':'A0',
         '6':'C0','7':'E0','8':'00','9':'70','A':'00'}
CLASS_COUNTS={'00':430,'20':405,'40':13,'60':18,'70':3,'80':1,
              'A0':1,'C0':8,'E0':1}
def extract(rom):
    digest=hashlib.sha256(rom).hexdigest()
    if len(rom)!=131072 or digest!=ROM_SHA:
        raise ValueError('source ROM size/SHA256 mismatch')
    # C10B=1: second 16-bit pointer at 20E9h; Sega bank4 in 8000h window.
    cpu=struct.unpack_from('<H',rom,0x20E9+2)[0]
    assert cpu==0x8000
    offset=0x10000+(cpu-0x8000)
    record=rom[offset:offset+440]
    assert len(record)==440 and hashlib.sha256(record).hexdigest()==RECORD_SHA
    codes=[v for byte in record for v in (byte>>4,byte&0xF)]
    assert len(codes)==880 and all(c<=0xA for c in codes)
    counts=Counter(f'{c:X}' for c in codes)
    assert dict(counts)==COUNTS
    template_classes={}
    templates={}
    for code in sorted(set(codes)):
        ptr=struct.unpack_from('<H',rom,0x242B+2*code)[0]
        assert 0x2447<=ptr and ptr+8<=0x2500
        words=struct.unpack_from('<4H',rom,ptr)
        attrs={(word>>8)&0xF0 for word in words}
        assert len(attrs)==1,(code,attrs)
        template_classes[f'{code:X}']=f'{attrs.pop():02X}'
        templates[f'{code:X}']={'cpu_address':f'{ptr:04X}',
            'words':[f'{word:04X}' for word in words]}
    assert template_classes==CLASSES
    classified=Counter(template_classes[f'{code:X}'] for code in codes)
    assert classified==CLASS_COUNTS
    return {'status':'PASS','original_rom_sha256':digest,
        'record_bank':4,'record_cpu':f'{cpu:04X}',
        'record_file_offset':f'{offset:05X}','record_sha256':RECORD_SHA,
        'record_bytes':len(record),'macrocell_dimensions':[16,55],
        'macrocode_counts':dict(sorted(counts.items())),
        'macrocode_to_class':template_classes,
        'class_counts_2x2_macrocells':dict(sorted(classified.items())),
        'template_signatures':templates,
        'limitations':['Static template for code 0 only; runtime LD A,R variants unmodeled',
            'This extracts classes not proven solidity/brick destruction',
            'A full runtime name table has not been captured']}
if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('rom',type=Path)
    a=ap.parse_args()
    print(json.dumps(extract(a.rom.read_bytes()),indent=2))
