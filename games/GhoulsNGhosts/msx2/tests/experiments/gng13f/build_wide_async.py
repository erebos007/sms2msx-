"""Prototype asynchronous exposed-edge transfer for all general zones."""
from pathlib import Path
import hashlib
import sys

from build_sprite_stage import assemble, MSX2, HERE


def build(base, output, multi=False, fast=False, deferred=False, queue=False,
          quota=0, plan_fast=False, walk_fast=False, pair_lines=False):
    assert (0 <= quota <= 8 or quota in (16, 24, 32)) and (not quota or queue and deferred)
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == '0695e9c54ff18aa4cfb20ebeb2f92731dd99c969b7b1c67d50029bfc0ecf34cf'
    options = [f'-I{MSX2.parents[2]}', '-DGNG_WIDE_ASYNC=1']
    flags = (
        (multi, 'GNG_WIDE_MULTI'), (fast, 'GNG_WIDE_TILE_FAST'),
        (deferred, 'GNG_WIDE_DEFER'), (queue, 'GNG_WIDE_DIRTY_QUEUE'),
        (plan_fast, 'GNG_WIDE_PLAN_FAST'), (walk_fast, 'GNG_WIDE_WALK_FAST'),
        (pair_lines, 'GNG_WIDE_TILE_PAIR_LINES'),
    )
    options.extend(f'-D{name}=1' for enabled, name in flags if enabled)
    if quota:
        options.append(f'-DGNG_WIDE_REPLAY_QUOTA={quota}')
    code, symbols = assemble(MSX2/'wide.asm', options)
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
    quota = next((int(arg.split('=')[1]) for arg in sys.argv[3:] if arg.startswith('--quota=')), 0)
    build(Path(sys.argv[1]), Path(sys.argv[2]), multi='--multi' in sys.argv,
          fast='--fast' in sys.argv, deferred='--deferred' in sys.argv,
          queue='--queue' in sys.argv, quota=quota, plan_fast='--plan-fast' in sys.argv,
          walk_fast='--walk-fast' in sys.argv, pair_lines='--pair-lines' in sys.argv)
