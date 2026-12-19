"""Queue bitmap actor commands in order while the previous VDP command runs."""
from pathlib import Path
import hashlib
import sys

from build_sprite_stage import assemble, MSX2, HERE


def build(base, output, eager=False, capacity=8):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == '3dab3682a21b671c1f65787a3eaee029d48094d68c6482c11b445e537417c17c'
    assert 1<=capacity<=8
    code, symbols = assemble(HERE/'bitmap_descriptor_queue.asm',[f'-I{MSX2.parents[2]}', f'-DVDPQ_CAPACITY={15*capacity}', *(['-DVDPQ_EAGER=1'] if eager else [])])
    bank=33*16384-0x8000
    def patch(addr, old, new):
        at=bank+addr
        assert len(old)==len(new) and cart[at:at+len(old)]==old,hex(addr)
        cart[at:at+len(new)]=new
    def ptr(key): return symbols[key].to_bytes(2,'little')
    assert len(code)<=0x180
    patch(0xac80,b'\xff'*len(code),code)
    patch(0xa549,bytes.fromhex('3a61e732a4e7'),b'\xcd'+ptr('queue_scan')+b'\0'*3)
    patch(0xa646,bytes.fromhex('3ed012c9'),b'\xc3'+ptr('queue_done')+b'\0')
    for addr in (0xa5f8,0xa630,0xaab6,0xaae3):
        patch(addr,bytes.fromhex('cd1ba4'),b'\xcd'+ptr('vdpq_enqueue'))
    patch(0xa7ab,bytes.fromhex('cdb3a7'),b'\xcd'+ptr('queue_hud'))
    output.write_bytes(cart)
    print(len(code),hashlib.sha256(cart).hexdigest(),{k:hex(symbols[k]) for k in ('vdpq_enqueue','vdpq_flush','vdpq_issue','queue_done')})


if __name__=='__main__':
    size=next((int(x.split('=')[1]) for x in sys.argv[3:] if x.startswith('--capacity=')),8)
    build(Path(sys.argv[1]),Path(sys.argv[2]), '--eager' in sys.argv,size)
