source [file join [file dirname [info script]] penguinland_telemetry.tcl]
# Capture a resident 2x2 name-table mutation BEFORE the camera evicts it.
# The synthetic H24 input tests real class-plane reads, but is not a natural
# player-state transition. No PNT write is performed by the Tcl probe.
set throttle off
set speed 500
if {![info exists ::env(H24_EARLY_OUT)]} { error "missing H24_EARLY_OUT" }
proc h24_probe_early {} {
    if {[debug read memory [pl_result_addr 0x00]] == 199} {
        set completed [debug read memory [pl_result_addr 0x24]]
        set top [debug read memory [pl_result_addr 0x0C]]
        set queued [debug read memory [pl_result_addr 0x27]]
        if {$completed == 6 && $queued == 0 && $top <= 10} {
            set f [open $::env(H24_EARLY_OUT) w]
            puts $f "gate=[debug read memory [pl_result_addr 0x23]]"
            puts $f "changes=$completed"
            puts $f "class=[debug read memory [pl_result_addr 0x25]]"
            puts $f "tile=[debug read memory [pl_result_addr 0x26]]"
            puts $f "scroll=$top"
            foreach {name addr} {h24_tl 0x814c h24_tr 0x814d h24_bl 0x816c h24_br 0x816d} {
                puts $f "$name=[debug read VRAM $addr]"
            }
            close $f
            exit
        }
        if {$top > 10} {error "H24 mutation not flushed before row eviction"}
    }
    after time 0.05 h24_probe_early
}
after time 30 {error "H24 early PNT verification timed out"}
h24_probe_early