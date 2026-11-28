# Normal boot, CTRL to dig while facing left, then walk into the opening.
set throttle off
set speed 500
set out [open $::env(PROBE_OUT) w]
proc sample_dig {} {
    global out
    set row {}
    foreach offset {0 1 2 9 10 12 13 39 40 41 42 43 44} {
        lappend row [debug read memory [expr {0xD800+$offset}]]
    }
    lappend row [debug read VRAM 0x814e] [debug read VRAM 0x816e]
    puts $out [join $row ,]
    after time 0.02 {sample_dig}
}
after time 11 {sample_dig}
after time 12 {keymatrixdown 6 2}
after time 12.15 {keymatrixup 6 2}
proc stop_at_opening {} {
    if {[debug read memory 0xD801] <= 112} {
        keymatrixup 8 16
    } else {
        after time 0.002 {stop_at_opening}
    }
}
after time 15.5 {keymatrixdown 8 16; stop_at_opening}
# Correct a one-step overshoot using only the keyboard, like a player.
proc nudge_right {} {
    if {[debug read memory 0xD801] >= 112} {
        keymatrixup 8 128
    } else {
        after time 0.002 {nudge_right}
    }
}
after time 16.5 {
    if {[debug read memory 0xD801] < 112} {
        keymatrixdown 8 128
        nudge_right
    }
}
after time 17.1 {
    if {[debug read memory 0xD801] > 112} {
        keymatrixdown 8 16
        stop_at_opening
    }
}
after time 17.3 {set throttle on; set speed 100}
after time 17.8 {
    if {[debug read memory 0xD801] < 112} {
        keymatrixdown 8 128
        nudge_right
    }
}
after time 19 {
    if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
    close $out
    exit
}
