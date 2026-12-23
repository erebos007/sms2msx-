set throttle off
set renderer none
set mute on
set t 0
set started 0
set inj 0
set prev 8
set active 0
set count 0
set jobs 0
set cmds {}
set f [open "$::env(LOG).log" w]
proc b {a} {debug read memory $a}
debug set_bp 0x4414 {!$inj && [b 0]==195} {set inj 1;debug write memory 0xc06b $::env(ZONE)}
debug set_bp 0xb7a9 {!$started && [b 0xc049]==90} {set started 1;keymatrixdown 8 129;after time 0.4 {keymatrixup 8 1}}
debug set_bp 0x1984 {$started && [b 0]==195} {
 incr t
 set held 8
 if {($t>=200 && $t<260)||($t>=600 && $t<650)} {set held 4}
 if {($t-1) in {0 50 100 177 227 286 336 377 436 477 536 550 600 677}} {set held [expr {$held|32}]}
 if {$::env(ZONE)==1 && $t%18<3} {set held [expr {$held|16}]}
 debug write memory 0xc12f $held
 debug write memory 0xc130 [expr {$held & ~$prev}]
 set prev $held
 if {$t==800} {close $f;exit}
}
debug set_bp 0xec48 {$t>0 && [b 0xe760] && [b 0xe791] && [b 0xe7a5] && $jobs<5} {
 set active 1
 set count 0
 set cmds {}
}
debug set_bp 0xa421 {$active && [b 0xe707]==33} {
 if {[debug read {VDP status regs} 2]&1} {error "CE active at painter send"}
 if {$count==0} {
  set initial [debug read_block VRAM 0 131072]
  set pg [b 0xe761]
  set reg2 [debug read {VDP regs} 2]
  set reg18 [debug read {VDP regs} 18]
 }
 incr count
 if {$count==13} {
  # The first twelve commands have completed, since send just returned from wait_ce.
  set final [debug read_block VRAM 0 131072]
  incr jobs
  foreach {suffix data} [list before $initial after $final] {
   set fd [open "$::env(LOG)-$jobs.$suffix" wb]
   puts -nonewline $fd $data
   close $fd
  }
  puts $f [list job $jobs $t $pg $reg2 $reg18 $cmds]
  set active 0
 } else {
  lappend cmds [binary encode hex [debug read_block memory 0xe792 15]]
 }
}
debug set_bp 0xec4b {$active} {set active 0}
after time 80 {close $f;exit}
