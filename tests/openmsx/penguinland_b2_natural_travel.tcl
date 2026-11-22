# Input-only Level01 regression: NO player-position override, ROM patches,
# synthesized edges or direct VRAM writes.  openMSX 22 + C-BIOS_MSX2_64K.
# left (row8 mask16), space/jump (row8 mask1), Ctrl/B2 (row6 mask2).
set throttle off
set speed 500
if {![info exists ::env(B2_NATURAL_RESULT)]} {error "B2_NATURAL_RESULT is required"}
set scenario [expr {[info exists ::env(B2_NATURAL_SCENARIO)] ? $::env(B2_NATURAL_SCENARIO) : "action"}]
if {$scenario ni {action control}} {error "scenario must be action or control"}
set out [open $::env(B2_NATURAL_RESULT) w]
proc snapshot {prefix} {
  global out
  foreach i {0 1 2 3 4 9 10 11 12 13 40 41 42 43 44 45 46 47} {
    puts $out "${prefix}_ram_$i=[debug read memory [expr {0xD800+$i}]]"
  }
  foreach {name address} {tl 0x814c tr 0x814d bl 0x816c br 0x816d} {
    puts $out "${prefix}_$name=[debug read VRAM $address]"
  }
  flush $out
}
# Run the exact same natural travel in action and control:
# walk LEFT to the obstacle, jump over it, then reach source H22 X122/Y80.
after time 9.6 {keymatrixdown 8 16}
after time 10.0 {keymatrixup 8 16}
after time 10.1 {keymatrixdown 8 16; keymatrixdown 8 1}
after time 10.2 {keymatrixup 8 1}
after time 10.5 {keymatrixup 8 16}
# A second real LEFT move reaches the exact H22 actor coordinate X122/Y80.
after time 11.4 {keymatrixdown 8 16}
after time 12.11 {keymatrixup 8 16}
after time 12.4 {snapshot before}
if {$scenario eq "action"} {
  after time 12.5 {keymatrixdown 6 2}
  after time 12.7 {keymatrixup 6 2}
}
after time 20 {
  snapshot after
  close $out
  exit
}