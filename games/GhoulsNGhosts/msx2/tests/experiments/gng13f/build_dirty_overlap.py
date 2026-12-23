"""Generate private geometric dirty-column tables from a verified base ROM."""
import hashlib
from pathlib import Path
import re
import subprocess
import sys

from audit_dirty_overlap import bounds, read_page


def make_table(cart, direction, start=2312, end=3576):
    data = bytearray()
    for target in range(start, end+1, 16):
        old_origin = target - 32*direction
        if not start <= old_origin <= end:
            data.extend([0xe0]*12)
            continue
        old, new = read_page(cart, old_origin), read_page(cart, target)
        dx = 0 if direction == 1 else 16
        for top in range(0, 192, 16):
            dirty = bounds(old, new, dx, top, 16)
            data.append(dirty[0] | dirty[-1] << 4 if dirty else 0xff)
    assert len(data) == ((end-start)//16+1)*12
    return data


def build(base, output, banked, suffix, area):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == '8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2'
    name = 'dirty_overlap'
    for filename in (name+'.asm', 'dirty_bounds.inc', 'selective_prefix.inc'):
        source = Path(__file__).resolve().with_name(filename)
        local = Path(filename)
        if local.resolve() != source:
            local.write_bytes(source.read_bytes())
    options = ['-DBANKED_TABLES=1'] if banked else []
    if suffix:
        assert banked
        options.append('-DDIRTY_SUFFIX=1')
    if area:
        assert banked
        options.append('-DAREA_ADAPT=1')
    subprocess.run(['z88dk-z80asm', '-b', '-m', *options, name+'.asm'], check=True)
    code = Path(name+'.bin').read_bytes()
    assert len(code) <= (0x600 if banked else 0x200)
    bank = 33*16384-0x8000
    patches = [(0xaa00, code)]
    if banked:
        # The verified 1 MiB ROM has a wholly unused physical ASCII8 bank 65.
        table = b''.join(make_table(cart, direction, start, end)
                         for start, end in ((8, 2040), (2312, 3576)) for direction in (1, -1))
        offset = 65*8192
        assert cart[offset:offset+8192] == b'\xff'*8192
        cart[offset:offset+len(table)] = table
        # Mark mutations at actual chest selection, and conservatively at
        # plant worker entry. E7AE is initially zeroed by the port bootstrap.
        # Disable the current dirty plan too, including a partial prediction.
        chest = 17*16384-0x8000
        assert cart[chest+0x9d61:chest+0x9d65] == bytes.fromhex('6f228be7')
        chest_hook = bytes.fromhex('6f228be73e0132aee7af32a3e7c9')
        assert cart[chest+0x9de8:chest+0x9de8+len(chest_hook)] == b'\xff'*len(chest_hook)
        cart[chest+0x9de8:chest+0x9de8+len(chest_hook)] = chest_hook
        cart[chest+0x9d61:chest+0x9d65] = bytes.fromhex('cde89d00')
        assert cart[bank+0xb500:bank+0xb503] == bytes.fromhex('3a03c8')
        cart[bank+0xb500:bank+0xb503] = bytes.fromhex('cd20b6')
        patches.append((0xb620, bytes.fromhex('3e0132aee7af32a3e73a03c8c9')))
    else:
        patches.extend(((0xac00, make_table(cart, 1)), (0xbc00, make_table(cart, -1))))
    for address, payload in patches:
        offset = bank + address
        assert cart[offset:offset+len(payload)] == b'\xff'*len(payload)
        cart[offset:offset+len(payload)] = payload
    assert cart[bank+0xa800:bank+0xa803] == b'\x3a\x69\xe7'
    cart[bank+0xa800:bank+0xa803] = b'\xc3\x00\xaa'
    output.write_bytes(cart)
    symbols = dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)', Path(name+'.map').read_text(), re.M))
    print(len(code), hashlib.sha256(cart).hexdigest(), symbols)


if __name__ == '__main__':
    build(Path(sys.argv[1]), Path(sys.argv[2]), '--banked' in sys.argv,
          '--suffix' in sys.argv, '--area' in sys.argv)
