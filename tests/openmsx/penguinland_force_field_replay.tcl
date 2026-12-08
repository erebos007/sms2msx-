# Verify the original Force Field through V9938 SAT, patterns and scanline colors.
set throttle off
set speed 500
set evidence [open $::env(PROBE_OUT) w]
set colors {}
set positions {}
set marker [expr {0xAA00 + 10*4}]
proc sample_marker {} {
    global evidence colors positions marker
    if {[debug read memory 0xD800] == 0xC7 && [debug read memory 0xD80F] >= 11} {
        set egg_x [debug read memory $::env(EGG_X_ADDR)]
        set x [debug read VRAM [expr {$marker+1}]]
        set y [debug read VRAM $marker]
        set scroll [expr {[debug read memory 0xD803] | ([debug read memory 0xD804]<<8)}]
        set pattern [debug read VRAM [expr {$marker+2}]]
        set base [expr {([debug read "VDP regs" 6] << 11)+$pattern*8}]
        set color_base [expr {0xA800+10*16}]
        set color [debug read VRAM [expr {$color_base+6}]]
        # The sampler can fall between a VBlank upload and the RESULT write.
        # Keep only coherent SAT/RESULT boundaries.
        if {$x == (($egg_x-8)&255) && $y == (($scroll+119)&255) &&
            $color in {1 2} && [debug read VRAM [expr {$color_base+7}]] == $color} {
            set match 1
            for {set row 0} {$row < 16} {incr row} {
                set expected [expr {$row in {6 7} ? 255 : 0}]
                if {[debug read VRAM [expr {$base+$row}]] != $expected ||
                    [debug read VRAM [expr {$base+16+$row}]] != $expected} {set match 0}
            }
            if {$match} {
                dict set colors $color 1
                dict set positions $egg_x 1
            }
        }
    }
    after time 0.002 sample_marker
}
after time 11 sample_marker
after time 12 {keymatrixdown 8 128}
after time 14.5 {keymatrixup 8 128}
after time 16 {
    if {[dict size $colors] == 2 && [dict size $positions] > 4 &&
        [debug read memory 0xD80A] == 0 && [debug read memory 0xD80B] == 0 &&
        [debug read memory 0xD80D] == 0} {
        puts $evidence "PASS colors=[lsort [dict keys $colors]] egg_positions=[dict size $positions]"
        screenshot $::env(PROBE_PNG)
        close $evidence
        exit
    }
    puts $evidence "FAIL colors=[dict keys $colors] egg_positions=[dict size $positions]"
    close $evidence
    exit 1
}
