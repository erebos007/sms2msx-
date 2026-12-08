source [file join [file dirname [info script]] penguinland_telemetry.tcl]
# Wait with no controls for the original 0800h anti-idle timer.
set throttle off
set speed 500
set save_settings_on_exit false
set auto_enable_reverse false
set evidence [open $::env(PROBE_OUT) w]
set seen 0
set release 0
set flight_seen 0
proc read_word {address} {
    expr {[debug read memory $address] | ([debug read memory [expr {$address+1}]] << 8)}
}
proc sample_cameel {} {
    global evidence seen release flight_seen
    set base $::env(CAMEEL_ADDR)
    set frame [read_word $::env(FRAME_ADDR)]
    if {!$seen && [debug read memory [expr {$base+7}]]} {
        set seen 1
        set x [read_word [expr {$base+3}]]
        set y [read_word [expr {$base+5}]]
        puts $evidence "spawn frame=$frame x_fp=$x y_fp=$y"
        if {$frame != 2048 || $x != 0xf800 || $y != 0x1000} {
            puts $evidence "FAIL spawn"
            close $evidence
            exit 1
        }
        screenshot $::env(PROBE_PNG)
    }
    if {$seen && !$flight_seen && [debug read memory [expr {$base+7}]]} {
        set bird_x [expr {[read_word [expr {$base+3}]]>>8}]
        set count [debug read memory [pl_result_addr 0x0F]]
        for {set sprite 0} {$sprite<$count} {incr sprite} {
            set x [debug read VRAM [expr {[pl_sat_base]+1+4*$sprite}]]
            if {$x==(255&($bird_x-12)) || $x==(255&($bird_x+4))} {set flight_seen 1}
        }
    }
    if {$seen && !$release && [debug read memory [expr {$base+16}]]} {
        set release 1
        puts $evidence "release frame=$frame x_fp=[read_word [expr {$base+3}]]"
    }
    if {[debug read memory [pl_result_addr 0x27]] == 1} {
        set lives [debug read memory $::env(LIVES_ADDR)]
        set overrun [read_word [pl_result_addr 0x0A]]
        set pending [debug read memory [pl_result_addr 0x0D]]
        if {$seen && $release && $flight_seen && $lives==2 && !$overrun && !$pending} {
            puts $evidence "PASS egg hit frame=$frame lives=$lives vblank_overrun=$overrun pending=$pending"
            close $evidence
            exit
        }
        puts $evidence "FAIL contact seen=$seen release=$release rendered=$flight_seen lives=$lives overrun=$overrun pending=$pending"
        close $evidence
        exit 1
    }
    after time 0.002 sample_cameel
}
proc status {} {
    global evidence
    set base $::env(CAMEEL_ADDR)
    set state {}
    for {set i 0} {$i < 18} {incr i} {
        lappend state [format %02X [debug read memory [expr {$base+$i}]]]
    }
    puts $evidence "status frame=[read_word [pl_result_addr 0x07]] camera=[read_word [pl_result_addr 0x03]] outcome=[debug read memory [pl_result_addr 0x27]] model=$state"
    flush $evidence
    after time 10 status
}
after time 10 {sample_cameel; status}
after time 420 {
    puts $evidence "FAIL timeout seen=$seen release=$release rendered=$flight_seen"
    close $evidence
    exit 1
}
