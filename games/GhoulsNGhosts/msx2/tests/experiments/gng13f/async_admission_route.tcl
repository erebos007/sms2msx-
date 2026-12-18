source [file join [file dirname [info script]] source_cache_route.tcl]
if {![llength [info commands status]]} {proc status {} {expr {[debug read {VDP status regs} 2]&1}}}
set async_log [open "$::env(LOG).async" w]
debug set_bp 0xbf40 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 puts $async_log [list enter $t [status]]
}
debug set_bp 0xbf5b {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 puts $async_log [list admit $t [status]]
}
