# Capture only after diagnostic writes completion marker at D81F.
# Set SMS2MSX_CAPTURE_DIR to separate mapper/policy/repetition results.
set throttle off
set out_dir "build/mutable-sat"
if {[info exists ::env(SMS2MSX_CAPTURE_DIR)]} {
    set out_dir $::env(SMS2MSX_CAPTURE_DIR)
}
file mkdir $out_dir
set speed 500
set mid_captured 0
proc capture_mutable_sat_chunk {} {
    if {[info exists ::env(SMS2MSX_CAPTURE_SLOT)] && $::env(SMS2MSX_CAPTURE_SLOT) == 1 &&
        [debug read memory 0xD828] == 110} {
        foreach {name region address length} {
            slot_reuse_pnt VRAM 0x8000 1024
            slot_reuse_meta memory 0xD828 4
        } {
            set f [open "$::out_dir/$name.bin" w]
            fconfigure $f -translation binary -encoding binary
            puts -nonewline $f [debug read_block $region $address $length]
            close $f
        }
        screenshot -raw "$::out_dir/slot_reuse_screenshot.png"
        exit
    }
    if {[info exists ::env(SMS2MSX_CAPTURE_MID)] && $::env(SMS2MSX_CAPTURE_MID) == 1 && !$::mid_captured &&
        [debug read memory 0xD828] == 108} {
        foreach {name region address length} {
            intermediate_pnt VRAM 0x8000 1024
            intermediate_meta memory 0xD828 4
        } {
            set f [open "$::out_dir/$name.bin" w]
            fconfigure $f -translation binary -encoding binary
            puts -nonewline $f [debug read_block $region $address $length]
            close $f
        }
        screenshot -raw "$::out_dir/intermediate_screenshot.png"
        set ::mid_captured 1
        exit
    }
    if {[info exists ::env(SMS2MSX_CAPTURE_AFTER)] && $::env(SMS2MSX_CAPTURE_AFTER) == 1 &&
        [debug read memory 0xD828] == 109} {
        foreach {name region address length} {
            after_recovery_pnt VRAM 0x8000 1024
            after_recovery_meta memory 0xD828 4
        } {
            set f [open "$::out_dir/$name.bin" w]
            fconfigure $f -translation binary -encoding binary
            puts -nonewline $f [debug read_block $region $address $length]
            close $f
        }
        screenshot -raw "$::out_dir/after_recovery_screenshot.png"
        exit
    }
    if {[debug read memory 0xD81F] != 126} {
        after realtime 0.2 capture_mutable_sat_chunk
        return
    }
    foreach {name region address length} {
        result memory 0xD800 48
        pnt VRAM 0x8000 1024
        patterns VRAM 0x2000 8192
        gfx_colors VRAM 0x6000 8192
        sat VRAM 0xAA00 128
        sprite_colors VRAM 0xA800 48
    } {
        set f [open "$::out_dir/$name.bin" w]
        fconfigure $f -translation binary -encoding binary
        puts -nonewline $f [debug read_block $region $address $length]
        close $f
    }
    if {[info exists ::env(SMS2MSX_CAPTURE_MID)] && $::env(SMS2MSX_CAPTURE_MID) == 1 && !$::mid_captured} {
        puts stderr "Intermediate recovery capture was never reached"
        exit 4
    }
    screenshot -raw "$::out_dir/screenshot.png"
    exit
}
after realtime 0.2 capture_mutable_sat_chunk
after realtime 45 {puts stderr "Mutable/SAT probe completion timed out"; exit 3}
