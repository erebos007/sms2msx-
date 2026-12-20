set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set n 0
set active 0
set finished 0
set polls 0
if {![info exists ::env(NO_WATCH)] || !$::env(NO_WATCH)} {
 debug set_watchpoint read_io 0x99 {$active} {incr polls}
}
debug set_bp $::env(BEFORE) {} {set active 1;set polls 0;set op [reg A];set start [machine_info time]}
debug set_bp $::env(AFTER) {} {
 set end [machine_info time]
 set active 0
 set mem ""
 if {$op>=2} {set mem [binary encode hex [debug read_block VRAM 0 16384]]}
 set state {}
 foreach a {0xc000 0xc00d 0xc003 0xc004 0xc007 0xc008 0xc009} {lappend state [debug read memory $a]}
 puts $fh [join [concat [list $n [expr {$end-$start}] $polls] $state [list $mem]] "\t"]
 incr n
}
debug set_bp $::env(DONE) {!$finished} {set finished 1;close $fh;exit}
after time 30 {if {!$finished} {set finished 1;close $fh;exit}}
