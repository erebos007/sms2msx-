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
 puts $fh [join [concat $row [state] $extra] "\t"]
}
proc oracle {pageid gen} {
 global initial0 initial1
 set base [expr {$pageid ? $initial1 : $initial0}]
 if {$gen==0} {return $base}
 set n [expr {$::env(BH)*128}]
 set out ""
 for {set b 1} {$b <= $::env(NB)} {incr b} {
  append out [string repeat [binary format c [expr {(3*$gen)^$b}]] $n]
 }
 append out [string range $base [string length $out] end]
 return $out
}
proc front_ok {} {
 set p [byte 0xc030]
 expr {[page $p] eq [oracle $p [byte 0xc038]]}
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
 set expected [string repeat [binary format c [expr {(3*[byte 0xc032])^[byte 0xc037]}]] $n]
 log_event cmd [list [expr {[debug read_block VRAM $start $n] eq $expected}] [front_ok]]
}
debug set_bp $::env(READY) {} {
 set p [byte 0xc031]
 log_event ready [list [expr {[page $p] eq [oracle $p [byte 0xc032]]}] [front_ok]]
}
debug set_bp $::env(FLIP) {} {log_event flip [list [front_ok]]}
debug set_bp $::env(DONE) {!$finished} {
 set finished 1
 log_event done [list [front_ok]]
 close $fh;exit
}
after time 20 {if {!$finished} {set finished 1;log_event timeout;close $fh;exit}}
