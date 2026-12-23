"""Asset-free in-place HMMM/CPU edge overlap qualification at 50/60 Hz."""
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


def page(origin):
    return bytes(((world*13+y*7+(world>>3)*3)&255)
                 for y in range(256) for world in range(origin, origin+128))


def audit(folder):
    for hz in (50, 60):
        for mode in (1, 2, 3, 4):
            right = mode & 1
            old, target = (120, 136) if right else (136, 120)
            expected = page(target)[:24576]+page(old)[24576:]+page(128)
            prefix = folder/f'inplace-{hz}-{mode}'
            rows = [line.split() for line in Path(str(prefix)+'.log').read_text().splitlines()]
            commands = [row for row in rows if row[0]=='command']
            uploads = [row for row in rows if row[0]=='upload']
            expected_commands = []
            for y in range(512, 704, 32):
                sx, dx, arg = (32, 0, 0) if right else (222, 254, 4)
                expected_commands.append((sx,y,dx,y,224,32,0,arg,0xd0))
            sx, dx = (240,224) if right else (0,16)
            expected_commands.append((sx,768,dx,512,16,192,0,0,0xd0))
            assert commands == [['command','0',struct.pack('<6H3B', *cmd).hex()] for cmd in expected_commands]
            assert [int(row[1]) for row in uploads] == list(range(0,192,32))
            actual = Path(str(prefix)+'.vram').read_bytes()
            assert len(actual)==65536 and actual[24576:]==expected[24576:]
            wrong = sum(a!=b for a,b in zip(actual,expected))
            if mode<=2:
                assert all(int(row[2])>=int(row[1])+32 for row in uploads)
                assert actual==expected and sum(row[3]=='1' for row in uploads)>0
            else:
                assert wrong>0, 'Unsafe source overlap must have an observable effect'
            tag, end, start, code, ce = rows[-1]
            assert tag=='done' and code=='90' and ce=='0'
            print(hz, 'right' if right else 'left', 'safe' if mode<=2 else 'unsafe control',
                  'wrong bytes', wrong, 'uploads during CE',sum(row[3]=='1' for row in uploads),
                  'ms',round(1000*(float(end)-float(start)),3))


def run(folder):
    with tempfile.TemporaryDirectory() as work:
        work = Path(work)
        asm = work/'fixture.asm'
        shutil.copyfile(HERE/'vdp_inplace_scroll_fixture.asm', asm)
        subprocess.run(['z88dk-z80asm','-b','-m',str(asm)], cwd=ROOT, check=True)
        rom = work/'fixture.rom'
        shutil.copyfile(asm.with_suffix('.bin'), rom)
        symbols = dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)', asm.with_suffix('.map').read_text(), re.M))
        for hz in (50,60):
            for mode in (1,2,3,4):
                os.environ.update(HZ=str(hz), MODE=str(mode), OUT=str(folder/f'inplace-{hz}-{mode}'),
                                  ISSUE='0x'+symbols['vdpq_issue'], UPLOAD='0x'+symbols['edge_upload'],
                                  HOLD='0x'+symbols['hold'])
                target = work/f'{hz}-{mode}'
                target.mkdir()
                run_openmsx(target, rom, HERE/'vdp_inplace_scroll_fixture.tcl', 'Normal')
    audit(folder)


if __name__ == '__main__':
    folder = Path(sys.argv[1]).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    run(folder)
