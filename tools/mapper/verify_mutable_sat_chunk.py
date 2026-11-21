#!/usr/bin/env python3
"""Independent openMSX VRAM audit of full mutable PNT + SAT/G3 integration.

Separate from the Z80 probe: verifies the resulting physical VRAM images
against the immutable, pinned project assets plus expected synthetic edits.
The synthetic mutations are NOT recovered SMS terrain physics.
"""
import argparse
import hashlib
from pathlib import Path

p=argparse.ArgumentParser()
p.add_argument('--assets',type=Path,required=True)
p.add_argument('--capture-dir',type=Path,required=True)
p.add_argument('--policy',choices=['otir','outi8','g3default'],required=True)
p.add_argument('--race', choices=['0','1'], default='0')
p.add_argument('--recovery16', choices=['0','1'], default='0')
p.add_argument('--recovery32', choices=['0','1'], default='0')
p.add_argument('--sparse', choices=['0','1'], default='0')
p.add_argument('--distributed', choices=['0','1'], default='0')
p.add_argument('--require-zero-vblank-misses', action='store_true',
               help='strict timing gate; normal regression reports missed checks separately')
a=p.parse_args()
files={name:(a.capture_dir/f'{name}.bin').read_bytes() for name in
       ('result','pnt','patterns','gfx_colors','sat','sprite_colors')}
result=files['result']
assert len(result)==48,('result length',len(result))
assert result[:2]==bytes.fromhex('a55a') and result[31]==0x7e,('signature',result.hex())
assert result[2:6]==bytes(4),('Z80 VRAM audit',result.hex())
assert int.from_bytes(result[6:8],'little')==688,('scroll',result.hex())
frames=int.from_bytes(result[8:10],'little')
expected_frames = (1012 if a.race=='1' else 820) if a.recovery16=='0' else (852 if a.race=='1' else 755)
if a.recovery32=='1':
    assert a.sparse=='1', 'recovery32 currently exercised only in sparse probe'
    expected_frames=700
if a.sparse=='0':
    assert frames==expected_frames,('frame count',frames,expected_frames,result.hex())
else:
    assert 688 <= frames < expected_frames,('sparse frame count',frames,expected_frames,result.hex())
expected_recovery = (3 if a.race=='1' else (3 if a.distributed=='1' else 1)) if a.sparse=='1' else (80 if a.race=='1' else 32)
if a.sparse=='1' and a.recovery32=='1' and a.race=='1':
    expected_recovery=3
assert result[10]==86 and result[12]==(2 if a.race=='1' else 3) and result[11]==expected_recovery,('row/recovery/dirty counts',result.hex())
expected_edits = (22 if a.recovery32=='1' else 23) if a.race=='1' else 21
assert result[13]==expected_edits,('edit count',result.hex())
passed=int.from_bytes(result[14:16],'little')
missed=int.from_bytes(result[16:18],'little')
assert passed+missed==frames,(passed,missed)
if a.sparse=='1':
    assert result[18:20]==bytes((0,1)) and result[20]>0 and result[21:24]==bytes((16,86,31)),('scheduler/SAT state',result.hex())
else:
    assert result[18:24]==bytes((0,1,9,16,86,31)),('scheduler/SAT state',result.hex())
expected_race=(bytes((1,0)) if a.recovery32=='1' else bytes((1,1))) if a.race=='1' else bytes((0,0))
assert result[29:31]==expected_race,('race flags',result.hex())
if a.require_zero_vblank_misses:
    assert missed==0,('strict VBlank timing gate',passed,missed)
assert result[32:48]==(a.assets/'screen4_g3_patterns.bin').read_bytes()[:16]
world=bytearray((a.assets/'screen4_g3_pnt_world.bin').read_bytes())
assert len(world)==3520
world[10*32+4]=0x52
world[77*32+9]=0x53
world[30*32+5]=0x54
if a.race=='1':
    # First ROW race at scroll row=1 => resident row 5.
    world[5*32+4]=0x5a
    # Overflow/recovery race at then-current row: check decoded runtime
    # scroll position from final state separately when necessary.
    # Injection during recovery follows the last scroll row before overflow.
    world[45*32+7]=0x5b
if a.distributed=='1':
    for x in range(17):world[(45+x%3)*32+x//3]=0x60+x
else:
    for x in range(17):world[45*32+x]=0x60+x
ring=bytearray(1024)
for world_row in range(86,118):
    slot=world_row&31
    ring[slot*32:slot*32+32]=(world[world_row*32:world_row*32+32]
       if world_row<110 else bytes(32))
assert files['pnt']==ring,('PNT',[(i,x,y) for i,(x,y) in
    enumerate(zip(files['pnt'],ring)) if x!=y][:8])
for kind,source in [('patterns','screen4_g3_patterns.bin'),
                    ('gfx_colors','screen4_g3_colors.bin')]:
    source_bytes=(a.assets/source).read_bytes()[:720]
    actual=files[kind]
    assert len(actual)==8192,(kind,'length',len(actual))
    for sector in range(4):
        assert actual[sector*2048:sector*2048+720]==source_bytes,(kind,'sector',sector)
assert len(files['sat'])==128 and files['sat'][:16]==bytes.fromhex(
    'ef3800000f7600002fb40000d8000000'),('SAT',files['sat'][:16].hex())
assert files['sprite_colors']==bytes([14]*16+[15]*16+[6]*16)
print('PASS (VRAM integrity)',a.capture_dir,'policy',a.policy,
      'VBlank',passed,'/',frames,'missed',missed,
      'timing_check',('PASS' if missed==0 else 'LIMIT_EXCEEDED'),'PNT=0/1024 errors',
      'G3=0/5760 errors','SAT and colors exact')
for name,data in files.items():
    print('SHA256',name,hashlib.sha256(data).hexdigest())
