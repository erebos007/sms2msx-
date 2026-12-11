"""Confirm a pulse wholly inside a VBlank without a simulation tick."""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

rom = Path(sys.argv[1]).resolve()
layout = rom.with_suffix(".map").read_text()


def address(name):
    return int(re.search(rf"^{name}\s*= \$([a-fA-F0-9]+)", layout, re.M)[1], 16)


with tempfile.TemporaryDirectory() as work:
    work = Path(work)
    if os.getenv("OPENMSX_USER_DATA"):
        (work / "machines").symlink_to(Path(os.environ["OPENMSX_USER_DATA"]) / "machines")
    out = work / "input.txt"
    script = work / "input.tcl"
    script.write_text(f"""
set throttle off
set f [open {out} w]
set probe_samples -1
set probe_ticks 0
debug set_bp {address("sms2msx_clock_init")} {{}} {{
    debug write "VDP regs" 9 [expr {{[debug read "VDP regs" 9] & 253}}]
    set probe_samples 0
}}
debug set_bp {address("sms2msx_input_sample")} {{}} {{
    if {{$probe_samples<0}} {{return}}
    incr probe_samples
    if {{$probe_samples==1}} {{keymatrixdown 4 8}}
    if {{$probe_samples==2}} {{keymatrixup 4 8}}
}}
debug set_bp {address("sms2msx_game_tick")} {{}} {{
    if {{$probe_samples<0}} {{return}}
    puts $f "$probe_samples [reg A] [reg B]"
    incr probe_ticks
    if {{$probe_ticks==2}} {{close $f; exit}}
}}
after time 12 {{close $f; exit}}
""")
    env = dict(os.environ, OPENMSX_USER_DATA=str(work), SDL_AUDIODRIVER="dummy")
    subprocess.run(["xvfb-run", "-a", "openmsx", "-machine", "C-BIOS_MSX2_64K",
                    "-cart", str(rom), "-script", str(script)], env=env, check=True, timeout=30)
    assert out.read_text().splitlines() == ["2 0 32", "4 0 0"], out.read_text()
    print("30/60 Hz: released N edge retained across the skipped tick and consumed once")
