source [file join [file dirname [info script]] bitmap_pair_route.tcl]
set inplace_log [open "$::env(LOG).inplace" w]
set old_pages [open "$::env(LOG).oldpages" wb]
set previous_origin 0
proc require_inplace {ok msg} {
 if {!$ok} {puts $::inplace_log [list FAIL $::t $msg]; flush $::inplace_log; error $msg}
}
debug set_bp 0xa800 {$t>0 && [b 0xe760] && [b 0xe707]==33 && [b 0xe769]==0} {
 set previous_origin [b 0xe778]
}
if {[info exists ::env(INPLACE_DIRTY)]} {
 debug set_bp $::env(DIRTY_DECISION) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
  set front [b 0xe761]
  set origin [w 0xe762]
  set target [w 0xe764]
  if {[b 0xff17]==0} {
   puts -nonewline $old_pages [binary format s [expr {2*$origin-$target}]]
   puts -nonewline $old_pages [debug read_block VRAM [expr {32768*($front^1)}] 24576]
  }
  puts $inplace_log [list decision $t $origin $target $previous_origin [binary encode hex [debug read_block memory 0xff15 15]]]
 }
}
debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15 && [b 0xe7a3]==1} {
 set front [b 0xe761]
 set origin [w 0xe762]
 set target [w 0xe764]
 set previous [expr {2*$origin-$target}]
 set width [w 0xff1d]
 require_inplace [expr {![status] && $previous_origin==($previous&255)}] "previous page/CE"
 if {[b 0xff18]==[b 0xff1c]} {
  require_inplace [expr {[b 0xff18]==($front^1) && [b 0xff1c]==($front^1) && [b 0xe7a1]==[b 0xff17]}] "in-place geometry"
  if {[b 0xff17]==0 && ![info exists ::env(INPLACE_DIRTY)]} {
   puts -nonewline $old_pages [binary format s $previous]
   puts -nonewline $old_pages [debug read_block VRAM [expr {32768*($front^1)}] 24576]
  }
 } else {
  require_inplace [expr {$width==16 && [b 0xff18]==$front && [b 0xff1c]==($front^1) && [b 0xe7a1]==192}] "narrow copy geometry"
  for {set j 0} {$j<[b 0xe790]} {incr j} {
   set x [expr {[b [expr {0xe7b0+2*$j}]]&254}]
   set sx [b 0xff15]
   require_inplace [expr {$x+10<=$sx || $x>=$sx+16}] "actor intersects narrow strip"
  }
 }
 puts $inplace_log [list command $t $origin $target $previous_origin [binary encode hex [debug read_block memory 0xff15 15]]]
}
debug set_bp 0xfe6f {$t>0 && [b 0xe760] && [b 0xe7a3]} {
 set part [b 0xe769]
 require_inplace [expr {$part*32<=[b 0xe7a1]}] "edge reads unfinished source rows"
 puts $inplace_log [list edge $t $part [b 0xe7a1] [status]]
}
debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff79 && [b 0xe7a3]} {
 require_inplace [expr {[b 0xe7a1]==192 && [b 0xe7a3]==2 && ![status]}] "early cache edge copy"
}
