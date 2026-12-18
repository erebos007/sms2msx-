"""Allow safe hardware-only actor admission during an active scroll command."""
from pathlib import Path
import hashlib
import sys

from build_sprite_stage import assemble, HERE


def build(base, output):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() in (
        '56eb36042d4abf9395d1429ea900c8694af5dcedd06c6dc62a4d2b177339ceb5',
        'c3d9439d84a2654c12e6994516206889dbeda662bba32596f08036d9543eafac')
    code, symbols = assemble(HERE/'async_admission.asm')
    bank = 33*16384-0x8000
    assert len(code)<=0xc0 and cart[bank+0xbf40:bank+0xbf40+len(code)]==b'\xff'*len(code)
    cart[bank+0xbf40:bank+0xbf40+len(code)]=code
    old=bytes.fromhex('ca44a5cd06a4')
    at=cart.index(old,bank+0xa4b6,bank+0xa4d9)
    cart[at+3:at+6]=bytes.fromhex('c340bf')
    output.write_bytes(cart)
    print(hashlib.sha256(cart).hexdigest(), {k:hex(v) for k,v in symbols.items()})


if __name__=='__main__':
    build(Path(sys.argv[1]),Path(sys.argv[2]))
