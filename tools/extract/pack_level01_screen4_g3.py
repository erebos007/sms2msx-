#!/usr/bin/env python3
"""Convert the Level 1 4-bpp tile pack into V9938 SCREEN 4/G3 tables."""
from __future__ import annotations
import argparse,hashlib,json
from pathlib import Path
PATTERN_COUNT=90
PATTERN_BYTES=32
TILEMAP_BYTES=7040
SCREEN4_WIDTH_TILES=32
SCREEN4_HEIGHT_TILES=24
SCREEN4_VIRTUAL_HEIGHT_TILES=32

def decode_row(data: bytes)->list[int]:
    pixels=[]
    for b in data: pixels.extend((b>>4,b&15))
    return pixels

def build_pnt32(tilemap: bytes)->tuple[bytes,int]:
    if len(tilemap)!=TILEMAP_BYTES: raise ValueError(f"expected {TILEMAP_BYTES} tilemap bytes, got {len(tilemap)}")
    pnt=bytearray(1024); metadata=0
    for y in range(32):
        for x in range(32):
            i=(y*32+x)*2; entry=tilemap[i]|tilemap[i+1]<<8; pattern=entry&0x0fff
            if pattern>=PATTERN_COUNT: raise ValueError(f"tilemap ({x},{y}) references unsupported pattern {pattern}")
            if entry&0xf000: metadata+=1
            pnt[y*32+x]=pattern
    return bytes(pnt),metadata

