"""Validate hidden sprite staging on the V9938 during a real HMMM."""
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops
from openmsx_session import run_openmsx

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[1]


def audit(prefix):
    rows=[line.split() for line in Path(str(prefix)+'.log').read_text().splitlines()]
    assert [row[0] for row in rows]==['before','pattern','colours','staged','publish','committed']
    assert all(row[2:]==['1','63','8','0'] for row in rows[1:4])
    assert rows[-2][2:]==['0','63','8','0'] and rows[-1][2:]==['0','199','29','1']
    before,staged,after=[Image.open(str(prefix)+f'-{name}.png').convert('RGB') for name in ('before','staged','after')]
    assert ImageChops.difference(before,staged).getbbox() is None
    changed=ImageChops.difference(before,after).getbbox()
    assert changed is not None
    print(prefix.name,'staging ms',round(1000*(float(rows[3][1])-float(rows[0][1])),3),
          'active frame unchanged during CE; new sprite frame',changed)


def main(folder):
    with tempfile.TemporaryDirectory() as work:
        work=Path(work)
        asm=work/'fixture.asm'
        shutil.copyfile(HERE/'vdp_sprite_stage.asm',asm)
        subprocess.run(['z88dk-z80asm','-b','-m',str(asm)],cwd=ROOT,check=True)
        rom=work/'fixture.rom'
        shutil.copyfile(asm.with_suffix('.bin'),rom)
        symbols=dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',asm.with_suffix('.map').read_text(),re.M))
        for hz in (50,60):
            prefix=folder/f'sprite-stage-{hz}'
            os.environ.update(HZ=str(hz),OUT=str(prefix),**{name.upper():'0x'+symbols[name]
                               for name in ('pattern_done','colours_done','stage_done','publish','hold')})
            target=work/str(hz)
            target.mkdir()
            run_openmsx(target,rom,HERE/'vdp_sprite_stage.tcl','Normal')
            audit(prefix)


if __name__=='__main__':
    folder=Path(sys.argv[1]).resolve();folder.mkdir(parents=True,exist_ok=True)
    main(folder)
