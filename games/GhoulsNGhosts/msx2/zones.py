"""Contrôle injecté au même PC que tests/trace.patch de SMS Plus GX."""

from pathlib import Path
import sys, tempfile

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = root / "build/gng"
mapper = sys.argv[2] if len(sys.argv) > 2 else "ASCII16"
suffix = sys.argv[3] if len(sys.argv) > 3 else ""
assert suffix in ("", "-s4", "-s5")
folder = out / ("zones-" + mapper + suffix)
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

after time 13 {
 set f [open "$w/result" w]
 puts $f "[debug read memory 0xc06b] [debug read memory 0xe748] [debug read {VDP regs} 1] [debug read {VDP regs} 0]"
 close $f

 exit
}
""")
        run_openmsx(w, out / ("gng-" + mapper.lower() + suffix + ".rom"), tcl, mapper)
        src = Path(sys.argv[1]) / f"{zone:02d}"
        expected = b"".join(
            (src / (name + ".bin")).read_bytes()
            for name in ["metatiles", "terrain", "palette"]
        )
        assert (w / "ram").read_bytes() == expected, zone

        result = (w / "result").read_text().strip()
        print(zone, "2336 bytes OK", result, flush=True)
        expected_mode = (
            6 if (mapper == "ASCII8" or zone in (0, 1)) and suffix == "-s5" else 4
        )
        assert (
            result
            == f"{zone} 0 {98 if mapper=='ASCII8' and suffix=='-s5' else 96} {expected_mode}"
        )
