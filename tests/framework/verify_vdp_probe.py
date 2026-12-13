"""Measure four V9938 techniques on a synthetic scene. No game assets required."""

from pathlib import Path
import re
import subprocess
import tempfile
from PIL import Image
from openmsx_session import run_openmsx

with tempfile.TemporaryDirectory() as work:
    w = Path(work)
    asm = w / "probe.asm"
    asm.write_bytes(Path(__file__).with_name("vdp_probe.asm").read_bytes())
    subprocess.run(["z88dk-z80asm", "-b", "-m", asm.name], cwd=w, check=True)
    rom = w / "probe.rom"
    asm.with_suffix(".bin").rename(rom)
    symbols = asm.with_suffix(".map").read_text()
    labels = ("cache_start", "cpu_start", "cpu_done")
    pcs = " ".join(
        "0x" + re.search(rf"^{name}\s*= \$([a-fA-F0-9]+)", symbols, re.M)[1]
        for name in labels
    )
    script = w / "probe.tcl"
    script.write_text(f"set w {{{w}}}\nset pcs {{{pcs}}}\n" + r"""
set maxframeskip 0
set minframeskip 0
set throttle on
set speed 500
set f [open "$w/times" w]
foreach pc $pcs {debug set_bp $pc {} {puts $f [machine_info time]}}
proc snap {i} {
 global w
 set v [open "$w/$i.bin" wb]
 puts -nonewline $v [debug read_block VRAM 0 131072]
 close $v
 screenshot -raw "$w/$i.png"
}
after time 7 {snap 1;debug write memory 0xc001 1}
after time 7.5 {snap 2;close $f;exit}
""")
    run_openmsx(w, rom, script)
    start, cpu, end = map(float, (w / "times").read_text().split())
    print(
        f"16x16, display off, HMMM incl. CE {(cpu-start)*1e6:.1f} us, CPU {(end-cpu)*1e6:.1f} us"
    )
    v = (w / "1.bin").read_bytes()
    assert len(v) == 131072 and v == (w / "2.bin").read_bytes()
    for pos in (98304, 69648, 69664):
        assert all(
            v[pos + y * 128 : pos + y * 128 + 8] == b"\x22" * 8 for y in range(16)
        )
    red, green, blue, magenta, white = (
        (255, 0, 0),
        (0, 255, 0),
        (0, 0, 255),
        (255, 0, 255),
        (255, 255, 255),
    )
    for i, bg, tile in [(1, red, green), (2, green, red)]:
        with Image.open(w / f"{i}.png") as raw:
            im = raw.convert("RGB")
        assert im.size == (320, 240)
        assert im.getpixel((40, 60)) == bg
        for x in (64, 96):
            assert im.crop((x, 56, x + 16, 72)).getcolors() == [(256, tile)]
        assert [im.getpixel((x, 65)) for x in (113, 117, 121)] == [blue, magenta, tile]
        assert im.crop((32, 119, 288, 120)).getcolors() == [(256, bg)]
        assert im.crop((32, 121, 288, 216)).getcolors() == [(256 * 95, white)]
        print(
            "palette, cache, OR and split OK, seam row",
            im.crop((32, 120, 288, 121)).getcolors(),
        )
