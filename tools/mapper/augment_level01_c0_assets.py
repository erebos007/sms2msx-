#!/usr/bin/env python3
"""Build real Level01 C0 phase graphics for SCREEN4/G3 from hash-gated SMS ROM.

This tool outputs local derived assets; never checks ROM/images into Git.
It matches the already validated 90-pattern conversion algorithm byte for byte.
"""
from __future__ import annotations
import argparse, base64, csv, hashlib, io, json, struct, zipfile
from pathlib import Path

ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
BACKGROUND_SHA='78a4940099de08124a670fdcf787f0526967c8a1cef03092880c2219801c6d77'
COMPACT_SHA='d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7'
SOURCE_RECORD_SHA='7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f'
BASE_PATTERN_SHA='b29b737f581f1a260e68c71d331ec7f7ed2ae1b0ceb96dd287a2ab3dcf3dbd42'
BASE_COLOR_SHA='099c20f4d633ec94d1564b95fa7fe25fc8fff10870b4b68a4e25b49f32762b3b'


def digest(data:bytes)->str: return hashlib.sha256(data).hexdigest()
def require(data:bytes,expected_len:int,expected_sha:str,name:str)->None:
    if len(data)!=expected_len or digest(data)!=expected_sha:
        raise ValueError(f'{name} size or SHA mismatch: {len(data)}, {digest(data)}')

def convert_g3(packed:bytes)->tuple[bytes,bytes,int]:
    if len(packed)%32:raise ValueError('32-byte SMS pattern alignment required')
    count=len(packed)//32
    bitmap=bytearray(count*8); colors=bytearray(count*8); lossy=0
    for p in range(count):
        for row in range(8):
            pix=[]
            for b in packed[p*32+row*4:p*32+row*4+4]:pix.extend((b>>4,b&15))
            counts={v:pix.count(v) for v in set(pix)}
            ranked=sorted(counts,key=lambda c:(-counts[c],c))
            bg=ranked[0]; fg=ranked[1] if len(ranked)>1 else bg
            lossy+=sum(n for c,n in counts.items() if c not in (bg,fg))
            bits=0
            for x,c in enumerate(pix):
                if c==fg and fg!=bg:bits|=0x80>>x
            bitmap[p*8+row]=bits; colors[p*8+row]=(fg<<4)|bg
    return bytes(bitmap)*3,bytes(colors)*3,lossy


