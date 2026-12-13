"""Rejeu naturel avec le profil C-BIOS du framework, sans écriture mémoire."""

import sys
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = root / "build/gng"
for mapper in ("ASCII16", "ASCII8"):
    name = "gng-" + mapper.lower()
    folder = out / name
    folder.mkdir(exist_ok=True)
    tcl = folder / "session.tcl"
    tcl.write_text("set dest {" + str(folder) + "}\n" + r"""
set maxframeskip 0
set minframeskip 0
set throttle on
set speed 600
set f [open "$dest/check.txt" w]
proc b {a} { debug read memory $a }
proc snap {t} {
 global f dest
 set regs [binary encode hex [debug read_block "PSG regs" 0 11]]
 puts $f "$t [b 0xc06b] [b 0xc129] [b 0xc300] [b 0xc306] [b 0xc309] [b 0xc13f] [b 0xe73b] [b 0xe748] [b 0xe749] [debug read {VDP regs} 1] [debug read VRAM 0x1e00] $regs"
 flush $f
 if {$t in {6 8 12 13 14 16}} { screenshot -raw "$dest/$t.png" }
}
foreach t {6 6.4 8 11.5 12 12.3 12.6 13 13.4 14 14.5 15 16 17 18} {
 after time $t [list snap $t]
}
foreach {t row mask duration} {
 6.2 8 1 0.4
 11.4 8 128 6
 12.1 4 8 0.4
 12.8 8 1 0.6
 14.1 4 32 0.2
 15.1 4 32 0.2
} {
 after time $t [list keymatrixdown $row $mask]
 after time [expr {$t+$duration}] [list keymatrixup $row $mask]
}
after time 18.1 {close $f; exit}
""")
    with tempfile.TemporaryDirectory() as work:
        run_openmsx(Path(work), out / (name + ".rom"), tcl, mapper)
    rows = [line.split() for line in (folder / "check.txt").read_text().splitlines()]
    d = {float(t): list(map(int, values[:-1])) for t, *values in rows}
    # zone, held, state, X, Y, pause, IRQ, directory misses, extra VBlanks,
    # VDP R1, sprite Y. Pressing N must never leak unrelated direction bits.
    assert d[6.4][1] == 16 and d[12][1] == 8
    assert d[12.3][1:3] == [40, 1] and d[12.6][4] < d[12][4]
    assert d[13][1] == 24 and d[14][3] > d[12][3]
    assert d[14.5][5] == d[15][5] == 128 and d[16][5] == 0
    assert d[14.5][3:5] == d[15][3:5]
    assert all(v[0] == v[7] == 0 and v[9] == 96 for v in d.values())
    assert d[12][10] != 216 and d[18][1] == 0
    assert len({row[-1] for row in rows}) > 5
    ticks = (d[14][6] - d[12][6]) % 256
    assert 105 <= ticks <= 121
    print(
        mapper,
        "input, motion, pause, sprites, PSG OK;",
        ticks,
        "IRQs over 2 s;",
        d[18][8],
        "extra VBlanks through 18 s",
    )
