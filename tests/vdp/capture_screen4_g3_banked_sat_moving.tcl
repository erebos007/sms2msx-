# Poll Z80 completion marker rather than guessing wall/emulated duration.
set throttle off
proc capture_sat_moving {} {
    set data [debug read_block memory 0xC000 20]
    set f [open "build/screen4-g3-sat-moving-result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set sat [debug read_block VRAM 0xAA00 128]
    set f [open "build/screen4-g3-sat-moving-sat.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $sat
    close $f
    set colors [debug read_block VRAM 0xA800 48]
    set f [open "build/screen4-g3-sat-moving-colors.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $colors
    close $f
    foreach {name address length} {
        pnt 0x8000 1024
        patterns 0x2000 8192
        g3colors 0x6000 8192
    } {
        set f [open "build/sat-megarom-next/independent_$name.bin" w]
        fconfigure $f -translation binary -encoding binary
        puts -nonewline $f [debug read_block VRAM $address $length]
        close $f
    }
    screenshot -raw "build/screen4-g3-sat-moving.png"
    exit
}
proc poll_sat_moving {} {
    set r [debug read_block memory 0xC000 2]
    binary scan $r H* sig
    if {$sig eq "a55a" || $sig eq "a5e1"} {
        after realtime 0.3 capture_sat_moving
    } else {
        after realtime 0.2 poll_sat_moving
    }
}
after realtime 0.2 poll_sat_moving
