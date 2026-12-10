from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Check SMS 1625h falling egg contacts")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# World Y, fraction, VY, scroll, player top, player X, support.
# Result: world Y, fraction, VY, egg state, fall count, cue count, victory.
cases = (
    ((256, 32, -128, 192, 100, 80, 0), (255, 160, -64, 19, 3, 0, 0)),
    ((300, 0, 1760, 256, 100, 80, 0), (306, 224, 1792, 19, 9, 0, 0)),
    ((286, 0, 0, 256, 284, 92, 0), (272, 0, 0, 20, 3, 1, 0)),
    ((300, 0, 0, 256, 284, 92, 0), (300, 0, 64, 19, 3, 0, 0)),
    ((286, 0, 0, 224, 28, 92, 0), (286, 0, 64, 19, 3, 0, 0)),
    ((288, 0, 0, 256, 100, 80, 1), (288, 0, 64, 18, 3, 1, 0)),
    ((968, 0, 0, 784, 100, 80, 0), (960, 0, 64, 18, 3, 0, 1)),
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
        condition = f'[binary encode hex [debug read_block memory {a} 10]] eq "{image[offset:offset+10].hex()}"' if bank else ""
        return f"debug set_bp {a} {{{condition}}} {{{body}}}"
    egg, player, ey, eyfp, vy, evx, state, classes, ground, falls, won, lost, marker = (
        addr(s) for s in ("_egg", "_penguin", "_pl_preview_egg_world_y", "_pl_preview_egg_world_y_fp",
            "_pl_preview_egg_vy_fp", "_pl_egg_vx_fp", "_pl_preview_egg_state", "_level_classes",
            "_pl_preview_egg_grounded", "_pl_preview_egg_falls", "_pl_preview_round_won",
            "_pl_preview_round_lost", "_pl_preview_egg_marker_screen_y")
    )
    sequence = " ".join("{%s}" % " ".join(map(str, setup)) for setup, _ in cases)
    tcl = f"""
set throttle off
set cases {{{sequence}}}
set i 0
set armed 0
set cues 0
set out [open result.tsv w]
proc b address {{debug read memory $address}}
proc w {{address value}} {{debug write memory $address $value}}
proc put16 {{address value}} {{
    w $address [expr {{$value&255}}]
    w [expr {{$address+1}}] [expr {{($value>>8)&255}}]
}}
proc get16 address {{expr {{[b $address]+256*[b [expr {{$address+1}}]]}}}}
proc arm {{}} {{
    lassign [lindex $::cases $::i] y frac speed scroll top x support
    set ::armed 1
    set ::cues 0
    put16 [expr {{[reg sp]+2}}] $scroll
    put16 {player+1} $x
    put16 {player+5} $top
    w {egg} 19
    put16 {egg+1} 25600
    put16 {ey} $y
    w {eyfp} $frac
    put16 {eyfp+1} $y
    w {eyfp+3} 0
    put16 {vy} $speed
    put16 {evx} 0
    w {ground} 0
    w {falls} 3
    w {won} 0
    w {lost} 0
    w {marker} 120
    w {addr('_pl_level_rock')+3} 0
    for {{set r [expr {{($y>>3)-2}}]}} {{$r<=[expr {{($y>>3)+1}}] && $r<110}} {{incr r}} {{
        for {{set c 8}} {{$c<=15}} {{incr c}} {{w [expr {{{classes}+32*$r+$c}}] 0}}
    }}
    if {{$support}} {{w [expr {{{classes}+32*($y>>3)+12}}] 32}}
}}
proc sample {{}} {{
    if {{!$::armed}} return
    puts $::out "[get16 {ey}] [b {eyfp}] [get16 {vy}] [b {state}] [b {falls}] $::cues [b {won}]"
    set ::armed 0
    incr ::i
    if {{$::i==[llength $::cases]}} {{close $::out; exit 0}}
}}
{bp('service_egg',0,f'w {state} 19')}
{bp('_pl_preview_egg_tick',4,'arm')}
{bp('pl_psg_request',0,'if {$::armed && [reg a]==141} {incr ::cues}')}
{bp('service_blocks',0,'sample')}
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
    expected = [(y,f,v&65535,s,dist,cue,w) for _, (y,f,v,s,dist,cue,w) in cases]
    assert actual == expected, (mapper, [(i,a,b) for i,(a,b) in enumerate(zip(actual,expected)) if a!=b])
    print(mapper, f"PASS {len(cases)} falling egg cases")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(check, ("ASCII8", "ASCII16")))