set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set finished 0
set running 0
set maxdi 0
set maxirq 0
set irqstart 0
set psgsel 0
set psgdata 0
set control [info exists ::env(CONTROL)]
set startdi 0
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc state {} {
 set row {}
 foreach a {0xc000 0xc002 0xc004 0xc006 0xc008 0xc00a 0xc012 0xc014 0xc016 0xc018} {lappend row [word $a]}
 foreach a {0xc00c 0xc00d 0xc00e 0xc00f 0xc010 0xc011} {lappend row [byte $a]}
 return $row
}
proc log_event {event {extra {}}} {
 global fh
 puts $fh [join [concat [list $event [machine_info time]] [state] $extra] "\t"]
}
debug set_bp $::env(VBLANK) {} {set running 1;log_event vblank}
debug set_bp $::env(IRQ) {} {
 set running 1
 log_event irq [list [debug read "VDP regs" 15]]
}
debug set_bp $::env(AUDIO) {} {log_event audio [list [debug read "PSG regs" 8]]}
debug set_bp $::env(LOGIC) {} {log_event logic}
proc begin_di {} {set ::startdi [machine_info time]}
proc end_di {} {
 set d [expr {[machine_info time]-$::startdi}]
 if {$d>$::maxdi} {set ::maxdi $d}
}
if {!$control} {
foreach name {SUBMIT POLL COMMIT} {
 debug set_bp $::env(${name}_DI) {} {begin_di}
 debug set_bp $::env(${name}_EI) {} {end_di}
}
}
debug set_bp $::env(SUBMIT) {} {log_event submit [list [debug read "VDP regs" 2]]}
debug set_bp $::env(COMMIT) {} {
 set base [expr {[byte 0xc00e]*32768}]
 set n [expr {[byte 0xc010]*128}]
 set mem [binary encode hex [debug read_block VRAM $base $n]]
 log_event commit [list [debug read "VDP regs" 2] $mem [expr {[debug read "VDP status regs" 2]&1}]]
}
if {!$control && [info exists ::env(NATIVE_ENTER)]} {
 debug set_bp $::env(NATIVE_ENTER) {} {set irqstart [machine_info time]}
 debug set_bp $::env(NATIVE_EXIT) {} {
  set d [expr {[machine_info time]-$irqstart}]
  if {$d>$maxirq} {set maxirq $d}
 }
}
if {$control} {
 debug set_watchpoint write_io 0xa0 {$running} {incr psgsel}
 debug set_watchpoint write_io 0xa1 {$running} {incr psgdata}
}
debug set_bp $::env(DONE) {!$finished} {set finished 1;log_event done [list $maxdi $maxirq $psgsel $psgdata];close $fh;exit}
after time 15 {if {!$finished} {set finished 1;log_event timeout [list $maxdi $maxirq $psgsel $psgdata];close $fh;exit}}
