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
