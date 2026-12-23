# Synthetic renderer geometry only. Debug writes isolate the mask from the scheduler.
set throttle on
set maxframeskip 0
set mute on
set f [open "$::env(OUT)/fixture.log" w]
set hz 60
set phase 0
set maskmode 0
proc pattern {width} {
 set bits [expr {((1<<$width)-1)<<(16-$width)}]
 return "[string repeat [binary format c [expr {$bits>>8}]] 16][string repeat [binary format c [expr {$bits&255}]] 16]"
}
proc prepare {} {
 global hz phase maskmode f
 set c [expr {($phase+8)%16-8}]
 set left [expr {8+$c}]
 set right [expr {8-$c}]
 debug write {VDP regs} 9 [expr {$hz==50?2:0}]
 debug write {VDP regs} 18 $phase
 # Same green source field; bitmap option fills only edge pixels.
 set row ""
 for {set x 0} {$x<256} {incr x 2} {
  set a [expr {$maskmode==2 && ($x<$left || $x>=256-$right)?12:2}]
  set b [expr {$maskmode==2 && ($x+1<$left || $x+1>=256-$right)?12:2}]
  append row [binary format c [expr {16*$a+$b}]]
 }
 debug write_block VRAM 65536 [string repeat $row 192]
 debug write_block VRAM 16384 "[pattern $left][pattern $right][pattern 16]"
 set sat ""
 set inks ""
 # High priority, nonzero opaque black, no CC or EC.
 if {$maskmode==1} {
  for {set y 0} {$y<192} {incr y 16} {
   if {$left>0} {append sat [binary format cccc [expr {($y-1)&255}] 0 0 0];append inks [string repeat [binary format c 12] 16]}
   if {$right>0} {append sat [binary format cccc [expr {($y-1)&255}] [expr {256-$right}] 4 0];append inks [string repeat [binary format c 12] 16]}
  }
 }
 # Deliberately test sprites protruding through the bitmap-only edge mask.
 foreach x {0 120 240} {
  append sat [binary format cccc 79 $x 8 0]
  append inks [string repeat [binary format c 6] 16]
 }
 append sat [binary format c 216]
 debug write_block VRAM 0x1e00 $sat
 debug write_block VRAM 0x1c00 $inks
 after time 0.10 capture
}
proc capture {} {
 global hz phase maskmode f
 screenshot -raw -size 320 "$::env(OUT)/mask-$hz-$phase-$maskmode.png"
 puts $f [list $hz $phase $maskmode [debug read {VDP regs} 18] [debug read {VDP regs} 9] [debug read {VDP status regs} 2]]
 incr maskmode
 if {$maskmode==3} {set maskmode 0;incr phase}
 if {$phase==16} {set phase 0;if {$hz==50} {close $f;exit};set hz 50}
 prepare
}
proc start {} {
 if {[debug read memory 0xc100]!=165} {after time 0.1 start;return}
 prepare
}
after time 0.1 start
after time 45 {puts $f TIMEOUT;close $f;exit}
