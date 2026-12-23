# Capture when a new horizontal prediction can reuse the clean previous page.
source [file join [file dirname [info script]] .. .. cache_route.tcl]
set overlap [open "$::env(LOG).overlap" w]
set previous_origin 0
debug set_bp 0xa800 {$t>0 && [b 0xe760] && [b 0xe707]==33 && [b 0xe769]==0} {
 set previous_origin [b 0xe778]
}
debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15} {
 puts $overlap [list $t [w 0xe762] [w 0xe764] $previous_origin [binary encode hex [debug read_block memory 0xff15 15]]]
}
