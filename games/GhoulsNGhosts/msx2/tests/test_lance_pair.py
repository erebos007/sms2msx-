"""Exercise the actual pair helper, including incompatible live inputs."""
from pathlib import Path
import os
import tempfile
from test_spell_renderer import assemble, emulate, HERE, MSX2


def main():
    with tempfile.TemporaryDirectory(prefix='gng-lance-') as name:
        work = Path(name)
        bootstrap = assemble(work, HERE / 'lance_pair_fixture.asm')
        image = bytearray(b'\xff' * (1024*1024))
        image[:8192] = bootstrap
        bank = 64*8192
        for name, addr, limit in [('sprites16', 0x400, 0x200),
                                  ('fire_inks', 0x1f00, 0xc2),
                                  ('lance_pair', 0x381, 0x7f),
                                  ('lance_compat', 0x1fc2, 0x3e)]:
            defines = ()
            if name in ('lance_pair','lance_compat'):
                if os.environ.get('GNG_LANCE_FAST')=='1' or os.environ.get('GNG_LANCE_DIRECT')=='1':
                    defines = ('-DGNG_LANCE_FAST=1',)
                if os.environ.get('GNG_LANCE_DIRECT')=='1':
                    defines += ('-DGNG_LANCE_DIRECT=1',)
            code = assemble(work, MSX2 / (name + '.asm'), defines)
            assert len(code) <= limit
            image[bank+addr:bank+addr+len(code)] = code
        image[bank+0x800] = 0  # no composite player
        image[bank+0x7c0:bank+0x7c4] = bytes.fromhex('3a17c3c9')
        lm = bytes([0x3c]*16)
        rm = bytes([0xc3]*8 + [0]*8)
        li = bytes([2]*16)
        ri = bytes([2]*8 + [3]*8)  # differing inks on empty rows are safe
        cases = [('compatible', 0, 96, 88, 64, ri, True),
                 ('incompatible', 0, 96, 88, 64, bytes([3])*16, False),
                 ('transparent right', 0, 96, 88, 64, bytes(16), False),
                 ('nonadjacent', 0, 96, 80, 64, ri, False),
                 ('different y', 0, 96, 88, 65, ri, False),
                 ('wrapped x', 0, 0, 248, 64, ri, False),
                 ('other weapon', 1, 96, 88, 64, ri, False)]
        for i, (label, weapon, rx, lx, ly, right, merged) in enumerate(cases):
            config = bytes([weapon, 64, rx, 32, ly, lx, 30, 208]) + li + right + lm + rm
            image[0x1f80:0x1f80+len(config)] = config
            rom = work / f'pair{i}.rom'
            rom.write_bytes(image)
            sat, sct, patterns = map(bytes.fromhex, emulate(work, rom, HERE/'lance_pair.tcl'))
            if merged:
                assert sat[:5] == bytes([64,lx,0,0,216]), (label,sat[:9])
                assert patterns[:32] == lm + rm, label
                assert sct[:16] == li, label
            else:
                assert sat[:9] == bytes([64,rx,0,0,ly,lx,4,0,216]), (label,sat[:9])
                assert patterns[:64] == rm + bytes(16) + lm + bytes(16), label
                assert sct[:32] == right + li, label
            print('PASS:', label)


if __name__ == '__main__':
    main()
