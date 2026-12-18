"""Release a full charge under openMSX and read the actual V9938 colour table."""

from pathlib import Path
import sys
import tempfile

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

ROM = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else root / "build/gng/gng-ascii8-s5.rom"
SCRIPT = r"""
set throttle off
set tick 0
set f [open trace w]
proc b {addr} {debug read memory $addr}
debug set_bp 0x1984 {[b 0]==195} {
    incr tick
    if {$tick==1} {keymatrixup 8 128}
    if {$tick==8} {
        debug write memory 0xc045 $spell
        keymatrixdown 8 1
    }
    if {$tick==94} {
        puts $f "charge [b 0xc048]"
        keymatrixup 8 1
    }
    if {$tick==115} {
        puts $f "return [binary encode hex [debug read_block {VDP palette} 6 2]]"
        close $f
        exit
    }
}
debug set_bp 0x0bba {$tick>0 && [b 0]==195} {
    puts $f "cast [machine_info time] [b 0xc316] [b 0xe78e] [binary encode hex [debug read_block VRAM 0x1e00 128]] [binary encode hex [debug read_block VRAM 0x1c00 512]] [binary encode hex [debug read_block {VDP palette} 6 2]]"
}
after time 6.2 {keymatrixdown 8 129}
after time 6.6 {keymatrixup 8 1}
after time 25 {close $f; exit}
"""


def check(spell):
    with tempfile.TemporaryDirectory() as work:
        script = Path(work) / "cast.tcl"
        script.write_text(
            f"set spell {spell}\n"
            + SCRIPT.replace("open trace", f"open {{{work}/trace}}")
        )
        run_openmsx(Path(work), ROM, script, "ASCII8")
        lines = (Path(work) / "trace").read_text().splitlines()
    assert lines[0] == "charge 64" and lines[-1] == "return 0500"
    frames = [line.split() for line in lines[1:-1]]
    assert all(f[0] == "cast" and int(f[2]) & 127 == 75 + spell for f in frames)
    duration = float(frames[-1][1]) - float(frames[0][1])
    assert abs(duration * 60 - (len(frames) - 1)) < 5, (spell, duration)
    phases = set()
    for _, _, _, active, attrs, colours, blue in frames[4:]:
        assert active == "1", (spell, active)
        sat, sct = bytes.fromhex(attrs), bytes.fromhex(colours)
        rows = {}
        for j in range(32):
            if sat[4 * j] == 216:
                break
            pattern = sat[4 * j + 2]
            # The staged renderer selects either dedicated player bank.
            # Compare the same player-relative pattern numbers as before.
            if sat[2] in (128, 192) and pattern >= 128:
                pattern &= 63
            if pattern < 16 or 44 <= pattern < 60:
                rows[pattern] = sct[j * 16 : j * 16 + 16]
        if rows:
            phases.add(tuple(sorted(rows.items())))
    assert len(phases) >= (3, 2, 3, 1, 2, 3)[spell], (spell, len(phases))
    if spell in (2, 5):
        assert any(f[-1] == "0707" for f in frames)
    print(
        f"Pose {75+spell}: {len(frames)} updates, {duration:.3f}s, {len(phases)} colour states"
    )


if __name__ == "__main__":
    for spell in range(6):
        check(spell)
