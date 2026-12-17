set throttle off
set renderer none
set mute on
set f [open "$::env(OUT).log" w]
set started 0
set issue_count 0
proc ready {} {
 if {[debug read memory 0xc100]!=165} {after time 0.02 ready;return}
 debug write {VDP regs} 9 [expr {$::env(HZ)==50?2:0}]
 set bytes ""
 for {set y 0} {$y<256} {incr y} {
  for {set x 0} {$x<128} {incr x} {
   append bytes [binary format c [expr {($x*13+$y*7+($y>>3))&255}]]
  }
 }
 debug write_block VRAM 65536 $bytes
 debug write_block VRAM 98304 [string repeat [binary format c 204] 32768]
 debug write memory 0xc101 $::env(MODE)
}
debug set_bp $::env(BEGIN) {} {
 set started 1
 set t0 [machine_info time]
}
debug set_bp $::env(ISSUE) {$started} {
 incr issue_count
 set ce [expr {[debug read {VDP status regs} 2]&1}]
 puts $f [list issue $issue_count $ce [debug read {VDP regs} 15] [binary encode hex [debug read_block memory [reg HL] 15]]]
}
debug set_bp $::env(HOLD) {} {
 if {!$started} {error "fixture not started"}
 puts $f [list done [machine_info time] $t0 [binary encode hex [debug read_block memory 0xc102 6]] [debug read memory 0xc202] [expr {[debug read {VDP status regs} 2]&1}] [debug read {VDP regs} 15]]
 set out [open "$::env(OUT).vram" wb]
 puts -nonewline $out [debug read_block VRAM 65536 65536]
 close $out
 close $f
 exit
}
after time 0.02 ready
after time 8 {puts $f TIMEOUT;close $f;exit}
