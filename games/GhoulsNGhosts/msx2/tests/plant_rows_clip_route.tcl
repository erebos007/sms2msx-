source [file join [file dirname [info script]] plant_rows_origin_route.tcl]
debug set_bp 0xb500 {$t>0 && [debug read memory 0xe707]==33 && [debug read memory 0xe760]} {
 set fd [open "$::env(LOG).anchors" a]
 puts $fd [list $t [binary encode hex [debug read_block memory 0xc05e 2]] [binary encode hex [debug read_block memory 0xc037 6]] [binary encode hex [debug read_block memory 0xc801 3]] [binary encode hex [debug read_block memory 0xe761 17]]]
 close $fd
}
