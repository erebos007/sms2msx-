set throttle off
set renderer none
set mute on
set f [open "$::env(OUT).log" w]
set started 0
proc b {addr} {debug read memory $addr}
proc ce {} {expr {[debug read {VDP status regs} 2]&1}}
proc r {n} {debug read {VDP regs} $n}
proc readbin {p} {set fd [open $p rb];set data [read $fd];close $fd;return $data}
proc ready {} {
 if {[b 0xc100]!=165} {after time 0.02 ready;return}
 set pg $::env(PAGE)
 debug write_block VRAM 0 [readbin $::env(SEED)]
 debug write_block memory 0xc400 [readbin $::env(DESC)]
 debug write {VDP regs} 2 [expr {$pg*32+31}]
 debug write {VDP regs} 5 63
 debug write {VDP regs} 18 $::env(R18)
 debug write memory 0xc110 $pg
 debug write memory 0xc111 $::env(R18)
 debug write memory 0xc112 $::env(NCMDS)
 set ::started 1
 debug write memory 0xc101 1
}
debug set_bp $::env(BEGIN) {$started} {set t0 [machine_info time]}
debug set_bp $::env(ISSUE) {$started} {puts $f [list issue [ce] [r 2] [binary encode hex [debug read_block memory [reg HL] 15]]]}
debug set_bp $::env(OPEN_DRAIN) {$started} {puts $f [list unsealed [ce] [b 0xc202] [b 0xc250] [b 0xc257]]}
debug set_bp $::env(COMMIT) {$started} {puts $f [list commit [ce] [b 0xc202] [b 0xc257] [r 2] [b 0xc104]]}
debug set_bp $::env(HOLD) {$started} {
 puts $f [list elapsed [expr {1000*([machine_info time]-$t0)}]]
 puts $f [list done [b 0xc102] [b 0xc103] [b 0xc104] [b 0xc105] [b 0xc255] [b 0xc256] [r 2] [r 5] [r 18] [ce]]
 set out [open "$::env(OUT).vram" wb]
 puts -nonewline $out [debug read_block VRAM 0 131072]
 close $out;close $f;exit
}
after time 0.02 ready
after time 10 {puts $f TIMEOUT;close $f;exit}
