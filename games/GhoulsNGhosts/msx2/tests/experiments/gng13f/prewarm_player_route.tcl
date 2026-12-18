source [file join [file dirname [info script]] async_admission_route.tcl]
set player_log [open "$::env(LOG).player" w]
set staged 0
set player_count 0
debug set_bp 0x8000 {$t>0 && [b 0xe760] && [b 0xe707]==32 && [b 0x8001]==0x60} {set player_count 0}
# Observe old published pattern bytes (entire dedicated bank) across
# the prewarm, and check the new player's actual mask and SCT at EC28.
set prewarm_entry 0x82df
if {[info exists ::env(PREWARM_ENTRY)]} {set prewarm_entry $::env(PREWARM_ENTRY)}
debug set_bp $prewarm_entry {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 set staged 1
 set old_pattern [debug read VRAM 0x1e02]
 set old_bank [expr {($old_pattern&0xc0)*8+0x4000}]
 set old_bank_bytes [debug read_block VRAM $old_bank 512]
 set old_sat [debug read_block VRAM 0x1e00 128]
 set ce_before [status]
 set start_stage [machine_info time]
}
set stage_return 0xbfaa
if {[info exists ::env(GNG_PREWARM_WAIT)]} {set stage_return 0xbfd6}
debug set_bp $stage_return {$staged && [b 0xe707]==33} {
 set staged 0
 if {[b 0xe7a3]&2} {
  if {!$ce_before || [debug read_block VRAM 0x1e00 128] ne $old_sat} {error "prewarm changed publication at $t"}
  if {$old_pattern&128 && [debug read_block VRAM $old_bank 512] ne $old_bank_bytes} {error "prewarm touched active player pattern bank at $t"}
  puts $player_log [list stage $t $ce_before [status] [expr {[machine_info time]-$start_stage}]]
 }
}
set choose_entry 0x829a
if {[info exists ::env(CHOOSE_ENTRY)]} {set choose_entry $::env(CHOOSE_ENTRY)}
debug set_bp $choose_entry {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 set player_count [reg B]
 set player_pose [expr {[b 0xc317]&127}]
 if {$player_count>16 || $player_count<1} {error "player count $player_count"}
 set data [expr {[reg HL]+2*$player_count}]
 set want_mask [debug read_block memory $data [expr {32*$player_count}]]
 set want_sct [debug read_block memory [expr {$data+32*$player_count}] [expr {16*$player_count}]]
}
debug set_bp 0xec28 {$t>0 && [b 0xe760] && $player_count>0} {
 set pattern [debug read VRAM 0x1e02]
 if {$pattern ni {128 192}} {error "player pattern base $pattern at $t"}
 if {[debug read_block VRAM [expr {0x4000+8*$pattern}] [expr {32*$player_count}]] ne $want_mask} {error "wrong player masks at $t"}
 if {$player_pose<75 || $player_pose>80} {
    set actual [debug read_block VRAM 0x1c00 [expr {16*$player_count}]]
  if {$actual ne $want_sct} {
   set diff 0
   for {set j 0} {$j<[string length $actual]} {incr j} {if {[string index $actual $j] ne [string index $want_sct $j]} {incr diff}}
   error "wrong player SCT at $t pose $player_pose count $player_count diff $diff actual [binary encode hex [string range $actual 0 15]] want [binary encode hex [string range $want_sct 0 15]]"
  }
 }
 puts $player_log [list player $t $player_pose $player_count $pattern]
 set player_count 0
debug set_bp 0x8000 {$t>0 && [b 0xe760] && [b 0xe707]==32 && [b 0x8001]==0x60} {set player_count 0}
}
