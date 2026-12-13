"""Measure the live SCREEN 5 cache, lightning cycle and Arthur OR layer."""

from pathlib import Path
import tempfile, sys
from check_bitmap import read_page

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx


def check_sat(cart):
    """Call the installed SAT routine at the capacity and Y-wrap boundaries."""
    from skoolkit.simulator import Simulator
    from skoolkit.simutils import D, E, PC, SP

    copy = cart.index(bytes.fromhex("1100e8010013edb0"), 0, 256)
    blob = int.from_bytes(cart[copy - 2 : copy], "little") - 0x4000
    m = bytearray(65536)
    m[0xE800:0xFB00] = cart[blob : blob + 0x1300]
    sim = Simulator(m)
    regs = sim.registers
    for y in (0, 100, 252):
        for count, offset, allowed in [
            (1, 0, True),
            (7, 0, True),
            (8, 0, False),
            (8, -15, False),
            (8, -16, True),
            (8, 7, False),
            (8, 8, True),
            (15, 30, True),
            (16, 30, False),
        ]:
            sat = bytearray()
            for k in range(count):
                top = (y if k == 0 else y + offset) % 256
                pattern = 2 if k == 0 else 32 + k * 2
                sat.extend([top, k, pattern, 0, (top + 8) % 256, k, pattern + 1, 0])
            m[0xFB00 : 0xFB00 + len(sat)] = sat
            m[0xE783] = 1
            regs[D], regs[E] = 0xFB, len(sat)
            m[0xDFF0:0xDFF2] = b"\xef\xbe"
            regs[SP], regs[PC] = 0xDFF0, 0xF840
            for _ in range(1500):
                if regs[PC] == 0xBEEF:
                    break
                sim.opcodes[m[regs[PC]]]()
            assert regs[PC] == 0xBEEF
            if allowed:
                sat[:4] = bytes([y, 0, 20, 0, y, 0, 21, 0])
            assert regs[D] == 0xFB and regs[E] == len(sat)
            assert m[0xFB00 : 0xFB00 + len(sat)] == sat

    # Run the overlay generator for all 75 pose descriptors in both directions.
    class Ports:
        def write_port(self, regs, port, value, *args):
            if port & 255 == 0x98:
                self.pixels.append(value)

    ports = Ports()
    sim.set_tracer(ports)
    m[0:0x4000] = cart[0x40000:0x44000]
    for ptr in range(0x3D6D, 0x3E99, 4):
        bank = m[ptr + 2]
        m[0x8000:0xC000] = cart[bank * 16384 : (bank + 1) * 16384]
        start = int.from_bytes(m[ptr : ptr + 2], "little")
        m[0xC136:0xC13C] = (
            b"\x00\x40" + (start + 2).to_bytes(2, "little") + m[start : start + 2]
        )
        raw = m[start + 66 : start + 98]
        base = bytes(a | b | c for a, b, c in zip(raw[1::4], raw[2::4], raw[3::4]))
        shade = bytes(a & b for a, b in zip(raw[1::4], raw[2::4]))
        for mirror in (0, 32):
            ports.pixels = bytearray()
            m[0xC02F] = bank | mirror
            regs[SP], regs[PC] = 0xDFF0, 0xF740
            for _ in range(1500):
                if regs[PC] == 0xBEEF:
                    break
                sim.opcodes[m[regs[PC]]]()
            expected = base + shade
            if mirror:
                expected = bytes(int(f"{byte:08b}"[::-1], 2) for byte in expected)
            assert regs[PC] == 0xBEEF and ports.pixels == expected, (ptr, mirror)


for mapper in ("ASCII8", "ASCII16"):
    rom = root / "build/gng" / f"gng-{mapper.lower()}-s5.rom"
    check_sat(rom.read_bytes())
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        script = w / "video.tcl"
        script.write_text(f"set w {{{w}}}\n" + r"""
set throttle off
set t 0
set f [open "$w/frames" wb]
debug set_bp 0x1984 {[debug read memory 0]==195} {
 incr t
 if {$t==1} {
  set g [open "$w/cache" wb]
  puts -nonewline $g [debug read_block VRAM 32768 20480]
  close $g
 }
 puts -nonewline $f [debug read_block memory 0xe780 4]
 puts -nonewline $f [debug read_block {VDP palette} 30 2]
 puts -nonewline $f [debug read_block VRAM 0x1e00 128]
 puts -nonewline $f [debug read_block VRAM 0x1c00 512]
 puts -nonewline $f [debug read_block VRAM 0x38a0 16]
 if {$t==300} {close $f; exit}
}
after time 6.2 {keymatrixdown 8 129}
after time 6.6 {keymatrixup 8 1}
after time 25 {close $f;exit}
""")
        run_openmsx(w, rom, script, mapper)
        assert (w / "cache").read_bytes() == read_page(rom.read_bytes(), 8)[:20480]
        raw = (w / "frames").read_bytes()
        assert len(raw) == 300 * 662
        flashes = set()
        layers = 0
        mixed = 0
        for pos in range(0, len(raw), 662):
            frame = raw[pos : pos + 662]
            flashes.add(frame[4:6])
            sat = frame[6:134]
            colour = frame[134:646]
            for i in range(0, 128, 4):
                if sat[i] == 216:
                    break
                if sat[i + 2] != 20:
                    continue
                assert sat[i : i + 2] == sat[i + 4 : i + 6] and sat[i + 6] == 21
                assert colour[4 * i : 4 * i + 8] == bytes([1]) * 8
                assert colour[4 * i + 16 : 4 * i + 24] == bytes([0x42]) * 8
                base, overlay = frame[646:654], frame[654:]
                assert all(not (b & ~a) for a, b in zip(base, overlay))
                layers += 1
                mixed += int(any(b and b != a for a, b in zip(base, overlay)))
        print(
            mapper,
            "cache hits",
            frame[0],
            "layer samples",
            layers,
            "mixed",
            mixed,
            "palette changes",
            frame[2],
            flashes,
            flush=True,
        )
        assert frame[0] > 0 and frame[2] >= 2 and mixed > 0
        assert flashes == {bytes(2), bytes([0x77, 7])}
