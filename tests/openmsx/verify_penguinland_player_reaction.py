from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Check SMS Penguin_Push/Dazed/Hit reactions in openMSX")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# State, Y, signed VY, facing, stun, obstacle, previous trigger, timer.
# Expected state, pose, X, Y, VY, stun, timer, grounded.
cases = (
    ((10, 80, 0, 1, 2, 0, 0, 20), (11, 33, 100, 80, 0, 2, 0, 0)),
    ((10, 80, 0, 0, 0, 0, 0, 20), (11, 34, 100, 80, 0, 0, 0, 0)),
    ((11, 200, 0, 1, 0, 0, 0, 20), (11, 33, 100, 200, 32, 0, 19, 0)),
    ((11, 80, 128, 1, 0, 3, 0, 20), (11, 33, 100, 80, 128, 0, 19, 0)),
    ((11, 80, 256, 1, 2, 0, 0, 20), (11, 33, 100, 80, 256, 1, 19, 0)),
    ((11, 80, -256, 1, 0, 0, 1, 20), (11, 33, 100, 79, -112, 0, 19, 0)),
    ((11, 80, -256, 1, 0, 0, 0, 20), (11, 33, 100, 79, -224, 0, 19, 0)),
    ((8, 80, 0, 1, 0, 1, 0, 20), (9, 33, 100, 80, 0, 0, 0, 1)),
    ((8, 80, 0, 1, 0, 2, 0, 20), (9, 33, 100, 80, 0, 0, 0, 1)),
    ((8, 80, 0, 1, 0, 0, 0, 20), (8, 39, 101, 80, 0, 0, 19, 1)),
    ((9, 80, 0, 1, 0, 0, 0, 1), (0, 0, 100, 80, 0, 0, 0, 1)),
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
    player, vx, vy, stun, face, push, timer, pose, classes, trig, prev = (
        addr(s) for s in ("_penguin", "_pl_player_vx_fp", "_pl_player_vy_fp", "_pl_onegg_stun",
          "_player_facing_right", "push_state", "push_timer", "_pl_player_reaction_frame",
          "_level_classes", "_input_trig", "_previous_trigger")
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
    lassign [lindex $::cases $::i] state y speed facing stun obstacle last timer
    set ::armed 1
    put16 [expr {{[reg sp]+2}}] 0
    put16 {player} 25600
    put16 {player+2} 0
    w {player+4} 0
    put16 {player+5} $y
    w {player+7} 0
    w {player+10} [expr {{$state==8 || $state==9}}]
    put16 {vx} 256
    put16 {vy} $speed
    w {stun} $stun
    w {face} $facing
    w {push} $state
    w {pose} [expr {{$state==8 ? 39 : 33}}]
    w {timer} $timer
    w {trig} 0
    w {prev} $last
    w {addr('_pl_preview_egg_x')} 240
    foreach xy {{{classes+32*10+14} {classes+32*11+14} {classes+32*12+13}}} {{w $xy 0}}
    if {{$obstacle==1}} {{w {classes+32*10+14} 32}}
    if {{$obstacle==2}} {{w {classes+32*11+14} 32}}
    if {{$obstacle==3}} {{w {classes+32*12+13} 32}}
}}
proc sample {{}} {{
    if {{!$::armed}} return
    puts $::out "[b {push}] [b {pose}] [b {player+1}] [get16 {player+5}] [get16 {vy}] [b {stun}] [b {timer}] [b {player+10}]"
    set ::armed 0
    incr ::i
    if {{$::i==[llength $::cases]}} {{close $::out; exit 0}}
}}
{bp('_pl_level_gangow_player_tick',7,'arm')}
{bp('busy',7,'sample')}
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
    expected = [(s,p,x,y,v&65535,st,t,g) for _, (s,p,x,y,v,st,t,g) in cases]
    assert actual == expected, (mapper, [(i,a,b) for i,(a,b) in enumerate(zip(actual,expected)) if a!=b])
    print(mapper, f"PASS {len(cases)} SMS reaction cases")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(check, ("ASCII8", "ASCII16")))