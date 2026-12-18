set throttle off
set mute on
set renderer none
set f [open $::env(DEVLAB_RESULT) w]
proc verify {} {
    global f
    if {[debug read memory 0xc100] == 0xa5} {
        puts $f [binary encode hex [debug read_block memory 0xc120 6]]
        puts $f [binary encode hex [debug read_block VRAM 0x1c00 16]]
        puts $f [binary encode hex [debug read_block VRAM 0x4000 32]]
        close $f
        exit
    }
    after time 0.1 verify
}
after time 0.1 verify
after time 15 {puts $f TIMEOUT; close $f; exit}
