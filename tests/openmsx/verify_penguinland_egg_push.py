from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Check SMS 13EAh/143Eh Penguin–egg push in openMSX")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# Each row sets egg X/Y/state, player VX, held direction, side obstruction.
# Player is at X=100+32/256, foot Y=28. Expected result is right of the arrow:
# player VX, egg VX, integer anchor nudge caused by Penguin_AlignEgg.
cases = [
    ((123, 28, 18, 64, 1, 0), (64, 64, 0)),
    ((124, 28, 18, 64, 1, 0), (64, 32, 0)),
    ((109, 28, 18, 64, 1, 0), (64, 32, 0)),
    ((101, 28, 18, -64, 256, 0), (-64, -64, 0)),
    ((123, 42, 18, 64, 1, 0), (64, 64, 0)),
    ((123, 43, 18, 64, 1, 0), (64, 32, 0)),
    ((123, 14, 18, 64, 1, 0), (64, 32, 0)),
    ((122, 28, 18, 64, 1, 1), (0, 0, -1)),
    ((122, 28, 18, 64, 1, 2), (0, 0, -1)),
    ((123, 28, 18, 64, 1, 1), (0, 0, 0)),
    ((122, 28, 18, 0, 1, 0), (0, 32, -1)),
    ((94, 28, 18, 0, 256, 0), (0, 32, 0)),
    ((95, 28, 18, 0, 256, 0), (0, 32, 1)),
    ((108, 28, 18, 0, 0, 0), (0, 32, -1)),
    ((123, 28, 19, 64, 1, 0), (-64, 32, 0)),
    ((101, 28, 19, -64, 256, 0), (64, 32, 0)),
]

right = (123, 28, 18, 64, 1, 0)
left = (101, 28, 18, -64, 256, 0)
neutral = (108, 28, 18, 0, 0, 0)
miss = (124, 28, 18, 64, 1, 0)
inactive = (123, 28, 0, 64, 1, 0)
air_cases = (
    [(right, (64, 32, 0))] * 16
    + [(right, (64, 448, 0))] * 2
    + [(miss, (64, 32, 0))]
    + [(left, (-64, 32, 0))] * 16
    + [(left, (-64, -448, 0))]
    + [(inactive, (64, 32, 0))]
    + [(right, (64, 32, 0))] * 16
    + [(neutral, (0, 448, 0))]
)


def verify(case):
    mapper, airborne = case
    scenarios = air_cases if airborne else cases
    contact = "_pl_airborne_egg_push" if airborne else "_pl_grounded_egg_push"
    grounded = 0 if airborne else 1
    finish = "gravity" if airborne else "ground_move"
    rom = rom_dir / f"penguinland_level01_{mapper.lower()}.rom"
    layout = rom.with_suffix(".map").read_text()
    def addr(symbol):
        return int(re.search(rf"^{symbol}\s*= \$([a-fA-F0-9]+)", layout, re.M)[1], 16) & 0xFFFF
    image = rom.read_bytes()
    def bank6_match(symbol):
        address = addr(symbol)
        offset = 6*16384 + address - 0x8000
        signature = image[offset:offset+10].hex()
        return f'[binary encode hex [debug read_block memory {address} 10]] eq "{signature}"'
    data = " ".join("{%s}" % " ".join(map(str, setup)) for setup, _ in scenarios)
    player, velocity, vy, egg, egg_y, state, egg_vx, terrain = (
        addr(name) for name in ("_penguin", "_pl_player_vx_fp", "_pl_player_vy_fp",
            "_pl_preview_egg_x", "_pl_preview_egg_world_y", "_pl_preview_egg_state",
            "_pl_egg_vx_fp", "_level_classes")
    )
    tcl = f"""
set throttle off
set cases {{{data}}}
set i 0
set armed 0
set out [open result.tsv w]
proc put16 {{address value}} {{
    debug write memory $address [expr {{$value&255}}]
    debug write memory [expr {{$address+1}}] [expr {{($value>>8)&255}}]
}}
proc get16 {{address}} {{
    expr {{[debug read memory $address]+256*[debug read memory [expr {{$address+1}}]]}}
}}
proc inject {{}} {{
    lassign [lindex $::cases $::i] ex ey state vx keys wall
    put16 {player} 25632
    put16 {player+2} 0
    put16 {player+5} 12
    debug write memory {player+10} {grounded}
    put16 {velocity} $vx
    put16 {vy} 0
    debug write memory {egg} $ex
    put16 {egg_y} $ey
    debug write memory {state} $state
    put16 {egg_vx} 32
    for {{set r 0}} {{$r<6}} {{incr r}} {{
        for {{set c 9}} {{$c<=19}} {{incr c}} {{
            debug write memory [expr {{{terrain}+32*$r+$c}}] 0
        }}
    }}
    if {{$wall}} {{
        set probe [expr {{($ex+($vx<0 ? -9 : 9))>>3}}]
        set row [expr {{($ey-($wall==1 ? 1 : 13))>>3}}]
        debug write memory [expr {{{terrain}+32*$row+$probe}}] 32
    }}
    reg bc $keys
    set ::armed 1
}}
proc result {{}} {{
    if {{!$::armed}} return
    puts $::out "[get16 {velocity}] [get16 {egg_vx}] [get16 {player}] [debug read memory {player+8}]"
    set ::armed 0
    incr ::i
    if {{$::i==[llength $::cases]}} {{close $::out; exit 0}}
}}
debug set_bp {addr('pl_player_walk_accelerate')} {{}} {{
    debug write memory {player+10} {grounded}
    debug write memory {state} 19
}}
debug set_bp {addr(contact)} {{{bank6_match(contact)}}} {{inject}}
debug set_bp {addr(finish)} {{{bank6_match(finish)}}} {{result}}
after time 12 {{close $::out; exit 1}}
"""
    out = output / mapper / ("air" if airborne else "ground")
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
    actual = [tuple(map(int, line.split())) for line in (out / "result.tsv").read_text().splitlines()]
    expected = [(vx & 65535, evx & 65535, ((100+nudge) << 8) | ((32+vx) & 255), ((32+vx) >> 8) & 255)
                for _, (vx, evx, nudge) in scenarios]
    assert len(actual) == len(expected)
    assert actual == expected, [(i, got, want) for i, (got, want) in enumerate(zip(actual, expected)) if got != want]
    print(mapper, f"PASS {len(scenarios)} source-derived", "airborne" if airborne else "grounded", "Penguin–egg cases")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(verify, [(m, air) for m in ("ASCII8", "ASCII16") for air in (False, True)]))