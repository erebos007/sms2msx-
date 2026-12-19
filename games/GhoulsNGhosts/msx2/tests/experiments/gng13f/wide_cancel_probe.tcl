# Synthetic lifecycle test. Invoke the actual wide_leave while a deferred
# command is active, then stop after the call returns to the saved PC.
set throttle off
set renderer none
set mute on
set injected 0
set called 0
set entry 0x84e1
if {[info exists ::env(WIDE_CANCEL_ENTRY)]} {set entry $::env(WIDE_CANCEL_ENTRY)}
set prepared 0
set f [open $::env(LOG) w]
proc b {a} {debug read memory $a}
debug set_bp 0x4414 {!$injected && [b 0]==195} {
 set injected 1
 debug write memory 0xc06b 6
}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}
after time 10 {keymatrixdown 8 128}
if {[info exists ::env(WIDE_CANCEL_PARTIAL)]} {
 debug set_bp 0x8805 {!$prepared && [b 0xe707]==32 && [b 0x8001]==0x4b} {
  set prepared 1
  set x [expr {[b 0xe705]/8}]
  set y [expr {[b 0xe706]/8}]
  for {set row 0} {$row<4} {incr row} {
   for {set col 0} {$col<16} {incr col} {
    set addr [expr {0xe000+(($row+$y)%28)*64+($col+$x)%32+32}]
    debug write memory $addr [expr {[b $addr]|128}]
   }
  }
 }
}
debug set_bp $entry {[b 0xe707]==32 && [b 0x8001]==0x4b} {
 if {!$called} {
  if {[info exists ::env(WIDE_CANCEL_PARTIAL)]} {
   if {[b 0xe76a]!=2 || [b 0xe767]==0} {return}
  } elseif {![expr {[debug read {VDP status regs} 2]&1}]} {return}
  set called 1
  set saved_sp [reg SP]
  set saved_hl [reg HL]
  set sp [expr {$saved_sp-2}]
  debug write memory $sp [expr {$entry&255}]
  debug write memory [expr {$sp+1}] [expr {$entry>>8}]
  reg SP $sp
  reg PC 0xebda
 } else {
  if {[debug read {VDP status regs} 2]&1 || [b 0xe76a]!=0 || [b 0xe74b]!=0 || [reg SP]!=$saved_sp || [reg HL]!=$saved_hl} {error "wide leave failed"}
  if {[info exists ::env(GNG_LOGICAL_QUEUE)] && [b 0xe774]!=0} {error "source queue gate remained active"}
  puts $f "PASS: deferred job cancelled; VDP idle, mode, stack and HL restored"
  close $f
  exit
 }
}
after time 25 {puts $f TIMEOUT;close $f;exit}
