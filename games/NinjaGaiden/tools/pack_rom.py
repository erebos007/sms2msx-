#!/usr/bin/env python3
"""Assemble la ROM Konami (banques de 8 Kio) : [0]=boot MSX, puis les 16 banques SMS (2 x 8 Kio), complété à 512 Kio."""
import sys, hashlib
from pathlib import Path
d = Path(sys.argv[1])
boot = (d/'boot.bin').read_bytes()
assert len(boot) <= 0x2000, len(boot)
rom = boot.ljust(0x2000, b'\xff')
sms = (d/'fixe.bin').read_bytes()
assert len(sms) == 0x8000, len(sms)
for n in range(2, 16):
    b = (d/f'banque{n:02d}.bin').read_bytes()
    assert len(b) == 0x4000, (n, len(b))
    sms += b
rom += sms
rom = rom.ljust(0x80000, b'\xff')
Path(sys.argv[2]).write_bytes(rom)
print(len(rom), hashlib.sha256(rom).hexdigest())
