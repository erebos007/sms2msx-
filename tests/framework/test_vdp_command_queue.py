"""Standalone queue qualification: autonomous commands, FIFO and CPU overlap.
Run from repository root with DevEnv. --captures DIR audits existing results.
No game ROM or assets are needed.
"""
from pathlib import Path
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from openmsx_session import run_openmsx

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
COMMANDS = [(0,512,0,768,256,96,0,0,0xd0),
            (0,768,0,864,256,96,0,0,0xd0),
            (0,0,0,960,256,16,0xaa,0,0xc0),
            (0,0,3,704,248,16,3,0,0x80),
            (0,704,0,976,256,16,0,0,0x98)]


def expected_vram():
    src = bytearray((x*13+y*7+(y>>3))&255 for y in range(256) for x in range(128))
    dst = bytearray([204])*32768
    dst[:96*128] = src[:96*128]
    dst[96*128:192*128] = dst[:96*128]
    dst[192*128:208*128] = bytes([0xaa])*(16*128)
    for y in range(192,208):
        for x in range(3,251):
            i = y*128+x//2
            src[i] = (src[i]&0xf0)|3 if x%2 else (src[i]&15)|0x30
    for y in range(16):
        for x in range(256):
            i = (192+y)*128+x//2
            j = (208+y)*128+x//2
            c = (src[i]>>(0 if x%2 else 4))&15
            if c:
                dst[j] = (dst[j]&0xf0)|c if x%2 else (dst[j]&15)|(c<<4)
    return bytes(src+dst)


def audit(folder):
    want = expected_vram()
    commands = [struct.pack('<6H3B', *c).hex() for c in COMMANDS]
    for hz in (50,60):
        elapsed = {}
        for mode in (1,2):
            prefix = folder/f'mixed-{hz}-{mode}'
            rows = [r.split() for r in Path(str(prefix)+'.log').read_text().splitlines()]
            assert len(rows)==6
            assert rows[:5]==[['issue',str(i+1),'0','0',cmd] for i,cmd in enumerate(commands)]
            label,end,start,state,count,ce,r15 = rows[-1]
            assert label=='done' and count==ce==r15=='0'
            state = bytes.fromhex(state)
            assert len(state)==6 and state[:2]==bytes((0x5a,160))
            assert state[3:]==bytes.fromhex('000028')
            busy_chunks = state[2]
            assert (busy_chunks>0 if mode==1 else busy_chunks==0)
            assert Path(str(prefix)+'.vram').read_bytes()==want
            elapsed[mode] = (float(end)-float(start))*1000
            assert elapsed[mode]>0
            print(hz, 'async' if mode==1 else 'blocking',
                  f'{elapsed[mode]:.3f} ms;',busy_chunks,'CPU chunks while CE=1;',
                  '65536 VRAM bytes exact')
        assert elapsed[1] < elapsed[2]
        print(hz, f'reduction {100*(1-elapsed[1]/elapsed[2]):.2f}%')
    print('PASS: 20 ordered commands, 262144 VRAM bytes, 50/60 Hz; synthetic workload, not game FPS.')


def main():
    if len(sys.argv)==3 and sys.argv[1]=='--captures':
        audit(Path(sys.argv[2]))
        return
    with tempfile.TemporaryDirectory(prefix='sms2msx-queue-') as name:
        w = Path(name)
        asm = w/'vdp_queue_fixture.asm'
        shutil.copyfile(HERE/asm.name, asm)
        subprocess.run(['z88dk-z80asm','-b','-m',str(asm)],cwd=ROOT,check=True)
        syms = dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',asm.with_suffix('.map').read_text(),re.M))
        keys = dict(BEGIN='measure_start',ISSUE='vdpq_issue',HOLD='hold')
        old_env = dict(os.environ)
        try:
            os.environ.update({k:'0x'+syms[v] for k,v in keys.items()})
            for hz in (50,60):
                for mode in (1,2):
                    run = w/f'run-{hz}-{mode}'
                    run.mkdir()
                    os.environ.update(HZ=str(hz),MODE=str(mode),OUT=str(w/f'mixed-{hz}-{mode}'))
                    run_openmsx(run,asm.with_suffix('.bin'),HERE/'vdp_queue_fixture.tcl')
            audit(w)
        finally:
            os.environ.clear()
            os.environ.update(old_env)


if __name__=='__main__':
    main()
