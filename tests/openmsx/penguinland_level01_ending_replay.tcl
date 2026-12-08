source [file join [file dirname [info script]] penguinland_telemetry.tcl]
# Instrumented terminal handler test; no claim about the full route.
set throttle off
set speed 500
set save_settings_on_exit false
set auto_enable_reverse false
set minframeskip 15
set evidence [open $::env(PROBE_OUT) w]
set injected 0
set seen 0
proc byte addr {debug read memory $addr}
proc word addr {expr {[byte $addr]+256*[byte [expr {$addr+1}]]}}
proc store {addr value size} {
    for {set i 0} {$i<$size} {incr i} {
        debug write memory [expr {$addr+$i}] [expr {($value>>(8*$i))&255}]
    }
}
proc step {} {
    global evidence injected
    if {[byte [pl_result_addr 0x00]]!=0xc7} return
    set frame [word [pl_result_addr 0x07]]
    if {$frame<16} return
    set scroll [word [pl_result_addr 0x03]]
    if {$scroll<784} {
        store $::env(CAMERA_ADDR) 784 2
        store [expr {$::env(PLAYER_ADDR)+4}] [expr {(784+112)<<8}] 4
        return
    }
    if {!$injected} {
        set y [expr {$scroll+183}]
        store $::env(EGG_STATE_ADDR) 0x13 1
        store $::env(EGG_PUBLIC_STATE_ADDR) 0x13 1
        store $::env(EGG_Y_ADDR) $y 2
        store $::env(EGG_Y_FP_ADDR) [expr {$y<<8}] 4
        store $::env(EGG_VY_ADDR) 256 2
        store $::env(EGG_GROUNDED_ADDR) 0 1
        set injected 1
        puts $evidence "injected state13 at scroll=$scroll y=$y frame=$frame"
        flush $evidence
    }
}
proc observe {} {
    global evidence injected seen
    set state [byte [pl_result_addr 0x27]]
    if {$state==1} {
        puts $evidence "FAIL loss before the ending at scroll=[word [pl_result_addr 0x03]] injected=$injected"
        close $evidence
        exit 1
    }
    if {$state==2 && !$seen} {
        set seen 1
        puts $evidence "victory started at scroll=[word [pl_result_addr 0x03]] time=[word $::env(TIME_ADDR)]"
        flush $evidence
    }
    if {$state==3} {
        set time [expr {[word $::env(TIME_ADDR)]>>8}]
        set score [format "%02x%02x%02x" [byte [expr {$::env(SCORE_ADDR)+2}]] [byte [expr {$::env(SCORE_ADDR)+1}]] [byte $::env(SCORE_ADDR)]]
        set panel 0
        for {set r 14} {$r<19} {incr r} {
            for {set x 5} {$x<27} {incr x} {
                set vaddr [expr {0x8000+((98+$r)&31)*32+$x}]
                if {[debug read VRAM $vaddr]>=229} {incr panel}
            }
        }
        set expected [format "%06d" [expr {$time*50+3000}]]
        set misses [word [pl_result_addr 0x0A]]
        if {$panel==110 && $score eq $expected && $misses==0} {
            puts $evidence "PASS complete ending panel tiles=$panel score=$score time=$time vblank_overruns=$misses"
        } else {
            puts $evidence "FAIL ending tiles=$panel score=$score expected=$expected time=$time vblank_overruns=$misses"
        }
        close $evidence
        catch {screenshot $::env(PROBE_PNG)}
        exit [expr {$panel!=110 || $score ne $expected || $misses!=0}]
    }
    after time 0.1 observe
}
debug watchpoint create -type write_mem -address [pl_result_addr 0x2F] -command step
after time 15 observe
after time 260 {
    puts $evidence "FAIL timeout ending phase=[byte [pl_result_addr 0x27]] scroll=[word [pl_result_addr 0x03]]"
    close $evidence
    exit 1
}