def build(rom:bytes,asset_zip:bytes):
    require(rom,131072,ROM_SHA,'original SMS ROM')
    background=rom[0x180DC:0x180DC+5472]
    require(background,5472,BACKGROUND_SHA,'original SMS graphics')
    record=rom[0x10000:0x10000+440]
    require(record,440,SOURCE_RECORD_SHA,'Level01 original 440-byte record')
    with zipfile.ZipFile(io.BytesIO(asset_zip)) as z:
        packed=z.read('level01_patterns_v9938_packed_90.bin')
        compact=z.read('level01_tilemap_v9938_compact.bin')
        rows=list(csv.DictReader(io.StringIO(z.read('level01_pattern_index.csv').decode())))
    require(compact,7040,COMPACT_SHA,'source compact map')
    if len(packed)!=90*32 or len(rows)!=90:raise ValueError('unsupported base atlas size')
    if len({int(r['compact_id']) for r in rows})!=90:raise ValueError('duplicate compact pattern ID')
    # Verify all 880 *actual* initial macrocells, not just a guessed
    # class-to-pattern lookup: source nibbles and compact-map 2x2 graphic
    # tuples must agree with the original descriptor templates and known
    # code-zero visual substitutions (the dynamic variant is not fixed).
    from collections import Counter
    expected={1:(1,2,3,4),2:(5,6,7,8),3:(9,10,11,12),
              4:(13,14,15,16),5:(17,18,19,20),6:(21,22,23,24),
              7:(41,42,43,44),8:(0,0,0,0),9:(0x1009,0x100a,0x100b,0x100c),
              10:(0,0,0,0)}
    zero_variants={(25,26,27,28),(29,30,31,32),
                   (33,34,35,36),(82,83,84,85)}
    counts=Counter()
    for my in range(55):
        for mx in range(16):
            k=my*16+mx
            code=(record[k//2]>>4) if not(k&1) else (record[k//2]&15)
            if code>10:raise ValueError(f'unsupported code {code} at {mx},{my}')
            ids=tuple(struct.unpack_from('<H',compact,
                2*((2*my+dy)*32+(2*mx+dx)))[0]
                for dy,dx in ((0,0),(0,1),(1,0),(1,1)))
            if (ids not in zero_variants if code==0 else ids!=expected[code]):
                raise ValueError(f'graphic mapping mismatch at macro ({mx},{my}): code {code}, ids {ids}')
            counts[code]+=1
    if counts!=Counter({0:424,1:405,2:13,3:18,4:1,5:1,6:8,7:1,8:2,9:3,10:4}):
        raise ValueError('original macrocell histogram mismatch')
    graphics={}
    for row in rows:
        ci=int(row['compact_id']);source=int(row['source_sms_tile_id']);ori=row['orientation']
        if not 0<=ci<90 or ori not in ('normal','hflip'):raise ValueError('unsupported pattern metadata')
        graphics[(source,ori)]=ci
    # Compare precisely against the existing 90-pattern SCREEN4 converter.
    base_p,base_c,base_loss=convert_g3(packed)
    require(base_p,2160,BASE_PATTERN_SHA,'existing base G3 patterns')
    require(base_c,2160,BASE_COLOR_SHA,'existing base G3 colors')
    # The source background block starts at SMS pattern 0x100 (VDP 2000h).
    # Real C0 phase patterns 0x120..0x12F were absent from the 90-tile atlas.
    missing=list(range(0x120,0x130))
    for pattern in missing:
        if (pattern,'normal') in graphics:raise ValueError(f'{pattern:x} already packed')
        ci=len(packed)//32
        packed+=background[(pattern-0x100)*32:(pattern-0x100+1)*32]
        graphics[(pattern,'normal')]=ci
    assert len(packed)==106*32
    p,c,loss=convert_g3(packed)
    for section in range(3):
        if (p[section*848:section*848+720]!=base_p[section*720:(section+1)*720] or
            c[section*848:section*848+720]!=base_c[section*720:(section+1)*720]):
            raise AssertionError('base SCREEN4 asset regression')
    phases={}
    phase_records=[('5',0x0a46),('4',0x0a4e),('3',0x0a56),('2',0x0a5e)]
    for key,offset in phase_records:
        words=struct.unpack_from('<4H',rom,offset)
        klass=(words[0]>>8)&0xf0
        if not all(((w>>8)&0xf0)==klass for w in words):raise AssertionError('class split')
        if klass!=(0x60 if int(key)>=3 else 0):raise AssertionError('unexpected class')
        ids=[]
        for w in words:
            # SMS VDP bit9=H flip, bit10=V flip, bit11=palette, bit12=priority.
            # Phase words are plain, without flips/palette/priority.
            if w&0x1e00:raise ValueError('unhandled VDP attributes')
            src=w&0x01ff
            ids.append(graphics[(src,'normal')])
        phases[key]={'source_words':[f'{w:04X}' for w in words], 'class':f'{klass:02X}', 'msx2_tiles':ids}
    finals=[]
    for offset in (0x24c7,0x24cf,0x24d7,0x24df):
        words=struct.unpack_from('<4H',rom,offset)
        if any((w>>8)&0xf0 for w in words):raise AssertionError('final class not 00')
        # The fourth variant uses additional SMS palette/flip attribute bits;
        # no new attribute can silently map to the base 90 tiles.
        tiles=[]
        for w in words:
            source=w&0x01ff
            if w&0x1c00:raise ValueError('unsupported final visual attributes')
            tiles.append(graphics[(source,'hflip' if (w&0x0200) else 'normal')])
        finals.append({'source_words':[f'{w:04X}' for w in words],'msx2_tiles':tiles})
    result={'rom_sha256':ROM_SHA,'source_record_sha256':SOURCE_RECORD_SHA,
        'original_background_sha256':BACKGROUND_SHA,'verified_initial_macrocells':880,
        'macrocode_histogram':dict(sorted(counts.items())), 'base_patterns':90,
        'extended_patterns':106,'base_lossy_pixels':base_loss,'total_lossy_pixels':loss,
        'phase_graphics':phases,'phase1_variants':finals,
        'source_patterns_added':missing,'patterns_sha256':digest(p),'colors_sha256':digest(c)}
    return p,c,compact,record,result

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--sms-rom',type=Path,required=True)
    group=ap.add_mutually_exclusive_group(required=True)
    group.add_argument('--asset-zip',type=Path)
    group.add_argument('--asset-b64',type=Path)
    ap.add_argument('--out',type=Path,required=True)
    args=ap.parse_args()
    asset=args.asset_zip.read_bytes() if args.asset_zip else base64.b64decode(args.asset_b64.read_bytes())
    p,c,compact,record,result=build(args.sms_rom.read_bytes(),asset)
    args.out.mkdir(parents=True,exist_ok=True)
    for name,data in [('screen4_g3_patterns_extended.bin',p),('screen4_g3_colors_extended.bin',c),
                      ('level01_tilemap_v9938_compact.bin',compact),('level01_sms_440_codes.bin',record)]:
        (args.out/name).write_bytes(data)
    (args.out/'level01_c0_graphics_map.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result,indent=2))
if __name__=='__main__':main()