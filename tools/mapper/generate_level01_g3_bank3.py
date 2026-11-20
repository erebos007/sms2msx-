#!/usr/bin/env python3
"""Emit bank3 read-only Level01 map, G3 patterns/colors and RAM staging ABI.

Do not change VBlank-critical code; bank switching happens before display work.
"""
from pathlib import Path
import argparse, hashlib
p=argparse.ArgumentParser()
p.add_argument('--assets',type=Path,required=True)
p.add_argument('--out',type=Path,required=True)
a=p.parse_args()
inputs=[('world',a.assets/'screen4_g3_pnt_world.bin',3520),('patterns',a.assets/'screen4_g3_patterns.bin',2160),('colors',a.assets/'screen4_g3_colors.bin',2160)]
src=['#include <stdint.h>','#pragma bank 3', 'extern uint8_t row_buffer[32];', 'extern uint8_t banked_world_row;', 'extern uint16_t banked_gfx_offset;', 'extern uint8_t banked_gfx_kind;']
for name,path,length in inputs:
    data=path.read_bytes()
    if len(data)!=length: raise SystemExit(f'{name}: length {len(data)} != {length}')
    if name=='world' and hashlib.sha256(data).hexdigest()!='181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4': raise SystemExit('world SHA mismatch')
    print(name,len(data),hashlib.sha256(data).hexdigest())
    src.append(f'static const uint8_t level01_{name}[{length}] = {{')
    for i in range(0,length,24): src.append('  '+','.join(f'0x{v:02x}' for v in data[i:i+24])+',')
    src.append('};')
src.extend(['void sms_banked_stage_row(void) {',
' uint8_t i; uint16_t off=(uint16_t)banked_world_row*32u;',
' for(i=0;i<32;++i) row_buffer[i]=banked_world_row<110 ? level01_world[off+i]:0;',
'}',
'void sms_banked_stage_gfx(void) {',
' uint8_t i; const uint8_t *p=banked_gfx_kind?level01_colors:level01_patterns;',
' for(i=0;i<32;++i) row_buffer[i]=p[banked_gfx_offset+i];',
'}'])
a.out.parent.mkdir(parents=True,exist_ok=True)
a.out.write_text('\n'.join(src)+'\n')
