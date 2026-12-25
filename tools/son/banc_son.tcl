# Fige le jeu sur MSX, demande les sons du programme, releve les puces a chaque tour de musique. Lance par banc_son.sh.
set throttle off; set maxframeskip 100
set o [open $::env(OUT) w]; set fmo [open $::env(OUT).fm w]
set fp [open $::env(PROG)]; set prog [split [string trim [read $fp]] "\n"]; close $fp
set go 0; set n 0; set ra 0
proc m {a} {debug read memory $a}
proc vrai {l} { foreach g $l { lassign [split $g =] a v; if {[m $a]!=$v} {return 0} }; return 1 }
set scc ""; foreach d [debug list] { if {[string match "*SCC SCC" $d]} {set scc $d} }
proc debut {} { if {!$::go} { set ::go 1; lassign $::env(SON_EFFACE) a b; for {set a [expr {$a}]} {$a<$b} {incr a} {debug write memory $a 0} } }
foreach a $::env(SON_PRET) { debug set_bp $a {[vrai $::env(SON_GARDE)]} debut }
debug set_watchpoint write_io {0x7C 0x7D} {$::go} { if {($::wp_last_address&255)==0x7C} {set ::ra $::wp_last_value} else {puts $::fmo "$::n $::ra $::wp_last_value"} }
debug set_bp $::env(A_vb_fin) {$::go} {debug write memory $::env(A_DUS) 0}
debug set_bp $::env(SON_MAJ) {$::go && [vrai $::env(SON_GARDE)]} {
 lassign [lindex $::prog 0] t s
 if {$t==$::n} { if {$s==0} {close $::o; close $::fmo; exit}
  foreach g $::env(SON_POSE) { lassign [split $g =] a v; debug write memory $a $v }
  debug write memory $::env(SON_DEMANDE) $s; set ::prog [lrange $::prog 1 end] }
 set ::t0 [machine_info time] }
debug set_bp $::env(A_son_envoi) {[info exists ::t0]} { set ::t1 [machine_info time] }
debug set_bp $::env(A_sn_fait) {[info exists ::t1]} {
 binary scan [debug read_block memory $::env(A_SN_OCT) 16] cu* a
 binary scan [debug read_block "PSG regs" 0 16] cu* b
 if {$::scc eq ""} {set c {}} else {binary scan [debug read_block $::scc 0xA0 16] cu* c}
 puts $::o "$::t0 $::t1 [machine_info time] | $a | $b | $c"; incr ::n }
after realtime 100 {close $::o; close $::fmo; exit}
