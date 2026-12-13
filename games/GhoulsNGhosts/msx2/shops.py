"""Force the two shop entries and select equipment with the keyboard."""

from pathlib import Path
import tempfile, sys

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = root / "build/gng"
for mapper in ("ASCII16", "ASCII8"):
    for mode in ("s5", "s4"):
        name = f"gng-{mapper.lower()}-{mode}"
        with tempfile.TemporaryDirectory() as work:
            w = Path(work)
            script = w / "shops.tcl"
            script.write_text("set f [open {" + str(w / "states") + "} w]\n" + r"""
set throttle off
set t 0
set wait 0
proc log {s} {
 global f t
 puts $f "$s $t [debug read {VDP regs} 0] [debug read memory 0xe760] [debug read memory 0xe748] [binary encode hex [debug read_block memory 0xc041 13]]"
 flush $f
}
debug set_bp 0x1984 {[debug read memory 0]==195} {
 incr t
 if {$t==60} {log enter; reg PC 0x6541}
 if {$t==90} {log back; reg PC 0x678a}
 if {$t==120} {log done; exit}
}
foreach addr {0x65df 0x67ec} {
 debug set_bp $addr {} {
  if {[incr wait]==30} {log menu; keymatrixdown 8 1; after time 0.1 {keymatrixup 8 1}}
 }
}
debug set_bp 0x66bd {} {log return;set wait 0}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}
after time 40 {log timeout;exit}
""")
            run_openmsx(w, out / (name + ".rom"), script, mapper)
            rows = [r.split() for r in (w / "states").read_text().splitlines()]
            print(name, "shops", [r[:5] for r in rows], flush=True)
            assert [r[0] for r in rows] == [
                "enter",
                "menu",
                "return",
                "back",
                "menu",
                "return",
                "done",
            ]
            for event, tick, vdp, active, miss, items in rows:
                bitmap = mode == "s5" and event != "menu"
                assert (vdp, active, miss) == (
                    "6" if bitmap else "4",
                    str(int(bitmap)),
                    "0",
                )
                assert bytes.fromhex(items)[1] == int(
                    int(tick) > 60 or event == "return"
                )
