"""Natural first game, two respawns, game over, title and second game."""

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
            script = w / "life.tcl"
            script.write_text("set f [open {" + str(w / "states") + "} w]\n" + r"""
set throttle off
set titles 0
set games 0
debug set_bp 0x238 {[debug read memory 0]==195} {
 set state [reg A]
 if {$state==0} {incr titles}
 puts $f "$state [debug read memory 0xe748]"
 flush $f
}
debug set_bp 0xb7a9 {$titles==2} {
 incr titles
 keymatrixdown 8 1
 after time 0.4 {keymatrixup 8 1}
}
debug set_bp 0x1984 {$titles==3} {
 if {[incr games]==50} {
 puts $f "mode [debug read {VDP regs} 0]"
 close $f
 exit
 }
}
after time 6.2 {keymatrixdown 8 129}
after time 6.6 {keymatrixup 8 1}
after time 115 {close $f; exit}
""")
            run_openmsx(w, out / (name + ".rom"), script, mapper)
            rows = (w / "states").read_text().splitlines()
            print(name, rows, flush=True)
            assert rows == [
                f"{i} 0" for i in [0, 2, 3, 5, 2, 3, 5, 2, 3, 5, 6, 0, 2, 3]
            ] + [f"mode {6 if mode=='s5' else 4}"]
