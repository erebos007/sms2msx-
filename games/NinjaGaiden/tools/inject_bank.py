#!/usr/bin/env python3
"""Ecrit un binaire dans une banque de 8 Kio de la ROM. Usage : inject_bank.py <rom> <numero_banque> <binaire>"""
import sys
from pathlib import Path
rom = bytearray(Path(sys.argv[1]).read_bytes()); n = int(sys.argv[2]); d = Path(sys.argv[3]).read_bytes()
assert len(d) <= 0x2000, len(d)
rom[n * 0x2000:(n + 1) * 0x2000] = d.ljust(0x2000, b'\xff')
Path(sys.argv[1]).write_bytes(bytes(rom))
print('banque', n, ':', len(d), 'octets')
