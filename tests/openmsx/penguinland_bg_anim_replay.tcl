# Verify that BgAnim_Tick reaches every source frame and updates every G3
# section without missing a VBlank.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
array set seen {}
set first_zero ""
set left_zero 0
set pending_frame -1

proc reverse_byte {value} {
    set result 0
    for {set bit 0} {$bit < 8} {incr bit} {
        set result [expr {($result << 1) | (($value >> $bit) & 1)}]
    }
    return $result
}

proc check_frame {frame} {
    global f seen first_zero left_zero
    set normal [debug read_block VRAM 0x2148 32]
    set flipped [debug read_block VRAM 0x22B0 32]
    set colors [debug read_block VRAM 0x6148 32]
    set flip_colors [debug read_block VRAM 0x62B0 32]
    for {set section 1} {$section < 3} {incr section} {
        set delta [expr {$section * 0x800}]
        if {[debug read_block VRAM [expr {0x2148+$delta}] 32] ne $normal ||
            [debug read_block VRAM [expr {0x22b0+$delta}] 32] ne $flipped ||
            [debug read_block VRAM [expr {0x6148+$delta}] 32] ne $colors ||
            [debug read_block VRAM [expr {0x62b0+$delta}] 32] ne $flip_colors} {
            binary scan [debug read_block VRAM [expr {0x2148+$delta}] 32] H* section_hex
            binary scan $normal H* expected_hex
            puts stderr "BgAnim G3 section mismatch: frame=$frame section=$section expected=$expected_hex actual=$section_hex upload=[debug read memory $::env(UPLOAD_SECTION_ADDR)] pending=[debug read memory $::env(UPLOAD_PENDING_ADDR)]"
            exit 1
        }
    }
    binary scan $normal cu* normal_bytes
    binary scan $flipped cu* flipped_bytes
    for {set i 0} {$i < 32} {incr i} {
        if {[lindex $flipped_bytes $i] != [reverse_byte [lindex $normal_bytes $i]]} {
            puts stderr "BgAnim hflip mismatch: frame=$frame byte=$i"
            exit 1
        }
    }
    if {$colors ne $flip_colors} {
        puts stderr "BgAnim hflip color mismatch: frame=$frame"
        exit 1
    }
    binary scan $normal H* normal_hex
    puts $f "$frame,$normal_hex"
    flush $f
    set seen($frame) 1
    if {$frame == 0} {
        if {$first_zero eq ""} {set first_zero $normal} elseif {$left_zero && $normal ne $first_zero} {
            puts stderr "BgAnim frame 0 did not restore its source artwork"
            exit 1
        }
    } else {
        set left_zero 1
        unset -nocomplain seen(0)
    }
}

proc capture_if_stable {expected} {
    global seen
    set frame [debug read memory $::env(BG_FRAME_ADDR)]
    if {$frame == $expected && [debug read memory $::env(UPLOAD_PENDING_ADDR)] != 0} {
        after time 0.02 [list capture_if_stable $expected]
        return
    }
    if {$frame == $expected && (![info exists seen($frame)] || $frame == 0)} {
        check_frame $frame
    }
}

proc sample_bg_anim {} {
    global seen first_zero left_zero pending_frame f
    set frame [debug read memory $::env(BG_FRAME_ADDR)]
    if {$frame != $pending_frame} {
        set pending_frame $frame
        # The logical frame changes before its staged data reaches VRAM in
        # the next VBlank.  Sample only after two display frames.
        after time 0.08 [list capture_if_stable $frame]
    }
    set complete 1
    for {set i 0} {$i < 6} {incr i} {
        if {![info exists seen($i)]} {set complete 0}
    }
    if {$complete && $frame == 0 && $left_zero} {
        set overruns [expr {[debug read memory $::env(LINE_OVERRUN_ADDR)] |
                            ([debug read memory [expr {$::env(LINE_OVERRUN_ADDR)+1}]] << 8)}]
        if {$overruns != 0} {
            puts stderr "BgAnim caused $overruns VBlank overruns"
            exit 1
        }
        close $f
        exit
    }
    after time 0.002 {sample_bg_anim}
}

after time 11 {sample_bg_anim}
after time 25 {puts stderr "BgAnim replay timeout"; exit 1}
