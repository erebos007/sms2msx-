from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Verify SMS bonus reveal, point pickup, sound and score")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# State, SMS kind, X, Y, timer. Result: state, Y, timer, time, marker,
# jump flag, award (middle BCD byte), and number of 8Eh requests.
cases = (
    ((1, 0x37, 108, 88, 0), (1, 88, 0, 0x3000, 128, 0, 0, 0)),
    ((2, 0x37, 108, 88, 0), (0, 88, 0, 0x4400, 128, 0, 0, 1)),
    ((2, 0x38, 101, 82, 0), (0, 82, 0, 0x3000, 144, 0, 0, 1)),
    ((2, 0x39, 115, 88, 0), (2, 88, 0, 0x3000, 128, 0, 0, 0)),
    ((2, 0x39, 114, 96, 0), (2, 96, 0, 0x3000, 128, 0, 0, 0)),
    ((2, 0x39, 114, 95, 0), (0, 95, 0, 0x3000, 128, 1, 0, 1)),
    ((2, 0x3A, 230, 90, 0), (2, 89, 1, 0x3000, 128, 0, 0, 1)),
    ((2, 0x3B, 230, 90, 0), (2, 89, 1, 0x3000, 128, 0, 0, 1)),
    ((2, 0x3A, 230, 90, 127), (0, 90, 128, 0x3000, 128, 0, 1, 0)),
    ((2, 0x3B, 230, 90, 127), (0, 90, 128, 0x3000, 128, 0, 2, 0)),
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
    bonus, player, time, marker, jump, score = (
        addr(s) for s in ("_pl_round_bonuses", "_penguin", "_pl_round_time_fp",
                         "_pl_preview_egg_marker_screen_y", "_pl_onegg_jump_modifier", "_pl_round_score_bcd")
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
    set sp [reg sp]
    if {{![b [expr {{$sp+2}}]]}} return
    lassign [lindex $::cases $::i] state type x y timer
    set ::armed 1
    set ::cues 0
    put16 [expr {{$sp+4}}] 0
    put16 {player+1} 100
    put16 {player+5} 80
    put16 {bonus} $y
    w {bonus+2} $x
    w {bonus+3} $state
    w {bonus+4} $timer
    w {bonus+5} $type
    put16 {time} 12288
    w {marker} 128
    w {jump} 0
    put16 {score} 0
    w {score+2} 0
}}
proc sample {{}} {{
    if {{!$::armed || [reg ix]!={bonus}}} return
    puts $::out "[b {bonus+3}] [get16 {bonus}] [b {bonus+4}] [get16 {time}] [b {marker}] [b {jump}] [b {score+1}] $::cues"
    set ::armed 0
    incr ::i
    if {{$::i==[llength $::cases]}} {{close $::out; exit 0}}
}}
{bp('_pl_round_bonus_service',5,'arm')}
{bp('next_slot',5,'sample')}
{bp('pl_psg_request',0,'if {$::armed && [reg a]==142} {incr ::cues}')}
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
    expected = [result for _, result in cases]
    assert actual == expected, (mapper, [(i,a,b) for i,(a,b) in enumerate(zip(actual,expected)) if a!=b])
    print(mapper, f"PASS {len(cases)} SMS bonus cases")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(check, ("ASCII8", "ASCII16")))