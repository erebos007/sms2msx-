set throttle off
set renderer none
set mute on
set t 0
set started 0
set inj 0
set prev 8
set f [open "$::env(LOG).ticks" w]
set p [open "$::env(LOG).present" w]
set v [open "$::env(LOG).irq" w]
proc b {a} {debug read memory $a}
proc w {a} {expr {[b $a]+256*[b [expr {$a+1}]]}}
debug set_bp 0x4414 {!$inj && [b 0]==195} {set inj 1; debug write memory 0xc06b $::env(ZONE)}
debug set_bp 0xb7a9 {!$started && [b 0xc049]==90} {set started 1; keymatrixdown 8 129; after time 0.4 {keymatrixup 8 1}}
debug set_bp 0x1984 {$started && [b 0]==195} {
 incr t
 set held 8
 if {($t>=200 && $t<260)||($t>=600 && $t<650)} {set held 4}
 if {($t-1) in {0 50 100 177 227 286 336 377 436 477 536 550 600 677}} {set held [expr {$held|32}]}
 if {$::env(ZONE)==1 && $t%18<3} {set held [expr {$held|16}]}
 debug write memory 0xc12f $held
 debug write memory 0xc130 [expr {$held & ~$prev}]
 set prev $held
 puts $f [list $t [machine_info time] [b 0xc049] [b 0xc141] [b 0xe772] [b 0xe773] [w 0xc306] [w 0xc05e] [b 0xc300] [b 0xc031]]
 if {$t==800} {close $f;close $p;close $v;exit}
}
debug set_bp 0xec28 {$t>0 && [b 0xe760] && [b 0xe78e]} {puts $p [list $t [machine_info time]]}
debug set_bp 0xeb4f {$t>0 && [b 0xe760]} {puts $v [list $t [machine_info time]]}
after time 80 {close $f;close $p;close $v;exit}
