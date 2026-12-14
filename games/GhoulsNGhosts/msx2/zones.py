"""Contrôle injecté au même PC que tests/trace.patch de SMS Plus GX."""

from pathlib import Path
import sys, tempfile

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx
from check_wide import check_view

out = root / "build/gng"
mapper = sys.argv[2] if len(sys.argv) > 2 else "ASCII16"
suffix = sys.argv[3] if len(sys.argv) > 3 else ""
assert suffix in ("", "-s4", "-s5")
folder = out / ("zones-" + mapper + suffix)
folder.mkdir(exist_ok=True)
wide = mapper == "ASCII8" and suffix == "-s5"
scroll = "--scroll" in sys.argv
assert wide or not scroll
# Stop on RET after R#2 publication. At the SAT hook the next column may
# already be dirty and will only be drawn at the next presentation.
publish = 0
if wide:
    line = next(
        r for r in (out / "wide.map").read_text().splitlines() if r.startswith("set14 ")
    )
    publish = int(line.split("$")[1].split()[0], 16) - 1
    assert (out / "wide.bin").read_bytes()[publish - 0x8000] == 0xC9
for zone in ((3, 6, 12, 20) if scroll else range(22)):
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        tcl = w / "zone.tcl"
        tcl.write_text(
            f"set w {{{w}}}\nset zone {zone}\nset publish {publish}\nset scroll {int(scroll)}\n"
            + r"""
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

set views 0
set last -1
if {$publish} {
debug set_bp $publish {[debug read memory 0xe707]==32 && $dumped && $zone>=2 && [debug read memory 0xe74b]==$zone && $views<24} {
 set xy [debug read_block memory 0xe705 2]
 set page [expr {([debug read {VDP regs} 2] >> 5) & 3}]
 if {$page>=2 && $page<=3 && $xy ne $last} {
  set last $xy
  set f [open "$w/view$views" wb]
  puts -nonewline $f $xy
  puts -nonewline $f [debug read_block memory 0xe000 1792]
  puts -nonewline $f [debug read_block VRAM [expr {32768*$page}] 25600]
  close $f
  incr views
 }
}
}
if {$scroll} {after time 10 {keymatrixdown 8 128}}
after time [expr {$scroll ? 21 : 13}] {
 set f [open "$w/result" w]
 puts $f "[debug read memory 0xc06b] [debug read memory 0xe748] [debug read {VDP regs} 1] [debug read {VDP regs} 0]"
 close $f

 exit
}
"""
        )
        run_openmsx(w, out / ("gng-" + mapper.lower() + suffix + ".rom"), tcl, mapper)
        if wide and zone >= 2:
            cart = (out / "gng-ascii8-s5.rom").read_bytes()
            views = list(w.glob("view*"))
            assert views, zone
            if scroll and zone != 20:
                assert len(views) >= 4, zone
            for v in views:
                errors = check_view(cart, zone, v.read_bytes())
                assert not errors, (zone, v.name, len(errors), errors[:1])
            print(zone, len(views), "VRAM views OK", flush=True)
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
