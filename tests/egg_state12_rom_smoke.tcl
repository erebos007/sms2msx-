set throttle off
set speed 999
if {![info exists ::env(SMS2MSX_EGG_RESULT_FILE)]} { error "SMS2MSX_EGG_RESULT_FILE required" }
after time 8 {
    set f [open $::env(SMS2MSX_EGG_RESULT_FILE) w]
    for {set i 0} {$i < 6} {incr i} {
        puts $f [debug read memory [expr {0xD800+$i}]]
    }
    close $f
    exit
}