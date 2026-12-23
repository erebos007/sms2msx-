"""Independent V9938 SCREEN5 border geometry fixture, no game assets.
Debug VRAM/register writes isolate geometry, not runtime cost or CE safety.
Run with DevEnv and Pillow; optional --captures DIR audits existing screenshots.
"""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile
from PIL import Image
from openmsx_session import run_openmsx

HERE = Path(__file__).resolve().parent
BLACK, GREEN, RED = bytes(3), bytes((0, 255, 0)), bytes((255, 0, 0))


def expected(phase, mode):
    correction = (phase + 8) % 16 - 8
    x0 = 32 - correction
    aperture = (40, 280)
    rows = []
    for y in range(240):
        row = []
        for x in range(320):
            sx, sy = x - x0, y - 24
            active = 0 <= sx < 256 and 0 <= sy < 192
            inside = aperture[0] <= x < aperture[1]
            sprite = 80 <= sy < 96 and any(a <= sx < a+16 for a in (0, 120, 240))
            if not active or (mode == 1 and not inside):
                colour = BLACK
            elif sprite:
                colour = RED
            elif mode == 2 and not inside:
                colour = BLACK
            else:
                colour = GREEN
            row.append(colour)
        rows.append(b''.join(row))
    return b''.join(rows)


def audit(folder):
    rows = [list(map(int, line.split())) for line in (folder/'fixture.log').read_text().splitlines()]
    assert len(rows) == 96
    assert {(hz,phase,mode) for hz,phase,mode,*_ in rows} == {
        (hz,phase,mode) for hz in (50,60) for phase in range(16) for mode in range(3)}
    for hz,phase,mode,r18,r9,s2 in rows:
        assert r18 == phase and r9 == (2 if hz == 50 else 0) and not s2 & 1
        image = Image.open(folder/f'mask-{hz}-{phase}-{mode}.png').convert('RGB')
        assert image.size == (320,240)
        want = expected(phase,mode)
        got = image.tobytes()
        assert got == want, (hz,phase,mode, sum(a!=b for a,b in zip(want,got)))
    print('PASS: 96 screenshots, 7,372,800 RGB pixels, all 16 R18 phases, 50/60 Hz')
    print('Sprite mask: fixed 240x192 opening including sprites; bitmap mask: 256 red sprite pixels outside opening per image.')
    print('Geometry only; debug writes do not establish runtime or physical timing.')


def main():
    if len(sys.argv) == 3 and sys.argv[1] == '--captures':
        audit(Path(sys.argv[2]))
        return
    with tempfile.TemporaryDirectory(prefix='sms2msx-border-') as name:
        w = Path(name)
        asm = w/'border_geometry.asm'
        shutil.copyfile(HERE/asm.name, asm)
        subprocess.run(['z88dk-z80asm','-b',str(asm)], check=True)
        os.environ['OUT'] = str(w)
        run_openmsx(w, asm.with_suffix('.bin'), HERE/'border_geometry.tcl')
        audit(w)


if __name__ == '__main__':
    main()
