"""Build a development-only boot zone selection ROM from GNG14L."""
import hashlib
from pathlib import Path
import sys
from build_sprite_stage import assemble, HERE


def build(base, output):
    rom = bytearray(base.read_bytes())
    assert hashlib.sha256(rom).hexdigest() == '5fe77bc36121caf344c4cb7f3b4fc2cd88823b06ee71ea2cf1878adbc57747d5'
    menu, _ = assemble(HERE / 'dev_stage_menu.asm')
    hook, _ = assemble(HERE / 'dev_stage_hook.asm')
    digit, _ = assemble(HERE / 'dev_stage_digit.asm')
    display, _ = assemble(HERE / 'dev_stage_display.asm')
    assert rom[0x800:0x800+len(display)] == b'\xff' * len(display)
    rom[0x800:0x800+len(display)] = display
    assert rom[0x79f:0x79f+len(digit)] == b'\xff' * len(digit)
    rom[0x79f:0x79f+len(digit)] = digit
    assert len(menu) <= 96 and len(hook) <= 16
    assert rom[0x13a0:0x13a0+len(menu)] == b'\xff' * len(menu)
    assert rom[0x7ff0:0x7ff8] == b'TMR SEGA'
    assert rom[0x40a6a:0x40a6d] == bytes.fromhex('cd1444')
    assert rom[2:4] == bytes.fromhex('1040')
    rom[2:4] = bytes.fromhex('a053')
    rom[0x13a0:0x13a0+len(menu)] = menu
    rom[0x7ff0:0x7ff0+len(hook)] = hook
    rom[0x40a6a:0x40a6d] = bytes.fromhex('cdf07f')
    clear = rom.index(bytes.fromhex('2100e01101e001cf073600edb0'))
    rom[clear+7] = 0xce
    output.write_bytes(rom)
    print(hashlib.sha256(rom).hexdigest())


if __name__ == '__main__':
    build(Path(sys.argv[1]), Path(sys.argv[2]))
