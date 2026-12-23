set f [open log.txt w]
set throttle off
set maxframeskip 0
debug set_watchpoint write_io 0x2F {} {puts $::f "$::wp_last_value [machine_info time]"; flush $::f; if {$::wp_last_value==99} {set ::throttle on; shots 0}}
proc shots {n} { if {$n==8} {exit}; after time [expr {0.25}] "screenshot -raw [pwd]/s$n.png; shots [expr {$n+1}]"; puts $::f "shot $n scr [debug read memory 0xE000]"; flush $::f}
after time 60 exit
