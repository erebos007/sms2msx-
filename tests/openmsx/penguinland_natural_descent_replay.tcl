# Boot normally, dig the first platform to the right, then follow the gap.
# Position samples only determine when to release a direction key.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
proc sample_descent {} {
    global f
    set row {}
    foreach offset {0 1 2 3 4 9 10 12 13 40 41 42} {
        lappend row [debug read memory [expr {0xD800+$offset}]]
    }
    puts $f [join $row ,]
    after time 0.02 {sample_descent}
}
proc stop_at_x {target} {
    if {[debug read memory 0xD801] >= $target} {
        keymatrixup 8 128
    } else {
        after time 0.002 [list stop_at_x $target]
    }
}
after time 11 {sample_descent}
after time 11.6 {keymatrixdown 8 128; stop_at_x 130}
after time 12.5 {keymatrixdown 6 2}
after time 12.7 {keymatrixup 6 2}
after time 14.5 {keymatrixdown 8 128; stop_at_x 144}
after time 19 {keymatrixdown 8 128}
after time 20.3 {keymatrixup 8 128}
set end_time 25
if {[info exists ::env(SECOND_DIG)]} {
    # From the settled second ledge, dig the next block to the right.
    after time 22 {keymatrixdown 6 2}
    after time 22.2 {keymatrixup 6 2}
    after time 24 {keymatrixdown 8 128; stop_at_x 224}
    after time 29 {
        set y [debug read memory 0xD802]
        set scroll [debug read memory 0xD803]
        set digs [debug read memory 0xD829]
        set overruns [expr {[debug read memory 0xD80A] |
                            ([debug read memory 0xD80B] << 8)}]
        if {$y != 144 || $scroll != 32 || $digs != 2 || $overruns != 0} {
            puts stderr "Second dig failed: y=$y scroll=$scroll digs=$digs overruns=$overruns"
            exit 1
        }
    }
    set end_time 30
} else {
    after time 24 {set throttle on; set speed 100}
}
after time $end_time {
    if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
    close $f
    exit
}
