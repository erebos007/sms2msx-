"""Combine the GNG13K pair painter with immutable scroll snapshots."""
import hashlib
from pathlib import Path
import re
import subprocess
import sys

HERE = Path(__file__).resolve().parent
MSX2 = HERE.parents[2]


def assemble(name, options):
    subprocess.run(['z88dk-z80asm', '-b', '-m', *options, name+'.asm'], check=True)
    code = Path(name+'.bin').read_bytes()
    symbols = {key: int(value, 16) for key, value in re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',
                                                                    Path(name+'.map').read_text(), re.M)}
    return code, symbols


def build(base, output, deadline, dirty, cooperative, foreground):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == 'bc56ffa2558caf308dbb9d36f0523db22820ef545c88aa07c4e97c849ef81c62'
    for source in (HERE/'hidden_pair_snapshot.asm', HERE/'hidden_pair_stub.asm', HERE/'hidden_pair_reset.asm', HERE/'hidden_service_stub.asm',
                   HERE/'selective_prefix.inc', HERE/'dirty_bounds.inc', MSX2/'bitmap_pair.asm'):
        local = Path(source.name)
        if local.resolve() != source:
            local.write_bytes(source.read_bytes())
    options = [] if deadline is None else [f'-DPRESENT_DEADLINE={deadline}']
    assert deadline is None or 3 <= deadline <= 16
    if dirty:
        assert deadline is None
        options.append('-DDIRTY_SCROLL=1')
    if cooperative:
        options.append('-DCOOPERATIVE=1')
    if foreground:
        assert cooperative and not dirty and deadline is None
        options.append('-DFOREGROUND=1')
    _, first = assemble('hidden_pair_snapshot', ['-DPAIR_ERASE_ADDR=0', *options])
    pair, ps = assemble('bitmap_pair', ['-DPAIR_ORIGIN=47584', f'-DPAIR_POOL_ADDR={first["live_backup_y"]}'])
    hidden, hs = assemble('hidden_pair_snapshot', [f'-DPAIR_ERASE_ADDR={ps["erase_entry"]}', *options])
    assert hs['live_backup_y'] == first['live_backup_y']
    stub, ss = assemble('hidden_pair_stub', ['-DFOREGROUND=1'] if foreground else [])
    if foreground:
        reset, _ = assemble('hidden_service_stub', [f'-DSERVICE_ADDR={hs["foreground_service"]}'])
    else:
        reset, _ = assemble('hidden_pair_reset', [])
    assert 419 <= len(hidden) <= 0x600 and len(pair) <= 0x620 and len(stub) <= 20 and len(reset) <= 17

    def patch(offset, old, new):
        assert len(new) == len(old) and cart[offset:offset+len(old)] == old, hex(offset)
        cart[offset:offset+len(old)] = new

    def addr(value):
        return value.to_bytes(2, 'little')

    bank = 33*16384-0x8000
    assert cart[bank+0xaa00+419:bank+0xaa00+len(hidden)] == b'\xff'*(len(hidden)-419)
    cart[bank+0xaa00:bank+0xaa00+len(hidden)] = hidden
    if dirty:
        from build_dirty_overlap import make_table
        offset = 65*8192
        assert cart[offset:offset+8192] == b'\xff'*8192
        for at, direction in ((0xc00, 1), (0xfc0, -1)):
            table = make_table(cart, direction)
            cart[offset+at:offset+at+len(table)] = table
    patch(bank+0xb9e0, b'\xff'*len(pair), pair)
    patch(bank+0xa800, bytes.fromhex('3a69e7'), b'\xc3'+addr(hs['scroll_entry']))
    patch(bank+0xa4b6, bytes.fromhex('c300a9'), b'\xc3'+addr(hs['draw_guard']))
    patch(bank+0xa469, bytes.fromhex('c3f9aa'), b'\xc3'+addr(hs['erase_guard']))
    patch(bank+0xa5b3, bytes.fromhex('c300aa'), b'\xc3'+addr(ps['pair_entry']))
    patch(bank+0xa99b, bytes.fromhex('cd69a4'), b'\xcd'+addr(hs['paint_erase']))
    for address in (0xa496, 0xa5ea):
        patch(bank+address, bytes.fromhex('21f003'), b'\xcd'+addr(hs['live_backup_y']))
    patch(0x78c, b'\xff'*len(stub), stub)
    blob = 0x40a0-0x4000-0xe800
    patch(blob+0xec37, bytes(len(reset)), reset)
    patch(blob+0xec4b, bytes.fromhex('c31cec'), b'\xc3'+addr(ss['sat_guard']))
    resident = 31*16384+0x2000-0xfc00
    patch(resident+0xfc10, bytes.fromhex('3290e7'), b'\xcd'+addr(ss['reset_enter']))
    patch(resident+0xfcc7, bytes.fromhex('3269e7'), b'\xcd'+addr(ss['reset_leave']))
    if foreground:
        old = bytes.fromhex('cda006')
        sites = [i for i in range(0x1300, 0x139d) if cart[i:i+3] == old]
        assert len(sites) == 2
        for offset in sites:
            patch(offset, old, bytes.fromhex('cd37ec'))
    output.write_bytes(cart)
    print(len(hidden), len(pair), len(stub), len(reset), hashlib.sha256(cart).hexdigest())
    print('hidden', {key: hex(value) for key, value in hs.items()})
    print('pair', {key: hex(value) for key, value in ps.items()})


if __name__ == '__main__':
    extra = sys.argv[3:]
    dirty = '--dirty' in extra
    deadline = next((int(arg) for arg in extra if not arg.startswith('--')), None)
    foreground = '--foreground' in extra
    build(Path(sys.argv[1]), Path(sys.argv[2]), deadline, dirty,
          '--cooperative' in extra or foreground, foreground)
