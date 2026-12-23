"""Install the guarded in-place scrolling experiment on GNG13K."""
import hashlib
from pathlib import Path
import re
import subprocess
import sys

HERE = Path(__file__).resolve().parent


def assemble(name, options=()):
    source = HERE/(name+'.asm')
    local = Path(source.name)
    if local.resolve() != source:
        local.write_bytes(source.read_bytes())
    subprocess.run(['z88dk-z80asm', '-b', '-m', *options, name+'.asm'], check=True)
    code = Path(name+'.bin').read_bytes()
    symbols = {key: int(value, 16) for key, value in re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',
                                                                    Path(name+'.map').read_text(), re.M)}
    return code, symbols


def build(base, output, cache_wait, dirty):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == 'bc56ffa2558caf308dbb9d36f0523db22820ef545c88aa07c4e97c849ef81c62'
    for filename in ('selective_prefix.inc','dirty_bounds.inc'):
        source = HERE/filename
        local = Path(filename)
        if local.resolve() != source:
            local.write_bytes(source.read_bytes())
    scroll, symbols = assemble('inplace_scroll', ['-DINPLACE_DIRTY=1'] if dirty else [])
    guard, _ = assemble('inplace_stream_guard')
    cache, _ = assemble('inplace_cache_guard')
    if cache_wait:
        cache, _ = assemble('inplace_cache_wait')
    reset, rs = assemble('inplace_reset')
    # FFFF is a subslot register on expanded slots; never write it in LDIR.
    assert len(scroll) <= 0x620 and len(guard) <= 0x1f and len(cache) <= (160 if cache_wait else 17) and len(reset) <= 20

    def patch(offset, old, new):
        assert len(new)==len(old) and cart[offset:offset+len(old)]==old, hex(offset)
        cart[offset:offset+len(old)] = new

    def ptr(address):
        return address.to_bytes(2, 'little')

    bank = 33*16384-0x8000
    patch(bank+0xb9e0, b'\xff'*len(scroll), scroll)
    if dirty:
        from audit_dirty_overlap import bounds, read_page
        offset = 65*8192
        assert cart[offset:offset+8192] == b'\xff'*8192
        for at, direction in ((0xc00,1),(0xfc0,-1)):
            data = bytearray()
            for target in range(2312,3577,16):
                old = target-32*direction
                if not 2312<=old<=3576:
                    data.extend([0xd0]*12)
                    continue
                previous,new = read_page(cart,old),read_page(cart,target)
                for y in range(0,192,16):
                    changed = bounds(previous,new,0 if direction==1 else 32,y,16,columns=14)
                    data.append(changed[0]|changed[-1]<<4 if changed else 0xff)
            assert len(data)==960
            cart[offset+at:offset+at+len(data)] = data
    patch(bank+0xa800, bytes.fromhex('3a69e7'), b'\xc3'+ptr(symbols['entry']))
    resident = 31*16384+0x2000-0xfc00
    patch(resident+0xffe0, b'\xff'*len(guard), guard)
    patch(resident+0xfe2c, bytes.fromhex('cde1fe'), bytes.fromhex('c3e0ff'))
    patch(resident+0xfe4a, bytes.fromhex('3a60e7'), b'\xcd'+ptr(0x9ba0 if cache_wait else 0xec37))
    mirror_count = 31*16384+0x23
    patch(mirror_count, bytes.fromhex('01e003'), b'\x01'+ptr(0x3e0+len(guard)))
    blob = 0x40a0-0x4000-0xe800
    if cache_wait:
        patch(17*16384+0x1ba0, b'\xff'*len(cache), cache)
    else:
        patch(blob+0xec37, bytes(len(cache)), cache)
    patch(0x78c, b'\xff'*len(reset), reset)
    patch(resident+0xfc10, bytes.fromhex('3290e7'), b'\xcd'+ptr(rs['reset_enter']))
    patch(resident+0xfcc7, bytes.fromhex('3269e7'), b'\xcd'+ptr(rs['reset_leave']))
    output.write_bytes(cart)
    print(len(scroll), len(guard), len(cache), len(reset), hashlib.sha256(cart).hexdigest())
    print({key:hex(value) for key,value in symbols.items()})


if __name__ == '__main__':
    build(Path(sys.argv[1]), Path(sys.argv[2]), '--cache' in sys.argv, '--dirty' in sys.argv)
