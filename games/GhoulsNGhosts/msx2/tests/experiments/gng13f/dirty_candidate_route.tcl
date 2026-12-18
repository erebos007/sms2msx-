source [file join [file dirname [info script]] dirty_overlap_probe.tcl]
set decisions [open "$::env(LOG).decisions" w]
debug set_bp $::env(COPY_DECISION) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 puts $decisions [list $t [status] [w 0xe762] [w 0xe764] $previous_origin [b 0xe7a3] [binary encode hex [debug read_block memory 0xff15 15]]]
}
