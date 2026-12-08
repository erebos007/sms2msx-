# Inject terminal coordinates, then let the real camera, gravity and round handler run.
set throttle off
set speed 500
set evidence [open $::env(PROBE_OUT) w]
set target $::env(TERMINAL_SCROLL)
set injected 0
proc read_word {address} {
    expr {[debug read memory $address] | ([debug read memory [expr {$address+1}]] << 8)}
}
proc write_le {address value size} {
    for {set i 0} {$i < $size} {incr i} {
        debug write memory [expr {$address+$i}] [expr {($value >> (8*$i)) & 255}]
    }
}
proc position_player {} {
    global target
    write_le [expr {$::env(PENGUIN_ADDR)+4}] [expr {($target+112) << 8}] 4
}
proc poll_outcome {} {
    global evidence target injected
    set scroll [read_word 0xD803]
    if {!$injected && $scroll == $target} {
        set y [expr {$scroll+183}]
        write_le $::env(EGG_STATE_ADDR) 0x13 1
        write_le $::env(EGG_PUBLIC_STATE_ADDR) 0x13 1
        write_le $::env(EGG_Y_ADDR) $y 2
        write_le $::env(EGG_Y_FP_ADDR) [expr {$y<<8}] 4
        write_le $::env(EGG_VY_ADDR) 0x100 2
        write_le $::env(EGG_GROUNDED_ADDR) 0 1
        set injected 1
        puts $evidence "injected state13 scroll=$scroll world_y=$y"
    }
    set outcome [debug read memory 0xD827]
    if {$outcome != 0} {
        set lives [debug read memory $::env(LIVES_ADDR)]
        set world_y [read_word $::env(EGG_Y_ADDR)]
        set expected [expr {$target == 784 ? 2 : 1}]
        if {$expected == 2} {set expected_lives 3} else {set expected_lives 2}
        if {$injected && $outcome == $expected && $lives == $expected_lives &&
            ($outcome == 1 || $world_y == $target+176)} {
            puts $evidence "PASS outcome=$outcome lives=$lives world_y=$world_y scroll=$scroll"
            screenshot $::env(PROBE_PNG)
            close $evidence
            exit
        }
        puts $evidence "FAIL outcome=$outcome lives=$lives world_y=$world_y scroll=$scroll"
        close $evidence
        exit 1
    }
    after time 0.002 poll_outcome
}
after time 11 {position_player; poll_outcome}
after time 36 {
    puts $evidence "FAIL timeout scroll=[read_word 0xD803] injected=$injected"
    close $evidence
    exit 1
}
