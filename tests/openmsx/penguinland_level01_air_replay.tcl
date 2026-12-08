source [file join [file dirname [info script]] penguinland_telemetry.tcl]
set throttle off
set renderer none
set save_settings_on_exit false
set evidence [open $::env(PROBE_OUT) w]
set jump_sent 0
set phase_last -1
set changed_at -1
set last -1

proc sample_air {} {
    global evidence jump_sent phase_last changed_at last
    if {[debug read memory [pl_result_addr 0]]!=199} return
    set frame [expr {[debug read memory [pl_result_addr 7]] +
                     256*[debug read memory [pl_result_addr 8]]}]
    if {$frame==$last || $frame<16} return
    set last $frame
    if {!$jump_sent} {
        set jump_sent 1
        keymatrixdown 8 1
        return
    }
    if {[debug read memory [pl_result_addr 9]]} return
    set phase [debug read memory $::env(AIR_PHASE_ADDR)]
    if {$phase!=$phase_last} {
        if {$phase_last>=0 &&
            ($phase!=(($phase_last+1)&3) ||
             $frame-$changed_at!=($phase_last==0 ? 4 : 6))} {
            puts $evidence "FAIL air timing phase=$phase frame=$frame previous=$changed_at"
            flush $evidence
            exit 1
            return
        }
        set phase_last $phase
        set changed_at $frame
    }
    for {set sprite 0} {$sprite<8} {incr sprite} {
        set pattern [debug read VRAM [expr {[pl_sat_base]+2+4*$sprite}]]
        set addr [expr {$::env(CACHE_MASK_ADDR)+2*($pattern>>2)}]
        set id [expr {[debug read memory $addr]+256*[debug read memory [expr {$addr+1}]]}]
        set index [expr {8*$phase+$sprite}]
        binary scan [debug read_block VRAM [expr {[pl_sat_base]-0x200+16*$sprite}] 16] H* actual
        set first [expr {32*$index}]
        set colors [string range $::env(AIR_COLORS) $first [expr {$first+31}]]
        if {$id!=[lindex $::env(AIR_MASKS) $index] || $actual ne $colors} {
            puts $evidence "FAIL air presentation frame=$frame phase=$phase layer=$sprite"
            flush $evidence
            exit 1
            return
        }
    }
    if {$phase==3} {
        puts $evidence "PASS four air phases with source timing and per-line colors"
        flush $evidence
        exit
    }
}

debug watchpoint create -type write_mem -address [pl_result_addr 0x2f] -command sample_air
after time 40 {
    puts $evidence "FAIL air timeout phase=$phase_last"
    flush $evidence
    exit 1
}
