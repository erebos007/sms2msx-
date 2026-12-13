"""Run each command in isolation through the actual cartridge PSG adapter."""

from pathlib import Path
import sys
from skoolkit.simulator import Simulator
from skoolkit.simutils import PC, SP, A

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent))
from audio import play


class AY:
    def __init__(self):
        self.reg = 0
        self.active = 0
        self.writes = 0

    def write_port(self, regs, port, value, *args):
        if port & 255 == 160:
            self.reg = value
        else:
            assert port & 255 == 161 and self.reg <= 10
            self.writes += 1
            if 8 <= self.reg <= 10 and value:
                self.active += 1


def check(cart, key, frames):
    m = bytearray(cart[0x40000:0x44000] + cart[0x4000:0xC000] + bytes(16384))
    # Locate the boot copy and the RST 30 handler in the patched image.
    pos = cart.index(bytes.fromhex("1100e8010013edb0"), 0, 256)
    blob = int.from_bytes(cart[pos - 2 : pos], "little") - 0x4000
    m[0xE800:0xFB00] = cart[blob : blob + 0x1300]
    assert m[0x30] == 0xC3
    handler = int.from_bytes(m[0x31:0x33], "little")
    sim = Simulator(m)
    ay = AY()
    sim.set_tracer(ay)
    regs = sim.registers
    stream = bytearray()

    def call(pc):
        m[0xDFF0:0xDFF2] = b"\xef\xbe"
        regs[SP] = 0xDFF0
        regs[PC] = pc
        for _ in range(30000):
            addr = regs[PC]
            if addr == 0xBEEF:
                return
            if addr == handler:
                stream.extend([80, regs[A]])
            sim.opcodes[m[addr]]()
        raise RuntimeError((key, hex(regs[PC])))

    call(0x8411)
    ay.active = ay.writes = 0
    m[0xDE04] = key
    for _ in range(frames):
        call(0x8000)
        stream.append(98)
    return stream, ay


rom = Path(sys.argv[1]).read_bytes()
cart = Path(sys.argv[2]).read_bytes()
for key in range(129, 192):
    frames = 900 if key < 149 else 180
    stream, ay = check(cart, key, frames)
    ref = play(rom, key, frames)[64:-1]
    print(
        hex(key), len(stream), len(ref), stream == ref, ay.active, ay.writes, flush=True
    )

    assert stream == ref and ay.writes > 0, hex(key)
    assert bool(ay.active) == (key < 0xBA), hex(key)
    if key >= 0xBA:
        header = int.from_bytes(
            rom[0x8B31 + 2 * (key - 149) : 0x8B33 + 2 * (key - 149)], "little"
        )
        assert rom[int.from_bytes(rom[header + 4 : header + 6], "little")] == 0xF2
