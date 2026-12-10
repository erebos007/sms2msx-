from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess

parser = argparse.ArgumentParser(description="Check SMS 26DEh and 2960h Gangow contacts in openMSX")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# Supported, block state/X/Y, rock X, bomb X -> updated, splash, Y.
cases = (
    ((1, 34, 112, 80, 0, 0), (0, 0, 80)),
    ((1, 34, 112, 79, 0, 0), (1, 3, 80)),
    ((1, 34, 129, 79, 0, 0), (1, 3, 80)),
    ((1, 37, 129, 79, 0, 0), (1, 0, 80)),
    ((1, 37, 129, 79, 0, 0), (1, 3, 80)),
    ((0, 34, 112, 80, 0, 0), (1, 0, 82)),
    ((0, 0, 0, 0, 112, 0), (1, 0, 82)),
    ((1, 0, 0, 0, 128, 0), (1, 3, 80)),
    ((1, 0, 0, 0, 96, 0), (1, 0, 80)),
    ((1, 0, 0, 0, 0, 124), (1, 3, 80)),
)

def check(mapper):
    rom = rom_dir / f"penguinland_level01_{mapper.lower()}.rom"
    layout = rom.with_suffix(".map").read_text()
    image = rom.read_bytes()
    def addr(symbol):
        return int(re.search(rf"^{symbol}\s*= \$([a-fA-F0-9]+)", layout, re.M)[1], 16) & 65535
    def bp(symbol, body):
        a = addr(symbol)
        offset = 7 * 16384 + a - 0x8000
        signature = image[offset:offset+10].hex()
        return f'debug set_bp {a} {{[binary encode hex [debug read_block memory {a} 10]] eq "{signature}"}} {{{body}}}'
    bear, pool, rock, bomb, classes, scroll = (
        addr(s) for s in ("_pl_level_gangow", "_pl_moving_blocks", "_pl_level_rock",
            "_pl_level_bomb", "_level_classes", "gangow_scroll")
    )
    sequence = " ".join("{%s}" % " ".join(map(str, setup)) for setup, _ in cases)
    tcl = f"""
set throttle off
set cases {{{sequence}}}
set i 0
set armed 0
set called 0
set out [open result.tsv w]
proc b address {{debug read memory $address}}
proc w {{address value}} {{debug write memory $address $value}}
proc arm {{}} {{
    global cases i armed called
    if {{[reg ix]!={bear}}} return
    lassign [lindex $cases $i] floor block bx by rx mx
    set armed 1
    set called 0
    w {scroll} 0
    w {scroll+1} 0
    w {addr('player_x')} 240
    w {addr('egg_y')} 80
    w {addr('_pl_preview_egg_x')} 240
    for {{set r 9}} {{$r<=10}} {{incr r}} {{
        for {{set c 12}} {{$c<=15}} {{incr c}} {{
            w [expr {{{classes}+32*$r+$c}}] [expr {{$r==10 && $floor ? 32 : 0}}]
        }}
    }}
    for {{set j 0}} {{$j<19}} {{incr j}} {{w [expr {{{bear}+$j}}] 0}}
    w {bear} 131
    w {bear+1} 44
    w {bear+7} 2
    w {bear+8} 12
    w {bear+13} 112
    w {bear+14} 80
    w {bear+16} 1
    w {pool} $by
    w {pool+1} 0
    w {pool+4} $bx
    w {pool+6} $block
    w {pool+10} [expr {{$i==4 ? 1 : 0}}]
    w {pool+17} 0
    w {pool+28} 0
    w {rock+1} $rx
    w {rock+2} 88
    w {rock+3} [expr {{$rx!=0}}]
    w {bomb+1} $mx
    w {bomb+2} 84
    w {bomb+3} [expr {{$mx!=0}}]
}}
proc sample {{}} {{
    global i cases armed called out
    if {{!$armed || [reg ix]!={bear}}} return
    puts $out "$called [b {bear+9}] [b {bear+14}]"
    set armed 0
    incr i
    if {{$i==[llength $cases]}} {{close $out; exit 0}}
}}
{bp('service_bear','arm')}
{bp('tick_bear','if {$::armed} {set ::called 1}')}
{bp('bear_tick_result', 'if {$::armed && $::i==7} {w '+str(bear+13)+' 111}')}
{bp('service_next','sample')}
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
    assert actual == expected, (mapper, actual, expected)
    print(mapper, f"PASS {len(cases)} source-derived Gangow contacts")

with ThreadPoolExecutor(2) as pool:
    list(pool.map(check, ("ASCII8", "ASCII16")))