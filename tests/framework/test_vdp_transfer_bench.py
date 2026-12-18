"""Read-back benchmark, independent of game assets and scheduler."""
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import tempfile

from openmsx_session import run_openmsx

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def run(folder):
    data = bytes((x*13+7)&255 for x in range(120))
    expected = (data+bytes([204])*8)*192+bytes([204])*(64*128)
    with tempfile.TemporaryDirectory() as work:
        work = Path(work)
        asm = work/'bench.asm'
        shutil.copyfile(HERE/'vdp_transfer_bench.asm', asm)
        subprocess.run(['z88dk-z80asm','-b','-m',str(asm)], cwd=ROOT, check=True)
        rom = work/'bench.rom'
        shutil.copyfile(asm.with_suffix('.bin'),rom)
        symbols = dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',asm.with_suffix('.map').read_text(),re.M))
        for hz in (50,60):
            for sprites in (0,1):
                for mode in (1,2,3,4):
                    name=f'{hz}-{sprites}-{mode}'
                    prefix=folder/name
                    os.environ.update(HZ=str(hz),SPRITES=str(sprites),MODE=str(mode),OUT=str(prefix),
                                      BEGIN='0x'+symbols['begin'],HOLD='0x'+symbols['hold'])
                    target=work/name
                    target.mkdir()
                    run_openmsx(target,rom,HERE/'vdp_transfer_bench.tcl','Normal')
                    start,end,ce=Path(str(prefix)+'.log').read_text().split()
                    actual=Path(str(prefix)+'.vram').read_bytes()
                    assert ce=='0' and len(actual)==len(expected)
                    wrong=sum(a!=b for a,b in zip(actual,expected))
                    print(hz,'sprites',sprites,('HMMM','OTIR','OUTI','HMMC')[mode-1],
                          round((float(end)-float(start))*1000,3),'ms',wrong,'bad bytes',flush=True)
                    assert wrong==0


if __name__=='__main__':
    folder=Path(sys.argv[1]).resolve()
    folder.mkdir(parents=True,exist_ok=True)
    run(folder)
