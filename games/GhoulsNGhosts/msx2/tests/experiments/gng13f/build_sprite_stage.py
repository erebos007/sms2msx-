"""Build opt-in sprite renderer experiments from the verified GNG14B ROM."""
import hashlib
from pathlib import Path
import re
import subprocess
import sys

HERE = Path(__file__).resolve().parent
MSX2 = HERE.parents[2]


def assemble(source, options=()):
    local = Path(source.name)
    if local.resolve() != source:
        local.write_bytes(source.read_bytes())
    subprocess.run(['z88dk-z80asm', '-b', '-m', *options, local.name], check=True)
    symbols = {key: int(value, 16) for key, value in re.findall(
        r'^(\w+)\s*= \$([0-9A-Fa-f]+)', local.with_suffix('.map').read_text(), re.M)}
    return local.with_suffix('.bin').read_bytes(), symbols


def build(base, output, split=False, shared=False, bursts=False):
    assert not (split and (shared or bursts))
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == 'b82b0ce207eb5121bdaa6050b1ada68f21259022d117810e002d43aaaa96a4ec'

    def patch(offset, old, new):
        assert len(new) == len(old) and cart[offset:offset+len(old)] == old, hex(offset)
        cart[offset:offset+len(old)] = new

    def free(offset, code):
        patch(offset, b'\xff'*len(code), code)

    def ptr(address):
        return address.to_bytes(2, 'little')

    renderer, symbols = assemble(MSX2/'sprites16.asm', ['-DGNG_CELL_SPLIT=1' if split else '-DGNG_LANCE_SHARED=1' if shared else '-DGNG_SPRITE_BURSTS=1' if bursts else '-DGNG_SPRITE_STAGE=1',
                                                        *(['-DGNG_SPRITE_BURSTS=1'] if shared and bursts else [])])
    definitions = [(name, symbols[label]) for name, label in (
        ('SPRITE_CELL', 'cell'), ('SPRITE_PATTERNS', 'patterns'),
        ('SPRITE_PAGE', 'page'), ('SPRITE_COLOUR_TAIL', 'colour_tail'))]
    lance, _ = assemble(MSX2/'lance_pair.asm', ['-DGNG_LANCE_FAST=1', '-DGNG_LANCE_DIRECT=1',
                                              *(['-DGNG_LANCE_SHARED=1'] if shared else []),
                                              *[f'-D{name}={value}' for name, value in definitions]])
    lance_offset = 0x400 if shared else 0x381
    assert len(renderer) <= lance_offset and len(lance) <= (0x200 if shared else 0x7f)
    alternate = bytearray(cart[64*8192:65*8192])
    alternate[:len(renderer)] = renderer
    alternate[lance_offset:lance_offset+len(lance)] = lance
    free(65*8192, alternate)

    # Keep page1 rows 128..255 free for the alternate patterns, SCT and SAT.
    resident = 31*16384+8192-0xfc00
    if not split and not shared and not bursts:
        patch(resident+0xff6a+10, ptr(160), ptr(128))
        directory = 17*16384+8192
        for column in range(240):
            offset = directory+column*32+25
            assert cart[offset] <= 5
            cart[offset] = min(cart[offset], 4)
        rebase, _ = assemble(HERE/'sprite_stage_rebase.asm')
        free(33*16384+0x39e0, rebase)
        patch(0x7c0c2, bytes.fromhex('3a36e7b7c84f'), bytes.fromhex('21e0b9c3e5e7'))
    reset, rs = assemble(HERE/'sprite_stage_reset.asm')
    assert len(reset) <= 20
    free(0x78c, reset)
    patch(resident+0xfc10, bytes.fromhex('3290e7'), b'\xcd'+ptr(rs['reset_enter']))
    patch(resident+0xfcc7, bytes.fromhex('3269e7'), b'\xcd'+ptr(rs['reset_leave']))
    dispatch, _ = assemble(HERE/'sprite_stage_dispatch.asm')
    blob = 0xa0-0xe800
    patch(blob+0xec25, bytes.fromhex('cd0084'), b'\xcd'+ptr(0xec37))
    patch(blob+0xec37, bytes(len(dispatch)), dispatch)
    output.write_bytes(cart)
    print(len(renderer), len(lance), hashlib.sha256(cart).hexdigest())
    print({key: hex(symbols[key]) for key in ('cell', 'colour_tail', 'full', 'mode')})


if __name__ == '__main__':
    build(Path(sys.argv[1]), Path(sys.argv[2]), '--cell-split' in sys.argv, '--lance-shared' in sys.argv, '--bursts' in sys.argv)
