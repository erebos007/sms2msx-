#!/usr/bin/env python3
"""Convert a 16-entry SMS background CRAM palette to V9938 palette registers."""
from __future__ import annotations
import argparse,hashlib,json
from pathlib import Path
LEVELS=(0,2,5,7)
ENTRY_COUNT=16

def convert(cram: bytes)->bytes:
    if len(cram)!=ENTRY_COUNT: raise ValueError(f"expected {ENTRY_COUNT} SMS background CRAM entries, got {len(cram)}")
    out=bytearray()
    for value in cram:
        red=LEVELS[value&3]; green=LEVELS[(value>>2)&3]; blue=LEVELS[(value>>4)&3]
        out.extend(((red<<4)|blue,green))
    return bytes(out)

def c_array(data: bytes)->str:
    lines=[f"static const unsigned char level01_v9938_palette[{len(data)}] = {{"]
    for i in range(0,len(data),16): lines.append("    "+", ".join(f"0x{x:02x}" for x in data[i:i+16])+",")
    lines.append("};"); return "\n".join(lines)

def main()->None:
    ap=argparse.ArgumentParser(); ap.add_argument("--cram",type=Path,required=True); ap.add_argument("--out-bin",type=Path,required=True); ap.add_argument("--out-header",type=Path,required=True); args=ap.parse_args()
    source=args.cram.read_bytes(); palette=convert(source); args.out_bin.parent.mkdir(parents=True,exist_ok=True); args.out_header.parent.mkdir(parents=True,exist_ok=True)
    args.out_bin.write_bytes(palette); args.out_header.write_text("#ifndef LEVEL01_V9938_PALETTE_H\n#define LEVEL01_V9938_PALETTE_H\n\n"+c_array(palette)+"\n\n#endif\n",encoding="utf-8")
    print(json.dumps({"source_bytes":len(source),"source_sha256":hashlib.sha256(source).hexdigest(),"palette_bytes":len(palette),"palette_sha256":hashlib.sha256(palette).hexdigest(),"channel_mapping_2bit_to_3bit":list(LEVELS),"palette_hex":palette.hex()},indent=2))
if __name__=="__main__": main()
