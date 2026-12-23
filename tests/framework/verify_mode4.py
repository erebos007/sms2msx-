"""Synthetic planar pixels, MSB order, background and sprite transparency."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from sms_mode4 import convert, nearest_inks, flipped

row = bytes([0x40, 0x30, 0x08, 0])
raw = convert(row * 8, range(16))
assert raw == bytes([0x78] * 8 + [0x20] * 8 + [0x38] * 8 + [2] * 8)
assert convert(bytes(32), range(16)) == bytes(32)
palette = bytearray(32)
palette[4] = palette[20] = 63
palette[7] = 3
palette[21] = 2
inks = nearest_inks(palette)
assert inks[0] == 0 and inks[4:6] == bytes((4, 7))

asymmetric = bytes([0x80]) + bytes(31)
assert flipped(asymmetric, 6) == bytes(28) + bytes([1, 0, 0, 0])
assert flipped(flipped(asymmetric, 2), 2) == asymmetric
print("SMS planar tiles, flips, SCREEN 4 and sprite inks OK")
