set throttle off
set renderer none
set mute on
set started 0
proc ready {} {
 if {[debug read memory 0xc100]!=165} {after time 0.02 ready;return}
 debug write {VDP regs} 9 [expr {$::env(HZ)==50?2:0}]
 set data ""
 for {set x 0} {$x<120} {incr x} {append data [binary format c [expr {($x*13+7)&255}]]}
 debug write_block memory 0xc400 $data
 debug write_block VRAM 65536 [string repeat [binary format c 204] 32768]
 debug write_block VRAM 98304 [string repeat "$data[string repeat [binary format c 165] 8]" 256]
 set sat ""
 for {set i 0} {$i<32} {incr i} {
  append sat [binary format c* [list [expr {15+48*($i/8)}] [expr {16+28*($i%8)}] 0 0]]
 }
 debug write_block VRAM 0x1e00 $sat
 debug write_block VRAM 0x1c00 [string repeat [binary format c 2] 512]
 debug write_block VRAM 0x4000 [string repeat [binary format c 255] 32]
 debug write memory 0xc102 $::env(SPRITES)
 debug write memory 0xc101 $::env(MODE)
 set ::started 1
}
debug set_bp $::env(BEGIN) {$started} {set t0 [machine_info time]}
debug set_bp $::env(HOLD) {$started} {
 set f [open "$::env(OUT).log" w]
 puts $f [list $t0 [machine_info time] [expr {[debug read {VDP status regs} 2]&1}]]
 close $f
 set f [open "$::env(OUT).vram" wb]
 puts -nonewline $f [debug read_block VRAM 65536 32768]
 close $f
 exit
}
after time 0.02 ready
after time 12 {exit}
