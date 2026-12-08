source [file join [file dirname [info script]] penguinland_telemetry.tcl]
set throttle off
set speed 500
if {![info exists ::env(PROBE_OUT)]} {error "PROBE_OUT missing"}
set f [open $::env(PROBE_OUT) w]
proc snap {prefix} {
 global f
 puts $f "${prefix}_PC=[reg PC]"
 foreach i {0 1 2 9 10 11 12 13 15 35 36 37 38 39 40 41 42 43 44 45 46 47} {puts $f "${prefix}_ram_$i=[debug read memory [pl_result_addr $i]]"}
 foreach {name address} {tl 0x814c tr 0x814d bl 0x816c br 0x816d} {puts $f "${prefix}_pnt_$name=[debug read VRAM $address]"}
 flush $f
}
# Drive the fixture by completed game services. Its input timing does
# not depend on BIOS boot duration or on how many VBlanks the ROM skips.
set phase start
set last_frame -1
set jumped 0
set left_frame 0
set jump_frame 0
set action_frame 0
set last_x -1
set stable 0
proc replay_step {} {
 global f phase last_frame jumped left_frame jump_frame action_frame last_x stable
 if {[debug read memory [pl_result_addr 0x00]] != 199} {
    after time 0.002 replay_step
    return
 }
 set frame [expr {[debug read memory [pl_result_addr 0x07]]+256*[debug read memory [pl_result_addr 0x08]]}]
 if {$frame == $last_frame} {
    after time 0.002 replay_step
    return
 }
 set last_frame $frame
 set x [debug read memory [pl_result_addr 0x01]]
 set y [debug read memory [pl_result_addr 0x02]]
 set grounded [debug read memory [pl_result_addr 0x09]]
 switch -- $phase {
    start {
        if {$frame >= 16 && $grounded} {
            keymatrixdown 8 16
            set left_frame $frame
            set phase left
        }
    }
    left {
        if {$jumped && $frame == $jump_frame+5} {keymatrixup 8 1}
        if {$x<=116} {
            keymatrixup 8 16
            keymatrixup 8 1
            set phase settle
        } elseif {!$jumped && $frame-$left_frame>=24} {
            keymatrixdown 8 1
            set jumped 1
            set jump_frame $frame
        }
    }
    settle {
        if {$x==$last_x && $grounded && $y==64} {incr stable} else {set stable 0}
        if {$stable>=4 && $x>=104 && $x<=119} {
            snap before
            if {$::env(PROBE_SCENARIO) eq "action"} {keymatrixdown 6 2}
            set action_frame $frame
            set phase action
        }
    }
    action {
        if {$frame-$action_frame>=4} {keymatrixup 6 2}
        if {$frame-$action_frame>=144} {
            snap after
            if {[llength [info procs pl_trace_capture_stable]]} {pl_trace_capture_stable}
            if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
            close $f
            exit
        }
    }
 }
 set last_x $x
 after time 0.002 replay_step
}
after time 0.2 replay_step
after time 60 {
    puts stderr "H28 input replay timed out in phase $phase"
    close $f
    exit 1
}
