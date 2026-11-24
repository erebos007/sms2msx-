#!/usr/bin/env python3
"""Build Level01 bank3 C staging, keeping only one G3 section in cartridge.

The V9938 SCREEN4/G3 producer duplicates the SAME 8x8 patterns/colors in each
G3 VRAM section. Duplicating the three sections in 8 KiB cartridge bank3 is
unnecessary and would overflow the bank when real C0 artwork is added.
"""
from __future__ import annotations
import argparse,hashlib,json,struct
from pathlib import Path

def read(p:Path,n:int):
    b=p.read_bytes()
    if len(b)!=n:raise ValueError(f'{p} expected {n} bytes, got {len(b)}')
    return b

def array(name,data):
    s=[f'static const uint8_t {name}[{len(data)}]={{']
    s.extend('  '+','.join(f'0x{x:02x}' for x in data[k:k+24])+',' for k in range(0,len(data),24))
    s.append('};')
    return s

def build(asset_dir:Path,output:Path,h32=False):
    report=json.loads((asset_dir/'level01_c0_graphics_map.json').read_text())
    pattern_count=114 if h32 else 110
    section_bytes=pattern_count*8
    if report['verified_initial_macrocells']!=880 or report['extended_patterns']!=pattern_count:
        raise ValueError('required source-verified C0 atlas missing')
    p=read(asset_dir/'screen4_g3_patterns_extended.bin',3*section_bytes)
    c=read(asset_dir/'screen4_g3_colors_extended.bin',3*section_bytes)
    if len(set(p[i*section_bytes:(i+1)*section_bytes] for i in range(3)))!=1:raise ValueError('G3 pattern sections differ')
    if len(set(c[i*section_bytes:(i+1)*section_bytes] for i in range(3)))!=1:raise ValueError('G3 color sections differ')
    if h32 and report.get('h32_rock_removed_msx_tiles')!=[110,111,112,113]:
        raise ValueError('H32 source-derived rock-clear visual IDs missing')
    map16=read(asset_dir/'level01_tilemap_v9938_compact.bin',7040)
    world=bytes(v&0xff for v in struct.unpack('<3520H',map16))
    if any((v&0x0fff)>=90 for v in struct.unpack('<3520H',map16)):
        raise ValueError('unmapped compact world ID')
    if hashlib.sha256(world).hexdigest()!='181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4':
        raise ValueError('existing WORLD regression')
    record=read(asset_dir/'level01_sms_440_codes.bin',440)
    phase_list=[report['phase_graphics'][str(p)]['msx2_tiles'] for p in (5,4,3,2)]
    phase_list.extend(v['msx2_tiles'] for v in report['phase1_variants'])
    phases=bytes(x for a in phase_list for x in a)
    assert len(phases)==32
    lines=['#include <stdint.h>', '#pragma bank 3',
           f'#define LEVEL01_G3_PATTERN_SECTION_BYTES {section_bytes}U',
           'extern uint8_t row_buffer[32];',
           'extern uint8_t banked_gfx_kind;',
           'extern uint16_t banked_gfx_offset;']
    for name,b in [('level01_world',world),('level01_patterns',p[:section_bytes]),
                   ('level01_colors',c[:section_bytes]),('level01_codes',record),
                   ('level01_c0_phase_graphics',phases),('level01_b2_phase_graphics',bytes(x for arr in report['button2_h23_phase_graphics'] for x in arr)),('level01_b2_class40_graphics',bytes(x for arr in report['button2_h19_phase_graphics'] for x in arr))]:lines+=array(name,b)
    if h32:
        lines+=array('level01_h32_rock_clear_graphics',bytes([110,111,112,113]))
    lines.extend([
      'void sms_banked_stage_gfx(void) {',
      ' uint8_t i; const uint8_t *src=banked_gfx_kind?level01_colors:level01_patterns;',
      ' for(i=0;i<16;++i) row_buffer[i]=src[banked_gfx_offset+i];',
      '}',
      'void sms_banked_copy_world(uint8_t *dst) {',
      ' uint16_t i; for(i=0;i<3520U;++i) dst[i]=level01_world[i];',
      '}',
      'void sms_banked_copy_classes(uint8_t *dst) {',
      ' static const uint8_t classes[11]={0,0x20,0x40,0x60,0x80,0xa0,0xc0,0xe0,0,0x70,0};',
      ' uint16_t k;',
      ' for(k=0;k<880U;++k) {',
      '   uint8_t code=level01_codes[k>>1];',
      '   uint8_t cls;',
      '   uint16_t dest;',
      '   if(k&1U) code&=0x0fU; else code>>=4;',
      '   cls=classes[code];',
      '   dest=(uint16_t)((k/16U)*64U+(k%16U)*2U);',
      '   dst[dest]=cls; dst[dest+1U]=cls;',
      '   dst[dest+32U]=cls; dst[dest+33U]=cls;',
      ' }',
      '}',
      'void sms_banked_copy_b2_graphics(uint8_t *dst) {',
      ' uint8_t i; for(i=0;i<24U;++i)dst[i]=level01_b2_phase_graphics[i];',
      '}',
      'void sms_banked_copy_b2_class40_graphics(uint8_t *dst) {',
      ' uint8_t i; for(i=0;i<12U;++i)dst[i]=level01_b2_class40_graphics[i];',
      '}',
      'void sms_banked_copy_c0_graphics(uint8_t *dst) {',
      ' uint8_t i; for(i=0;i<32U;++i)dst[i]=level01_c0_phase_graphics[i];',
      '}',
    ])
    if h32:
        lines.extend([
          'void sms_banked_copy_h32_rock_clear(uint8_t *dst) {',
          ' uint8_t i; for(i=0;i<4U;++i)dst[i]=level01_h32_rock_clear_graphics[i];',
          '}',
        ])
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_text('\n'.join(lines)+'\n')
    print(json.dumps({'bank3_static_bytes':3520+section_bytes*2+440+32+24+12+(4 if h32 else 0),
        'full_pattern_bytes':len(p), 'bank3_staged_g3_bytes':section_bytes,
        'generated_c_sha256':hashlib.sha256(output.read_bytes()).hexdigest()},indent=2))

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--h32',action='store_true',help='opt-in 114-tile H32 source graphics')
    a=ap.parse_args();build(a.assets,a.out,a.h32)