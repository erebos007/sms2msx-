# Normal power-on and keyboard inputs. Sample positions and update counter.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
proc movement_sample {} {
    global f
    set data {}
    foreach offset {0 1 2 6 7 8 9 10 12 13} {
        lappend data [debug read memory [expr {0xD800+$offset}]]
    }
    lappend data [debug read VRAM 0xAA02]
    set vy $::env(PLAYER_VY_ADDR)
    lappend data [expr {[debug read memory $vy] | ([debug read memory [expr {$vy+1}]] << 8)}]
    puts $f [join $data ,]
    after time 0.005 {movement_sample}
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
after time 22 {close $f; exit}
