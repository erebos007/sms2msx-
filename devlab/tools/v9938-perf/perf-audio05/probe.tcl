set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set finished 0
set active 0
set selects 0
set writes 0
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc log_event {event} {
 global fh
 puts $fh [join [list $event [machine_info time] [word 0xc000] [word 0xc002] [byte 0xc006] [debug read "VDP regs" 19] [debug read "VDP regs" 0] [debug read "VDP regs" 15] [debug read "PSG regs" 8] [debug read "VDP regs" 23]] "\t"]
}
if {[info exists ::env(CONTROL)]} {
 debug set_bp $::env(START) {} {set active 1}
 debug set_watchpoint write_io 0xa0 {$active} {incr selects}
 debug set_watchpoint write_io 0xa1 {$active} {incr writes}
}
debug set_bp $::env(FRAME) {} {log_event frame}
debug set_bp $::env(LINE) {} {log_event line}
if {[info exists ::env(CMD)]} {
 debug set_bp $::env(CMD) {} {
  set n [expr {[byte 0xc00b]*128}]
  set data [binary encode hex [debug read_block VRAM 32768 $n]]
  set expected [string repeat [format %02x [byte 0xc00c]] $n]
  puts $fh [join [list cmd [machine_info time] [word 0xc000] [word 0xc002] [word 0xc00d] [word 0xc00f] [byte 0xc00b] [expr {[debug read "VDP status regs" 2]&1}] [expr {$data eq $expected}]] "	"]
 }
}
debug set_bp $::env(DONE) {!$finished} {set finished 1;log_event done;if {[info exists ::env(CONTROL)]} {puts $fh "ports\t$selects\t$writes"};close $fh;exit}
after time 20 {if {!$finished} {set finished 1;log_event timeout;close $fh;exit}}
