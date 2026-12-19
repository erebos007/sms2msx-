"""Prototype asynchronous exposed-edge transfer for all general zones."""
from pathlib import Path
import hashlib
import sys

from build_sprite_stage import assemble, MSX2, HERE


def build(base, output, multi=False, fast=False, deferred=False, queue=False):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == '0695e9c54ff18aa4cfb20ebeb2f92731dd99c969b7b1c67d50029bfc0ecf34cf'
    code, symbols = assemble(MSX2/'wide.asm',[f'-I{MSX2.parents[2]}', '-DGNG_WIDE_ASYNC=1', *(['-DGNG_WIDE_MULTI=1'] if multi else []), *(['-DGNG_WIDE_TILE_FAST=1'] if fast else []), *(['-DGNG_WIDE_DEFER=1'] if deferred else []), *(['-DGNG_WIDE_DIRTY_QUEUE=1'] if queue else [])])
    # The resident dispatch selects physical65 for sprites. The legacy
    # sprite workers at 8381..85FF in physical64 are now unreachable.
    at=64*8192
    if queue:
        assert deferred and symbols['wide_main_end']<=0x8600 and 0x800<len(code)<=0x1000
        main_end=symbols['wide_main_end']-0x8000
        cart[at:at+main_end]=code[:main_end]
        cart[at+0x800:at+len(code)]=code[0x800:]
    else:
        assert len(code)<=0x600
        cart[at:at+len(code)]=code
    if deferred:
        assert multi
        leave,_=assemble(HERE/'wide_deferred_leave.asm')
        at=33*16384+0x2c80
        assert cart[at:at+len(leave)]==b'\xff'*len(leave)
        cart[at:at+len(leave)]=leave
        blob=0xa0-0xe800
        at=blob+0xebda
        assert cart[at:at+14]==bytes.fromhex('3a4be7b7c8af324be73e04d3993e')
        cart[at:at+14]=bytes.fromhex('3a4be7b7c8e52180accde5e7e1c9')
        ypos,ys=assemble(HERE/'wide_deferred_sprite_y.asm')
        at=65*8192+0x520
        cart[at:at+len(ypos)]=ypos
        sig=bytes.fromhex('3a3bc0e607')
        window=65*8192
        sites=[]
        for cursor in range(window,window+0x400):
            if cart[cursor:cursor+5]==sig:
                sites.append(cursor)
        assert len(sites)==2
        for at in sites:cart[at:at+5]=bytes.fromhex('3a7ffb0000')
        active=bytes.fromhex('3e01328ee7')
        at=cart.index(active,window,window+0x400)
        cart[at:at+5]=b'\xcd'+ys['sprite_prepare'].to_bytes(2,'little')+b'\0\0'
    output.write_bytes(cart)
    print(len(code),hashlib.sha256(cart).hexdigest(), {k:hex(symbols[k]) for k in ('set14','exposed_tile','exposed_fence','overlap')})


if __name__=='__main__':
    build(Path(sys.argv[1]),Path(sys.argv[2]), '--multi' in sys.argv, '--fast' in sys.argv, '--deferred' in sys.argv, '--queue' in sys.argv)
