"""Experimental generation-keyed single-cell cache on GNG14F."""
from pathlib import Path
import hashlib
import sys

from build_sprite_stage import assemble, MSX2, HERE


def build(base, output, ranges=False):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == '6ed50f09457c599584e877620db4be00cb10d7265a7d58afb9c1483d0712fa15'
    renderer, symbols = assemble(MSX2/'sprites16.asm', ['-DGNG_SOURCE_CACHE=1', *(['-DGNG_RANGE_CACHE=1'] if ranges else [])])
    definitions = [(name, symbols[label]) for name,label in (
        ('SPRITE_CELL','cell'), ('SPRITE_PATTERNS','patterns'),
        ('SPRITE_PAGE','page'), ('SPRITE_COLOUR_TAIL','colour_tail'))]
    lance, ls = assemble(MSX2/'lance_pair.asm', ['-DGNG_SOURCE_CACHE=1','-DGNG_LANCE_FAST=1','-DGNG_LANCE_DIRECT=1',
                                              *[f'-D{name}={value}' for name,value in definitions]])
    assert len(renderer)<=0x400 and len(lance)<=0x200
    def patch(offset, old, new):
        assert len(new)==len(old) and cart[offset:offset+len(old)]==old, hex(offset)
        cart[offset:offset+len(old)]=new
    def ptr(addr): return addr.to_bytes(2,'little')
    alternate=bytearray(cart[64*8192:65*8192]);alternate[:len(renderer)]=renderer
    alternate[0x400:0x400+len(lance)]=lance
    patch(65*8192,b'\xff'*8192,alternate)
    dispatch, ds=assemble(HERE/'source_cache_dispatch.asm')
    invalidate, ins=assemble(HERE/('source_range_hooks.asm' if ranges else 'source_cache_invalidate.asm'))
    assert len(dispatch)<=17 and len(invalidate)<=20
    blob=0xa0-0xe800
    patch(blob+0xec25,bytes.fromhex('cd0084'),b'\xcd'+ptr(0xec37))
    patch(blob+0xec37,bytes(len(dispatch)),dispatch)
    patch(0x78c,b'\xff'*len(invalidate),invalidate)
    patch(blob+0xea01,bytes.fromhex('7d0707'),b'\xcd'+ptr(ins['asset_dirty']))
    if ranges:
        worker, _ = assemble(HERE/'source_range_worker.asm')
        assert len(worker)<=0x140
        patch(33*16384+0x3ec0,b'\xff'*len(worker),worker)
        patch(blob+0xed11,bytes.fromhex('c340f7'),b'\xc3'+ptr(ins['dynamic_range']))
    else:
        patch(blob+0xed0e,bytes.fromhex('322fc0'),b'\xcd'+ptr(ins['dynamic_dirty']))
    resident=31*16384+8192-0xfc00
    patch(resident+0xfc10,bytes.fromhex('3290e7'),b'\xcd'+ptr(ds['reset_enter']))
    output.write_bytes(cart)
    print(len(renderer),len(lance),hashlib.sha256(cart).hexdigest(), {k:hex(symbols[k]) for k in ('cell','cache_miss')}, hex(ls['upload_pair']))


if __name__=='__main__':
    build(Path(sys.argv[1]),Path(sys.argv[2]), '--ranges' in sys.argv)
