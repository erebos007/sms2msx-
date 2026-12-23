set throttle on
set maxframeskip 0
set mute on
set f [open $::env(DEVLAB_RESULT) w]
proc verify {} {
    global f
    if {[debug read memory 0xc100] == 0xa5} {
        after time 0.5 capture
        return
    }
    after time 0.1 verify
}
proc capture {} {
    global f
    puts $f [binary encode hex [debug read_block VRAM 0x1e00 16]]
    puts $f [binary encode hex [debug read_block VRAM 0x1c00 32]]
    puts $f [binary encode hex [debug read_block VRAM 0x4000 64]]
    puts $f [binary encode hex [debug read_block "VDP regs" 0 24]]
    puts $f [binary encode hex [debug read_block VRAM 0x10000 16]]
    screenshot -raw -size 320 $::env(DEVLAB_PNG)
    close $f
    exit
}
after time 0.1 verify
after time 15 {puts $f TIMEOUT; close $f; exit}
