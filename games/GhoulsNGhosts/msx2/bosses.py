"""Exercise bank 0E boss dispatch in the eight documented encounters."""

from pathlib import Path
import os, sys, tempfile

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = Path(os.environ.get("GNG_VERIFY_DIR", root / "build/gng"))

expected = {
    2: {0x14, 0x16},
    5: {0x15, 0x17},
    7: {0x32, 0x33},
    8: {0x24, 0x25},
    10: {0x34},
    11: {0x27, 0x28, 0x29, 0x2A},
    14: set(range(0x2B, 0x32)),
    15: {0x3A, 0x3B},
}
for mapper in ("ASCII8",):
    for suffix in ("-s5",):
        for zone, types in expected.items():
            with tempfile.TemporaryDirectory() as work:
                w = Path(work)
                tcl = w / "boss.tcl"
                tcl.write_text(f"set w {{{w}}}\nset zone {zone}\n" + r"""
set throttle off
set once 0
set seen {}
debug set_bp 0x4414 {!$once && [debug read memory 0]==195} {
 set once 1
 debug write memory 0xc06b $zone
}
debug set_bp 0x091a {$once && [debug read memory 0xe707]==14 && [reg IX]>=0xc300 && [reg IX]<0xc800} {
 dict set seen [debug read memory [reg IX]] 1
}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}
after time 20 {
 set f [open "$w/result" w]
 puts $f "[debug read memory 0xe748] [dict keys $seen]"
 close $f
 exit
}
""")
                run_openmsx(
                    w, out / ("gng-" + mapper.lower() + suffix + ".rom"), tcl, mapper
                )
                misses, *actual = map(int, (w / "result").read_text().split())
                print(
                    mapper,
                    suffix,
                    zone,
                    misses,
                    actual,
                    types - set(actual),
                    flush=True,
                )
                assert misses == 0 and types.issubset(actual)
