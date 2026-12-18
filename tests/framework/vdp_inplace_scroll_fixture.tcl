set throttle off
set renderer none
set mute on
set f [open "$::env(OUT).log" w]
set started 0
set done 0
proc sample {world y} {expr {($world*13+$y*7+($world>>3)*3)&255}}
proc page {origin} {
 set data ""
 for {set y 0} {$y<256} {incr y} {
  for {set x 0} {$x<128} {incr x} {
   append data [binary format c [sample [expr {$origin+$x}] $y]]
  }
 }
 return $data
}
proc ready {} {
 if {[debug read memory 0xc100]!=165} {after time 0.02 ready;return}
 debug write {VDP regs} 9 [expr {$::env(HZ)==50?2:0}]
 set right [expr {$::env(MODE)&1}]
 set old [expr {$right?120:136}]
 set target [expr {$right?136:120}]
 set edge [expr {$right?120:0}]
 debug write_block VRAM 65536 [page $old]
 debug write_block VRAM 98304 [page 128]
 set data ""
 for {set y 0} {$y<192} {incr y} {
  for {set x 0} {$x<8} {incr x} {
   append data [binary format c [sample [expr {$target+$edge+$x}] $y]]
  }
 }
 debug write_block memory 0xc400 $data
 debug write memory 0xc101 $::env(MODE)
 set ::started 1
 set ::t0 [machine_info time]
}
debug set_bp $::env(ISSUE) {$started} {
 puts $f [list command [expr {[debug read {VDP status regs} 2]&1}] [binary encode hex [debug read_block memory [reg HL] 15]]]
}
debug set_bp $::env(UPLOAD) {$started} {
 puts $f [list upload [debug read memory 0xc104] [debug read memory 0xc103] [expr {[debug read {VDP status regs} 2]&1}]]
}
debug set_bp $::env(HOLD) {$started} {
 set done 1
 puts $f [list done [machine_info time] $t0 [debug read memory 0xc100] [expr {[debug read {VDP status regs} 2]&1}]]
 set fd [open "$::env(OUT).vram" wb]
 puts -nonewline $fd [debug read_block VRAM 65536 65536]
 close $fd
 close $f
 exit
}
after time 0.02 ready
after time 8 {if {!$done} {puts $f TIMEOUT;close $f;exit}}
