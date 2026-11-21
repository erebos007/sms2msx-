#!/usr/bin/env python3
"""Build test-only numeric C0 coordinates/graphics from verified external inputs."""
import argparse,hashlib,json
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--sms-rom',type=Path,required=True)
p.add_argument('--graphics-map',type=Path,required=True)
p.add_argument('--out',type=Path,required=True)
a=p.parse_args()
rom=a.sms_rom.read_bytes()
assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()=='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
record=rom[0x10000:0x101b8];coords=[]
for k in range(880):
 code=(record[k//2]>>(4 if k%2==0 else 0))&15
 if code==6:coords.append(((k%16)*2,(k//16)*2))
assert len(coords)==8 and (2,50) in coords
j=json.loads(a.graphics_map.read_text())
phases=[j['phase_graphics'][str(i)]['msx2_tiles'] for i in (5,4,3,2)]
phases += [v['msx2_tiles'] for v in j['phase1_variants']]
assert len(phases)==8
s='#include <stdint.h>\nconst uint8_t real_c0_positions[8][2]={\n'+''.join('  {%d,%d},\n'%t for t in coords)+'};\n'
s+='const uint8_t real_c0_phase_tiles[8][4]={\n'+''.join('  {%s},\n'%','.join(map(str,x)) for x in phases)+'};\n'
a.out.parent.mkdir(parents=True,exist_ok=True);a.out.write_text(s)
print(f'PASS 8 original C0 macrocells, 8 source-derived graphics templates: {a.out}')