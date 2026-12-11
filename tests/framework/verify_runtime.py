"""Exercise the stand-alone runtime on two timing profiles under openMSX."""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

rom = Path(sys.argv[1]).resolve()
hz = int(sys.argv[2])
layout = rom.with_suffix(".map").read_text()


def address(name):
    return int(re.search(rf"^{name}\s*= \$([a-fA-F0-9]+)", layout, re.M)[1], 16)


with tempfile.TemporaryDirectory() as work:
    work = Path(work)
    if os.getenv("OPENMSX_USER_DATA"):
        (work / "machines").symlink_to(Path(os.environ["OPENMSX_USER_DATA"]) / "machines")
    out = work / "result.txt"
    script = work / "test.tcl"
    script.write_text(f"""
set throttle off
set f [open {out} w]
proc b address {{debug read memory $address}}
proc w address {{expr {{[b $address]+256*[b [expr {{$address+1}}]]}}}}
debug set_bp {address("sms2msx_clock_init")} {{}} {{
    set r9 [debug read "VDP regs" 9]
    debug write "VDP regs" 9 [expr {{($r9 & 253) | {2 if hz == 50 else 0}}}]
    set start [b 0xfc9e]
}}
debug set_bp {address("sms2msx_game_present")} {{}} {{
    set n [w {address("demo_frames")}]
    if {{$n==5}} {{keymatrixdown 8 241}}
    if {{$n==12}} {{keymatrixup 8 241}}
    if {{$n==16}} {{keymatrixdown 4 8}}
    if {{$n==23}} {{keymatrixup 4 8}}
    if {{$n in {{6 17 24}}}} {{
        puts $f "$n [b {address("demo_held")}] [b {address("demo_edges")}] [debug read "PSG regs" 0]"
    }}
    if {{$n==99}} {{
        puts $f "cadence [w {address("demo_ticks")}] [expr {{([b 0xfc9e]-$start)&255}}]"
        close $f
        exit
    }}
}}
after time 12 {{close $f; exit}}
""")
    env = dict(os.environ, OPENMSX_USER_DATA=str(work), SDL_AUDIODRIVER="dummy")
    subprocess.run(["xvfb-run", "-a", "openmsx", "-machine", "C-BIOS_MSX2_64K",
                    "-cart", str(rom), "-script", str(script)], env=env, check=True, timeout=30)
    rows = out.read_text().splitlines()
    assert len(rows) == 4 and rows[:3] == ["6 31 31 100", "17 32 63 200", "24 0 63 200"], rows
    _, ticks, vblanks = rows[3].split()
    assert int(vblanks) >= 102, rows
    assert int(ticks) == int(vblanks) * 60 // hz, rows
    print(f"{hz} Hz: input and PSG OK; {ticks} ticks, 100 renders, {vblanks} VBlanks")
