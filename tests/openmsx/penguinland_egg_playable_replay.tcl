set throttle off
set speed 500
if {![info exists ::env(PROBE_OUT)]} {error "PROBE_OUT missing"}
set f [open $::env(PROBE_OUT) w]
proc snap {prefix} {
 global f
 puts $f "${prefix}_PC=[reg PC]"
 foreach i {0 1 2 9 10 11 12 13 15 35 36 37 38 39 40 41 42 43 44 45 46 47} {puts $f "${prefix}_ram_$i=[debug read memory [expr {0xD800+$i}]]"}
 foreach {name address} {tl 0x814c tr 0x814d bl 0x816c br 0x816d} {puts $f "${prefix}_pnt_$name=[debug read VRAM $address]"}
 flush $f
}
after time 9.6 {keymatrixdown 8 16}
after time 10.0 {keymatrixup 8 16}
after time 10.1 {keymatrixdown 8 16; keymatrixdown 8 1}
after time 10.2 {keymatrixup 8 1}
after time 10.5 {keymatrixup 8 16}
after time 11.4 {keymatrixdown 8 16}
# Release LEFT at the actual contact coordinate, independent of MSX BIOS
# startup/interrupt timing and emulator CPU speed. Never modify game memory.
set ::pl_poll_ticks 0
proc pl_stop_at_x126 {} {
    incr ::pl_poll_ticks
    set x [debug read memory 0xD801]
    if {$x == 126} {
        keymatrixup 8 16
        puts $::f "position_guard_x=$x"
        puts $::f "position_guard_ticks=$::pl_poll_ticks"
        flush $::f
    } elseif {$x < 126} {
        keymatrixup 8 16
        error "position guard overshot X126 (X=$x)"
    } elseif {$::pl_poll_ticks >= 500} {
        keymatrixup 8 16
        error "position guard timeout (X=$x)"
    } else {
        after time 0.004 {pl_stop_at_x126}
    }
}
after time 11.45 {pl_stop_at_x126}
after time 12.4 {snap before}
after time 12.5 {if {$::env(PROBE_SCENARIO) eq "action"} {keymatrixdown 6 2}}
after time 12.7 {keymatrixup 6 2}
after time 19.8 {set speed 100; set throttle on}
after time 20 {snap after}
after time 20.4 {if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}; close $f; exit}
