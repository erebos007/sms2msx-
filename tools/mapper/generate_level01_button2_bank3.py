#!/usr/bin/env python3
"""Build Level01 bank3 C staging, keeping only one G3 section in cartridge.

The V9938 SCREEN4/G3 producer duplicates the SAME 8x8 patterns/colors in each
G3 VRAM section. Duplicating the three sections in 8 KiB cartridge bank3 is
unnecessary and would overflow the bank when real C0 artwork is added.
"""
from __future__ import annotations
import argparse,hashlib,json,struct
from pathlib import Path
import sys

def read(p:Path,n:int):
    b=p.read_bytes()
    if len(b)!=n:raise ValueError(f'{p} expected {n} bytes, got {len(b)}')
    return b

def array(name,data):
    s=[f'static const uint8_t {name}[{len(data)}]={{']
    s.extend('  '+','.join(f'0x{x:02x}' for x in data[k:k+24])+',' for k in range(0,len(data),24))
    s.append('};')
    return s

def build(asset_dir:Path,output:Path,sms_rom=None):
    report=json.loads((asset_dir/'level01_c0_graphics_map.json').read_text())
    if report['verified_initial_macrocells']!=880 or report['extended_patterns']!=110:
        raise ValueError('required source-verified C0 atlas missing')
    p=read(asset_dir/'screen4_g3_patterns_extended.bin',3*110*8)
    c=read(asset_dir/'screen4_g3_colors_extended.bin',3*110*8)
    if len(set(p[i*880:(i+1)*880] for i in range(3)))!=1:raise ValueError('G3 pattern sections differ')
    if len(set(c[i*880:(i+1)*880] for i in range(3)))!=1:raise ValueError('G3 color sections differ')
    bg_patterns=bg_colors=None
    if sms_rom is not None:
        # Round_Setup loads Mode 4 patterns 100h–158h from bank 5.
        # The appended atlas IDs 90..109 store 120h..12Fh, then 11Ch..11Fh.
        from augment_level01_c0_assets import ROM_SHA, convert_g3, require
        from extract_level01_postmap import convert_tiles
        rom = sms_rom.read_bytes()
        require(rom, 131072, ROM_SHA, "original SMS ROM")
        base = 0x14000
        raw = rom[base + 0x20 * 32:base + 0x30 * 32]
        raw += rom[base + 0x1C * 32:base + 0x20 * 32]
        patterns, colors, _ = convert_g3(convert_tiles(raw)[0])
        p = (p[:720] + patterns[:160]) * 3
        c = (c[:720] + colors[:160]) * 3
        bgp=[]; bgc=[]
        for address in (0x8b20,0x8ba0,0x8c20,0x8ca0,0x8d20,0x8da0):
            frame=rom[base+(address-0x8000):base+(address-0x8000)+128]
            fp,fc,_=convert_g3(convert_tiles(frame)[0])
            normal=fp[:32]
            flipped=bytes(int(f'{value:08b}'[::-1],2) for value in normal)
            bgp.extend(normal+flipped); bgc.extend(fc[:32]*2)
        bg_patterns=bytes(bgp); bg_colors=bytes(bgc)
        if (bg_patterns[:32]!=p[41*8:45*8] or
            bg_patterns[32:64]!=p[86*8:90*8] or
            bg_colors[:32]!=c[41*8:45*8] or
            bg_colors[32:64]!=c[86*8:90*8]):
            raise AssertionError('BgAnim frame 0 differs from atlas IDs 41..44/86..89')
    map16=read(asset_dir/'level01_tilemap_v9938_compact.bin',7040)
    world=bytes(v&0xff for v in struct.unpack('<3520H',map16))
    if any((v&0x0fff)>=90 for v in struct.unpack('<3520H',map16)):
        raise ValueError('unmapped compact world ID')
    if hashlib.sha256(world).hexdigest()!='181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4':
        raise ValueError('existing WORLD regression')
    record=read(asset_dir/'level01_sms_440_codes.bin',440)
    if sms_rom is not None:
        sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'re'/'penguinland'))
        from extract_level01_classes_from_rom import round_record
        _,_,_,round02=round_record(rom,2)
        templates={}
        snow=set()
        for cell in range(880):
            code=(record[cell>>1]>>(0 if cell&1 else 4))&15
            row,col=divmod(cell,16)
            offset=row*64+col*2
            tiles=world[offset:offset+2]+world[offset+32:offset+34]
            if code==0:
                snow.add(tiles)
            elif code in templates and templates[code]!=tiles:
                raise ValueError(f'inconsistent Round 1 tile template {code:X}')
            else:
                templates[code]=tiles
        if sorted(templates)!=list(range(1,11)) or len(snow)!=4:
            raise ValueError('incomplete bank 3 terrain templates')
        # Round 2 reuses the same atlas. A deterministic snow variation
        # selects from the four possible tiles in the original table.
        round_tiles=b''.join(sorted(snow))+b''.join(templates[i] for i in range(1,11))
    phase_list=[report['phase_graphics'][str(p)]['msx2_tiles'] for p in (5,4,3,2)]
    phase_list.extend(v['msx2_tiles'] for v in report['phase1_variants'])
    phases=bytes(x for a in phase_list for x in a)
    assert len(phases)==32
    if output.suffix == ".asm":
        if bg_patterns is None:
            raise ValueError("native terrain bank requires the SMS ROM")
        attributes = bytes((0, 0x20, 0x40, 0x60, 0x80, 0xa0, 0xc0, 0xe0, 0, 0x70, 0))
        classes = bytearray(3520)
        round02_world = bytearray(3520)
        round02_classes = bytearray()
        for cell in range(880):
            shift = 0 if cell & 1 else 4
            code1 = (record[cell >> 1] >> shift) & 15
            code2 = (round02[cell >> 1] >> shift) & 15
            dest = cell // 16 * 64 + cell % 16 * 2
            classes[dest:dest+2] = classes[dest+32:dest+34] = bytes((attributes[code1],)) * 2
            tile = 4 * (code2 + 3 if code2 else (cell ^ (cell >> 3)) & 3)
            round02_world[dest:dest+2] = round_tiles[tile:tile+2]
            round02_world[dest+32:dest+34] = round_tiles[tile+2:tile+4]
            round02_classes.append(attributes[code2])
        tables = (
            ("level01_world", world),
            ("level01_patterns", p[:880]),
            ("level01_colors", c[:880]),
            ("level01_classes", classes),
            ("level02_world", round02_world),
            ("level02_classes_packed", round02_classes),
            ("level01_c0_phase_graphics", phases),
            ("level01_b2_phase_graphics", bytes(x for arr in report["button2_h23_phase_graphics"] for x in arr)),
            ("level01_b2_class40_graphics", bytes(x for arr in report["button2_h19_phase_graphics"] for x in arr)),
            ("level01_bg_anim_patterns", bg_patterns),
            ("level01_bg_anim_colors", bg_colors),
        )
        lines = ["SECTION CODE_3"]
        for label, data in tables:
            lines.extend((f"PUBLIC {label}", f"{label}:"))
            for offset in range(0, len(data), 24):
                values = ",".join(str(value) for value in data[offset:offset+24])
                lines.append(f"    defb {values}")
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text("\n".join(lines)+"\n")
        return
    lines=['#include <stdint.h>', '#pragma bank 3',
           '#define LEVEL01_G3_PATTERN_SECTION_BYTES 880U',
           'extern uint8_t row_buffer[32];',
           'extern uint8_t banked_gfx_kind;',
           'extern uint16_t banked_gfx_offset;']
    for name,b in [('level01_world',world),('level01_patterns',p[:880]),
                   ('level01_colors',c[:880]),('level01_codes',record),
                   ('level01_c0_phase_graphics',phases),('level01_b2_phase_graphics',bytes(x for arr in report['button2_h23_phase_graphics'] for x in arr)),('level01_b2_class40_graphics',bytes(x for arr in report['button2_h19_phase_graphics'] for x in arr))]:lines+=array(name,b)
    if bg_patterns is not None:
        lines+=array('level01_bg_anim_patterns',bg_patterns)
        lines+=array('level01_bg_anim_colors',bg_colors)
        lines+=array('level02_codes',round02)
        lines+=array('round_tiles',round_tiles)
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
    if bg_patterns is not None:
        lines.extend([
          'void sms_banked_load_round02(uint8_t *tiles,uint8_t *classes) {',
          ' static const uint8_t attributes[11]={0,0x20,0x40,0x60,0x80,0xa0,0xc0,0xe0,0,0x70,0};',
          ' uint16_t cell, dest;',
          ' for(cell=0;cell<880U;++cell) {',
          '  uint8_t pair=level02_codes[cell>>1];',
          '  uint8_t code=(cell&1U)?pair&15U:pair>>4;',
          '  uint8_t cls=attributes[code];',
          '  const uint8_t *source=round_tiles+(uint8_t)(4U*(code?code+3U:(cell^(cell>>3))&3U));',
          '  dest=(uint16_t)((cell/16U)*64U+(cell%16U)*2U);',
          '  tiles[dest]=source[0]; tiles[dest+1U]=source[1];',
          '  tiles[dest+32U]=source[2]; tiles[dest+33U]=source[3];',
          '  classes[dest]=cls; classes[dest+1U]=cls;',
          '  classes[dest+32U]=cls; classes[dest+33U]=cls;',
          ' }',
          '}',
          'void sms_banked_copy_bg_anim(uint8_t frame,uint8_t *patterns,uint8_t *colors) {',
          ' uint8_t i; uint16_t off=(uint16_t)frame*64U;',
          ' for(i=0;i<64U;++i) { patterns[i]=level01_bg_anim_patterns[off+i]; colors[i]=level01_bg_anim_colors[off+i]; }',
          '}',
        ])
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_text('\n'.join(lines)+'\n')
    print(json.dumps({'bank3_static_bytes':3520+880+880+440+32+24+12,
        'full_pattern_bytes':len(p), 'bank3_staged_g3_bytes':880,
        'generated_c_sha256':hashlib.sha256(output.read_bytes()).hexdigest()},indent=2))

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--out',type=Path,required=True)
    ap.add_argument("--sms-rom", type=Path)
    a=ap.parse_args();build(a.assets,a.out,a.sms_rom)
