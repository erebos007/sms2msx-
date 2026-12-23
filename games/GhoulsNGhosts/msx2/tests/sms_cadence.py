"""Measure source cadence on real Gearsystem frames, without frame-time injection."""
from pathlib import Path
import sys
import tempfile
import hashlib
from test_charge_reference import Gear

rom=Path(sys.argv[1]).resolve()
assert hashlib.sha256(rom.read_bytes()).hexdigest()=='19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
with tempfile.TemporaryDirectory() as work:
    g=Gear(work,rom)
    try:
        g.step(360); g.button('press'); g.step(); g.button('release'); g.step(280)
        for i in range(150):
            a=g.read()
            if a[0x302] and a[0x31]==0:
                break
            g.step()
        else:
            raise AssertionError('game not reached')
        g.tool('controller_button', player=1,button='right',action='press')
        last=0
        for f in [0,10,20,30,40,50,60,*range(61,81),90,100,110,120]:
            if f: g.step(f-last)
            last=f
            a=g.read()
            print(f,a[0x49],a[0x41],a[0x31],int.from_bytes(a[0x306:0x308],'little'),int.from_bytes(a[0x05e:0x060],'little'),a[0x300],flush=True)
        g.tool('controller_button',player=1,button='right',action='release')
    finally:
        g.close()
