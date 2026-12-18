set ::env(GNG_PAIRED_SNAPSHOT) 1
source [file join [file dirname [info script]] bitmap_pair_route.tcl]
set snapshot_proof [open "$::env(LOG).snapshot" w]
set snapshot_pending 0
if {[info exists ::env(HIDDEN_DIRTY)]} {
 set decisions [open "$::env(LOG).decisions" w]
 set overlap [open "$::env(LOG).overlap" w]
 set previous_origin 0
 debug set_bp 0xa800 {$t>0 && [b 0xe760] && [b 0xe707]==33 && [b 0xe769]==0} {
  set previous_origin [b 0xe778]
 }
 debug set_bp $::env(COPY_DECISION) {$t>0 && [b 0xe760] && [b 0xe707]==33 && $::env(ZONE)==1} {
  puts $decisions [list $t [status] [w 0xe762] [w 0xe764] $previous_origin [b 0xe7a1] [binary encode hex [debug read_block memory 0xff15 15]]]
 }
 debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15 && $::env(ZONE)==1} {
  puts $overlap [list $t [w 0xe762] [w 0xe764] $previous_origin [binary encode hex [debug read_block memory 0xff15 15]]]
 }
}
proc require_snapshot {ok msg} {
 if {!$ok} {puts $::snapshot_proof [list FAIL $::t $msg]; flush $::snapshot_proof; error $msg}
}
proc locked_pair_pool {} {expr {([b 0xe7a3]&64) ? 63488 : 129024}}
proc verify_pair_snapshot {} {
 require_snapshot [expr {[locked_pair_pool]==$::snapshot_pool}] "locked pool changed"
 require_snapshot [expr {[debug read_block VRAM $::snapshot_pool 2048] eq $::snapshot_backup}] "locked pixels overwritten"
 require_snapshot [expr {[debug read_block VRAM 63454 [string length $::snapshot_metadata]] eq $::snapshot_metadata}] "locked metadata overwritten"
}
debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15 && [b 0xe790]>0} {
 require_snapshot [expr {!$snapshot_pending && ![status] && [b 0xe7a4]==[b 0xe761]}] "snapshot entry"
 set snapshot_source [b 0xe761]
 set snapshot_target [expr {$snapshot_source^1}]
 set sx [b 0xff15]
 set snapshot_width [b 0xff1d]
 set snapshot_dx [b 0xff19]
 set snapshot_sy [b 0xff17]
 set snapshot_ny [b 0xff1f]
 set n [b 0xe790]
 set records [debug read_block memory 0xe7b0 [expr {2*$n}]]
 set mask [w 0xe7ae]
 set intersects 0
 for {set j 0} {$j<$n} {incr j} {
  binary scan [string range $records [expr {2*$j}] [expr {2*$j+1}]] cu2 xy
  lassign $xy x y
  set x [expr {$x&254}]
  if {$x+10>$sx && $x<$sx+$snapshot_width && $y+16>$snapshot_sy && $y<$snapshot_sy+$snapshot_ny} {set intersects 1}
 }
 require_snapshot [expr {$intersects == (([b 0xe7a3]&31)>0)}] "empty strip classification"
 if {!$intersects} {
  puts $snapshot_proof [list empty $t $snapshot_sy $snapshot_ny $n]
  return
 }
 set snapshot_pending 1
 set snapshot_pool [locked_pair_pool]
 require_snapshot [expr {$snapshot_pool==[backup_addr] && ([b 0xe7a3]&31)==$n}] "initial snapshot pool/count"
 set snapshot_metadata [debug read_block memory 0xe7ae [expr {2*$n+2}]]
 set snapshot_backup [debug read_block VRAM $snapshot_pool 2048]
 verify_pair_snapshot
 set clean [debug read_block VRAM [expr {32768*$snapshot_source}] 24576]
 # Reverse the actual backup union for each marked pair. Pair records are
 # chronological right then left; the second owns the shared rectangle.
 for {set j [expr {$n-1}]} {$j>=0} {} {
  binary scan [string range $records [expr {2*$j}] [expr {2*$j+1}]] cu2 xy
  lassign $xy x y
  set width 5
  set slot $j
  if {$mask & (1<<$j)} {set slot [expr {$j-1}]; set width 9}
  for {set row 0} {$row<16} {incr row} {
   set at [expr {128*($y+$row)+$x/2}]
   set from [expr {128*$row+8*$slot}]
   set clean [string replace $clean $at [expr {$at+$width-1}] [string range $snapshot_backup $from [expr {$from+$width-1}]]]
  }
  set j [expr {$slot-1}]
 }
 set snapshot_expected ""
 for {set y $snapshot_sy} {$y<$snapshot_sy+$snapshot_ny} {incr y} {
  set at [expr {128*$y+$sx/2}]
  append snapshot_expected [string range $clean $at [expr {$at+$snapshot_width/2-1}]]
 }
 set snapshot_issued 0
 set snapshot_paints 0
 set snapshot_tick $t
 puts $snapshot_proof [list begin $t [machine_info time] $snapshot_source $sx $snapshot_sy $snapshot_ny $n $snapshot_pool]
}
debug set_bp $::env(CLEAN_ISSUE) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 require_snapshot [expr {$snapshot_pending && ![status] && [b 0xe761]==$snapshot_source}] "cleanup issue"
 verify_pair_snapshot
 incr snapshot_issued
 puts $snapshot_proof [list issue $t [status] [binary encode hex [debug read_block memory 0xe792 15]]]
}
proc snapshot_paint {} {
 if {![expr {[b 0xe7a3]&31}]} {return}
 require_snapshot $::snapshot_pending "paint without snapshot"
 require_snapshot [expr {[backup_addr]!=$::snapshot_pool}] "paint targets snapshot"
 verify_pair_snapshot
 incr ::snapshot_paints
 puts $::snapshot_proof [list paint $::t [backup_addr] $::snapshot_pool]
}
debug set_bp $::env(PAIR_ENTRY) {$t>0 && [b 0xe760] && [b 0xe707]==33} {snapshot_paint}
debug set_bp 0xa5ea {$t>0 && [b 0xe760] && [b 0xe707]==33} {snapshot_paint}
debug set_bp $::env(CLEAN_FINISH) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 require_snapshot [expr {$snapshot_pending && ![status] && [b 0xe761]==$snapshot_source && !([b 0xe7a3]&31)}] "cleanup finish"
 verify_pair_snapshot
 set actual ""
 for {set y $snapshot_sy} {$y<$snapshot_sy+$snapshot_ny} {incr y} {
  append actual [debug read_block VRAM [expr {32768*$snapshot_target+128*$y+$snapshot_dx/2}] [expr {$snapshot_width/2}]]
 }
 require_snapshot [expr {$actual eq $snapshot_expected}] "hidden terrain differs"
 puts $snapshot_proof [list finish $t [machine_info time] $snapshot_issued [expr {$t-$snapshot_tick}] $snapshot_paints [string length $actual]]
 set snapshot_pending 0
 flush $snapshot_proof
}
