"""Prepare player masks in an inactive V9938 pattern bank during CE."""
from pathlib import Path
import hashlib
import sys

from build_sprite_stage import assemble, MSX2, HERE


def build(base, output, wait=False, double=False, debt=12, zone_cap=False):
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == '6245ce1f07b2a3d60bdb940d82625158531b0f944deb3ea17928c3e94a646a77'
    flags = ['-DGNG_SOURCE_CACHE=1','-DGNG_RANGE_CACHE=1','-DGNG_PLAYER_STAGE=1',
             *(['-DGNG_PLAYER_DOUBLE_CACHE=1'] if double else [])]
    renderer, symbols = assemble(MSX2/'sprites16.asm', flags)
    definitions = [(name, symbols[label]) for name,label in (
        ('SPRITE_CELL','cell'), ('SPRITE_PATTERNS','patterns'),
        ('SPRITE_PAGE','page'), ('SPRITE_COLOUR_TAIL','colour_tail'))]
    lance, ls = assemble(MSX2/'lance_pair.asm', ['-DGNG_SOURCE_CACHE=1','-DGNG_PLAYER_STAGE=1','-DGNG_LANCE_FAST=1','-DGNG_LANCE_DIRECT=1',
                                              *[f'-D{name}={value}' for name,value in definitions]])
    assert len(renderer)<=0x400 and len(lance)<=0x200
    alternate=bytearray(cart[64*8192:65*8192]);alternate[:len(renderer)]=renderer
    alternate[0x400:0x400+len(lance)]=lance
    cart[65*8192:66*8192]=alternate
    # Verify the maximum slot count in all 256 bitmap pose descriptors.
    base_dir=64*8192+0x800
    counts=[]
    for key in range(256):
        bank,lo,hi,_=cart[base_dir+key*4:base_dir+key*4+4]
        if bank not in (0,255) and 0xa0<=hi<0xc0:
            record=bank*8192+((hi<<8|lo)-0xa000)
            counts.append(cart[record+1])
    assert counts and max(counts)<=16
    wrapper, ws=assemble(HERE/('prewarm_wait_wrapper.asm' if wait else 'prewarm_player_wrapper.asm'),[f'-DPREWARM_PLAYER={symbols["prewarm_entry"]}', *(['-DGNG_PLAYER_DOUBLE_CACHE=1'] if double else [])])
    bank=33*16384-0x8000
    assert len(wrapper)<=0x80 and cart[bank+0xbf80:bank+0xbf80+len(wrapper)]==b'\xff'*len(wrapper)
    cart[bank+0xbf80:bank+0xbf80+len(wrapper)]=wrapper
    assert cart[bank+0xa403:bank+0xa406]==bytes.fromhex('c3b6a4')
    cart[bank+0xa403:bank+0xa406]=bytes.fromhex('c380bf')
    if wait:
        assert cart[bank+0xa406:bank+0xa40a]==bytes.fromhex('3e02d399')
        cart[bank+0xa406:bank+0xa40a]=b'\xc3'+ws['wait_hook'].to_bytes(2,'little')+b'\0'
    # Invalidate both banks on every bitmap entry, including pause/resume.
    reset,_=assemble(HERE/'prewarm_player_reset.asm', ['-DGNG_ZONE_CAP=1'] if zone_cap else [])
    resident=31*16384+8192-0xfc00
    at=resident+0xffe0
    assert len(reset)<=0x1f and cart[at:at+len(reset)]==b'\xff'*len(reset)
    cart[at:at+len(reset)]=reset
    at=resident+0xfc13
    assert cart[at:at+3]==bytes.fromhex('3291e7')
    cart[at:at+3]=bytes.fromhex('cde0ff')
    at=31*16384+0x23
    assert cart[at:at+3]==bytes.fromhex('01e003')
    cart[at:at+3]=b'\x01'+(0x3e0+len(reset)).to_bytes(2,'little')
    assert cart[0x133d:0x133f]==bytes([0xfe,12])
    assert 1<=debt<=255
    cart[0x133e]=debt
    if zone_cap:
        assert cart[0x131d:0x131f]==bytes([0xfe,6])
        cart[0x131e]=5
    output.write_bytes(cart)
    print(len(renderer),max(counts),hashlib.sha256(cart).hexdigest(), {k:hex(symbols[k]) for k in ('prewarm_player','player_masks','cell','cache_miss','choose_player_bank')},hex(ls['pair_uploaded']))


if __name__=='__main__':
    debt=next((int(arg.split('=')[1]) for arg in sys.argv[3:] if arg.startswith('--debt=')),12)
    build(Path(sys.argv[1]),Path(sys.argv[2]), '--wait' in sys.argv, '--double' in sys.argv, debt, '--zone-cap' in sys.argv)
