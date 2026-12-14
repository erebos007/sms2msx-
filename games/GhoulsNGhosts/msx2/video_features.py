"""Measure the live SCREEN 5 cache, lightning cycle and Arthur detail layers."""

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
    m[0x8000:0xC000] = cart[17 * 16384 : 18 * 16384]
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
            (8, 8, False),
            (8, 16, True),
            (15, 30, True),
            (16, 30, False),
        ]:
            sat = bytearray()
            for k in range(count):
                top = (y if k == 0 else y + offset) % 256
                pattern = 2 if k == 0 else 44
                sat.extend([top, k, pattern, 0, (top + 8) % 256, k, pattern + 1, 0])
            m[0xFB00 : 0xFB00 + len(sat)] = sat
            m[0xC230] = 0xD0
            m[0xE783] = 1
            regs[D], regs[E] = 0xFB, len(sat)
            m[0xDFF0:0xDFF2] = b"\xef\xbe"
            regs[SP], regs[PC] = 0xDFF0, 0xF840
            for _ in range(8000):
                if regs[PC] == 0xBEEF:
                    break
                sim.opcodes[m[regs[PC]]]()
            assert regs[PC] == 0xBEEF
            if allowed:
                sat[:0] = bytes([y, 0, 46, 0, (y + 8) % 256, 0, 47, 0])
            assert regs[D] == 0xFB and regs[E] == len(sat)
            assert m[0xFB00 : 0xFB00 + len(sat)] == sat

    # Eight player cells, then twenty others. Four full presentations
    # must cover the whole SMS list without displacing Arthur.
    head = bytes(m[0xFB00:0xFB80])
    head = bytearray(head)
    for k in range(16):
        head[8 * k + 2] = 2 * k if k < 8 else 32 + 2 * k
    for k in range(16, 28):
        m[0xC200 + 3 * k : 0xC203 + 3 * k] = bytes([80, 90, k * 2 + 32])
    m[0xC200 + 3 * 28] = 0xD0
    observed = set()
    for _ in range(4):
        m[0xFB00:0xFB80] = head
        regs[D], regs[E] = 0xFB, 128
        regs[SP], regs[PC] = 0xDFF0, 0xF840
        for _ in range(2000):
            if regs[PC] == 0xBEEF:
                break
            sim.opcodes[m[regs[PC]]]()
        assert regs[PC] == 0xBEEF and regs[E] == 128
        assert m[0xFB00:0xFB40] == head[:64]
        observed.update(m[0xFB42:0xFB80:8])
    assert observed == set(range(48, 88, 2)), observed

    # Run the overlay generator for all 82 pose descriptors in both directions.
    class Ports:
        def write_port(self, regs, port, value, *args):
            if port & 255 == 0x98:
                self.pixels.append(value)

    ports = Ports()
    sim.set_tracer(ports)
    for zone in (0, 1):
        m[0xC06B] = zone
        tested = 0
        for pattern in range(28, 256, 2):
            if 44 <= pattern < 60:  # Player overlays, never static cells
                continue
            slot = m[0x8800 + zone * 128 + pattern // 2]
            if not slot:
                continue
            record = 0x8A00 + (slot - 1) * 32
            assert 0x8A00 <= record <= 0x9FE0
            ports.pixels = bytearray()
            cell = bytes([40, 90, pattern, 0, 48, 90, pattern + 1, 0])
            m[0xFB00:0xFB08] = cell
            regs[D], regs[E] = 0xFB, 8
            regs[SP], regs[PC] = 0xDFF0, 0xF840
            for _ in range(8000):
                if regs[PC] == 0xBEEF:
                    break
                sim.opcodes[m[regs[PC]]]()
            assert regs[PC] == 0xBEEF and regs[E] == 16, (
                zone,
                pattern,
                regs[E],
                regs[PC],
            )
            assert m[0xFB00:0xFB10] == bytes([40, 90, 22, 0, 48, 90, 23, 0]) + cell
            assert ports.pixels == m[record : record + 16], (
                zone,
                pattern,
                slot,
                hex(record),
                ports.pixels.hex(),
                hex(m.find(ports.pixels, 0x8000)),
            )
            assert m[0xEFB0:0xEFC0] == m[record + 16 : record + 32]
            tested += 1
        print("Static layers tested", zone, tested)
        assert tested > 10
    m[0:0x4000] = cart[0x40000:0x44000]
    source = Path(sys.argv[1]).read_bytes() if len(sys.argv) > 1 else None
    counts = [0, 0]
    for ptr in range(0x3D6D, 0x3EB5, 4):
        bank = m[ptr + 2]
        m[0x8000:0xC000] = cart[bank * 16384 : (bank + 1) * 16384]
        start = int.from_bytes(m[ptr : ptr + 2], "little")
        m[0xC136:0xC13C] = (
            b"\x00\x40" + (start + 2).to_bytes(2, "little") + m[start : start + 2]
        )
        n = int.from_bytes(m[start : start + 2], "little") // 4
        data = m[start + 2 : start + 2 + 4 * n]
        base = data[:n]
        detail = data[3 * n : 3 * n + min(128, n)]
        m[0xE760] = 1
        if source:
            raw = source[
                bank * 16384
                + start
                - 32768
                + 2 : bank * 16384
                + start
                - 32768
                + 2
                + 4 * n
            ]
            assert base == bytes(
                a | b | c for a, b, c in zip(raw[1::4], raw[2::4], raw[3::4])
            )
            for y in range(n):
                for x in range(8):
                    ink = sum((raw[4 * y + j] >> x & 1) << j for j in range(4))
                    if ink <= 1:
                        continue
                    active = y < len(detail) and detail[y] >> x & 1
                    colour = data[2 * n + y] >> 4 if active else data[2 * n + y] & 15
                    assert 0 < colour < 16
                    counts[0] += 1
                    counts[1] += colour == cart[blob + 0x1100 + ink]
        for mirror in (0, 32):
            ports.pixels = bytearray()
            m[0xC02F] = bank | mirror
            regs[SP], regs[PC] = 0xDFF0, 0xF740
            for _ in range(8000):
                if regs[PC] == 0xBEEF:
                    break
                sim.opcodes[m[regs[PC]]]()
            expected = base + detail
            if mirror:
                expected = bytes(int(f"{byte:08b}"[::-1], 2) for byte in expected)
            assert regs[PC] == 0xBEEF and ports.pixels == expected, (ptr, mirror)
            assert m[0xEF00 : 0xEF00 + n] == data[2 * n : 3 * n]
            assert m[0xE783] == min(n, 128)
    if source:
        print("Pose pixels and matching mapped inks", counts)


for mapper in ("ASCII8",):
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
 puts -nonewline $f [debug read_block VRAM 0x3810 16]
 puts -nonewline $f [debug read_block VRAM 0x3970 16]
 if {$t==300} {close $f; exit}
}
after time 6.2 {keymatrixdown 8 129}
after time 6.6 {keymatrixup 8 1}
after time 25 {close $f;exit}
""")
        run_openmsx(w, rom, script, mapper)
        assert (w / "cache").read_bytes() == read_page(rom.read_bytes(), 8)[:20480]
        raw = (w / "frames").read_bytes()
        assert len(raw) == 300 * 678
        flashes = set()
        objects = set()
        layers = 0
        mixed = 0
        for pos in range(0, len(raw), 678):
            frame = raw[pos : pos + 678]
            flashes.add(frame[4:6])
            sat = frame[6:134]
            colour = frame[134:646]
            for i in range(0, 128, 4):
                if sat[i] == 216:
                    break
                if sat[i + 2] in (22, 24, 26):
                    assert sat[i : i + 2] == sat[i + 8 : i + 10]
                    assert sat[i + 4 : i + 6] == sat[i + 12 : i + 14]
                    objects.add(sat[i + 10])
                if sat[i + 2] != 46:
                    continue
                assert sat[i : i + 2] == sat[i + 8 : i + 10] and sat[i + 10] == 2
                assert sat[i + 4 : i + 6] == sat[i + 12 : i + 14] and sat[i + 14] == 3
                assert sat[i + 6] == 47
                assert max(colour[4 * i : 4 * i + 8]) < 16
                base, overlay = frame[646:662], frame[662:]
                # Silhouette and outline can occupy disjoint bits.
                assert any(a or b for a, b in zip(base, overlay))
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
        print("Live object patterns", sorted(objects))
        assert len(objects) >= 2
        assert frame[0] > 0 and frame[2] >= 2 and mixed > 0
        assert flashes == {bytes(2), bytes([0x77, 7])}
