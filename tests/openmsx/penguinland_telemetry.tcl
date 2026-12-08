# New builds export the linked address from the ROM's map. Retain the
# original location for the archived ROMs accepted by older probes.
proc pl_result_addr {offset} {
    if {[info exists ::env(RESULT_ADDR)]} {
        return [expr {$::env(RESULT_ADDR)+$offset}]
    }
    return [expr {0xD800+$offset}]
}
