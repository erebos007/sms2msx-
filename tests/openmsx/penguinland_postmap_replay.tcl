# Exercise the live row scheduler with a debugger-set camera target.
# This uses the gameplay ROM and does not simulate reaching the goal.
set throttle off
set speed 500
after time 12 {
    if {[debug read memory 0xD800] != 199} {error "gameplay did not start"}
    debug write memory $::env(CAMERA_TARGET_ADDR) 16
    debug write memory [expr {$::env(CAMERA_TARGET_ADDR) + 1}] 3
}
after time 45 {
    set f [open $::env(PROBE_OUT) w]
    foreach offset {0 3 4 10 12 13 39} {
        puts $f "ram_$offset=[debug read memory [expr {0xD800 + $offset}]]"
    }
    for {set row 110} {$row < 130} {incr row} {
        set address [expr {0x8000 + ($row & 31) * 32}]
        binary scan [debug read_block VRAM $address 32] H* data
        puts $f "row_$row=$data"
    }
    for {set section 0} {$section < 4} {incr section} {
        set address [expr {110 * 8 + $section * 0x800}]
        foreach {kind base} {patterns 0x2000 colors 0x6000} {
            binary scan [debug read_block VRAM [expr {$base+$address}] 952] H* data
            puts $f "${kind}_$section=$data"
        }
    }
    close $f
    if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}
    exit
}
