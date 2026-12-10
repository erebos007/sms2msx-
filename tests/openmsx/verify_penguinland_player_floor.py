from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Check SMS walking and landing floor probes on MSX2")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# Landing, phase, foot Y, scroll, left/center/right classes, rock Y.
cases = (
    ((0, 3, 304, 256, 32, 224, 0, 0), 1),
    ((1, 3, 304, 256, 32, 224, 0, 0), 0),
    ((1, 0, 304, 256, 32, 224, 0, 0), 1),
    ((1, 3, 304, 256, 0, 0, 224, 0), 0),
    ((0, 0, 304, 256, 32, 176, 32, 0), 0),
    ((1, 0, 304, 256, 32, 176, 32, 0), 0),
    ((1, 0, 304, 256, 0, 176, 0, 64), 1),
    ((1, 0, 304, 256, 0, 0, 0, 56), 0),
    ((1, 0, 447, 256, 32, 0, 0, 0), 1),
    ((1, 0, 448, 256, 32, 0, 0, 0), 0),
    ((0, 0, 255, 256, 32, 0, 0, 0), 0),
    ((0, 0, 880, 768, 32, 0, 0, 0), 0),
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
    player, rock, classes, scroll, phase, vy, vx, trig, prev = (
        addr(s) for s in ("_penguin", "_pl_level_rock", "_level_classes", "_pl_player_scroll_px",
          "_pl_bg_anim_frame", "_pl_player_vy_fp", "_pl_player_vx_fp", "_input_trig", "_previous_trigger")
    )
    sequence = " ".join("{%s}" % " ".join(map(str, setup)) for setup, _ in cases)
    sentinel = addr("_read_jump")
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
proc next {{}} {{
    global cases i
    if {{$i==[llength $cases]}} {{
        put16 {player} 31764
        put16 {player+2} 0
        put16 {player+5} 288
        w {player+9} 3
        w {player+10} 1
        put16 {vy} 128
        put16 {vx} 96
        put16 {scroll} 256
        w {rock+3} 0
        w {classes+32*38+15} 0
        w {classes+32*38+16} 0
        w {classes+32*38+17} 0
        w {trig} 1
        w {prev} 0
        reg pc {addr('ground_actions')}
        return
    }}
    lassign [lindex $cases $i] landing phase foot camera a c d rock
    put16 {scroll} $camera
    w {phase} $phase
    w {rock+1} 132
    w {rock+2} $rock
    w {rock+3} [expr {{$rock!=0}}]
    if {{$foot<880}} {{
        set t [expr {{{classes}+32*($foot>>3)+15}}]
        w $t $a
        w [expr {{$t+1}}] $c
        w [expr {{$t+2}}] $d
    }}
    reg hl $foot
    reg bc 124
    reg sp $::scratch
    put16 $::scratch {sentinel}
    reg pc [expr {{$landing ? {addr('pl_player_landing_support_regs')} : {addr('pl_player_floor_support_regs')}}}]
}}
proc launch {{}} {{
    if {{$::armed}} return
    set ::armed 1
    set ::scratch [expr {{[reg sp]-2}}]
    next
}}
proc sample {{}} {{
    if {{!$::armed}} return
    puts $::out [reg a]
    incr ::i
    next
}}
proc finish {{}} {{
    if {{!$::armed || $::i!=[llength $::cases]}} return
    puts $::out "[get16 {player}] [get16 {player+5}] [get16 {vy}] [get16 {vx}] [b {player+9}] [b {player+10}]"
    close $::out
    exit 0
}}
{bp('_pl_gameplay_step',6,'launch')}
{bp('_read_jump',0,'sample')}
{bp('save_trigger',6,'finish')}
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
    rows = (out / "result.tsv").read_text().splitlines()
    assert [int(r) for r in rows[:-1]] == [value for _, value in cases], (mapper, rows)
    assert rows[-1] == "31764 288 0 96 0 0", (mapper, rows)
    print(mapper, f"PASS {len(cases)} floor probes and ledge departure")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(check, ("ASCII8", "ASCII16")))