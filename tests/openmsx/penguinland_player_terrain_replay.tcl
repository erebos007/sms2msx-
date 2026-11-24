# Normal boot and keyboard input only.
set throttle off
set speed 500
set out [open $::env(PROBE_OUT) w]
proc record_player {} {
    global out
    set row {}
    foreach offset {0 1 2 9 10 12 13} {
        lappend row [debug read memory [expr {0xD800+$offset}]]
    }
    puts $out [join $row ,]
    after time 0.02 {record_player}
}
after time 11 {record_player}
after time 12 {keymatrixdown 8 16}
after time 17 {keymatrixup 8 16}
after time 18 {keymatrixdown 8 1}
after time 18.12 {keymatrixup 8 1}
after time 21 {keymatrixdown 8 128}
after time 22 {keymatrixup 8 128}
after time 23 {set throttle on; set speed 100}
after time 24 {
    if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
    close $out
    exit
}
