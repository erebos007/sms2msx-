# Check the positive, empty-terrain H32 fall against the published SMS samples.
from pathlib import Path
import hashlib
import sys

if len(sys.argv) != 2:
    raise SystemExit("Usage: verify_h32_positive_fall.py PRIVATE_SMS_ROM")

rom = Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(rom).hexdigest() == "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
assert rom[0xA82:0xAB9] == bytes.fromhex(
    "3a 97 c2 b7 28 05 3d 32 97 c2 c9 fd 6e 05 fd 66 "
    "06 fd 5e 0d fd 56 0e 19 fd 75 05 fd 74 06 fd 6e "
    "24 26 00 19 fd 75 0d fd 74 0e 7c 17 38 09 7c fe "
    "07 d8 fd 36 0d 00 c9"
)
assert rom[0x1A1F:0x1A2A] == bytes.fromhex("cd 82 0a fd 7e 06 fe d0 d2 96 1a")

def positive_service(y, vy, hold):
    if hold:
        return y, vy, hold - 1
    y = (y + vy) & 0xffff
    vy += 0x40
    if vy >= 0x700:
        vy &= 0xff00
    return y, vy, 0

y, vy, hold = 160 << 8, 0, 0
observed = {5018: 0xA000, 5030: 0xB080, 5038: 0xCF80}
assert y == observed[5018]
for frame in range(5019, 5040):
    y, vy, hold = positive_service(y, vy, hold)
    if frame in observed:
        assert y == observed[frame], (frame, hex(y))
    assert (y >> 8 >= 208) == (frame == 5039)
assert positive_service(0xa000,0x6c0,0) == (0xa6c0,0x700,0)
assert positive_service(0xa000,0x7f0,0) == (0xa7f0,0x800,0)
assert positive_service(0xa000,0x7f0,1) == (0xa000,0x7f0,0)
print("PASS 3 H32 anchor samples, first cull at 5039, 3 velocity/hold controls")
