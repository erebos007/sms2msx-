# Validate the retained prefix and restored suffix before the HMMM starts.
if {[info exists ::env(DIRTY_SELECTIVE)]} {
 source [file join [file dirname [info script]] dirty_candidate_route.tcl]
} else {
 source [file join [file dirname [info script]] .. .. cache_route.tcl]
}
set proof [open "$::env(LOG).selective" w]
set pending_prefix 0
proc require_prefix {ok msg} {
 if {!$ok} {puts $::proof [list FAIL $::t $msg]; flush $::proof; error $msg}
}
debug set_bp $::env(PREFIX_ENTRY) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 require_prefix [expr {!$pending_prefix && ![status] && [b 0xe790]>0 && [b 0xe7a4]==[b 0xe761]}] "prefix entry"
 set pending_prefix 1
 set source [b 0xe761]
 set sx [b 0xff15]
 set width [b 0xff1d]
 set sy [b 0xff17]
 set ny [b 0xff1f]
 set n [b 0xe790]
 set records [debug read_block memory 0xe7b0 [expr {2*$n}]]
 set expected [debug read_block VRAM [expr {32768*$source}] 24576]
 set backups [debug read_block VRAM 129024 2048]
 set keep $n
 for {set j 0} {$j<$n} {incr j} {
  binary scan [string range $records [expr {2*$j}] [expr {2*$j+1}]] cu2 xy
  lassign $xy x y
  set x [expr {$x&254}]
  if {$x+10>$sx && $x<$sx+$width && $y+16>$sy && $y<$sy+$ny} {set keep $j; break}
 }
 if {![info exists ::env(KEEP_SUFFIX)] && $keep<$n} {set keep 0}
 for {set j [expr {$n-1}]} {$j>=$keep} {incr j -1} {
  binary scan [string range $records [expr {2*$j}] [expr {2*$j+1}]] cu2 xy
  lassign $xy x y
  for {set row 0} {$row<16} {incr row} {
   set a [expr {128*($y+$row)+$x/2}]
   set s [expr {128*$row+8*$j}]
   set expected [string replace $expected $a [expr {$a+4}] [string range $backups $s [expr {$s+4}]]]
  }
 }
}
debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15} {
 if {$pending_prefix} {
  require_prefix [expr {![status] && [b 0xe761]==$source && [b 0xe790]==$keep}] "prefix retained count"
  require_prefix [expr {[debug read_block VRAM [expr {32768*$source}] 24576] eq $expected}] "front restoration mismatch"
  require_prefix [expr {[debug read_block VRAM 129024 2048] eq $backups}] "backups modified"
  require_prefix [expr {[debug read_block memory 0xe7b0 [expr {2*$n}]] eq $records}] "records modified"
  puts $proof [list stripe $t $n $keep $sy $ny]
  set pending_prefix 0
  flush $proof
 } else {
  require_prefix [expr {[b 0xe790]==0}] "unclassified live overlays"
 }
}
