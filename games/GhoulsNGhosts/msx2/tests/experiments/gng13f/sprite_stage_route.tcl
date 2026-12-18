source [file join [file dirname [info script]] timing_route.tcl]
set stage_log [open "$::env(LOG).stage" w]
set stage_started 0
set stage_checked 0
proc sprite_tables {bank} {
 set pattern [expr {$bank ? 0xc000 : 0x4000}]
 set colour [expr {$bank ? 0xdc00 : 0x1c00}]
 return [debug read_block VRAM $pattern 2048][debug read_block VRAM $colour 640]
}
debug set_bp 0x8000 {$t>0 && [b 0xe760] && [b 0xe707]==32 && [b 0x8001]==0x60 && [b 0x8002]==0xe7} {
 set stage_old [expr {[b 0xe7a1]&1}]
 set stage_before [sprite_tables $stage_old]
 set stage_started 1
 set stage_checked 0
 set stage_ce [status]
}
debug set_bp 0x8142 {$stage_started && [b 0xe707]==32} {
 if {[sprite_tables $stage_old] ne $stage_before} {error "active sprite data changed at $t"}
 set stage_expected [expr {$stage_old ^ 1}]
 set stage_new [sprite_tables $stage_expected]
 set stage_checked 1
}
debug set_bp 0xec28 {$stage_started} {
 if {$stage_checked} {
  set bank [expr {[b 0xe7a1]&1}]
    if {$bank != $stage_expected} {error "sprite bank at $t"}
  set actual [sprite_tables $bank]
  if {$actual ne $stage_new} {
   set changed {}
   for {set i 0} {$i<[string length $actual]} {incr i} {
    if {[string index $actual $i] ne [string index $stage_new $i]} {lappend changed $i}
   }
   error "sprite publication at $t: $changed"
  }
  set regs [list [debug read {VDP regs} 5] [debug read {VDP regs} 6] [debug read {VDP regs} 11]]
  set expected [expr {$bank ? {191 24 1} : {63 8 0}}]
  if {$regs ne $expected} {error "sprite registers $regs expected $expected at $t"}
  set count [b 0xe736]
  if {$count<128} {incr count}
  if {[debug read_block VRAM [active_sat_addr] $count] ne [debug read_block memory 0xfb00 $count]} {error "SAT mismatch at $t"}
  puts $stage_log [list $t $bank $stage_ce [status]]
  flush $stage_log
 }
 set stage_started 0
}
