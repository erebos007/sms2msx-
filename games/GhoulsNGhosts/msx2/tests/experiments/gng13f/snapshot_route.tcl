# Audit the VRAM snapshot and independent live backup pool at game hooks.
# Set CLEAN_ISSUE/CLEAN_FINISH from the assembler map for this candidate.
set ::env(GNG_SNAPSHOT) 1
source [file join [file dirname [info script]] .. .. cache_route.tcl]
set proof [open "$::env(LOG).snapshot" w]
set pending_copy 0
proc require_snapshot {ok msg} {
 if {!$ok} {puts $::proof [list FAIL $::t $msg]; flush $::proof; error $msg}
}

proc locked_pool {} {
 expr {([b 0xe7ae]&2) ? 63488 : 129024}
}
proc verify_snapshot {} {
 require_snapshot [expr {[locked_pool]==$::pool}] "snapshot pool changed"
 require_snapshot [expr {[debug read_block VRAM $::pool 2048] eq $::backup}] "saved pixels overwritten"
 require_snapshot [expr {[debug read_block VRAM 63456 [string length $::records]] eq $::records}] "saved records overwritten"
}

debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15 && [b 0xe790]>0} {
 require_snapshot [expr {!$pending_copy && ![status] && [b 0xe7a3]==0 && [b 0xe7a4]==[b 0xe761]}] "stripe ownership"
 if {[info exists ::env(SNAPSHOT_EMPTY)]} {
  set intersects 0
  set sx [b 0xff15]
  set sy [b 0xff17]
  set ny [b 0xff1f]
  for {set j 0} {$j<[b 0xe790]} {incr j} {
   set x [expr {[b [expr {0xe7b0+2*$j}]] & 254}]
   set y [b [expr {0xe7b1+2*$j}]]
   if {$x+10>$sx && $x<$sx+240 && $y+16>$sy && $y<$sy+$ny} {set intersects 1}
  }
  require_snapshot [expr {$intersects == (([b 0xe7ae]&128)!=0)}] "empty-stripe classification"
  if {!$intersects} {
   puts $proof [list empty $t $sy $ny [b 0xe790]]
   return
  }
 }
 set pending_copy 1
 set source [b 0xe761]
 set target [expr {$source^1}]
 set sx [b 0xff15]
 set dx [b 0xff19]
 set sy [b 0xff17]
 set ny [b 0xff1f]
 set n [b 0xe790]
 set pool [locked_pool]
 require_snapshot [expr {$pool==[backup_addr]}] "snapshot starts from wrong pool"
 set records [debug read_block memory 0xe7b0 [expr {2*$n}]]
 set backup [debug read_block VRAM $pool 2048]
 verify_snapshot
 set clean [debug read_block VRAM [expr {32768*$source}] 24576]
 for {set j [expr {$n-1}]} {$j>=0} {incr j -1} {
  binary scan [string range $records [expr {2*$j}] [expr {2*$j+1}]] cu2 xy
  lassign $xy x y
  for {set row 0} {$row<16} {incr row} {
   set a [expr {128*($y+$row)+$x/2}]
   set s [expr {128*$row+8*$j}]
   set clean [string replace $clean $a [expr {$a+4}] [string range $backup $s [expr {$s+4}]]]
  }
 }
 set expected ""
 for {set y $sy} {$y<$sy+$ny} {incr y} {
  set a [expr {128*$y+$sx/2}]
  append expected [string range $clean $a [expr {$a+119}]]
 }
 set issued 0
 set paints 0
 set start_tick $t
 puts $proof [list begin $t [machine_info time] $source $sx $sy $ny $n $pool]
}

debug set_bp $::env(CLEAN_ISSUE) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 require_snapshot [expr {$pending_copy && ![status] && [b 0xe761]==$source && [b 0xe7a3]>0}] "cleanup ownership"
 verify_snapshot
 incr issued
 puts $proof [list issue $t [status] [binary encode hex [debug read_block memory 0xe792 15]]]
}

debug set_bp 0xa5ea {$t>0 && [b 0xe760] && [b 0xe707]==33 && [b 0xe7a3]} {
 require_snapshot $pending_copy "paint without snapshot"
 require_snapshot [expr {[backup_addr]!=$pool}] "paint targets locked pool"
 verify_snapshot
 incr paints
 puts $proof [list paint $t [backup_addr] $pool]
}

debug set_bp $::env(CLEAN_FINISH) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 require_snapshot [expr {$pending_copy && ![status] && [b 0xe761]==$source}] "finish ownership"
 verify_snapshot
 set actual ""
 for {set y $sy} {$y<$sy+$ny} {incr y} {
  append actual [debug read_block VRAM [expr {32768*$target+128*$y+$dx/2}] 120]
 }
 require_snapshot [expr {$actual eq $expected}] "hidden terrain mismatch"
 puts $proof [list finish $t [machine_info time] $issued [expr {$t-$start_tick}] $paints [string length $actual]]
 set pending_copy 0
 flush $proof
}
