"""Build the bitmap pair experiment from the owner-provided GNG13H ROM."""
import hashlib
from pathlib import Path
import re
import subprocess
import sys

MSX2 = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(MSX2))
from bitmap_pair_patch import patch_painter


def build(base, output, dirty, fast):
    cart = bytearray(base.read_bytes())
    expected = ('f5dbab25428314d926cd9860e6fa41409ec6ef20924f6f7708b3aa78cb02ec9d' if dirty else
                '8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2')
    assert hashlib.sha256(cart).hexdigest() == expected
    name = 'bitmap_pair'
    source = MSX2/(name+'.asm')
    local = Path(name+'.asm')
    if local.resolve() != source:
        local.write_bytes(source.read_bytes())
    origin = 0xb9e0 if dirty else 0xaa00
    options = [f'-DPAIR_ORIGIN={origin}'] if dirty else []
    if fast:
        options.append('-DPAIR_FAST=1')
    subprocess.run(['z88dk-z80asm', '-b', '-m', *options, name+'.asm'], check=True)
    code = Path(name+'.bin').read_bytes()
    assert len(code) <= (0x220 if dirty else 0x600)
    symbols = {key: int(value, 16) for key, value in re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',
                                                                    Path(name+'.map').read_text(), re.M)}
    bank = 33*16384-0x8000
    assert cart[bank+origin:bank+origin+len(code)] == b'\xff'*len(code)
    cart[bank+origin:bank+origin+len(code)] = code
    start, end = bank+0xa400, bank+0xa800
    cart[start:end] = patch_painter(cart[start:end], symbols['pair_entry'], symbols['erase_entry'])
    output.write_bytes(cart)
    print(len(code), hashlib.sha256(cart).hexdigest(), {key: hex(value) for key, value in symbols.items()})


if __name__ == '__main__':
    build(Path(sys.argv[1]), Path(sys.argv[2]), '--dirty' in sys.argv, '--fast' in sys.argv)
