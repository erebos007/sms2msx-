source [file join [file dirname [info script]] .. .. cache_route.tcl]
set gen_log [open "$::env(LOG).generation" w]
set previous_source {}
set invalidated 1
set previous_active 0
set reuse 0
proc invalidate {producer} {
 set ::invalidated 1
 lappend ::producers $producer
}
set producers {startup}
debug set_bp 0xea01 {} {invalidate asset}
debug set_bp 0xed0e {} {invalidate dynamic}
debug set_bp 0x8500 {[b 0xe707]==17} {invalidate details}
debug set_bp 0xfc00 {} {invalidate enter}
debug set_bp 0xfc06 {} {invalidate leave}
debug set_bp 0x8400 {$t>0 && [b 0xe707]==32 && [b 0xe760]} {
 set source [debug read_block VRAM 0x3800 2048][debug read_block memory 0xef00 2048]
 if {!$invalidated && $source ne $previous_source} {error "untracked source generation at tick $t"}
 puts $gen_log [list $t $invalidated [expr {$source eq $previous_source}] $producers]
 set previous_source $source
 set previous_active [b 0xe78e]
 set invalidated 0
 set producers {}
}
