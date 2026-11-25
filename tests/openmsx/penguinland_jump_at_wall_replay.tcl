# Start normally, reach the selected wall using the keyboard, then jump.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
set direction $::env(WALL_KEY)
proc place_below_ceiling {} {
    # In level 1, (48,96) is clear with solid macrocells directly above and below.
    set actor [expr {$::env(PENGUIN_ADDR)}]
    foreach value {0 48 0 0 0 96 0 0 0 0 1} {
        debug write memory $actor $value
        incr actor
    }
}
proc sample_wall {} {
    global f
    set row {}
    foreach offset {0 1 2 6 9 10 13} {
        lappend row [debug read memory [expr {0xD800+$offset}]]
    }
    puts $f [join $row ,]
    after time 0.02 {sample_wall}
}
after time 11 {sample_wall}
if {$direction eq "ceiling"} {
    after time 17 {place_below_ceiling}
} else {
    after time 12 {keymatrixdown 8 $direction}
    after time 18 {keymatrixup 8 $direction}
}
after time 19 {keymatrixdown 8 1}
if {[info exists ::env(PAIRED_SMS)]} {
    after time 18.9 {screenshot $::env(PROBE_PNG)}
    after time 19.4 {keymatrixup 8 1}
} else {
    after time 19.15 {keymatrixup 8 1}
}
after time 23 {close $f; exit}
