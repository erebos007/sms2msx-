set throttle off
set mute on
set renderer none
set f [open $::env(DEVLAB_RESULT) w]
proc verify {} {
    global f
    if {[debug read memory 0xc100] == 0xa5} {
        puts $f [binary encode hex [debug read_block VRAM 0x1e00 128]]
        puts $f [binary encode hex [debug read_block VRAM 0x1c00 512]]
        puts $f [binary encode hex [debug read_block VRAM 0x4000 1024]]
        close $f
        exit
    }
    after time 0.1 verify
}
after time 0.1 verify
after time 15 {puts $f TIMEOUT; close $f; exit}
