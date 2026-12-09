source [file join [file dirname [info script]] penguinland_telemetry.tcl]
set throttle off
set speed 500
set save_settings_on_exit false
set auto_enable_reverse false
set scanline 0
set minframeskip 0
set maxframeskip 0
set evidence [open $::env(PROBE_OUT) w]
set phase ready
set first 0
set recovery_x 0

proc byte addr {debug read memory $addr}
proc word addr {expr {[byte $addr]+256*[byte [expr {$addr+1}]]}}
proc store {addr value count} {
    for {set i 0} {$i<$count} {incr i} {
        debug write memory [expr {$addr+$i}] [expr {($value>>(8*$i))&255}]
    }
}
proc drop_block player {
    # Drop a real moving-block actor across the player's hitbox.
    set block $::env(BLOCK_ADDR)
    store $block [expr {[word [expr {$player+5}]]+11}] 2
    store [expr {$block+2}] 0 2
    store [expr {$block+4}] [expr {[byte [expr {$player+1}]]+8}] 1
    store [expr {$block+5}] 0 1
    store [expr {$block+6}] 37 1
}
proc step {} {
    global phase first recovery_x evidence
    if {[byte [pl_result_addr 0]]!=199} return
    set frame [word [pl_result_addr 7]]
    if {$frame<16} return
    set player $::env(PLAYER_ADDR)
    set reaction [byte $::env(REACTION_ADDR)]
    set scroll [word [pl_result_addr 3]]
    switch -- $phase {
        ready {
            if {![byte [expr {$player+10}]]} return
            set page [expr {[debug read {VDP regs} 5]==0x5F ? 0xAE00 : 0xAA00}]
            set ink {}
            set backing {}
            for {set i 0} {$i<32} {incr i} {
                set addr [expr {$page+4*$i}]
                set y [debug read VRAM $addr]
                if {$y==216} break
                set x [debug read VRAM [expr {$addr+1}]]
                if {$y!=175} continue
                set color [debug read VRAM [expr {$page-512+16*$i+2}]]
                if {$color==1} {lappend ink $x}
                if {$color==2} {
                    set pattern [debug read VRAM [expr {$addr+2}]]
                    set mask [binary encode hex [debug read_block VRAM [expr {0xA000+8*$pattern}] 32]]
                    if {$mask eq "ffffffffffffffffff00000000000000ffffffffffffffffff00000000000000"} {lappend backing $x}
                }
            }
            if {$ink ne {176 192 208 216} || $backing ne {176 192 208}} {
                puts $evidence "FAIL clock ink=$ink backing=$backing"
                close $evidence
                exit 1
            }
            drop_block $player
            set phase await_hit
        }
        await_hit {
            if {$reaction} {
                set first $frame
                set phase await_recovery
            }
        }
        await_recovery {
            if {$reaction} return
            set y [word [expr {$player+5}]]
            if {$frame-$first!=256 || $y!=$scroll ||
                [byte [expr {$player+10}]] || [byte $::env(ONEGG_ADDR)]} {
                puts $evidence "FAIL recovery at frame=$frame hit=$first y=$y scroll=$scroll"
                close $evidence
                exit 1
            }
            set recovery_x [byte [expr {$player+1}]]
            set phase move
            keymatrixdown 8 128
        }
        move {
            if {[byte [expr {$player+1}]]!=$recovery_x &&
                [word [expr {$player+5}]]>$scroll} {
                keymatrixup 8 128
                set first $frame
                set phase await_second_block
            }
        }
        await_second_block {
            if {$frame-$first>=68 && [byte [expr {$player+10}]]} {
                drop_block $player
                set phase await_second_hit
            }
        }
        await_second_hit {
            if {$reaction} {
                store [expr {$player+4}] [expr {($scroll+200)<<8}] 4
                set phase offscreen
            }
        }
        offscreen {
            if {$reaction || [word [expr {$player+5}]]!=$scroll} {
                puts $evidence "FAIL reaction left the viewport without recovering"
                close $evidence
                exit 1
            }
            screenshot $::env(PROBE_PNG)
            puts $evidence "PASS legible clock, block hit, restored control and offscreen recovery"
            close $evidence
            exit
        }
    }
}
debug watchpoint create -type write_mem -address [pl_result_addr 0x2F] -command step
after time 75 {
    puts $evidence "FAIL timeout phase=$phase"
    close $evidence
    exit 1
}
