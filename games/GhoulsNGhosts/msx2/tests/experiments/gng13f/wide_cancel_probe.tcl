# Synthetic lifecycle test. Invoke the actual wide_leave while a deferred
# command is active, then stop after the call returns to the saved PC.
set throttle off
set renderer none
set mute on
set injected 0
set called 0
set f [open $::env(LOG) w]
proc b {a} {debug read memory $a}
debug set_bp 0x4414 {!$injected && [b 0]==195} {
 set injected 1
 debug write memory 0xc06b 6
}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}
after time 10 {keymatrixdown 8 128}
debug set_bp 0x84e1 {[b 0xe707]==32 && [b 0x8001]==0x4b} {
 if {!$called} {
  if {![expr {[debug read {VDP status regs} 2]&1}]} {return}
  set called 1
  set saved_sp [reg SP]
  set saved_hl [reg HL]
  set sp [expr {$saved_sp-2}]
  debug write memory $sp 0xe1
  debug write memory [expr {$sp+1}] 0x84
  reg SP $sp
  reg PC 0xebda
 } else {
  if {[debug read {VDP status regs} 2]&1 || [b 0xe76a]!=0 || [b 0xe74b]!=0 || [reg SP]!=$saved_sp || [reg HL]!=$saved_hl} {error "wide leave failed"}
  puts $f "PASS: active deferred command drained; mode, stack and HL restored"
  close $f
  exit
 }
}
after time 25 {puts $f TIMEOUT;close $f;exit}
