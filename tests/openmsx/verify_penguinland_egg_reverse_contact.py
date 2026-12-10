from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Verify SMS Egg_Roll and Egg_Carried collision paths")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# State, egg foot, camera Y, grounded, optional obstacle tile X/Y.
# Expected: egg X delta, player X delta, egg VX, player VX.
cases = (
    ((18, 300, 256, 1, 14, 36), (0, 0, 0, 0)),
    ((18, 300, 256, 1, 14, 4), (64, 64, 48, 128)),
    ((18, 44, 0, 1, -1, 0), (64, 0, 48, 128)),
    ((18, 300, 300, 1, 14, 36), (64, 64, 48, 128)),
    ((18, 300, 256, 0, -1, 0), (64, 0, 48, 128)),
    ((20, 300, 256, 0, -1, 0), (64, 64, 48, 128)),
    ((20, 300, 256, 0, 14, 36), (0, 0, 0, 128)),
    ((20, 300, 256, 0, 13, 35), (64, 64, 48, 128)),
    ((20, 300, 256, 0, 13, 37), (-64, 0, -48, 128)),
    ((18, 300, 256, 0, 13, 35), (0, 0, -64, 128)),
)

def check(mapper):
    rom = rom_dir / f"penguinland_level01_{mapper.lower()}.rom"
    layout = rom.with_suffix(".map").read_text()
    image = rom.read_bytes()
    def addr(symbol):
        return int(re.search(rf"^{symbol}\s*= \$([a-fA-F0-9]+)", layout, re.M)[1], 16) & 65535
    def bp(symbol, bank, body):
        a = addr(symbol)
        offset = bank * 16384 + a - 0x8000
        signature = image[offset:offset+10].hex()
        return f'debug set_bp {a} {{[binary encode hex [debug read_block memory {a} 10]] eq "{signature}"}} {{{body}}}'
    egg, player, evx, pvx, state, classes, scroll, on_egg = (
        addr(s) for s in ("_egg", "_penguin", "_pl_egg_vx_fp", "_pl_player_vx_fp",
            "_pl_preview_egg_state", "_level_classes", "_pl_player_scroll_px", "_pl_player_on_egg")
    )
    sequence = " ".join("{%s}" % " ".join(map(str, setup)) for setup, _ in cases)
    tcl = f"""
set throttle off
set cases {{{sequence}}}
set i 0
set armed 0
set out [open result.tsv w]
proc b address {{debug read memory $address}}
proc w {{address value}} {{debug write memory $address $value}}
proc put16 {{address value}} {{
    w $address [expr {{$value&255}}]
    w [expr {{$address+1}}] [expr {{($value>>8)&255}}]
}}
proc get16 address {{expr {{[b $address]+256*[b [expr {{$address+1}}]]}}}}
proc arm {{}} {{
    lassign [lindex $::cases $::i] state foot camera ground x y
    set ::armed 1
    put16 [expr {{[reg sp]+2}}] $foot
    put16 {player} 25600
    put16 {player+2} 0
    put16 {player+5} 284
    w {player+10} $ground
    put16 {egg+1} 25600
    put16 {egg+4} 0
    put16 {evx} 64
    put16 {pvx} 128
    put16 {scroll} $camera
    w {on_egg} 0
    w {state} $state
    foreach r {{3 4 5 35 36 37}} {{
        foreach c {{11 12 13 14 15}} {{w [expr {{{classes}+32*$r+$c}}] 0}}
    }}
    if {{$x>=0}} {{w [expr {{{classes}+32*$y+$x}}] 32}}
}}
proc sample {{}} {{
    if {{!$::armed}} return
    puts $::out "[get16 {egg+1}] [get16 {player}] [get16 {evx}] [get16 {pvx}]"
    set ::armed 0
    incr ::i
    if {{$::i==[llength $::cases]}} {{close $::out; exit 0}}
}}
{bp('_pl_egg_roll_x',6,'arm')}
{bp('ground_report',4,'sample')}
after time 12 {{close $out; exit 1}}
"""
    out = output / mapper
    out.mkdir(parents=True, exist_ok=True)
    script = out / "verify.tcl"
    script.write_text(tcl)
    with (out / "openmsx.log").open("w") as log:
        proc = subprocess.run(
            ["xvfb-run", "-a", "openmsx", "-machine", "C-BIOS_MSX2_64K", "-cart", str(rom),
             "-romtype", mapper, "-script", str(script)],
            cwd=out, stdout=log, stderr=subprocess.STDOUT,
            env=dict(os.environ, SDL_AUDIODRIVER="dummy"), timeout=25
        )
    assert proc.returncode == 0, (mapper, (out / "openmsx.log").read_text())
    actual = [tuple(map(int, row.split())) for row in (out / "result.tsv").read_text().splitlines()]
    expected = [(25600+dx, 25600+px, e&65535, p&65535) for _, (dx,px,e,p) in cases]
    assert actual == expected, (mapper, [(i,a,b) for i,(a,b) in enumerate(zip(actual,expected)) if a!=b])
    print(mapper, f"PASS {len(cases)} source-derived reverse egg contacts")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(check, ("ASCII8", "ASCII16")))