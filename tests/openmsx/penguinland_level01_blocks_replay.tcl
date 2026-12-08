source [file join [file dirname [info script]] penguinland_telemetry.tcl]
# Instrumented player placement; the jump and push then use MSX controls.
set throttle off
set speed 500
set save_settings_on_exit false
set auto_enable_reverse false
set evidence [open $::env(PROBE_OUT) w]
set phase boot
set first 0
set seen {}
proc byte addr {debug read memory $addr}
proc word addr {expr {[byte $addr]+256*[byte [expr {$addr+1}]]}}
proc store {addr value size} {
    for {set i 0} {$i<$size} {incr i} {
        debug write memory [expr {$addr+$i}] [expr {($value>>(8*$i))&255}]
    }
}
proc step {} {
    global evidence phase first seen
    if {[byte [pl_result_addr 0x00]]!=0xc7} return
    set frame [word [pl_result_addr 0x07]]
    if {$frame<16} return
    set scroll [word [pl_result_addr 0x03]]
    set base $::env(BLOCK_ADDR)
    set bstate [byte [expr {$base+6}]]
    set rock_class [byte [expr {$::env(CLASS_ADDR)+18*32+18}]]
    set paddr $::env(PLAYER_ADDR)
    set px [word [expr {$paddr+1}]]
    set py [word [expr {$paddr+5}]]
    set gx [byte [expr {$::env(BEAR_ADDR)+13}]]
    set gy [expr {$scroll+[byte [expr {$::env(BEAR_ADDR)+14}]]}]
    if {$phase eq "boot"} {
        store $paddr [expr {159<<8}] 4
        store [expr {$paddr+4}] [expr {160<<8}] 4
        store [expr {$paddr+10}] 1 1
        if {[info exists ::env(CRUSH_WITNESS)]} {
            store [expr {$::env(BEAR_ADDR)+12}] [expr {136<<8}] 2
            store [expr {$::env(BEAR_ADDR)+10}] 64 1
        }
        set phase jump
        set first $frame
        keymatrixdown 8 17
    } elseif {$phase eq "jump" && $frame==$first+5} {
        keymatrixup 8 1
    }
    if {$frame-$first<90} {
        puts $evidence "f=$frame player=$px,$py bear=$gx,$gy block=$bstate class=$rock_class scroll=$scroll"
    }
    if {$bstate in {34 37} && $bstate ni $seen} {
        lappend seen $bstate
        puts $evidence "state=$bstate f=$frame class=$rock_class"
        flush $evidence
    }
    if {$frame==$first+53} {keymatrixup 8 16}
    if {$seen eq {34 37} && !$bstate && !$rock_class &&
        (![info exists ::env(CRUSH_WITNESS)] ||
         ([word $::env(SCORE_ADDR)]==512 && ![byte [expr {$::env(BEAR_ADDR)+16}]]))} {
        puts $evidence "PASS physical push, terrain clear, slide and gravity score_bcd=[word $::env(SCORE_ADDR)]"
        screenshot $::env(PROBE_PNG)
        close $evidence
        exit
    }
    if {$frame>$first+230} {
        puts $evidence "FAIL moving block transitions"
        close $evidence
        exit 1
    }
}
debug watchpoint create -type write_mem -address [pl_result_addr 0x2F] -command step
after time 70 {puts $evidence "FAIL timeout"; close $evidence; exit 1}
