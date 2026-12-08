source [file join [file dirname [info script]] penguinland_telemetry.tcl]
set throttle off
set renderer none
set save_settings_on_exit false
set evidence [open $::env(PROBE_OUT) w]
set run idle
set seen(0) 0
set seen(1) 0
set high_seen 0
set idle_seen 0
set idle_phase -1
set idle_changed -1
set last -1

proc walk_word {addr} {
    expr {[debug read memory $addr]+256*[debug read memory [expr {$addr+1}]]}
}

proc check_ground_masks {masks offset frame} {
    global evidence high_seen
    for {set sprite 0} {$sprite<8} {incr sprite} {
        set pattern [debug read VRAM [expr {[pl_sat_base]+2+4*$sprite}]]
        set id [walk_word [expr {$::env(CACHE_MASK_ADDR)+2*($pattern>>2)}]]
        set wanted [lindex $masks [expr {$offset+$sprite}]]
        if {$id!=$wanted || ($pattern&3) || [debug read VRAM [expr {[pl_sat_base]+3+4*$sprite}]]} {
            puts $evidence "FAIL ground pose frame=$frame offset=$offset layer=$sprite got=$id expected=$wanted"
            flush $evidence
            exit 1
            return 0
        }
        if {$id>=256} {set high_seen 1}
    }
    return 1
}

proc walk_step {} {
    global evidence run seen high_seen last idle_seen idle_phase idle_changed
    if {[debug read memory [pl_result_addr 0]]!=199} return
    set frame [walk_word [pl_result_addr 7]]
    if {$frame==$last || $frame<2} return
    set last $frame
    if {![debug read memory [pl_result_addr 9]]} return
    if {$run eq "idle"} {
        set phase [debug read memory $::env(IDLE_PHASE_ADDR)]
        if {![check_ground_masks $::env(IDLE_MASKS) [expr {8*$phase}] $frame]} return
        if {$phase!=$idle_phase} {
            if {$idle_changed>=0 && ($frame-$idle_changed!=8 || $phase!=(($idle_phase+1)&3))} {
                puts $evidence "FAIL idle timing phase=$phase frame=$frame previous=$idle_changed"
                flush $evidence
                exit 1
                return
            }
            if {$idle_phase>=0} {set idle_changed $frame}
            set idle_phase $phase
        }
        set idle_seen [expr {$idle_seen|(1<<$phase)}]
        if {$idle_seen==15} {
            set run left
            keymatrixdown 8 16
        }
        return
    }
    if {![walk_word $::env(VX_ADDR)]} return
    set facing [debug read memory $::env(FACING_ADDR)]
    set phase [expr {([walk_word $::env(STRIDE_ADDR)]>>10)&7}]
    if {![check_ground_masks $::env(WALK_MASKS) [expr {64*$facing+8*$phase}] $frame]} return
    set seen($facing) [expr {$seen($facing)|(1<<$phase)}]
    if {$run eq "left" && $seen(0)==255} {
        set run right
        keymatrixup 8 16
        keymatrixdown 8 128
    }
    if {$seen(0)==255 && $seen(1)==255 && $high_seen} {
        puts $evidence "PASS four idle phases, eight walking phases each way, extended masks and a cleared SAT reserved byte"
        flush $evidence
        exit
    }
}

debug watchpoint create -type write_mem -address [pl_result_addr 0x2f] -command walk_step
after time 70 {
    puts $evidence "FAIL walk timeout left=$seen(0) right=$seen(1) extended=$high_seen"
    flush $evidence
    exit 1
}
