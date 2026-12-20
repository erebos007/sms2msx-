set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
proc read_binary {path} {
 set f [open $path rb]
 fconfigure $f -translation binary -encoding binary
 set data [read $f]
 close $f
 return $data
}
set bg [read_binary $::env(BACKGROUND)]
set atlas [read_binary $::env(ATLAS)]
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc pixel_get {data x y} {
 binary scan [string index $data [expr {$y*128+$x/2}]] c v
 expr {$x&1 ? $v&15 : ($v>>4)&15}
}
proc compose_obj {var x y sx w h transparent} {
 upvar $var data
 global atlas
 for {set yy 0} {$yy<$h} {incr yy} {
  for {set xx 0} {$xx<$w} {incr xx} {
   set v [pixel_get $atlas [expr {$sx+$xx}] $yy]
   if {$transparent && !$v} continue
   set px [expr {$x+$xx}]
   set at [expr {($y+$yy)*128+$px/2}]
   binary scan [string index $data $at] c old
   if {$px&1} {set new [expr {($old&240)|$v}]} else {set new [expr {($old&15)|($v<<4)}]}
   set data [string replace $data $at $at [binary format c $new]]
  }
 }
}
proc bytes {a n} {
 set r {}
 for {set i 0} {$i<$n} {incr i} {lappend r [byte [expr {$a+$i}]]}
 return $r
}
proc compose_snapshot {s} {
 global bg
 lassign $s x y tx ty score key load d1 d2 d3
 set want $bg
 if {$load} {
  compose_obj want $d1 32 112 16 16 1
  compose_obj want $d2 176 128 16 16 1
  compose_obj want $d3 112 144 16 16 1
 }
 compose_obj want $tx $ty 16 16 16 1
 compose_obj want $x $y 0 16 16 1
 compose_obj want 224 8 [expr {32+8*$score}] 8 12 0
 return $want
}
proc immutable_ok {} {
 global bg atlas
 expr {[debug read_block VRAM 98304 27136] eq $bg && [debug read_block VRAM 65536 2048] eq $atlas}
}
proc front_ok {} {
 global wantfront
 expr {[debug read_block VRAM [expr {32768*[byte 0xc006]}] 27136] eq $wantfront && [debug read "VDP regs" 2]==31+32*[byte 0xc006]}
}
proc log_event {event {special 1}} {
 global fh
 set meta [list [word 0xc000] [word 0xc002] [word 0xc004] [byte 0xc006] [byte 0xc007] [byte 0xc012] [byte 0xc013] [byte 0xc014] [byte 0xc015] [byte 0xc016] [byte 0xc017] [word 0xc018] [word 0xc01a] [word 0xc052] [word 0xc054] [byte 0xc056] [word 0xc057] [word 0xc059] [word 0xc05b]]
 set psg [debug read "PSG regs" 8]
 puts $fh [join [concat [list $event [machine_info time]] $meta [bytes 0xc008 10] [bytes 0xc036 10] [list $psg [front_ok] [immutable_ok] $special]] "	"]
}
debug set_bp $::env(START) {} {
 set wantfront $bg
 log_event start [expr {[debug read_block VRAM 32768 27136] eq $bg}]
 keymatrixdown 8 128
}
debug set_bp $::env(ADMIT) {} {log_event admit}
debug set_bp $::env(SUBMIT) {} {
 set dest [expr {[debug read "VDP regs" 38]+256*([debug read "VDP regs" 39]&3)}]
 log_event submit [expr {$dest/256==[byte 0xc007] && [byte 0xc006]!=[byte 0xc007]}]
}
debug set_bp $::env(COMPLETE) {} {log_event complete [expr {([debug read "VDP status regs" 2]&1)==0}]}
debug set_bp $::env(READY) {} {
 set want [compose_snapshot [bytes 0xc036 10]]
 log_event ready [expr {[debug read_block VRAM [expr {32768*[byte 0xc007]}] 27136] eq $want && ([debug read "VDP status regs" 2]&1)==0}]
}
debug set_bp $::env(FLIP) {} {
 set wantfront [compose_snapshot [bytes 0xc036 10]]
 log_event flip
 if {[word 0xc000]>=100 && ![info exists captured]} {
  set captured 1
  set f [open $::env(CAPTURE) wb]
  fconfigure $f -translation binary -encoding binary
  puts -nonewline $f [debug read_block VRAM [expr {32768*[byte 0xc006]}] 27136]
  close $f
 }
}
debug set_bp $::env(UPDATE) {} {
 set n [word 0xc000]
 log_event tick
 set phase [expr {$n%240}]
 if {$phase==0} {keymatrixdown 8 128}
 if {$phase==40} {keymatrixup 8 128;keymatrixdown 8 64}
 if {$phase==60 && $::env(PROFILE) ne "baseline"} {keymatrixdown 8 1}
 if {$phase==70} {keymatrixup 8 64;keymatrixdown 8 16}
 if {$phase==105} {keymatrixup 8 16;keymatrixdown 8 32}
 if {$phase==145} {keymatrixup 8 32}
 if {$phase==156 && $::env(PROFILE) ne "baseline"} {keymatrixup 8 1}
 if {$n==$::env(TICKS)} {log_event end;close $fh;exit}
}
after time 40 {log_event timeout;close $fh;exit}
