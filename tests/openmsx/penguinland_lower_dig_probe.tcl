# Diagnostic only. Set camera and player to the last class-20 platform.
set throttle off
set speed 500
proc write_le {address value count} {
    for {set i 0} {$i < $count} {incr i} {
        debug write memory [expr {$address+$i}] [expr {($value >> (8*$i)) & 255}]
    }
}
after time 12 {write_le $::env(CAMERA_TARGET_ADDR) 736 2}
after time 41 {
    if {[debug read memory 0xd80c] != 92} {error "camera did not reach row 92"}
    set p $::env(PENGUIN_ADDR)
    write_le $p [expr {208<<8}] 4
    write_le [expr {$p+4}] [expr {848<<8}] 4
    write_le [expr {$p+8}] 0 2
    debug write memory $::env(FACING_ADDR) 1
}
proc lower_snapshot {tag} {
    global file
    foreach i {0 1 2 9 10 12 13 40 41 42 43 44} {
        puts $file "${tag}_ram_$i=[debug read memory [expr {0xd800+$i}]]"
    }
    foreach {name addr} {top 0x819c bottom 0x81bc} {
        puts $file "${tag}_$name=[debug read VRAM $addr]"
    }
}
after time 42 {
    set file [open $::env(PROBE_OUT) w]
    lower_snapshot before
    keymatrixdown 4 8
}
after time 42.25 {keymatrixup 4 8}
after time 46 {lower_snapshot after; close $file; exit}
