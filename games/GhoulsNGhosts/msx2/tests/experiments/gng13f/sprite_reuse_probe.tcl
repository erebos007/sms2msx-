source [file join [file dirname [info script]] .. .. cache_route.tcl]
set reuse [open "$::env(LOG).reuse" w]
proc sample_cell {id slot pair} {
 set offset [expr {8*($id&254)}]
 set left [debug read_block VRAM [expr {0x3800+$offset}] 16]
 set right [expr {$pair ? [debug read_block VRAM 0x3900 16] : [string repeat [binary format c 0] 16]}]
 set current [debug read_block VRAM [expr {0x4000+8*$slot}] 32]
 set masks [expr {$current eq "$left$right"}]
 set inks [debug read_block memory [expr {0xef00+$offset}] 16]
 binary scan $inks cu* raw
 set expected [binary format cu* [lmap ink $raw {expr {$ink&15}}]]
 set same_inks [expr {$expected eq [debug read_block VRAM [expr {0x1c00+4*$slot}] 16]}]
 puts $::reuse [list $::t $pair $id $slot $masks $same_inks]
}
debug set_bp 0x85ab {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 sample_cell [reg A] [expr {[reg DE]&255}] 0
}
debug set_bp 0x83ce {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 sample_cell 30 [expr {[reg DE]&255}] 1
}
