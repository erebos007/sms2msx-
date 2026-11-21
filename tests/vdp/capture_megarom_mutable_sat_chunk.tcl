# Capture only after diagnostic writes completion marker at D81F.
# Set SMS2MSX_CAPTURE_DIR to separate mapper/policy/repetition results.
set throttle off
set out_dir "build/mutable-sat"
if {[info exists ::env(SMS2MSX_CAPTURE_DIR)]} {
    set out_dir $::env(SMS2MSX_CAPTURE_DIR)
}
file mkdir $out_dir
set speed 500
proc capture_mutable_sat_chunk {} {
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
    screenshot -raw "$::out_dir/screenshot.png"
    exit
}
after realtime 0.2 capture_mutable_sat_chunk
after realtime 45 {puts stderr "Mutable/SAT probe completion timed out"; exit 3}
