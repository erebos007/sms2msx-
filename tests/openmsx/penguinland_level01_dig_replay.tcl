source [file join [file dirname [info script]] penguinland_telemetry.tcl]
set throttle off
set renderer none
set save_settings_on_exit false
set evidence [open $::env(PROBE_OUT) w]
set phase boot
set marker 0
set last -1

proc sample_dig {} {
    global evidence phase marker last
    if {[debug read memory [pl_result_addr 0]]!=199} return
    set frame [expr {[debug read memory [pl_result_addr 7]] +
                     256*[debug read memory [pl_result_addr 8]]}]
    if {$frame==$last || $frame<16} return
    set last $frame
    set x [debug read memory [pl_result_addr 1]]
    set y [debug read memory [pl_result_addr 2]]
    set ticks [debug read memory $::env(DIG_TICKS_ADDR)]
    switch -- $phase {
        boot {keymatrixdown 8 128; set phase approach}
        approach {
            if {$x>=145} {
                keymatrixup 8 128
                set marker $frame
                set phase settle
            }
        }
        settle {
            if {$frame-$marker>=19} {
                keymatrixdown 6 2
                set phase start
            }
        }
        start {
            if {$ticks==40} {
                set marker $frame
                keymatrixup 6 2
                keymatrixdown 8 129
                set phase active
            }
        }
        active {
            set elapsed [expr {$frame-$marker}]
            set pose [debug read memory $::env(DIG_FRAME_ADDR)]
            set expected [lindex {27 29 31 29} [expr {($elapsed/5)&3}]]
            if {$x!=160 || $y!=64 || $ticks!=40-$elapsed || $pose!=$expected} {
                puts $evidence "FAIL dig service=$elapsed player=$x,$y ticks=$ticks pose=$pose"
                flush $evidence
                exit 1
                return
            }
            if {$elapsed==40} {
                keymatrixup 8 129
                puts $evidence "PASS forty dig services with five-service poses, X alignment and held controls suppressed"
                flush $evidence
                exit
            }
        }
    }
}

debug watchpoint create -type write_mem -address [pl_result_addr 0x2f] -command sample_dig
after time 55 {
    puts $evidence "FAIL dig timeout at phase=$phase"
    flush $evidence
    exit 1
}
