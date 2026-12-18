"""Build the conservative selective-erasure experiment from GNG13H."""
import argparse
import hashlib
from pathlib import Path
import re
import subprocess


def build(base, output, suffix):
    rom = bytearray(base.read_bytes())
    assert hashlib.sha256(rom).hexdigest() == '8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2'
    name = 'selective_scroll'
    options = ['-DSUFFIX=1'] if suffix else []
    subprocess.run(['z88dk-z80asm', '-b', '-m', *options, name + '.asm'], check=True)
    code = Path(name + '.bin').read_bytes()
    assert len(code) <= 0x600
    bank = 33 * 16384 - 0x8000
    assert rom[bank+0xaa00:bank+0xaa00+len(code)] == b'\xff' * len(code)
    assert rom[bank+0xa800:bank+0xa803] == b'\x3a\x69\xe7'
    rom[bank+0xaa00:bank+0xaa00+len(code)] = code
    rom[bank+0xa800:bank+0xa803] = b'\xc3\x00\xaa'
    output.write_bytes(rom)
    symbols = dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)', Path(name + '.map').read_text(), re.M))
    print(len(code), hashlib.sha256(rom).hexdigest(), symbols)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--suffix', action='store_true')
    args = parser.parse_args()
    build(args.base, args.output, args.suffix)
