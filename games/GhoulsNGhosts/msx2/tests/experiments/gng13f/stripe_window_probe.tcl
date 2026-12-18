source [file join [file dirname [info script]] .. .. cache_route.tcl]
set wave [open "$::env(LOG).window" w]
debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL] == 0xff15} {
 puts $wave [list $t [b 0xff1f] [b 0xc143] [b 0xe771] [b 0xe769]]
}
