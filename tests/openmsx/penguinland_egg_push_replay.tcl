# Normal startup and real keyboard approach to the egg on the first platform.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
proc check_push {expected_player expected_min expected_max} {
    global f
    set x [debug read memory $::env(EGG_X_ADDR)]
    set player [expr {[debug read memory 0xD801]+8}]
    set foot [expr {[debug read memory 0xD802]+16}]
    set state [debug read memory 0xD823]
    set overruns [expr {[debug read memory 0xD80A] |
                        ([debug read memory 0xD80B] << 8)}]
    puts $f "$player,$foot,$x,$state,$overruns"
    if {$player != $expected_player || $x < $expected_min || $x > $expected_max || $foot != 80 || $state != 0x12} {
        puts stderr "Egg push failed: player=$player foot=$foot egg=$x state=$state"
        exit 1
    }
}
after time 11.5 {check_push 136 184 184}
after time 12 {keymatrixdown 8 128}
after time 15 {check_push 212 230 232}
after time 16 {keymatrixup 8 128}
after time 17 {
    check_push 212 230 232
    if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
    close $f
    exit
}