def build_pnt_world(tilemap: bytes)->bytes:
    if len(tilemap)!=TILEMAP_BYTES: raise ValueError(f"expected {TILEMAP_BYTES} tilemap bytes, got {len(tilemap)}")
    pnt=bytearray(TILEMAP_BYTES//2)
    for i in range(0,len(tilemap),2):
        entry=tilemap[i]|tilemap[i+1]<<8; pattern=entry&0x0fff
        if pattern>=PATTERN_COUNT: raise ValueError(f"tilemap tile {i//2} references unsupported pattern {pattern}")
        pnt[i//2]=pattern
    return bytes(pnt)

def pnt_ring_row_update(pnt_world: bytes,scroll_row: int)->tuple[int,bytes]:
    if len(pnt_world)!=32*110: raise ValueError(f"expected 3520 world PNT bytes, got {len(pnt_world)}")
    if not 1<=scroll_row<=86: raise ValueError("scroll_row must be in the supported 1..86 range")
    world_row=scroll_row+31; slot=world_row&31
    row=pnt_world[world_row*32:(world_row+1)*32] if world_row<110 else bytes(32)
    return slot,row

def convert(patterns: bytes,tilemap: bytes):
    if len(patterns)!=PATTERN_COUNT*PATTERN_BYTES: raise ValueError(f"expected {PATTERN_COUNT*PATTERN_BYTES} pattern bytes, got {len(patterns)}")
    if len(tilemap)!=TILEMAP_BYTES: raise ValueError(f"expected {TILEMAP_BYTES} tilemap bytes, got {len(tilemap)}")
    bitmap=bytearray(PATTERN_COUNT*8); colors=bytearray(PATTERN_COUNT*8); loss=0; source_pixels=PATTERN_COUNT*64; per_pattern=[0]*PATTERN_COUNT; rows_over_two=0
    for p in range(PATTERN_COUNT):
        for y in range(8):
            row=decode_row(patterns[p*32+y*4:p*32+y*4+4]); counts={c:row.count(c) for c in set(row)}
            ranked=sorted(counts,key=lambda c:(-counts[c],c)); bg=ranked[0]; fg=ranked[1] if len(ranked)>1 else bg
            if len(ranked)>2: rows_over_two+=1
            row_loss=sum(n for c,n in counts.items() if c not in (bg,fg)); loss+=row_loss; per_pattern[p]+=row_loss
            bits=0
            for x,c in enumerate(row):
                if c==fg and fg!=bg: bits|=0x80>>x
            bitmap[p*8+y]=bits; colors[p*8+y]=(fg<<4)|bg
    pnt=bytearray(768); metadata=0; usage=[0]*PATTERN_COUNT; full_metadata=0
    for y in range(24):
        for x in range(32):
            i=(y*32+x)*2; entry=tilemap[i]|tilemap[i+1]<<8; pattern=entry&0x0fff
            if pattern>=PATTERN_COUNT: raise ValueError(f"tilemap ({x},{y}) references unsupported pattern {pattern}")
            if entry&0xf000: metadata+=1
            pnt[y*32+x]=pattern
    for i in range(0,len(tilemap),2):
        entry=tilemap[i]|tilemap[i+1]<<8; usage[entry&0x0fff]+=1
        if entry&0xf000: full_metadata+=1
    weighted=sum(usage[p]*per_pattern[p] for p in range(PATTERN_COUNT))
    pv=bytes(bitmap)*3; cv=bytes(colors)*3
    report={"source_pattern_sha256":hashlib.sha256(patterns).hexdigest(),"source_tilemap_sha256":hashlib.sha256(tilemap).hexdigest(),
      "pattern_vram_bytes":len(pv),"color_vram_bytes":len(cv),"name_table_bytes":len(pnt),"patterns":PATTERN_COUNT,
      "source_pixels":source_pixels,"lossy_pixels":loss,"lossy_percent":round(loss*100/source_pixels,3),
      "map_weighted_lossy_pixels":weighted,"map_weighted_source_pixels":len(tilemap)//2*64,
      "map_weighted_lossy_percent":round(weighted*100/(len(tilemap)//2*64),3),
      "unique_patterns_referenced_by_full_map":sum(1 for n in usage if n),"full_map_metadata_entries":full_metadata,
      "rows_with_more_than_two_colors":rows_over_two,"tilemap_metadata_entries_in_first_screen":metadata,
      "metadata_policy":"bit 12+ counted but not interpreted; PNT stores pattern ID only",
      "palette_policy":"source indices 0..15 retained as G3 palette indices; V9938 palette loaded from Round 01 SMS CRAM conversion"}
    return pv,cv,bytes(pnt),report

def c_array(name: str,data: bytes)->str:
    lines=[f"static const unsigned char {name}[{len(data)}] = {{"]
    for i in range(0,len(data),16): lines.append("    "+", ".join(f"0x{x:02x}" for x in data[i:i+16])+",")
    lines.append("};"); return "\n".join(lines)

def main():
    ap=argparse.ArgumentParser(); ap.add_argument("--patterns",type=Path,required=True); ap.add_argument("--tilemap",type=Path,required=True); ap.add_argument("--out-dir",type=Path,required=True); args=ap.parse_args()
    patterns=args.patterns.read_bytes(); tilemap=args.tilemap.read_bytes(); pv,cv,pnt,report=convert(patterns,tilemap)
    pnt32,metadata32=build_pnt32(tilemap); pnt_world=build_pnt_world(tilemap); args.out_dir.mkdir(parents=True,exist_ok=True)
    for name,data in (("screen4_g3_patterns.bin",pv),("screen4_g3_colors.bin",cv),("screen4_g3_pnt.bin",pnt),("screen4_g3_pnt_32.bin",pnt32),("screen4_g3_pnt_world.bin",pnt_world)):
        (args.out_dir/name).write_bytes(data); report[name]={"sha256":hashlib.sha256(data).hexdigest(),"bytes":len(data)}
    report["screen4_g3_pnt_32.bin"].update({"metadata_entries":metadata32,"rows":32})
    report["screen4_g3_pnt_world.bin"]["rows"]=110
    header="\n\n".join(("#ifndef LEVEL01_SCREEN4_G3_ASSETS_H\n#define LEVEL01_SCREEN4_G3_ASSETS_H",c_array("level01_g3_patterns",pv),c_array("level01_g3_colors",cv),c_array("level01_g3_pnt",pnt),c_array("level01_g3_pnt_32",pnt32),c_array("level01_g3_pnt_world",pnt_world),"#endif",""))
    (args.out_dir/"level01_screen4_g3_assets.h").write_text(header)
    (args.out_dir/"screen4_g3_conversion_report.json").write_text(json.dumps(report,indent=2)+"\n")
    print(json.dumps(report,indent=2))
if __name__=="__main__": main()
