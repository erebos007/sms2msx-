#!/usr/bin/env python3
"""Pre-conversion des tuiles SMS (4 plans) en pixels 4 bits (lignes de 4 octets) pour les banques de donnees.
Usage : preconv.py tab <sortie.inc>             -> table des banques miroir (16 octets)
        preconv.py rom <dossier_bin> <rom>       -> ecrit les banques miroir dans la ROM Konami
La banque miroir d'une banque SMS B (fenetre $8000-$BFFF) occupe 2 banques Konami de 8 Kio consecutives."""
import sys
from pathlib import Path
import numpy as np
SHADOW_BANKS = [6, 8, 9, 10, 11, 12, 13, 14, 15]
FIRST_KONAMI = 33          # banques 0 (boot) + 1..32 (16 banques SMS) deja utilisees
def konami_base(b):
    return FIRST_KONAMI + 2 * SHADOW_BANKS.index(b)
def conv(data: bytes) -> bytes:
    a = np.frombuffer(data, np.uint8).reshape(-1, 4).astype(np.uint16)   # lignes : plans p0..p3
    sh = np.arange(7, -1, -1, dtype=np.uint16)
    bit = lambda p: (a[:, p:p+1] >> sh) & 1
    pix = (bit(3) << 3) | (bit(2) << 2) | (bit(1) << 1) | bit(0)      # (lignes, 8 pixels)
    out = (pix[:, 0::2] << 4) | pix[:, 1::2]
    return out.astype(np.uint8).tobytes()
if sys.argv[1] == 'tab':
    vals = [konami_base(b) if b in SHADOW_BANKS else 0 for b in range(16)]
    Path(sys.argv[2]).write_text('    db ' + ','.join(str(v) for v in vals) + '\n')
elif sys.argv[1] == 'rom':
    binroot, rom_path = Path(sys.argv[2]), Path(sys.argv[3])
    rom = bytearray(rom_path.read_bytes())
    for b in SHADOW_BANKS:
        d = (binroot / f'banque{b:02d}.bin').read_bytes()
        assert len(d) == 0x4000
        off = konami_base(b) * 0x2000
        rom[off:off + 0x4000] = conv(d)
    rom_path.write_bytes(bytes(rom))
    print('banques miroir :', SHADOW_BANKS, 'Konami', konami_base(SHADOW_BANKS[0]), '..', konami_base(SHADOW_BANKS[-1]) + 1)
