# No ROM patch; capture the actual live sprite-mode-2 publication.
# ZONE=0/1, ROUTE=walk/shoot/charge, LOG=prefix.
set throttle off
set renderer none
set mute on
set t 0
set started 0
set inj 0
set prev 8
set zone $::env(ZONE)
set route $::env(ROUTE)
set f [open "$::env(LOG).sat" w]
set trace [open "$::env(LOG).trace" wb]
proc b {a} {debug read memory $a}
debug set_bp 0x4414 {!$inj && [b 0]==195} {set inj 1; debug write memory 0xc06b $zone}
debug set_bp 0xb7a9 {!$started && [b 0xc049]==90} {set started 1; keymatrixdown 8 129; after time 0.4 {keymatrixup 8 1}}
debug set_bp 0x1984 {$started && [b 0]==195} {
 incr t
 set held 8
 if {($t>=200 && $t<260)||($t>=600 && $t<650)} {set held 4}
 if {($t-1) in {0 50 100 177 227 286 336 377 436 477 536 550 600 677}} {set held [expr {$held|32}]}
 if {$route eq "shoot" && $t%18<3} {set held [expr {$held|16}]}
 if {$route eq "charge"} {
  set held 0
  if {$t==8} {debug write memory 0xc045 0}
  if {$t>=8 && $t<94} {set held 16}
 }
 debug write memory 0xc12f $held
 debug write memory 0xc130 [expr {$held & ~$prev}]
 set prev $held
 puts -nonewline $trace [debug read_block memory 0xc049 1]
 puts -nonewline $trace [debug read_block memory 0xc300 1152]
 if {$t==800 || ($route eq "charge" && $t==180)} {close $f;close $trace;exit}
}
debug set_bp 0xec28 {$t>0 && [b 0xe760] && [b 0xe78e]} {
 puts $f [list $t [b 0xe736] [b 0xc317] [binary encode hex [debug read_block {VDP regs} 0 64]] [binary encode hex [debug read_block VRAM 0x1e00 128]] [binary encode hex [debug read_block VRAM 0x1c00 512]] [binary encode hex [debug read_block VRAM 0x4000 1024]]]
}
after time 80 {close $f;close $trace;exit}
