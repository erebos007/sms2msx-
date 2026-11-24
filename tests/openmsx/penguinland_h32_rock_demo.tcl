# H32 opt-in source-scene integration test, no RAM/VRAM writes or synthetic inputs.
set throttle off
set speed 500
if {![info exists ::env(H32_PROBE_OUT)]} {error "H32_PROBE_OUT missing"}
if {![info exists ::env(H32_VARIANT)]} {error "H32_VARIANT missing"}
set f [open $::env(H32_PROBE_OUT) w]
set ::h32_poll 0
proc h32_sample {} {
    incr ::h32_poll
    set boot [debug read memory 0xD800]
    set frame [expr {[debug read memory 0xD807]+256*[debug read memory 0xD808]}]
    if {$boot == 199 && $frame >= 110} {
        foreach i {0 7 8 13 15 16 17 18 19 31 32 33 34} {
            puts $::f "ram_$i=[debug read memory [expr {0xD800+$i}]]"
        }
        set vals {}
        foreach a {0x8252 0x8253 0x8272 0x8273} {
            lappend vals [debug read VRAM $a]
        }
        puts $::f "pnt_rock=$vals"
        puts $::f "variant=$::env(H32_VARIANT)"
        if {[info exists ::env(H32_PROBE_PNG)]} {screenshot $::env(H32_PROBE_PNG)}
        close $::f
        exit
    }
    if {$::h32_poll >= 400} {
        close $::f
        error "H32 frame110 timeout: boot=$boot frame=$frame"
    }
    after time 0.1 {h32_sample}
}
after time 0.2 {h32_sample}
