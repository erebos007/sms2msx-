source [file join [file dirname [info script]] .. .. cache_route.tcl]
set epoch [open "$::env(LOG).epoch" w]
set previous {}
set previous_objects {}
debug set_bp 0x8400 {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 set all [debug read_block VRAM 0x3800 2048][debug read_block memory 0xef00 2048]
 set objects [debug read_block VRAM 0x38e0 1824][debug read_block memory 0xefe0 1824]
 puts $epoch [list $t [expr {$all eq $previous}] [expr {$objects eq $previous_objects}]]
 set previous $all
 set previous_objects $objects
}
