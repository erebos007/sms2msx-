source [file join [file dirname [info script]] prewarm_double_route.tcl]
set queue_log [open "$::env(LOG).queue" w]
set fifo {}
set pending_rect {}
proc rect_bytes {x y width height} {
 set result ""
 for {set line 0} {$line<$height} {incr line} {
  append result [debug read_block VRAM [expr {($y+$line)*128+$x/2}] $width]
 }
 return $result
}
proc check_rect {} {
 if {$::pending_rect eq "" || [status]} {return}
 lassign $::pending_rect x y width height expected
 if {[rect_bytes $x $y $width $height] ne $expected} {error "queued command output differs at $::t"}
 set ::pending_rect {}
}
debug set_bp 0xac85 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 lappend fifo [debug read_block memory 0xe792 14][binary format c [reg A]]
 puts $queue_log [list enqueue $t [status]]
}
debug set_bp 0xacae {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 check_rect
 if {[status] || ![llength $fifo]} {error "queue issue boundary $t"}
 set command [debug read_block memory [reg HL] 15]
 if {$command ne [lindex $fifo 0]} {error "descriptor order $t"}
 set fifo [lrange $fifo 1 end]
 binary scan $command su6cu3 words tail
 lassign $words sx sy dx dy width height
 set op [lindex $tail 2]
 set x [expr {$dx & 254}]
 if {$op==0xd0} {
  set bytes [expr {$width/2}]
  set expected [rect_bytes [expr {$sx&254}] $sy $bytes $height]
 } elseif {$op==0x98} {
  set bytes [expr {($width+($dx&1)+1)/2}]
  set expected ""
  for {set line 0} {$line<$height} {incr line} {
   binary scan [debug read_block VRAM [expr {($sy+$line)*128+$sx/2}] [expr {(($sx&1)+$width+1)/2}]] cu* source
   binary scan [debug read_block VRAM [expr {($dy+$line)*128+$x/2}] $bytes] cu* dest
   for {set k 0} {$k<$width} {incr k} {
    set source_pixel [expr {$k+($sx&1)}]
    set ink [expr {([lindex $source [expr {$source_pixel/2}]] >> (($source_pixel&1)?0:4))&15}]
    if {$ink==0} continue
    set pixel [expr {$k+($dx&1)}]
    set i [expr {$pixel/2}]
    set old [lindex $dest $i]
    if {$pixel&1} {lset dest $i [expr {($old&240)|$ink}]} else {lset dest $i [expr {($old&15)|($ink<<4)}]}
   }
   append expected [binary format cu* $dest]
  }
 } else {error "unexpected queued operation $op"}
 set pending_rect [list $x $dy $bytes $height $expected]
 puts $queue_log [list issue $t $op $width]
}
debug set_bp 0xa421 {$t>0 && [b 0xe760]} {check_rect}
debug set_bp 0xff5c {$t>0 && [b 0xe760]} {check_rect}
debug set_bp 0xec28 {$t>0 && [b 0xe760]} {
 check_rect
 if {[llength $fifo]} {error "queue not empty at publication $t"}
}
debug set_bp 0x1984 {$t>0 && [b 0xe760]} {check_rect}
