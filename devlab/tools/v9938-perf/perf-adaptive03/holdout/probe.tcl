set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set n 0
set active 0
set finished 0
set writes 0
set controls 0
proc wdata {} {incr ::writes}
proc wctrl {} {incr ::controls}
if {![info exists ::env(NO_WATCH)] || !$::env(NO_WATCH)} {
 debug set_watchpoint write_io 0x98 {$active} {wdata}
 debug set_watchpoint write_io 0x99 {$active} {wctrl}
}
debug set_bp $::env(BEFORE) {} {
    set writes 0
    set controls 0
    set start [machine_info time]
    set active 1
}
debug set_bp $::env(AFTER) {} {
    set active 0
    set end [machine_info time]
    puts $fh [join [list $n [expr {$end-$start}] $writes $controls [debug read memory 0xc043] [debug read memory 0xc045] [binary encode hex [debug read_block VRAM 0x4000 512]]] "\t"]
    incr n
}
debug set_bp $::env(DONE) {!$finished} {set finished 1;close $fh; puts "DONE $n"; exit}
after time 30 {if {!$finished} {set finished 1;close $fh;puts "TIMEOUT $n";exit}}
