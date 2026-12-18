# Audit combined HMMM/LMMM commands against independent VRAM pixel oracles.
if {[info exists ::env(PAIR_DIRTY)]} {
 source [file join [file dirname [info script]] dirty_candidate_route.tcl]
} else {
 source [file join [file dirname [info script]] .. .. cache_route.tcl]
}
set proof [open "$::env(LOG).pair" w]
set pending_pair_command 0
proc require_pair {ok msg} {
 if {!$ok} {puts $::proof [list FAIL $::t $msg]; flush $::proof; error $msg}
}
proc read_rect {x y rowbytes} {
 set data ""
 for {set row 0} {$row<16} {incr row} {
  append data [debug read_block VRAM [expr {($y+$row)*128+$x/2}] $rowbytes]
 }
 return $data
}
proc check_pending_pair {} {
 if {!$::pending_pair_command || [status]} {return}
 require_pair [expr {[read_rect $::dest_x $::dest_y $::rowbytes] eq $::expected}] "completed command pixels"
 puts $::proof [list complete $::t $::kind [string length $::expected]]
 set ::pending_pair_command 0
 flush $::proof
}

debug set_bp $::env(PAIR_ENTRY) {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 set h [reg HL]
 set right [reg C]
 require_pair [expr {[b $h]==[b [expr {$h+3}]] && $right>=8 && [b 0xe7a2]==0 && [b 0xe790]<=14}] "pair geometry"
 require_pair [expr {([b [expr {$h+2}]]&254)!=0xb8 && [b [expr {$h+5}]]==[b [expr {$h+2}]]-2}] "pair source atlas"
 require_pair [expr {(([b [expr {$h+4}]]+[b 0xe777]-8)&255)==$right-8}] "pair position"
 puts $proof [list pair $t [b 0xe790] $right [b $h] [b [expr {$h+2}]]]
}

debug set_bp 0xa41a {$t>0 && [b 0xe760] && [b 0xe707]==33} {check_pending_pair}
debug set_bp 0xff5c {$t>0 && [b 0xe760]} {check_pending_pair}
debug set_bp 0xec28 {$t>0 && [b 0xe760]} {check_pending_pair}
debug set_bp 0x1984 {$t>0 && [b 0xe760]} {check_pending_pair}

# send has waited until CE=0 at A421, but has not yet written R17/R32..46.
debug set_bp 0xa421 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 check_pending_pair
 set width [w 0xe79a]
 set op [b 0xe7a0]
 if {($op==0xd0 && $width==18) || ($op==0x98 && $width==16)} {
  require_pair [expr {![status] && !$pending_pair_command && [w 0xe79c]==16}] "pair issue boundary"
  set sx [w 0xe792]
  set sy [w 0xe794]
  set dx [w 0xe796]
  set dy [w 0xe798]
  set dest_x [expr {$dx & 254}]
  set dest_y $dy
  if {$op==0xd0} {
   set rowbytes 9
   set expected [read_rect [expr {$sx&254}] $sy $rowbytes]
   if {$dy in {496 1008}} {set kind backup} elseif {$sy in {496 1008}} {set kind restore} else {error "unexpected pair HMMM"}
  } else {
   set kind blit
   set rowbytes [expr {(16+($dx&1)+1)/2}]
   set expected ""
   # Independently apply transparent 4-bit pixels in the combined source.
   for {set y 0} {$y<16} {incr y} {
    binary scan [debug read_block VRAM [expr {($sy+$y)*128+$sx/2}] 8] cu* source
    binary scan [debug read_block VRAM [expr {($dy+$y)*128+$dest_x/2}] $rowbytes] cu* dest
    for {set x 0} {$x<16} {incr x} {
     set ink [expr {([lindex $source [expr {$x/2}]] >> (($x&1)?0:4)) & 15}]
     if {$ink==0} continue
     set pixel [expr {$x+($dx&1)}]
     set i [expr {$pixel/2}]
     set old [lindex $dest $i]
     if {$pixel&1} {lset dest $i [expr {($old&240)|$ink}]} else {lset dest $i [expr {($old&15)|($ink<<4)}]}
    }
    append expected [binary format c* $dest]
   }
  }
  set pending_pair_command 1
  puts $proof [list issue $t $kind $sx $sy $dx $dy $width]
 }
}
