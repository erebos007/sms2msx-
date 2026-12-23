set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set finished 0
set active 0
set psgsel 0
set psgdata 0
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc log_event {event {extra {}}} {
 global fh
 set row [list $event [machine_info time] [word 0xc000] [word 0xc002] [word 0xc004] [word 0xc012] [word 0xc016] [byte 0xc019] [byte 0xc01a] [byte 0xc006] [debug read "VDP regs" 19] [debug read "VDP regs" 23] [debug read "VDP regs" 15] [byte 0xc01b]]
 puts $fh [join [concat $row $extra] "\t"]
}
debug set_bp $::env(FRAME) {} {log_event frame}
debug set_bp $::env(ARM) {} {log_event arm;set active 1}
debug set_bp $::env(FAULT) {} {log_event fault [list [reg C]]}
debug set_bp $::env(DEFER) {} {log_event defer}
debug set_bp $::env(LINE) {} {
 set psg {}
 foreach r {0 2 4 8 9 10} {lappend psg [debug read "PSG regs" $r]}
 log_event line $psg
}
if {[info exists ::env(INJECT)]} {
 debug set_bp $::env(INJECT) {} {log_event inject}
}
debug set_bp $::env(CMD) {} {
 set n [expr {[byte 0xc00b]*128}]
 set data [binary encode hex [debug read_block VRAM 32768 $n]]
 set expected [string repeat [format %02x [byte 0xc00c]] $n]
 log_event cmd [concat [list [word 0xc00d] [word 0xc00f] [byte 0xc00b] [expr {[debug read "VDP status regs" 2]&1}] [expr {$data eq $expected}]] [qstate]]
}
if {[info exists ::env(CONTROL)]} {
 debug set_watchpoint write_io 0xa0 {$active} {incr psgsel}
 debug set_watchpoint write_io 0xa1 {$active} {incr psgdata}
}
foreach {envname event} {MASKEND maskend QBEGIN qbegin QEND qend IRQ irq IRQEND irqend} {
 if {[info exists ::env($envname)]} {
  debug set_bp $::env($envname) {} [list log_event $event]
 }
}
proc qstate {} {
 return [list [byte 0xc030] [byte 0xc031] [byte 0xc034] [byte 0xc035] [word 0xc036] [word 0xc038] [word 0xc00d] [word 0xc00f] [byte 0xc00a] [word 0xc03a]]
}
foreach {symbol event} {ENQUEUE enqueue SUBMIT submit FULL full} {
 debug set_bp $::env($symbol) {} [list log_event_q $event]
}
proc log_event_q {event} {log_event $event [qstate]}
debug set_bp $::env(DONE) {!$finished} {
 set finished 1
 log_event done [qstate]
 if {[info exists ::env(CONTROL)]} {puts $fh "ports\t$psgsel\t$psgdata"}
 close $fh;exit
}
after time 20 {if {!$finished} {set finished 1;log_event timeout;close $fh;exit}}
