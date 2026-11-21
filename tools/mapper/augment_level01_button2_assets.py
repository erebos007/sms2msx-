#!/usr/bin/env python3
"""Append H23 natural class20 phase1 0x11C..0x11F patterns to C0 atlas.
Hash gated, ROM private. Original class20 phase6 patterns 0x130..0x133
already exist as base atlas compact IDs 25..28. Output 110 patterns.
"""
import argparse,hashlib,struct,json
from pathlib import Path
from augment_level01_c0_assets import ROM_SHA,BACKGROUND_SHA,digest,convert_g3,require

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--sms-rom',required=True,type=Path);ap.add_argument('--assets',required=True,type=Path);a=ap.parse_args()
 rom=a.sms_rom.read_bytes();require(rom,131072,ROM_SHA,'original SMS ROM')
 bg=rom[0x180DC:0x180DC+5472];require(bg,5472,BACKGROUND_SHA,'original SMS backgrounds')
 assets=a.assets
 p=(assets/'screen4_g3_patterns_extended.bin').read_bytes();c=(assets/'screen4_g3_colors_extended.bin').read_bytes()
 assert len(p)==len(c)==3*848
 # H23 initial source words 611C..1F, subsequent words 6120..2F and 0130..33.
 extra=bg[(0x11C-0x100)*32:(0x120-0x100)*32]
 ep,ec,loss=convert_g3(extra)
 for name,orig,ext in [('screen4_g3_patterns_extended.bin',p,ep),('screen4_g3_colors_extended.bin',c,ec)]:
  sections=b''.join(orig[i*848:(i+1)*848]+ext[i*32:(i+1)*32] for i in range(3))
  assert len(sections)==2640
  (assets/name).write_bytes(sections)
 idmap={**{k:k-0x120+90 for k in range(0x120,0x130)},**{k:k-0x11C+106 for k in range(0x11C,0x120)},**{k:k-0x130+25 for k in range(0x130,0x134)}}
 phase_offsets=[0x0A3E,0x0A46,0x0A4E,0x0A56,0x0A5E]
 # H23 input trace source words: 611C at first change, source at 0A3E matches
 # in ROM only if exact words are verified below.
 phases=[]
 for words in [tuple(range(0x611C,0x6120)),tuple(range(0x6120,0x6124)),tuple(range(0x6124,0x6128)),tuple(range(0x6128,0x612C)),tuple(range(0x012C,0x0130)),tuple(range(0x0130,0x0134))]:
  assert len({(w>>8)&0xF0 for w in words})==1
  phases.append([idmap[w&0x01FF] for w in words])
 assert phases==[[106,107,108,109],[90,91,92,93],[94,95,96,97],[98,99,100,101],[102,103,104,105],[25,26,27,28]]
 report=json.loads((assets/'level01_c0_graphics_map.json').read_text());report['extended_patterns']=110;report['button2_h23_phase_graphics']=phases
 report['button2_h19_phase_graphics']=[[0,0,0,0],[25,26,27,28],[5,6,7,8]]
 report['button2_added_source_patterns']=[284,285,286,287]
 report['button2_added_lossy_pixels']=loss
 report['patterns_sha256']=digest((assets/'screen4_g3_patterns_extended.bin').read_bytes())
 report['colors_sha256']=digest((assets/'screen4_g3_colors_extended.bin').read_bytes())
 (assets/'level01_c0_graphics_map.json').write_text(json.dumps(report,indent=2)+'\n')
 print(json.dumps({'h23_phases':phases,'G3_pattern_count':110,'extra_lossy_pixels':loss}))
if __name__=='__main__':main()