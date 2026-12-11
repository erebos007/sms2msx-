"""Exercise the stand-alone runtime on two timing profiles under openMSX."""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

rom = Path(sys.argv[1]).resolve()
hz = int(sys.argv[2])
video = int(sys.argv[3]) if len(sys.argv) > 3 else 0
mapper = sys.argv[4] if len(sys.argv) > 4 else None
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
proc pixel_rows {{}} {{
    set cells {{}}
    for {{set row 0}} {{$row<8}} {{incr row}} {{
        if {{{video}==4}} {{
            lappend cells [debug read VRAM [expr {{0x2008+$row}}]]
        }} elseif {{{video}==5}} {{
            for {{set col 0}} {{$col<4}} {{incr col}} {{
                lappend cells [debug read VRAM [expr {{(8+$row)*128+4+$col}}]]
            }}
        }}
    }}
    return [lsort -unique -integer $cells]
}}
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
    if {{$n in {{6 19 24}}}} {{
        puts $f [string trim "$n [b {address("demo_held")}] [b {address("demo_edges")}] [debug read "PSG regs" 0] [pixel_rows]"]
    }}
    if {{$n==99}} {{
        puts $f "cadence [w {address("demo_ticks")}] [expr {{([b 0xfc9e]-$start)&255}}]"
        if {{{video}==5}} {{
            puts $f "rle [binary encode hex [debug read_block VRAM 0x1000 7]] [binary encode hex [debug read_block VRAM 0x11000 7]]"
        }}
        close $f
        exit
    }}
}}
after time 12 {{close $f; exit}}
""")
    env = dict(os.environ, OPENMSX_USER_DATA=str(work), SDL_AUDIODRIVER="dummy")
    options = ["-romtype", mapper] if mapper else []
    subprocess.run(["xvfb-run", "-a", "openmsx", "-machine", "C-BIOS_MSX2_64K",
                    "-cart", str(rom), *options, "-script", str(script)], env=env, check=True, timeout=30)
    rows = out.read_text().splitlines()
    expected = ["6 31 31 100", "19 32 63 200", "24 0 63 200"]
    if video:
        colors = (241, 97, 97) if video == 4 else (255, 102, 102)
        expected = [f"{row} {color}" for row, color in zip(expected, colors)]
    assert len(rows) == (5 if video == 5 else 4) and rows[:3] == expected, rows
    if video == 5:
        assert rows[4] == "rle 11223366666666 11223366666666", rows
    _, ticks, vblanks = rows[3].split()
    assert int(vblanks) >= 102, rows
    assert int(ticks) == int(vblanks) * 60 // hz, rows
    picture = f", SCREEN {video} VRAM" if video else ""
    print(f"{hz} Hz: input and PSG{picture} OK; {ticks} ticks, 100 renders, {vblanks} VBlanks")
