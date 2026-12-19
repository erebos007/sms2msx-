# Select a single starting zone; after that, use only keyboard controls.
# Log actual input, logical state, camera, actors and wall-clock timing.
# FIXED_INPUT is a separate deterministic fixture at the logical tick.
set throttle off
set renderer none
set mute on
set zone $::env(ZONE)
set f [open "$::env(LOG).play" w]
set trace [open "$::env(LOG).trace" wb]
set injected 0
set started 0
set t 0
set keys 0
set jump 0
set previous 0
set pause_checked 0
set max_ticks 1200
if {[info exists ::env(TICKS)]} {set max_ticks $::env(TICKS)}
proc b {addr} {debug read memory $addr}
proc word {addr} {expr {[b $addr]+256*[b [expr {$addr+1}]]}}
proc set_keys {row before after} {
 set release [expr {$before&~$after}]
 set press [expr {$after&~$before}]
 if {$release} {keymatrixup $row $release}
 if {$press} {keymatrixdown $row $press}
}
proc finish {} {
 global f trace t pause_checked
 puts $f [list finish $t $pause_checked [machine_info time]]
 close $f
 close $trace
 if {[info exists ::rng]} {close $::rng}
 if {[info exists ::flags]} {close $::flags; close $::services}
 exit
}
proc check_pause {} {
 global f pause_checked
 if {[b 0xc13f]&128} {
  set pose [debug read_block memory 0xc300 32]
  puts $f [list pause [machine_info time] [word 0xc306] [word 0xc309]]
  after time 0.4 [list resume_pause $pose]
 } else {after time 0.05 check_pause}
}
proc resume_pause {pose} {
 global f
 # Actor state is expected to remain stationary throughout pause.
 if {$pose ne [debug read_block memory 0xc300 32]} {error "actor moved during pause"}
 keymatrixdown 4 32
 after time 0.15 {keymatrixup 4 32}
 after time 0.05 check_resume
}
proc check_resume {} {
 global f pause_checked
 if {([b 0xc13f]&128)==0} {
  set pause_checked 1
  puts $f [list resume [machine_info time]]
 } else {after time 0.05 check_resume}
}
# The original SMS uses LD A,R for random choices. Under fixed-input
# testing only, normalize those exact source instructions (SMS v1.2).
# Real keyboard replays keep the original refresh-register entropy.
if {[info exists ::env(RNG_FIXTURE)]} {
 if {![info exists ::env(FIXED_INPUT)]} {error "RNG fixture requires fixed input"}
 set random_seed 17
 set rng [open "$::env(LOG).rng" w]
 proc fixed_refresh {} {
  global random_seed rng t
  set random_seed [expr {(109*$random_seed+89)&255}]
  reg R $random_seed
  puts $rng [list $t [b 0xe707] [reg PC] $random_seed]
 }
 foreach {bank addr} {
  2 0x88a7 2 0x88e2 2 0x88f1 2 0x890b 2 0x8921
  3 0xabf7 3 0xb07c 3 0xb124 3 0xb250 3 0xb526 3 0xb804
  14 0x8a58 14 0x95a9 14 0xbc21
 } {
  debug set_bp $addr "\[b 0\]==195 && \[b 0xe707\]==$bank && \[b $addr\]==237 && \[b [expr {$addr+1}]\]==95" {fixed_refresh}
 }
}
if {[info exists ::env(QUEUE_WINDOW)]} {
 debug set_bp $::env(QUEUE_WINDOW) {$started && [b 0xe707]==32 && [b 0x8001]==0x4b && [b 0xe76a]==2} {
  puts $f [list job $t [machine_info time] [b 0xe767] [b 0xe766] [b 0xc141]]
 }
}
if {[info exists ::env(FLAGS_LOG)]} {
 set flags [open "$::env(LOG).flags" w]
 set services [open "$::env(LOG).services" w]
 debug set_bp 0xac80 {$started && [b 0xe707]==33 && [b 0xe74b]>=2} {
  puts $services [list $t leave [b 0xc141] [b 0xc143] [b 0xcd3a] [b 0xca20] [b 0xc800] [b 0xe774] [machine_info time]]
 }
 foreach addr {0x0684 0x0692 0x0734 0x063e 0x06a0} {
  debug set_bp $addr {$started && [b 0]==195} {
   puts $services [list $t [format %04x [reg PC]] [b 0xc141] [b 0xc143] [b 0xcd3a] [b 0xca20] [b 0xc800] [b 0xe774] [machine_info time]]
  }
 }
}
debug set_bp 0x4414 {!$injected && [b 0]==195} {
 set injected 1
 debug write memory 0xc06b $zone
}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}
debug set_bp 0x1984 {[b 0]==195 && ($started || ([b 0xe74b]==$zone && [b 0xe74c]>=2))} {
 if {!$started} {set started 1}
 incr t
 if {[info exists ::flags]} {puts $flags [list $t [b 0xc049] [b 0xc141] [b 0xc143] [b 0xcd3a] [b 0xca20] [b 0xc800]]}
 if {[info exists ::env(FIXED_INPUT)]} {
  set held [expr {($t%600>=400 && $t%600<500)?4:8}]
  if {$t%12<4} {set held [expr {$held|16}]}
  if {$t%35<4} {set held [expr {$held|32}]}
  debug write memory 0xc12f $held
  debug write memory 0xc130 [expr {$held&~$previous}]
  set previous $held
 }
 puts -nonewline $trace [debug read_block memory 0xc049 1]
 puts -nonewline $trace [debug read_block memory 0xc06b 1]
 puts -nonewline $trace [debug read_block memory 0xc12f 2]
 puts -nonewline $trace [debug read_block memory 0xc300 1152]
 if {$t%15==1} {puts $f [list tick $t [machine_info time] [b 0xc06b] [b 0xc12f] [b 0xc300] [word 0xc306] [word 0xc309] [b 0xc037] [b 0xc03b] [b 0xc031] [b 0xe748] [b 0xe74b] [b 0xe76a]]}
 if {$t==$max_ticks} {finish}
 if {$t==200 && [info exists ::env(TEST_PAUSE)]} {
  keymatrixdown 4 32
  after time 0.15 {keymatrixup 4 32}
  after time 0.15 check_pause
 }
 if {![info exists ::env(FIXED_INPUT)]} {
  set mask [expr {($t%600>=400 && $t%600<500)?16:128}]
  if {$t%12<4} {set mask [expr {$mask|1}]}
  set want_jump [expr {$t%35<4 ? 8 : 0}]
  set_keys 8 $keys $mask
  set_keys 4 $jump $want_jump
  set keys $mask
  set jump $want_jump
 }
}
after time 100 {finish}
