source [file join [file dirname [info script]] penguinland_telemetry.tcl]
# Natural keyboard replay for the existing B017 candidate.
set throttle off
set speed 500
set evidence [open $::env(PROBE_OUT) w]
set entered 0
set exited 0
set polls 0
proc sample {} {
    global evidence entered exited polls
    incr polls
    set onEgg [debug read memory $::env(ONEGG_ADDR)]
    if {$onEgg == 1 && !$entered} {
        set entered 1
        puts $evidence "enter x=[debug read memory [pl_result_addr 0x01]] y=[debug read memory [pl_result_addr 0x02]] egg_x=[debug read memory $::env(EGG_X_ADDR)]"
        screenshot $::env(PROBE_PNG)
    }
    if {$onEgg == 0 && $entered && !$exited} {
        set exited 1
        puts $evidence "exit x=[debug read memory [pl_result_addr 0x01]] y=[debug read memory [pl_result_addr 0x02]]"
    }
    after time 0.002 sample
}
after time 11 sample
if {[info exists ::env(ONEGG_H28_FIXTURE)] && $::env(ONEGG_H28_FIXTURE) eq "1"} {
    # The H28 egg starts left of the player at X103.25.
    after time 12 {keymatrixdown 8 16}
    after time 12.25 {keymatrixdown 8 1}
    after time 12.65 {keymatrixup 8 1}
    after time 14.5 {keymatrixup 8 16}
} else {
    after time 12 {keymatrixdown 8 128}
    after time 12.7 {keymatrixdown 8 1}
    after time 13.1 {keymatrixup 8 1}
    after time 14.5 {keymatrixup 8 128}
}
after time 16 {
    set overruns [expr {[debug read memory [pl_result_addr 0x0A]] | ([debug read memory [pl_result_addr 0x0B]] << 8)}]
    set pending [debug read memory [pl_result_addr 0x0D]]
    if {!$entered || !$exited || $overruns != 0 || $pending != 0} {
        puts $evidence "FAIL entered=$entered exited=$exited vblank_overruns=$overruns pending_failures=$pending polls=$polls"
        close $evidence
        exit 1
    }
    puts $evidence "PASS entered=$entered exited=$exited vblank_overruns=$overruns pending_failures=$pending polls=$polls"
    close $evidence
    exit
}
