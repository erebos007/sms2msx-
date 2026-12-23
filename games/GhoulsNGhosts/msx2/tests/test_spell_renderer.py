#!/usr/bin/env python3
"""Synthetic GNG 75..80 renderer regression: real z80asm + openMSX, no game ROM.

Run from an activated DevEnv-v1.1 shell. Tests the mapped bank32 dispatcher,
V9938 SCT and sprite patterns, dynamic CRAM palette, and legacy fire effect.
This does not validate GNG pose geometry, source-ROM correspondence or gameplay.
"""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[4]
HERE = Path(__file__).resolve().parent
MSX2 = HERE.parent


def assemble(work, source, defines=()):
    path = work / (source.stem + '.asm')
    shutil.copyfile(source, path)
    subprocess.run(['z88dk-z80asm', '-b', *defines, str(path)], cwd=ROOT, check=True)
    return path.with_suffix('.bin').read_bytes()


def emulate(work, rom, tcl):
    result = work / (rom.stem + '.txt')
    env = os.environ.copy()
    env['DEVLAB_RESULT'] = str(result)
    env.setdefault('SDL_AUDIODRIVER', 'dummy')
    with (work / (rom.stem + '.openmsx.log')).open('wb') as log:
        subprocess.run(
            ['xvfb-run', '-a', 'openmsx', '-machine', 'C-BIOS_MSX2',
             '-cart', str(rom), '-romtype', 'ASCII8', '-script', str(tcl)],
            env=env, cwd=work, stdout=log, stderr=subprocess.STDOUT,
            timeout=40, check=True,
        )
    lines = result.read_text().splitlines()
    assert 'TIMEOUT' not in lines, 'openMSX fixture timeout'
    return lines


def main():
    with tempfile.TemporaryDirectory(prefix='sms2msx-gng05-') as name:
        work = Path(name)
        ink_writer = assemble(work, MSX2 / 'fire_inks.asm')
        sprite = assemble(work, MSX2 / 'sprites16.asm')
        fixture = assemble(work, HERE / 'spell_inks_fixture.asm')
        gate = assemble(work, HERE / 'spell_sprite_fixture.asm')
        assert len(ink_writer) <= 0x100, len(ink_writer)
        assert len(sprite) <= 0x200, len(sprite)
        assert len(fixture) == len(gate) == 0x2000
        # Synthetic CRAM mapping: entry $03 -> ink13, entry $3f -> ink1.
        lookup = bytes(13 if i == 3 else 1 if i == 63 else i % 16
                       for i in range(64))
        first = bytearray(b'\xff' * 32768)
        first[:8192] = fixture
        first[2*8192+0x0780:2*8192+0x0780+64] = lookup
        first[2*8192+0x1f00:2*8192+0x1f00+len(ink_writer)] = ink_writer
        a = work / 'ink_fixture.rom'
        a.write_bytes(first)
        observed, = emulate(work, a, HERE / 'spell_inks.tcl')
        fire = bytes([5, 5, 5, 7] * 4)
        dynamic = bytes([13, 1] * 8)
        expected = (fire + dynamic + dynamic + bytes([2, 3] * 8)
                    + dynamic + dynamic + bytes([1] * 16))
        assert bytes.fromhex(observed) == expected, (observed, expected.hex())
        # Execute sprites16's *actual entry point* six times plus cached reload.
        second = bytearray(b'\xff' * (1024*1024))
        second[:8192] = gate
        bank = 64 * 8192
        second[bank+0x0400:bank+0x0400+len(sprite)] = sprite
        second[bank+0x0780:bank+0x0780+64] = lookup
        second[bank+0x07c0:bank+0x07c4] = bytes.fromhex("3a17c3c9")
        second[bank+0x1f00:bank+0x1f00+len(ink_writer)] = ink_writer
        for pose in range(75, 81):
            p = bank + 0x0800 + 4*pose
            second[p:p+4] = bytes([108, 0, 0xa0, 1])
        record = (bytes([4, 1, 0, 0]) + bytes([255]*16 + [0]*16)
                  + bytes([1, 2]*8))
        second[108*8192:108*8192+len(record)] = record
        b = work / 'sprite_fixture.rom'
        b.write_bytes(second)
        state, colour, mask = emulate(work, b, HERE / 'spell_sprite.tcl')
        assert state == '01'*6, f'hardware mode did not route all spells: {state}'
        assert colour == bytes([1]*16).hex(), colour
        assert bytes.fromhex(mask) == bytes([255]*16+[0]*16)
        print('PASS: 75..80 SAT hardware dispatch and sprite-pattern upload')
        print('PASS: live CRAM remap, 75 fire pulsation, 78 fixed colours')
        print('sprite16: %d/512 bytes; ink dispatcher: %d/256 bytes'
              % (len(sprite), len(ink_writer)))
        print('synthetic SHA256:', hashlib.sha256(first).hexdigest(),
              hashlib.sha256(second).hexdigest())


if __name__ == '__main__':
    main()
