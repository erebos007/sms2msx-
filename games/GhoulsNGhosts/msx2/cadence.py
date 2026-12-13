"""Measure calls to the original player routine 1984, with Right held."""

from pathlib import Path
import tempfile, sys

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = root / "build/gng"
reference = []
if len(sys.argv) > 1:
    for line in Path(sys.argv[1]).read_text().splitlines():
        if line.startswith("F "):
            frame = int(line.split()[1])
        if line.startswith("POS "):
            reference.append([frame] + line.split()[1:])
    assert len(reference) > 300
    print(
        "SMS steps in 300 frames",
        sum(row[0] - reference[0][0] < 300 for row in reference),
    )
for mapper in ["ASCII16", "ASCII8"]:
    for suffix in ("", "-s4", "-s5"):
        name = "gng-" + mapper.lower() + suffix
        with tempfile.TemporaryDirectory() as work:
            script = Path(work) / "walk.tcl"
            script.write_text(
                "set f [open {" + str(out / (name + ".walk")) + "} w]\n" + r"""
set throttle off
proc b {a} { debug read memory $a }
proc w {a} {expr {[b $a]+256*[b [expr {$a+1}]]}}
debug set_bp 0x1984 {[b 0] == 195 && [b 0xc300]<10} {
 puts $f "[machine_info time] [w 0xc306] [w 0xc309] [b 0xc12f] [b 0xc130] [b 0xc06c] [b 0xc318] [w 0xc05e] [w 0xe762] [b 0xe76a] [b 0xe76b] [b 0xe76d] [b 0xe749] [b 0xe772] [b 0xe773]"
}
set started 0
debug set_bp 0xb7a9 {!$started && [b 0xe707]==9 && [b 0xc049]==90} {
 set started 1
 keymatrixdown 8 129
 after time 0.4 {keymatrixup 8 1}
}
after time 18.5 {close $f; exit}
"""
            )
            run_openmsx(Path(work), out / (name + ".rom"), script, mapper)
        rows = [
            line.split() for line in (out / (name + ".walk")).read_text().splitlines()
        ]
        steps = [row for row in rows if float(row[0]) - float(rows[0][0]) < 5]
        assert len(steps) > 150 and steps[0][1:5] == ["128", "3040", "8", "0"]
        if suffix:
            assert len(steps) > 270 and int(steps[-1][13]) > 0
        delta = (
            max(abs(int(row[7]) - int(row[8])) for row in steps)
            if suffix == "-s5"
            else None
        )
        if suffix == "-s5":
            assert delta <= 12 and len(steps) >= 290, (name, delta, len(steps))
            assert int(steps[-1][9]) > 0, "No page swap observed"
        identical = next(
            (i for i, (r, t) in enumerate(zip(steps, reference)) if r[1:7] != t[1:]),
            min(len(steps), len(reference)),
        )
        if reference and suffix:
            assert identical == len(steps), (name, identical, "use ref-130.log")
        print(
            name,
            "updates",
            len(steps),
            "initial match",
            identical,
            "skips",
            steps[-1][13],
            "max camera delta",
            delta,
            flush=True,
        )
