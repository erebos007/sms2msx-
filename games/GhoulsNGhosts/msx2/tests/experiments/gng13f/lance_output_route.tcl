source [file join [file dirname [info script]] timing_route.tcl]
set lance [open "$::env(LOG).lance" w]
debug set_bp $::env(LANCE_RETURN) {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 set slot [expr {[reg E]/4}]
 set left [debug read_block VRAM 0x38f0 16]
 set right [debug read_block VRAM 0x3900 16]
 binary scan [debug read_block memory 0xeff0 16] cu* raw
 set inks ""
 foreach value $raw {append inks [binary format c [expr {$value&15}]]}
 set pattern [debug read_block VRAM [expr {0x4000+32*$slot}] 32]
 set colours [debug read_block VRAM [expr {0x1c00+16*$slot}] 16]
 if {$pattern ne "$left$right" || $colours ne $inks} {
  puts $lance [list FAIL $t $slot]; flush $lance; error "merged lance mismatch"
 }
 puts $lance [list PASS $t $slot]
}
