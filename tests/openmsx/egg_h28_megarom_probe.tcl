# Agent A H28: evaluate real Z80 banking and read outcomes from machine RAM.
set throttle off
set speed 500
if {![info exists ::env(PR42_PROBE_OUT)]} {error "PR42_PROBE_OUT missing"}
after time 5 {
    set f [open $::env(PR42_PROBE_OUT) w]
    puts $f "pc=[reg PC]"
    for {set i 0} {$i < 16} {incr i} {
        puts $f [format "ram_%02d=%d" $i [debug read memory [expr {0xD800+$i}]]]
    }
    close $f
    exit
}