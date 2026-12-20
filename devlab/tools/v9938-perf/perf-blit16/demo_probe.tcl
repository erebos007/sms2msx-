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
proc screen_ok {page} {
 global bg
 set want $bg
 compose_obj want [byte 0xc00a] [byte 0xc00b] 16 16 16 1
 compose_obj want [byte 0xc008] [byte 0xc009] 0 16 16 1
 compose_obj want 224 8 [expr {32+8*[byte 0xc00c]}] 8 12 0
 expr {[debug read_block VRAM [expr {32768*$page}] 27136] eq $want}
}
proc immutable_ok {} {
 global bg atlas
 expr {[debug read_block VRAM 98304 27136] eq $bg && [debug read_block VRAM 65536 2048] eq $atlas}
}
proc log_event {event args} {
 global fh
 puts $fh [join [concat [list $event [machine_info time] [word 0xc000] [word 0xc002] [word 0xc004] [byte 0xc006] [byte 0xc007] [byte 0xc008] [byte 0xc009] [byte 0xc00a] [byte 0xc00b] [byte 0xc00c] [byte 0xc00d]] $args] "\t"]
}
debug set_bp $::env(START) {} {
 log_event start [immutable_ok] [expr {[debug read_block VRAM 0 27136] eq $bg && [debug read_block VRAM 32768 27136] eq $bg}]
 keymatrixdown 8 128
}
debug set_bp $::env(UPDATE) {} {log_event update}
debug set_bp $::env(READY) {} {
 log_event ready [screen_ok [byte 0xc007]] [immutable_ok]
}
debug set_bp $::env(FLIP) {} {
 set n [word 0xc002]
 log_event flip [screen_ok [byte 0xc006]] [immutable_ok] [expr {[debug read "VDP regs" 2]==31+32*[byte 0xc006]}]
 if {$n==40} {keymatrixup 8 128;keymatrixdown 8 64}
 if {$n==70} {
  set f [open $::env(CAPTURE) wb]
  fconfigure $f -translation binary -encoding binary
  puts -nonewline $f [debug read_block VRAM [expr {32768*[byte 0xc006]}] 27136]
  close $f
  keymatrixup 8 64;keymatrixdown 8 16
 }
 if {$n==105} {keymatrixup 8 16;keymatrixdown 8 32}
 if {$n==145} {keymatrixup 8 32}
 if {$n==160} {close $fh;exit}
}
after time 15 {log_event timeout;close $fh;exit}
