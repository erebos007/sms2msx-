"""Enter state 8 directly, then run the entire ending without intervention."""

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
            script = w / "ending.tcl"
            script.write_text("set f [open {" + str(w / "states") + "} w]\n" + r"""
set throttle off
set forced 0
set phase -1
debug set_bp 0xbb2f {[debug read memory 0xe707]==4 && [debug read memory 0xc031]!=$phase} {
 set phase [debug read memory 0xc031]
 puts $f "phase $phase [debug read memory 0xe748] [debug read {VDP regs} 0]"
}
debug set_bp 0x238 {[debug read memory 0]==195} {
 if {!$forced && [reg A]==2} {reg A 8;set forced 1}
 puts $f "state [reg A] [debug read memory 0xe748] [machine_info time]"
 if {$forced && [reg A]==0} {close $f; exit}
}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}
after time 260 {close $f;exit}
""")
            run_openmsx(w, out / (name + ".rom"), script, mapper)
            rows = [r.split() for r in (w / "states").read_text().splitlines()]
            states = [int(r[1]) for r in rows if r[0] == "state"]
            phases = [int(r[1]) for r in rows if r[0] == "phase"]
            print(name, "ending", states, len(phases), rows[-1][-1], flush=True)
            assert states == [0, 8, 6, 0]
            assert phases == [0, 1, 2, 3] + [4, 5] * 12 + [6, 7, 8]
            assert all(
                miss == "0" and (event != "phase" or value == "4")
                for event, _, miss, value in rows
            )
