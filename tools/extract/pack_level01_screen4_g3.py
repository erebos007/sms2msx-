#!/usr/bin/env python3
"""Convert the existing Level 1 4-bpp tile pack to V9938 SCREEN 4/G3 tables.

G3 stores one bitmap bit and a foreground/background colour pair per scanline.
The conversion keeps the two most frequent source palette indices on each row
and maps other indices to the row background. This is deliberately lossy and
reports discarded pixels.
"""
from __future__ import annotations
import argparse, hashlib, json
from pathlib import Path

PATTERN_COUNT=90
PATTERN_BYTES=32
TILEMAP_BYTES=7040
SCREEN4_WIDTH_TILES=32
SCREEN4_HEIGHT_TILES=24
SCREEN4_VIRTUAL_HEIGHT_TILES=32

def decode_row(data: bytes) -> list[int]:
    pixels=[]
    for b in data: pixels.extend((b >> 4, b & 0x0f))
    return pixels

def build_pnt32(tilemap: bytes) -> tuple[bytes,int]:
    if len(tilemap)!=TILEMAP_BYTES: raise ValueError(f"expected {TILEMAP_BYTES} tilemap bytes, got {len(tilemap)}")
    pnt=bytearray(SCREEN4_WIDTH_TILES*SCREEN4_VIRTUAL_HEIGHT_TILES); metadata_count=0
    for y in range(SCREEN4_VIRTUAL_HEIGHT_TILES):
        for x in range(SCREEN4_WIDTH_TILES):
            i=(y*SCREEN4_WIDTH_TILES+x)*2; entry=tilemap[i] | tilemap[i+1]<<8; pattern=entry & 0x0fff
            if pattern>=PATTERN_COUNT: raise ValueError(f"tilemap ({x},{y}) references unsupported pattern {pattern}")
            if entry & 0xf000: metadata_count+=1
            pnt[y*SCREEN4_WIDTH_TILES+x]=pattern
    return bytes(pnt),metadata_count

