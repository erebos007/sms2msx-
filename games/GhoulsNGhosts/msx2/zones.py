"""Contrôle injecté au même PC que tests/trace.patch de SMS Plus GX."""

from pathlib import Path
import sys, tempfile

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = root / "build/gng"
mapper = sys.argv[2] if len(sys.argv) > 2 else "ASCII16"
folder = out / ("zones-" + mapper)
folder.mkdir(exist_ok=True)
for zone in range(22):
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        tcl = w / "zone.tcl"
        tcl.write_text(f"set w {{{w}}}\nset zone {zone}\n" + r"""
set throttle off
set once 0
set dumped 0
debug set_bp 0x4414 {(!$once) && ([debug read memory 0] == 195)} {
 set once 1
 debug write memory 0xc06b $zone
}
debug set_bp 0x448d {$once && !$dumped} {
 set dumped 1
 set f [open "$w/ram" wb]
 puts -nonewline $f [debug read_block memory 0xd500 2304]
 puts -nonewline $f [debug read_block memory 0xc2c0 32]
 close $f
}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}
after time 12.6 {set speed 200; set maxframeskip 0; set throttle on}
after time 13 {
 set f [open "$w/result" w]
 puts $f "[debug read memory 0xc06b] [debug read memory 0xe748] [debug read {VDP regs} 1]"
 close $f
 screenshot -raw "$w/zone.png"
 exit
}
""")
        run_openmsx(w, out / ("gng-" + mapper.lower() + ".rom"), tcl, mapper)
        src = Path(sys.argv[1]) / f"{zone:02d}"
        expected = b"".join(
            (src / (name + ".bin")).read_bytes()
            for name in ["metatiles", "terrain", "palette"]
        )
        assert (w / "ram").read_bytes() == expected, zone
        (folder / f"{zone}.png").write_bytes((w / "zone.png").read_bytes())
        result = (w / "result").read_text().strip()
        print(zone, "2336 bytes OK", result, flush=True)
        assert result == f"{zone} 0 96"
