"""Gearsystem source trace for the forced zone-1 actor route.
Align title C049=90, inject only zone and the exact pad stream at 1984.
Usage: test_actor11_reference.py original.sms output.trace [ticks]
"""
from pathlib import Path
import hashlib
import sys
import tempfile
from test_charge_reference import Gear

JUMPS = {0,50,100,177,227,286,336,377,436,477,536,550,600,677,736,777,827,877,918,968}


def capture(rom, count):
    with tempfile.TemporaryDirectory() as work:
        g = Gear(work, rom)
        try:
            def until(addr, frames):
                # A synchronous frame request interrupted by our execution BP
                # is expected to return isError. Check the actual stopped PC.
                reply = g.call('tools/call', dict(name='debug_step_frame',
                    arguments=dict(frames=frames, mode='sync')))
                status = g.tool('debug_get_status')
                assert status['pc'] == addr and status['paused'], (status, reply)
            g.tool('set_breakpoint', address='B7A9')
            until('B7A9',600)
            for _ in range(256):
                if g.read()[0x49] == 90:
                    break
                g.tool('debug_step_into')
                until('B7A9',2)
            else:
                raise AssertionError('title phase not reached')
            g.tool('remove_breakpoint', address='B7A9')
            g.tool('set_breakpoint', address='4414')
            g.button('press'); g.step(); g.button('release')
            until('4414',400)
            g.tool('write_memory', area=g.ram, offset='006B', bytes='01')
            g.tool('remove_breakpoint', address='4414')
            g.tool('set_breakpoint', address='1984')
            until('1984',200)
            trace = bytearray()
            prev = 8
            for i in range(count):
                held = 8 | (32 if i in JUMPS else 0)
                g.tool('write_memory', area=g.ram, offset='012F', bytes=f'{held:02X} {held & ~prev:02X}')
                prev = held
                a = bytes.fromhex(g.tool('read_memory', area=g.ram, offset='0000', size=0x780)['data'])
                assert a[0x6b] == 1
                trace.extend(a[0x49:0x4a]+a[0x300:0x780])
                if i+1 != count:
                    g.tool('debug_step_into')
                    until('1984',4)
            return bytes(trace)
        finally:
            g.close()


if __name__ == '__main__':
    rom = Path(sys.argv[1]).resolve()
    assert hashlib.sha256(rom.read_bytes()).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    count = int(sys.argv[3]) if len(sys.argv)>3 else 250
    assert 1 <= count <= 1000
    data = capture(rom,count)
    Path(sys.argv[2]).write_bytes(data)
    print('Gearsystem source:',count,'ticks',len(data),'bytes',hashlib.sha256(data).hexdigest())