def convert(patterns: bytes,tilemap: bytes):
    if len(patterns)!=PATTERN_COUNT*PATTERN_BYTES: raise ValueError(f"expected {PATTERN_COUNT*PATTERN_BYTES} pattern bytes, got {len(patterns)}")
    if len(tilemap)!=TILEMAP_BYTES: raise ValueError(f"expected {TILEMAP_BYTES} tilemap bytes, got {len(tilemap)}")
    bitmap=bytearray(PATTERN_COUNT*8); colors=bytearray(PATTERN_COUNT*8); lossy_pixels=0; source_pixels=PATTERN_COUNT*64; pattern_loss=[0]*PATTERN_COUNT; rows_over_two=0
    for p in range(PATTERN_COUNT):
        for y in range(8):
            row=decode_row(patterns[p*32+y*4:p*32+y*4+4]); counts={c:row.count(c) for c in set(row)}; ranked=sorted(counts,key=lambda c:(-counts[c],c))
            bg=ranked[0]; fg=ranked[1] if len(ranked)>1 else bg
            if len(ranked)>2: rows_over_two+=1
            row_loss=sum(n for c,n in counts.items() if c not in (bg,fg)); lossy_pixels+=row_loss; pattern_loss[p]+=row_loss
            bits=0
            for x,c in enumerate(row):
                if c==fg and fg!=bg: bits |= 0x80>>x
            bitmap[p*8+y]=bits; colors[p*8+y]=(fg<<4)|bg
    pnt=bytearray(SCREEN4_WIDTH_TILES*SCREEN4_HEIGHT_TILES); metadata_count=0
    for y in range(SCREEN4_HEIGHT_TILES):
        for x in range(SCREEN4_WIDTH_TILES):
            i=(y*SCREEN4_WIDTH_TILES+x)*2; entry=tilemap[i] | tilemap[i+1]<<8; pattern=entry & 0x0fff
            if pattern>=PATTERN_COUNT: raise ValueError(f"tilemap ({x},{y}) references unsupported pattern {pattern}")
            if entry & 0xf000: metadata_count+=1
            pnt[y*SCREEN4_WIDTH_TILES+x]=pattern
    usage=[0]*PATTERN_COUNT; full_metadata_count=0
    for i in range(0,len(tilemap),2):
        entry=tilemap[i] | tilemap[i+1]<<8; usage[entry & 0x0fff]+=1
        if entry & 0xf000: full_metadata_count+=1
    weighted_loss=sum(usage[p]*pattern_loss[p] for p in range(PATTERN_COUNT))
    return bytes(bitmap)*3,bytes(colors)*3,bytes(pnt),{
      "source_pattern_sha256":hashlib.sha256(patterns).hexdigest(),"source_tilemap_sha256":hashlib.sha256(tilemap).hexdigest(),
      "pattern_vram_bytes":len(bitmap)*3,"color_vram_bytes":len(colors)*3,"name_table_bytes":len(pnt),"patterns":PATTERN_COUNT,
      "source_pixels":source_pixels,"lossy_pixels":lossy_pixels,"lossy_percent":round(lossy_pixels*100/source_pixels,3),
      "map_weighted_lossy_pixels":weighted_loss,"map_weighted_source_pixels":len(tilemap)//2*64,
      "map_weighted_lossy_percent":round(weighted_loss*100/(len(tilemap)//2*64),3),
      "unique_patterns_referenced_by_full_map":sum(1 for n in usage if n),"full_map_metadata_entries":full_metadata_count,
      "rows_with_more_than_two_colors":rows_over_two,"tilemap_metadata_entries_in_first_screen":metadata_count,
      "metadata_policy":"bit 12+ counted but not interpreted; PNT stores pattern ID only",
      "palette_policy":"source indices 0..15 retained as G3 palette indices; V9938 palette loaded from runtime-confirmed Round 01 SMS CRAM"
    }

def c_array(name: str,data: bytes)->str:
    lines=[f"static const unsigned char {name}[{len(data)}] = {{"]
    for i in range(0,len(data),16): lines.append("    "+", ".join(f"0x{x:02x}" for x in data[i:i+16])+",")
    lines.append("};"); return "\n".join(lines)

def main():
    ap=argparse.ArgumentParser(); ap.add_argument("--patterns",type=Path,required=True); ap.add_argument("--tilemap",type=Path,required=True); ap.add_argument("--out-dir",type=Path,required=True); args=ap.parse_args()
    pv,cv,pnt,report=convert(args.patterns.read_bytes(),args.tilemap.read_bytes()); pnt32,metadata32=build_pnt32(args.tilemap.read_bytes()); args.out_dir.mkdir(parents=True,exist_ok=True)
    for name,data in (("screen4_g3_patterns.bin",pv),("screen4_g3_colors.bin",cv),("screen4_g3_pnt.bin",pnt),("screen4_g3_pnt_32.bin",pnt32)):
        (args.out_dir/name).write_bytes(data); report[name]={"sha256":hashlib.sha256(data).hexdigest(),"bytes":len(data)}
    header="\n\n".join(("#ifndef LEVEL01_SCREEN4_G3_ASSETS_H\n#define LEVEL01_SCREEN4_G3_ASSETS_H",c_array("level01_g3_patterns",pv),c_array("level01_g3_colors",cv),c_array("level01_g3_pnt",pnt),c_array("level01_g3_pnt_32",pnt32),"#endif",""))
    (args.out_dir/"level01_screen4_g3_assets.h").write_text(header)
    report["screen4_g3_pnt_32.bin"]={"sha256":hashlib.sha256(pnt32).hexdigest(),"bytes":len(pnt32),"metadata_entries":metadata32,"rows":32}
    (args.out_dir/"screen4_g3_conversion_report.json").write_text(json.dumps(report,indent=2)+"\n"); print(json.dumps(report,indent=2))
if __name__=="__main__": main()
