set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set finished 0
set initial0 ""
set initial1 ""
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc page {p} {debug read_block VRAM [expr {$p*32768}] 27136}
proc state {} {
 return [list [byte 0xc030] [byte 0xc031] [byte 0xc032] [byte 0xc033] [byte 0xc034] [byte 0xc035] [byte 0xc036] [byte 0xc037] [byte 0xc038] [byte 0xc039] [byte 0xc03a] [byte 0xc03b] [byte 0xc03c] [word 0xc03d] [byte 0xc00a] [word 0xc00d] [word 0xc00f] [debug read "VDP regs" 2] [expr {[debug read "VDP status regs" 2]&1}]]
}
proc log_event {event {extra {}}} {
 global fh
 set row [list $event [machine_info time] [word 0xc000] [word 0xc002] [word 0xc004] [word 0xc012] [word 0xc016] [byte 0xc006] [debug read "VDP regs" 19] [debug read "VDP regs" 23] [debug read "VDP regs" 15]]
 puts $fh [join [concat $row [state] [list [word 0xc04b] [byte 0xc04a] [debug read "VDP regs" 5]] $extra] "\t"]
}
proc identity {gen b} {
 switch $::env(PROFILE) {
  sparse {return [lindex [list 2 5 [expr {($gen/12)%16}] [expr {($gen/4)%16}]] [expr {$b-1}]]}
  mixed {return [lindex [list 2 [expr {($gen/5)%16}] [expr {($gen/2)%16}] [expr {$gen%16}]] [expr {$b-1}]]}
  dense {return [expr {($gen+3*($b-1))%16}]}
 }
}
proc packed {gen b} {expr {17*[identity $gen $b]}}
proc sat_ok {p gen} {
 set addr [expr {0x10200+0x400*$p}]
 if {$gen==0} {return [expr {[debug read VRAM $addr]==216}]}
 set expected [binary format c* [list [expr {40+($gen%32)}] [expr {(3*$gen)%256}] 0 0 216 0 0 0]]
 expr {[debug read_block VRAM $addr 8] eq $expected}
}
proc sprite_static_ok {} {
 set col [string repeat [binary format c 15] 16]
 expr {[debug read_block VRAM 0x10000 16] eq $col && [debug read_block VRAM 0x10400 16] eq $col && [debug read_block VRAM 0x12000 8] eq [string repeat [binary format c 255] 8]}
}
proc oracle {pageid gen} {
 global initial0 initial1
 set base [expr {$pageid ? $initial1 : $initial0}]
 if {$gen==0} {return $base}
 set n [expr {$::env(BH)*128}]
 set out ""
 for {set b 1} {$b <= $::env(NB)} {incr b} {
  append out [string repeat [binary format c [packed $gen $b]] $n]
 }
 append out [string range $base [string length $out] end]
 return $out
}
proc front_ok {} {
 set p [byte 0xc030]
 expr {[page $p] eq [oracle $p [byte 0xc038]] && [sat_ok $p [byte 0xc038]] && [sprite_static_ok] && [debug read "VDP regs" 5]==7+8*$p && [debug read "VDP regs" 11]==2 && [debug read "VDP regs" 6]==0x24}
}
debug set_bp $::env(INIT) {} {
 set initial0 [page 0]
 set initial1 [page 1]
 log_event init
}
debug set_bp $::env(FRAME) {} {log_event frame [list [front_ok]]}
debug set_bp $::env(ARM) {} {log_event arm}
debug set_bp $::env(FAULT) {} {log_event fault}
debug set_bp $::env(LINE) {} {
 set psg {}
 foreach r {0 2 4 8 9 10} {lappend psg [debug read "PSG regs" $r]}
 log_event line $psg
}
debug set_bp $::env(START) {} {log_event start [list [front_ok]]}
debug set_bp $::env(SUBMIT) {} {log_event submit [list [front_ok]]}
debug set_bp $::env(CMD) {} {
 set n [expr {$::env(BH)*128}]
 set p [byte 0xc031]
 set start [expr {$p*32768+([byte 0xc037]-1)*$n}]
 set expected [string repeat [binary format c [packed [byte 0xc032] [byte 0xc037]]] $n]
 log_event cmd [list [expr {[debug read_block VRAM $start $n] eq $expected}] [front_ok]]
}
debug set_bp $::env(HIT) {} {
 set n [expr {$::env(BH)*128}]
 set p [byte 0xc031]
 set start [expr {$p*32768+([byte 0xc037]-1)*$n}]
 set expected [string repeat [binary format c [packed [byte 0xc032] [byte 0xc037]]] $n]
 log_event hit [list [expr {[debug read_block VRAM $start $n] eq $expected}] [front_ok]]
}
debug set_bp $::env(SPRITE) {} {log_event sprite [list [sat_ok [byte 0xc031] [byte 0xc032]] [front_ok]]}
if {[info exists ::env(EXTERNAL)]} {
 debug set_bp $::env(EXTERNAL) {} {
  log_event external [list [expr {[debug read VRAM [expr {32768*[byte 0xc031]}]]==0xee}] [front_ok]]
 }
}
debug set_bp $::env(READY) {} {
 set p [byte 0xc031]
 log_event ready [list [expr {[page $p] eq [oracle $p [byte 0xc032]] && [sat_ok $p [byte 0xc032]]}] [front_ok]]
}
debug set_bp $::env(FLIP) {} {log_event flip [list [front_ok]]}
debug set_bp $::env(DONE) {!$finished} {
 set finished 1
 log_event done [list [front_ok]]
 close $fh;exit
}
after time 20 {if {!$finished} {set finished 1;log_event timeout;close $fh;exit}}
