# Normal startup and real keyboard approach to the egg on the first platform.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
proc check_push {player_min player_max egg_min egg_max} {
    global f
    set x [debug read memory $::env(EGG_X_ADDR)]
    set player [expr {[debug read memory 0xD801]+8}]
    set foot [expr {[debug read memory 0xD802]+16}]
    set state [debug read memory 0xD823]
    set overruns [expr {[debug read memory 0xD80A] |
                        ([debug read memory 0xD80B] << 8)}]
    puts $f "$player,$foot,$x,$state,$overruns"
    if {$player < $player_min || $player > $player_max ||
        $x < $egg_min || $x > $egg_max || $foot != 80 || $state != 0x12 || $overruns != 0} {
        puts stderr "Egg push failed: player=$player foot=$foot egg=$x state=$state"
        exit 1
    }
}
proc finish {} {
    global f
    if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
    close $f
    exit
}
proc release_right_at_x {target} {
    if {[debug read memory 0xD801]+8 >= $target} {
        keymatrixup 8 128
    } else {
        after time 0.002 [list release_right_at_x $target]
    }
}
set saw_fall 0
proc sample_fall {} {
    global f saw_fall
    set state [debug read memory 0xD823]
    set egg_y [debug read memory 0xD824]
    set camera [debug read memory 0xD803]
    if {$state == 0x13} {set saw_fall 1}
    puts $f "$state,$egg_y,$camera"
    after time 0.02 {sample_fall}
}
after time 11.5 {check_push 136 136 184 184}
if {[info exists ::env(PUSH_LEFT)]} {
    after time 12 {keymatrixdown 8 128; release_right_at_x 164}
    after time 13.5 {keymatrixdown 8 1; keymatrixdown 8 128; release_right_at_x 218}
    after time 15.2 {keymatrixup 8 1; keymatrixup 8 128}
    after time 16 {
        check_push 218 220 184 200
        keymatrixdown 8 16
    }
    after time 17 {
        keymatrixup 8 16
        set release_x [debug read memory $::env(EGG_X_ADDR)]
    }
    after time 18 {
        check_push 170 180 120 150
        if {[debug read memory $::env(EGG_X_ADDR)] >= $release_x} {
            puts stderr "Egg did not continue rolling after key release"
            exit 1
        }
        finish
    }
} else {
    after time 12 {keymatrixdown 8 128}
    after time 15 {check_push 212 212 230 232}
    after time 16 {keymatrixup 8 128}
    if {[info exists ::env(DIG_AFTER_PUSH)]} {
        after time 16.5 {sample_fall}
        after time 17 {keymatrixdown 6 2}
        after time 17.2 {keymatrixup 6 2}
        after time 22 {
            if {!$saw_fall || [debug read memory 0xD823] != 0x12 ||
                [debug read memory 0xD824] != 96 ||
                [debug read memory 0xD803] != 16 ||
                [debug read memory 0xD829] != 1 ||
                [debug read memory 0xD82A] != 6 ||
                [debug read memory 0xD827] != 0} {
                puts stderr "Failed to dig, drop, land and scroll after pushing the egg"
                exit 1
            }
            finish
        }
    } else {
        after time 17 {check_push 212 212 230 232; finish}
    }
}
