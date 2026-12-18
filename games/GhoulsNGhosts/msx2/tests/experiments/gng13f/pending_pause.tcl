set throttle off
set renderer none
set mute on
set t 0
set started 0
set inj 0
set prev 8
set triggered 0
set f [open $::env(LOG) w]
proc b {a} {debug read memory $a}
proc ce {} {expr {[debug read {VDP status regs} 2]&1}}
proc pending_count {} {
 set state [b 0xe7a3]
 if {[info exists ::env(GNG_PAIRED_SNAPSHOT)]} {return [expr {$state&31}]}
 return $state
}
proc sample {label} {
 global f t
 puts $f [list $label $t [machine_info time] [b 0xc13f] [b 0xe760] [pending_count] [ce] [b 0xe769] [debug read {VDP regs} 0] [debug read {VDP regs} 2] [b 0xc306] [b 0xc309]]
 flush $f
}
debug set_bp 0x4414 {!$inj && [b 0]==195} {set inj 1;debug write memory 0xc06b 1}
debug set_bp 0xb7a9 {!$started && [b 0xc049]==90} {set started 1;keymatrixdown 8 129;after time 0.4 {keymatrixup 8 1}}
debug set_bp 0x1984 {$started && [b 0]==195} {
 incr t
 set held 8
 if {($t-1) in {0 50 100 177 227 286 336 377 436 477 536 550 600 677}} {set held [expr {$held|32}]}
 if {$t%18<3} {set held [expr {$held|16}]}
 debug write memory 0xc12f $held
 debug write memory 0xc130 [expr {$held & ~$prev}]
 set prev $held
 if {!$triggered && [b 0xe760] && [pending_count] && [ce]} {
  set triggered 1
  sample trigger
  keymatrixdown 4 32
  after time 0.15 {keymatrixup 4 32}
  after time 0.25 {sample paused1}
  after time 0.65 {sample paused2}
  after time 0.8 {keymatrixdown 4 32}
  after time 0.95 {keymatrixup 4 32}
  after time 1.15 {sample resumed1}
  after time 1.55 {sample resumed2}
  after time 2.5 {sample done;close $f;exit}
 }
}
after time 80 {sample timeout;close $f;exit}
