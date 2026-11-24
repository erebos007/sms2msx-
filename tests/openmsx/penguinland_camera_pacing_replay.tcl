# Diagnostic setup only. The scheduler and the falling actor then run normally.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
proc camera_sample {} {
    global f
    set row {}
    foreach offset {0 3 4 7 8 10 11 12 13} {
        lappend row [debug read memory [expr {0xD800+$offset}]]
    }
    lappend row [debug read {VDP regs} 23]
    puts $f [join $row ,]
    after time 0.005 {camera_sample}
}
after time 11 {camera_sample}
proc write_le {addr value bytes} {
    for {set i 0} {$i < $bytes} {incr i} {
        debug write memory [expr {$addr+$i}] [expr {($value>>(8*$i))&255}]
    }
}
after time 12 {
    if {[info exists ::env(CAMERA_FALL_ADDR)]} {
        set actor $::env(CAMERA_FALL_ADDR)
        write_le $actor [expr {160<<8}] 4
        write_le [expr {$actor+4}] [expr {128<<8}] 4
        write_le [expr {$actor+8}] 0 2
        return
    }
    debug write memory $::env(CAMERA_TARGET_ADDR) 160
    debug write memory [expr {$::env(CAMERA_TARGET_ADDR)+1}] 0
}
after time 24 {close $f; exit}
