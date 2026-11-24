# Normal start followed by real keyboard direction changes.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
proc sample_pose {} {
    global f
    set row {}
    foreach {region address} {memory 0xD800 memory 0xD801 memory 0xD805
                              memory 0xD80A VRAM 0xAA02 VRAM 0xAA22 VRAM 0xAA26} {
        lappend row [debug read $region $address]
    }
    puts $f [join $row ,]
    after time 0.02 {sample_pose}
}
after time 11 {sample_pose}
after time 12 {keymatrixdown 8 16}
after time 13.2 {keymatrixup 8 16}
after time 14 {keymatrixdown 8 128}
after time 15.2 {keymatrixup 8 128}
after time 16 {set throttle on; set speed 100}
after time 17 {
    if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
    close $f
    exit
}
