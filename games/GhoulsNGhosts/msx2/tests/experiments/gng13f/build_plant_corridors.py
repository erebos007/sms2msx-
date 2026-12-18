"""Rebuild the two-corridor plant correction from GNG14B and private SMS."""
from pathlib import Path
import hashlib
import sys
import tempfile

MSX2 = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(MSX2), str(MSX2.parent)]
from wide import assemble, plant_tiles


def build(base, sms, output):
    cart = bytearray(base.read_bytes())
    source = sms.read_bytes()
    assert hashlib.sha256(cart).hexdigest() == 'b82b0ce207eb5121bdaa6050b1ada68f21259022d117810e002d43aaaa96a4ec'
    assert hashlib.sha256(source).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    with tempfile.TemporaryDirectory() as work:
        chest = assemble(Path(work), 'chest_fix', 'chest')
        plant = assemble(Path(work), 'plant_rows')
    assert len(chest)<=256 and len(plant)<=512
    for bank, offset, data in ((17,0x1d00,chest), (33,0x3500,plant),
                               (33,0x3700,plant_tiles(source,0)),
                               (33,0x3b00,plant_tiles(source,1))):
        start = bank*16384+offset
        cart[start:start+len(data)] = data
    output.write_bytes(cart)
    print(hashlib.sha256(cart).hexdigest())


if __name__ == '__main__':
    build(*map(Path,sys.argv[1:4]))
