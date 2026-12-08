# Keyboard-only entry, then press Button 1 while the OnEgg flag is set.
set throttle off
set speed 500
set evidence [open $::env(PROBE_OUT) w]
set expectedVy 0xFC80
if {[info exists ::env(JUMP_MODIFIER_ADDR)]} {
    set expectedVy 0xFC00
}
set entered 0
set impulse 0
set rose 0
proc sample {} {
    global evidence entered impulse rose entryY expectedVy
    set onEgg [debug read memory $::env(ONEGG_ADDR)]
    set y [debug read memory 0xD802]
    set vyAddr $::env(PLAYER_VY_ADDR)
    set vy [expr {[debug read memory $vyAddr] | ([debug read memory [expr {$vyAddr+1}]] << 8)}]
    if {$onEgg == 1 && !$entered} {
        set entered 1
        set entryY $y
        puts $evidence "enter y=$entryY, press Button 1"
        if {[info exists ::env(JUMP_MODIFIER_ADDR)]} {
            debug write memory $::env(JUMP_MODIFIER_ADDR) 1
        }
        keymatrixdown 8 1
        after time 0.30 {keymatrixup 8 1}
    }
    if {$entered && $onEgg == 0 && $vy == $expectedVy && !$impulse} {
        set impulse 1
        puts $evidence "exit with impulse [format %04X $vy]h"
        screenshot $::env(PROBE_PNG)
    }
    if {$impulse && $y < $entryY} {
        set rose 1
    }
    after time 0.002 sample
}
after time 11 sample
after time 12 {keymatrixdown 8 128}
after time 12.7 {keymatrixdown 8 1}
after time 13.1 {keymatrixup 8 1}
after time 14.5 {keymatrixup 8 128}
after time 16 {
    set overruns [expr {[debug read memory 0xD80A] | ([debug read memory 0xD80B] << 8)}]
    set pending [debug read memory 0xD80D]
    if {!$entered || !$impulse || !$rose || $overruns != 0 || $pending != 0} {
        puts $evidence "FAIL entered=$entered impulse=$impulse rose=$rose vblank_overruns=$overruns pending_failures=$pending"
        close $evidence
        exit 1
    }
    puts $evidence "PASS entered=$entered impulse=$impulse rose=$rose vblank_overruns=$overruns pending_failures=$pending"
    close $evidence
    exit
}
