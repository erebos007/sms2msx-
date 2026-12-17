"""Exercise the actual GNG SAT worker with a synthetic planar SMS pose.

Requires the activated DevEnv, Xvfb, and Pillow. No private game data.
"""
import hashlib
import os
import shutil
import subprocess
import tempfile
from pathlib import Path
from PIL import Image
from test_arthur_opacity import fixture, player_record

HERE = Path(__file__).resolve().parent
MSX2 = HERE.parent
ROOT = HERE.parents[3]


def assemble(work, source):
    path = work / source.name
    shutil.copyfile(source, path)
    subprocess.run(['z88dk-z80asm', '-b', str(path)], cwd=ROOT, check=True)
    return path.with_suffix('.bin').read_bytes()


def main():
    with tempfile.TemporaryDirectory(prefix='gng-arthur-opacity-') as name:
        work = Path(name)
        worker = assemble(work, MSX2 / 'sprites16.asm')
        inks = assemble(work, MSX2 / 'fire_inks.asm')
        bootstrap = assemble(work, HERE / 'arthur_opacity_fixture.asm')
        assert len(worker) <= 512 and len(inks) <= 256 and len(bootstrap) == 8192
        cart, rom = fixture(0, [0, 1, 1, 2, 2, 2, 0, 1], 0x1c, 0x80, 14)
        record = player_record(cart, rom, 0, False, False)
        image = bytearray(b'\xff' * (1024 * 1024))
        image[:8192] = bootstrap
        bank = 64 * 8192
        image[bank + 0x400:bank + 0x400 + len(worker)] = worker
        image[bank + 0x1f00:bank + 0x1f00 + len(inks)] = inks
        image[bank + 0x7c0:bank + 0x7c4] = bytes.fromhex("3a17c3c9")
        image[bank + 0x800:bank + 0x804] = bytes([108, 0, 0xa0, 1])
        image[108 * 8192:108 * 8192 + len(record)] = record
        path = work / 'opacity.rom'
        path.write_bytes(image)
        env = os.environ.copy()
        env.update(DEVLAB_RESULT=str(work / 'result.txt'), DEVLAB_PNG=str(work / 'screen.png'))
        env.setdefault('SDL_AUDIODRIVER', 'dummy')
        with (work / 'openmsx.log').open('wb') as log:
            subprocess.run(['xvfb-run', '-a', 'openmsx', '-machine', 'C-BIOS_MSX2',
                            '-cart', str(path), '-romtype', 'ASCII8', '-script',
                            str(HERE / 'arthur_opacity.tcl')], env=env, cwd=work,
                           stdout=log, stderr=subprocess.STDOUT, timeout=40, check=True)
        sat, sct, patterns, regs, backdrop = [bytes.fromhex(line) for line in
                                             (work / 'result.txt').read_text().splitlines()]
        assert sat[:9] == bytes.fromhex('4021000040210400d8')
        assert sct == bytes([2] * 16 + [12] * 16)
        assert patterns == bytes([0x38] * 16 + [0] * 16 + [0xc2] * 16 + [0] * 16)
        assert regs[0:3] == bytes([6, 0x62, 0x5f]) and backdrop == bytes([0x66] * 16)
        screen = Image.open(work / 'screen.png').convert('RGB')
        assert screen.size == (320, 240)
        red, black, green = (255, 0, 0), (0, 0, 0), (0, 255, 0)
        expected = [red, black, black, green, green, green, red, black]
        for y in range(89, 105):
            assert [screen.getpixel((x, y)) for x in range(64, 72)] == expected, y
        print('PASS: actual GNG SAT/SCT/pattern upload and 128 screen pixels')
        print('worker:', len(worker), 'ink dispatcher:', len(inks))
        print('synthetic ROM SHA256:', hashlib.sha256(image).hexdigest())


if __name__ == '__main__':
    main()
