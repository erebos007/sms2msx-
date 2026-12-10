from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Verify SMS 36h bonus path, animation and reversed controls")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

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
    bonus, player, freeze, reverse, active_sat, time = (
        addr(s) for s in ("_pl_round_bonuses", "_penguin", "pl_bonus_frozen", "pl_bonus_reverse",
                         "_pl_sprite_stage_page", "_pl_round_time_fp")
    )
    x = 180 if mapper == "ASCII8" else 96
    facing = int(x < 136)
    tcl = f"""
set throttle off
set n 0
set armed 0
set cues 0
set sprite 0
set out [open result.tsv w]
proc b address {{debug read memory $address}}
proc w {{address value}} {{debug write memory $address $value}}
proc get16 address {{expr {{[b $address]+256*[b [expr {{$address+1}}]]}}}}
proc arm {{}} {{
    if {{$::armed || [reg ix]!={bonus}}} return
    set ::armed 1
    w {bonus} 108
    w {bonus+1} 0
    w {bonus+2} {x}
    w {bonus+3} 2
    w {bonus+4} 0
    w {bonus+5} 54
    w {bonus+9} 0
    w {bonus+10} 0
    w {bonus+11} 0
    keymatrixdown 8 128
}}
proc sample {{}} {{
    if {{!$::armed || [reg ix]!={bonus} || $::n>=113}} return
    puts $::out "[b {bonus+3}] [b {bonus+4}] [b {bonus+2}] [get16 {bonus}] [b {bonus+10}] [b {freeze}] [b {reverse}] [get16 {player}] [get16 {time}] $::cues"
    incr ::n
}}
proc sprite {{}} {{
    if {{!$::armed || $::n<2 || $::n>=48}} return
    set base [expr {{[b {active_sat}] ? 0xae00 : 0xaa00}}]
    set y [expr {{[get16 {bonus}]-13}}]
    set x [expr {{[b {bonus+2}]-16}}]
    for {{set i 0}} {{$i<32}} {{incr i}} {{
        set addr [expr {{$base+4*$i}}]
        set sy [debug read VRAM $addr]
        if {{$sy==216}} break
        if {{($sy==$y || $sy==$y+16) && ([debug read VRAM [expr {{$addr+1}}]] in [list $x [expr {{$x+16}}]])}} {{
            set ::sprite 1
        }}
    }}
}}
proc done {{}} {{
    if {{$::n<113 || ![b {reverse}]}} return
    puts $::out "direction [reg a] sprite $::sprite"
    close $::out
    exit 0
}}
{bp('service_slot',5,'arm')}
{bp('next_slot',5,'sample')}
{bp('pl_psg_request',0,'if {$::armed && [reg a]==142} {incr ::cues}')}
{bp('pl_bitmap_flip',0,'sprite')}
{bp('direction_ready',0,'done')}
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
    lines = (out / "result.tsv").read_text().splitlines()
    rows = [tuple(map(int, row.split())) for row in lines[:-1]]
    assert len(rows) == 113, (mapper, len(rows))
    # Decode the verbatim ROM table referenced by Bonus_Special (43A3h).
    curve = image[addr("pl_bonus_curve")-0x4000:addr("pl_bonus_curve")-0x4000+130]
    def signed(n):
        return n - 256 if n >= 128 else n
    for i, row in enumerate(rows[:112]):
        j = i + 1
        if i < 48:
            dest_x, dest_y = x, 108 - (j+1)//2
        else:
            offset = 2*(i-48)+facing
            dest_x = (x + (8 if facing else -8) + signed(curve[offset])) & 255
            dest_y = 84 + signed(curve[offset+2])
        assert row[:7] == (2,j,dest_x,dest_y,(j//5)&1,1,0), (mapper,i,row)
    assert rows[-1][:2] == (0,112) and rows[-1][5:7] == (0,1), (mapper, rows[-1])
    assert len({row[7] for row in rows}) == 1, mapper
    assert all(a[8]-b[8] == 2 for a,b in zip(rows, rows[1:])), mapper
    assert [row[9] for row in rows] == [0]*112+[1], mapper
    assert lines[-1] == "direction 7 sprite 1", (mapper, lines[-1])
    print(mapper, "PASS 48+64 ticks, sprite, freeze, cue and reversed direction")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(check, ("ASCII8", "ASCII16")))