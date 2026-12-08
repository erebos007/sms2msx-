source [file join [file dirname [info script]] penguinland_telemetry.tcl]
set throttle off
set speed 500
# openMSX 22.0 C0 diagnostic probe for Agent C PR #25.
# Usage: SMS2MSX_PROBE_REPORT=/tmp/result.txt SMS2MSX_PROBE_PNG=/tmp/screen.png
#   openmsx -machine C-BIOS_MSX2_64K -cart ROM -romtype ASCII8 \
#     -script tests/openmsx/penguinland_c0_pr25_probe.tcl
# Runs after 30 simulated seconds to allow the original Level01 boot and
# the opt-in diagnostic camera sweep to complete; no input is injected.
if {![info exists ::env(SMS2MSX_PROBE_REPORT)]} {
    error "SMS2MSX_PROBE_REPORT is required"
}
after time 30 {
    set throttle on
    set speed 100
    after realtime 0.8 {
    set f [open $::env(SMS2MSX_PROBE_REPORT) w]
    puts $f "pc=[reg PC]"
    for {set i 0} {$i < 28} {incr i} {
        puts $f [format "ram_%02d=%d" $i [debug read memory [pl_result_addr $i]]]
    }
    puts $f "vdp_r23=[debug read {VDP regs} 23]"
    # WORLD row 50 maps to physical MSX2 ring row 18, independently of
    # SMS name-table modulo-28 behavior. Four PNT cells are 2x2.
    foreach {key offset} {
        pnt_tl 0 pnt_tr 1 pnt_bl 32 pnt_br 33
    } {
        puts $f "$key=[debug read VRAM [expr {0x8000+18*32+2+$offset}]]"
    }
    if {[info exists ::env(SMS2MSX_PROBE_PNG)]} {
        screenshot -raw $::env(SMS2MSX_PROBE_PNG)
    }
    close $f
    exit
    }
}
