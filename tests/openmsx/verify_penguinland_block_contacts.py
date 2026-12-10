from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import re
import subprocess
parser = argparse.ArgumentParser(description="Check SMS 112Bh and 1A17h block contacts in openMSX")
parser.add_argument("--rom-dir", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
rom_dir = args.rom_dir.resolve()
output = args.output.resolve()

def run(case):
    mapper,mode=case
    rom=rom_dir/f'penguinland_level01_{mapper.lower()}.rom'
    layout=rom.with_suffix('.map').read_text()
    image=rom.read_bytes()
    def addr(symbol):
        return int(re.search(rf'^{symbol}\s*= \$([a-fA-F0-9]+)',layout,re.M)[1],16)&65535
    def bp(symbol,bank,body):
        a=addr(symbol)
        offset=bank*16384+a-0x8000
        condition=f'[binary encode hex [debug read_block memory {a} 8]] eq "{image[offset:offset+8].hex()}"' if bank else ""
        return f"debug set_bp {a} {{{condition}}} {{{body}}}"
    p=addr('_penguin')
    vx=addr('_pl_player_vx_fp')
    vy=addr('_pl_player_vy_fp')
    classes=addr('_level_classes')
    pool=addr('_pl_moving_blocks')
    push=addr('push_state')
    eggx,eggy=(addr(n) for n in ('_pl_preview_egg_x','_pl_preview_egg_world_y'))
    witness=addr('pl_air_wall_probe')
    counter=addr('push_counter')
    tcl=f"""
set throttle off
set n 0
set armed 0
set rows [open rows.tsv w]
proc b address {{debug read memory $address}}
proc put16 {{address value}} {{
    debug write memory $address [expr {{$value&255}}]
    debug write memory [expr {{$address+1}}] [expr {{$value>>8}}]
}}
proc get16 address {{expr {{[b $address]+256*[b [expr {{$address+1}}]]}}}}
after time 12 {{close $::rows; exit 1}}
"""
    if mode=='wall':
        tcl+=f"""
proc arm {{}} {{
    global n armed
    if {{$armed}} return
    set armed 1
    put16 {p} [expr {{98*256}}]
    put16 {p+2} 0
    put16 {p+5} 16
    debug write memory {p+10} 0
    put16 {vx} 64
    debug write memory {eggx} 240
    put16 {eggy} 80
    debug write memory {classes+32*3+14} [expr {{$n==3 ? 0 : 64}}]
    debug write memory {classes+32*2+14} [expr {{$n==3 ? 64 : 0}}]
    debug write memory {classes+32*2+16} 0
    debug write memory {classes+32*3+16} 0
}}
proc held {{}} {{
    if {{!$::armed}} return
    debug write memory {addr('_input_last')} 3
    debug write memory {addr('_player_facing_right')} 1
    if {{$::n==2}} {{debug write memory {witness} 0}}
}}
proc sample {{}} {{
    global armed n rows
    if {{!$armed}} return
    puts $rows "[b {witness}] [b {counter}] [b {pool+6}] [get16 {addr('pl_air_wall_y')}]"
    set armed 0
    incr n
    if {{$n==20}} {{close $rows; exit 0}}
}}
"""
        tcl+=chr(10).join([bp('pl_player_walk_probe',0,'arm'),bp('check_push',7,'held'),bp('block_service_loop',7,'sample')])
    elif mode=='run':
        tcl+=f"""
proc arm {{}} {{
    global n armed
    if {{$armed}} return
    set armed 1
    set x [expr {{$n==6 ? 126 : 98}}]
    set speed [expr {{$n==6 ? 65472 : 64}}]
    set tile [expr {{$n==6 ? 16 : 14}}]
    put16 {p} [expr {{$x*256}}]
    put16 {p+2} 0
    put16 {p+5} 16
    put16 {vx} $speed
    debug write memory {addr('_pl_player_run_counter')} [expr {{$n==0 ? 31 : 32}}]
    debug write memory {eggx} [expr {{$n in {{4 5}} ? 136 : 240}}]
    put16 {eggy} [expr {{$n in {{4 5}} ? 30 : 80}}]
    for {{set r 2}} {{$r<4}} {{incr r}} {{
        for {{set c 12}} {{$c<=19}} {{incr c}} {{
            debug write memory [expr {{{classes}+32*$r+$c}}] 0
        }}
    }}
    debug write memory [expr {{{classes}+32*3+$tile}}] 64
    if {{$n==2}} {{debug write memory {classes+32*2+16} 32}}
    if {{$n==5}} {{debug write memory {classes+32*2+18} 32}}
    for {{set j 0}} {{$j<3}} {{incr j}} {{
        debug write memory [expr {{{pool+6}+11*$j}}] [expr {{$n==3 ? 1 : 0}}]
    }}
}}
proc sample {{}} {{
    global armed n rows
    if {{!$armed}} return
    puts $rows "[get16 {vx}] [b {pool+6}] [b {pool+8}] [b {pool+9}] [b {pool+10}]"
    set armed 0
    incr n
    if {{$n==7}} {{close $rows; exit 0}}
}}
"""
        tcl+=chr(10).join([
            bp('pl_player_walk_accelerate',0,f'debug write memory {p+10} 1'),
            bp('pl_player_walk_probe',0,'arm'),bp('_pl_grounded_egg_push',6,'sample')])
    elif mode=='shake':
        tcl+=f"""
set cues 0
proc arm {{}} {{
    global n armed
    if {{$armed}} return
    set armed 1
    if {{$n}} return
    put16 {pool} 32
    put16 {pool+2} 0
    debug write memory {pool+4} 120
    debug write memory {pool+5} 0
    debug write memory {pool+6} 35
    debug write memory {pool+8} 14
    debug write memory {pool+9} 2
    debug write memory {classes+14} 0
}}
proc sample {{}} {{
    global armed n rows
    if {{!$armed}} return
    puts $rows "[b {pool+6}] [b {pool+7}] [b {pool+4}] $::cues"
    set armed 0
    incr n
    if {{$n==65}} {{close $rows; exit 0}}
}}
"""
        tcl+=chr(10).join([
            bp('_pl_blocks_service',7,'arm'),
            bp('pl_psg_button2',0,'if {$::armed && [reg a]==2} {incr ::cues}'),
            bp('block_service_next',7,'if {$::armed && [reg ix]=='+str(pool)+'} {sample}')])
    else:
        tcl+=f"""
proc arm {{}} {{
    if {{$::armed}} return
    set ::armed 1
    set sp [reg sp]
    put16 [expr {{$sp+2}}] 0
    put16 [expr {{$sp+4}}] 58
    put16 [expr {{$sp+6}}] 112
    debug write memory {addr('invincible')} 64
    debug write memory {push} [expr {{$::n==1 ? 11 : 0}}]
    debug write memory {eggx} [expr {{$::n==2 ? 112 : 240}}]
    put16 {eggy} 58
    put16 {pool} 47
    put16 {pool+2} 256
    debug write memory {pool+4} 112
    debug write memory {pool+5} 0
    debug write memory {pool+6} 37
    debug write memory {classes+32*6+14} 0
}}
proc sample {{}} {{
    global armed n rows
    if {{!$armed}} return
    puts $rows "[b {push}] [get16 {vy}] [b {addr('_pl_preview_round_lost')}]"
    set armed 0
    incr n
    if {{$n==3}} {{close $rows; exit 0}}
}}
"""
        tcl+=chr(10).join([bp('_pl_blocks_service',7,'arm'),bp('block_service_next',7,'if {$::armed && [reg ix]=='+str(pool)+'} {sample}')])
    out=output/mapper/mode
    out.mkdir(parents=True,exist_ok=True)
    file=out/'verify.tcl'
    file.write_text(tcl)
    with (out/'openmsx.log').open('w') as log:
        proc=subprocess.run(['xvfb-run','-a','openmsx','-machine','C-BIOS_MSX2_64K','-cart',str(rom),
            '-romtype',mapper,'-script',str(file)],cwd=out,stdout=log,stderr=subprocess.STDOUT,
            env=dict(os.environ,SDL_AUDIODRIVER='dummy'),timeout=25)
    assert proc.returncode==0,(case,(out/'openmsx.log').read_text())
    rows=[tuple(map(int,line.split())) for line in (out/'rows.tsv').read_text().splitlines()]
    if mode=='wall':
        assert rows[:4]==[(64,1,0,31),(64,2,0,31),(0,2,0,31),(1,0,0,31)],(case,rows)
        assert [r[:3] for r in rows[4:]]==[(64,i,33 if i==16 else 0) for i in range(1,17)],(case,rows)
    elif mode=='run':
        assert [r[:2] for r in rows]==[(0,0),(64,33),(0,0),(0,1),(64,33),(0,0),(65472,33)],(case,rows)
        assert [rows[i][2:] for i in (1,4,6)]==[(14,2,1),(14,2,1),(16,2,255)],(case,rows)
    elif mode=='shake':
        expected=[(36,64,120,1)]
        for timer in range(63,0,-1):
            delta={2:1,6:-1}.get(timer&6,0)
            expected.append((36,timer,120+delta,1))
        expected.append((37,0,120,1))
        assert rows==expected,(case,rows[:10],rows[-4:])
    else:
        assert rows[0]==(10,320,0) and rows[1]==(11,320,0) and rows[2][2]==1,(case,rows)
    print(mapper,mode,'PASS')
with ThreadPoolExecutor(4) as pool:
    list(pool.map(run,[(m,s) for m in ('ASCII8','ASCII16') for s in ('wall','fall','run','shake')]))