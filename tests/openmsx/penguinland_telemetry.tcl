# New builds export the linked address from the ROM's map. Retain the
# original location for the archived ROMs accepted by older probes.
proc pl_result_addr {offset} {
    if {[info exists ::env(RESULT_ADDR)]} {
        return [expr {$::env(RESULT_ADDR)+$offset}]
    }
    return [expr {0xD800+$offset}]
}

# V9938 Sprite Mode 2 clears R#5's low two address bits for SAT.
proc pl_sat_base {} {
    expr {(([debug read {VDP regs} 11]&3)<<15) |
          (([debug read {VDP regs} 5]&0xfc)<<7)}
}

# Count panel tiles using the data actually displayed by either VDP mode.
proc pl_ending_tiles {} {
    set count 0
    set bitmap [expr {[debug read {VDP regs} 0]==6}]
    if {$bitmap} {
        set atlas [binary decode hex $::env(BITMAP_ATLAS)]
        set base [expr {([debug read {VDP regs} 2]&64) << 10}]
        # SCREEN 5 blits the player over the panel. Inspect its background.
        if {[info exists ::env(BITMAP_CLEAN_PAGE)]} {
            set base $::env(BITMAP_CLEAN_PAGE)
        }
        for {set tile 229} {$tile<256} {incr tile} {
            set pattern [string range $atlas [expr {32*$tile}] [expr {32*$tile+31}]]
            dict set panel_patterns $pattern 1
        }
    }
    for {set y 14} {$y<19} {incr y} {
        set row [expr {(98+$y)&31}]
        for {set x 5} {$x<27} {incr x} {
            if {$bitmap} {
                set pattern ""
                for {set line 0} {$line<8} {incr line} {
                    append pattern [debug read_block VRAM [expr {$base+1024*$row+128*$line+4*$x}] 4]
                }
                if {[dict exists $panel_patterns $pattern]} {incr count}
            } elseif {[debug read VRAM [expr {0x8000+32*$row+$x}]]>=229} {
                incr count
            }
        }
    }
    return $count
}
