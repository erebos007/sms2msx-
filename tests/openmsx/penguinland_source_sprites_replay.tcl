# Read only the rendered sprite tables, with a real direction key change.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
proc capture_sprites {pose} {
    global f
    foreach {name address length} {sat 0xAA00 44 colors 0xA800 160 patterns 0xA000 576} {
        binary scan [debug read_block VRAM $address $length] H* data
        puts $f "${pose}_$name=$data"
    }
    puts $f "${pose}_reg5=[debug read {VDP regs} 5]"
    puts $f "${pose}_overrun=[debug read memory 0xD80A]"
    flush $f
    if {[info exists ::env(PROBE_PNG)]} {
        screenshot "$::env(PROBE_PNG)-$pose.png"
    }
}
after time 11 {set throttle on; set speed 100}
after time 12 {capture_sprites left}
after time 12.3 {keymatrixdown 8 128}
after time 12.7 {keymatrixup 8 128}
after time 14 {capture_sprites right}
after time 14.3 {keymatrixdown 8 16}
after time 14.7 {keymatrixup 8 16}
after time 16 {capture_sprites left_again; close $f; exit}
