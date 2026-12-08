# Normal power-on and keyboard inputs. Sample positions and update counter.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
set expectedVy 0xFC80
if {[info exists ::env(JUMP_MODIFIER_ADDR)]} {
    set expectedVy 0xFC00
    after time 11.5 {debug write memory $::env(JUMP_MODIFIER_ADDR) 1}
}
set armed 0
set airborne 0
set starts 0
proc movement_sample {} {
    global f armed airborne starts expectedVy
    set data {}
    foreach offset {0 1 2 6 7 8 9 10 12 13} {
        lappend data [debug read memory [expr {0xD800+$offset}]]
    }
    lappend data [debug read VRAM 0xAA02]
    set vy $::env(PLAYER_VY_ADDR)
    lappend data [expr {[debug read memory $vy] | ([debug read memory [expr {$vy+1}]] << 8)}]
    puts $f [join $data ,]
    set y [lindex $data 2]
    if {$y == 64 && [lindex $data 11] == $expectedVy} {set armed 1}
    if {$y < 64 && !$airborne} {
        if {!$armed} {
            puts stderr "Jump moved before the initial impulse was sampled"
            exit 1
        }
        set armed 0
        set airborne 1
        incr starts
    }
    if {$y == 64 && [lindex $data 11] == 0} {set airborne 0}
    after time 0.002 {movement_sample}
}
after time 11 {movement_sample}
after time 12 {keymatrixdown 8 16}
after time 12.5 {keymatrixup 8 16}
after time 13 {keymatrixdown 8 1}
after time 13.13 {keymatrixup 8 1}
after time 16.5 {keymatrixdown 8 128}
after time 16.75 {keymatrixup 8 128}
after time 17 {keymatrixdown 8 1}
after time 18.25 {keymatrixup 8 1}
after time 22 {
    if {$starts != 2 || [debug read memory 0xD802] != 64 ||
        [debug read memory 0xD809] != 1} {
        puts stderr "Both jumps must start and land on the platform"
        exit 1
    }
    close $f
    exit
}
