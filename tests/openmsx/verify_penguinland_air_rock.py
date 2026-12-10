import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import os,re,subprocess
parser = argparse.ArgumentParser(description="Check SMS 1018h/0C88h airborne rock contact in openMSX")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

# rock center X, anchor Y, active, rock right, grounded, left/right, prior VX, fraction,
# expected contact (-1, 0, +1) and velocity after normal acceleration when clear.
cases=[
    (124,44,1,1,0,1,0,192,1,16),    # inclusive leading edge, carry into integer X
    (124,44,1,0,0,1,0,64,-1,16),    # fractional borrow
    (125,44,1,1,0,1,0,64,0,16),     # rock begins one pixel too far right
    (124,45,1,1,0,1,0,64,0,16),     # rock begins one pixel below the Penguin
    (124,22,1,1,0,1,0,64,0,16),     # exclusive end of the rock's Y interval
    (124,23,1,1,0,1,0,64,1,16),
    (93,44,1,0,0,256,0,64,-1,-16),
    (92,44,1,0,0,256,0,64,0,-16),   # exclusive end of the rock's X interval
    (112,44,1,1,0,0,0,64,1,0),     # no direction: use entire player box
    (124,44,0,1,0,1,0,64,0,16),
    (124,44,1,1,1,1,0,64,0,16),     # grounded motion has a separate platform path
    (124,44,1,1,0,1,-16,64,1,0),   # VX becomes zero; use held direction
    (93,44,1,0,0,1,-32,64,-1,-16), # current VX still points left
]

def check(mapper):
    rom=rom_dir/f'penguinland_level01_{mapper.lower()}.rom'
    layout=rom.with_suffix('.map').read_text()
    def addr(symbol):
        return int(re.search(rf'^{symbol}\s*= \$([a-fA-F0-9]+)',layout,re.M)[1],16)&0xffff
    sequence=' '.join('{%s}'%' '.join(map(str,case[:8])) for case in cases)
    player,rock,velocity,scroll=(addr(n) for n in ('_penguin','_pl_level_rock','_pl_player_vx_fp','_pl_player_scroll_px'))
    tcl=f"""
set throttle off
set cases {{{sequence}}}
set i 0
set injected 0
set out [open outcome.tsv w]
proc put_word {{addr value}} {{
    debug write memory $addr [expr {{$value&255}}]
    debug write memory [expr {{$addr+1}}] [expr {{($value>>8)&255}}]
}}
proc get_word {{addr}} {{
    expr {{[debug read memory $addr]+256*[debug read memory [expr {{$addr+1}}]]}}
}}
proc inject {{}} {{
    global cases i injected
    lassign [lindex $cases $i] rx ry active phase ground keys vx fraction
    put_word {player} [expr {{25600+$fraction}}]
    put_word {player+2} 0
    put_word {player+5} 12
    debug write memory {player+10} $ground
    put_word {scroll} 0
    debug write memory {rock+1} $rx
    debug write memory {rock+2} $ry
    debug write memory {rock+3} $active
    debug write memory {rock+7} $phase
    put_word {velocity} $vx
    reg bc $keys
    set injected 1
}}
proc result {{}} {{
    global out i injected cases
    if {{!$injected}} return
    puts $out "[get_word {player}] [get_word {velocity}]"
    set injected 0
    incr i
    if {{$i==[llength $cases]}} {{close $out; exit 0}}
}}
debug set_bp {addr('pl_player_walk_prepare_regs')} {{}} {{inject}}
debug set_bp {addr('pl_player_walk_integrate')} {{}} {{result}}
after time 12 {{close $out; exit 1}}
"""
    out=output/mapper
    out.mkdir(parents=True, exist_ok=True)
    script=out/'verify.tcl'
    script.write_text(tcl)
    with (out/'openmsx.log').open('w') as log:
        proc=subprocess.run(['xvfb-run','-a','openmsx','-machine','C-BIOS_MSX2_64K','-cart',str(rom),
            '-romtype',mapper,'-script',str(script)],cwd=out,stdout=log,stderr=subprocess.STDOUT,
            env=dict(os.environ,SDL_AUDIODRIVER='dummy'),timeout=25)
    assert proc.returncode==0,(mapper,proc.returncode,(out/'openmsx.log').read_text())
    actual=[tuple(map(int,line.split())) for line in (out/'outcome.tsv').read_text().splitlines()]
    expected=[(25600+frac+hit*128,(0 if hit else vx)&65535) for *_,frac,hit,vx in cases]
    assert len(actual)==len(expected)
    assert actual==expected,[(i,a,b) for i,(a,b) in enumerate(zip(actual,expected)) if a!=b]
    print(mapper,f'PASS {len(cases)} source-derived air/rock cases')
with ThreadPoolExecutor(2) as pool:
    list(pool.map(check,['ASCII8','ASCII16']))