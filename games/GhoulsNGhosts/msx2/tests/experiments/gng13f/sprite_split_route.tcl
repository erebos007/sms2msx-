if {[info exists ::env(GNG_LONG_ROUTE)]} {
 source [file join [file dirname [info script]] .. .. plant_rows_route.tcl]
 proc b {a} {debug read memory $a}
} else {
 source [file join [file dirname [info script]] timing_route.tcl]
}
set split_log [open "$::env(LOG).split" w]
set cells {}
proc cell_expected {id slot pair} {
 set offset [expr {8*($id&254)}]
 set masks [debug read_block VRAM [expr {0x3800+$offset}] 16]
 append masks [expr {$pair ? [debug read_block VRAM 0x3900 16] : [string repeat [binary format c 0] 16]}]
 binary scan [debug read_block memory [expr {0xef00+$offset}] 16] cu* raw
 set inks [binary format cu* [lmap ink $raw {expr {$ink&15}}]]
 lappend ::cells [list $slot $pair $masks $inks]
}
set shared [info exists ::env(GNG_LANCE_SHARED)]
set split [info exists ::env(GNG_CELL_SPLIT)]
set cell_entry [expr {$shared ? 0x81b0 : 0x81ae}]
set pair_entry [expr {$shared ? 0x8464 : 0x83ce}]
if {[info exists ::env(CELL_ENTRY)]} {set cell_entry $::env(CELL_ENTRY)}
if {[info exists ::env(PAIR_ENTRY)]} {set pair_entry $::env(PAIR_ENTRY)}
debug set_bp $cell_entry {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 cell_expected [reg A] [expr {[reg DE]&255}] 0
}
debug set_bp $pair_entry {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 cell_expected 30 [expr {[reg DE]&255}] 1
}
if {$shared} {
 set reuse_entry 0x8495
 if {[info exists ::env(REUSE_ENTRY)]} {set reuse_entry $::env(REUSE_ENTRY)}
 debug set_bp $reuse_entry {$t>0 && [b 0xe760] && [b 0xe707]==32} {
  cell_expected 30 [expr {[reg DE]&255}] 1
 }
}
debug set_bp 0xec28 {$t>0 && [b 0xe760]} {
 foreach cell $cells {
  lassign $cell slot pair masks inks
  set pattern [b [expr {0xfb02+$slot}]]
  if {$shared} {
   if {(!$pair && $pattern!=$slot) || ($pair && ($pattern>$slot || $pattern%4))} {error "invalid shared pattern $pattern at $t"}
  } else {
   set expected [expr {$slot+(!$pair && $split ? 128 : 0)}]
   if {$pattern!=$expected} {error "pattern $pattern expected $expected at $t"}
  }
  if {$masks ne [debug read_block VRAM [expr {0x4000+8*$pattern}] 32]} {error "bad mask $slot at $t"}
  if {$inks ne [debug read_block VRAM [expr {0x1c00+4*$slot}] 16]} {error "bad ink $slot at $t"}
  puts $split_log [list $t $slot $pair]
 }
 set cells {}
}
