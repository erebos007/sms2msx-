"""Recover the exact GNG14L standard witness from the private DEV and SMS ROMs.

Only known menu changes are reversed. Three SHA-256 checks prevent a different
ROM or ambiguous recovery from being accepted. No private bytes are stored here.
"""
import argparse
import hashlib
from pathlib import Path

from build_sprite_stage import assemble, HERE

DEV_SHA = '54c2b16a705b9f1d55b696150c69bd5b5fe1ec520bc4dab1890b0157bd197619'
SMS_SHA = '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
STANDARD_SHA = '5fe77bc36121caf344c4cb7f3b4fc2cd88823b06ee71ea2cf1878adbc57747d5'


def require(condition, message):
    if not condition:
        raise ValueError(message)


def recover(dev, sms):
    require(hashlib.sha256(dev).hexdigest() == DEV_SHA, 'unexpected DEV ROM')
    require(hashlib.sha256(sms).hexdigest() == SMS_SHA, 'unexpected SMS ROM')
    rom = bytearray(dev)
    for offset, name in ((0x800, 'display'), (0x79f, 'digit'),
                         (0x13a0, 'menu'), (0x7ff0, 'hook')):
        code, _ = assemble(HERE / f'dev_stage_{name}.asm')
        require(rom[offset:offset+len(code)] == code, f'unexpected {name} bytes')
        rom[offset:offset+len(code)] = (sms[offset:offset+len(code)]
                                      if name == 'hook' else b'\xff' * len(code))
    rom[2:4] = bytes.fromhex('1040')
    rom[0x40a6a:0x40a6d] = bytes.fromhex('cd1444')
    signature = bytes.fromhex('2100e01101e001ce073600edb0')
    require(rom.count(signature) == 1, 'ambiguous RAM clear signature')
    rom[rom.index(signature)+7] = 0xcf
    require(hashlib.sha256(rom).hexdigest() == STANDARD_SHA, 'recovery hash mismatch')
    return rom


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dev', type=Path)
    parser.add_argument('sms', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    require(not args.output.exists(), 'output already exists')
    args.output.write_bytes(recover(args.dev.read_bytes(), args.sms.read_bytes()))
    print(STANDARD_SHA)


if __name__ == '__main__':
    main()
