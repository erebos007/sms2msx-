# Rejoue TOUCHES sur la vraie cartouche sous openMSX : RAM du jeu a chaque pas, journal des images, captures. Lance par banc.sh.
# Meme decoupage et meme hasard fige que ref_sms.c.
catch { set mute on }
set throttle off; set maxframeskip 0; set gamma 1.0; set noise 0; set blur 0; set glow 0; set scanline 0
set fp [open $::env(TOUCHES) rb]; set pads [read $fp]; close $fp
set out [open $::env(OUT).trace wb]; set lg [open $::env(OUT).log w]
set tk 0; set rr 0; set debut 0
proc w {a} { expr {[debug read memory $a]+256*[debug read memory [expr {$a+1}]]} }
proc key {r m on} { if {$on} {keymatrixdown $r $m} else {keymatrixup $r $m} }
proc hasard {} { reg r [expr {($::rr*37+11)&127}]; incr ::rr }
debug set_bp 0x23b7 {[debug read memory 0x23b7]==0xED && [debug read memory 0x23b8]==0x5F} hasard
debug set_bp 0x267e {[debug read memory 0x267e]==0xED && [debug read memory 0x267f]==0x5F} hasard
proc fin {} { close $::out; close $::lg; exit }
proc pas {} {
 if {!$::debut} { set ::debut 1; puts $::lg "D [machine_info time] [reg sp]" }
 if {$::env(MANCHE) && [debug read memory 0xc110]==0x40} { debug write memory 0xc10b $::env(MANCHE) }
 puts -nonewline $::out [debug read_block memory 0xc000 0x2000]
 set p 0; if {$::tk<[string length $::pads]} { scan [string index $::pads $::tk] %c p }
 if {[info exists ::env(POKE)]} { foreach q $::env(POKE) { lassign [split $q :] t a x; if {$t==$::tk} { debug write memory 0x$a 0x$x } } }
 incr ::tk
 key 8 0x20 [expr {$p&1}]; key 8 0x40 [expr {$p&2}]; key 8 0x10 [expr {$p&4}]; key 8 0x80 [expr {$p&8}]; key 8 1 [expr {$p&16}]; key 4 8 [expr {$p&32}]
 if {$p&128} { debug write memory 0xc144 1 }
 puts $::lg "P $::tk [w 0xEFB2] [debug read memory 0xEFAB] [debug read memory 0xEFD5] [machine_info time]"
 if {$::tk>=$::env(NT)} fin }
debug set_bp 0x00cf {[debug read memory 0xcf]==0x3E && [debug read memory 0xd4]==0xCD} pas
debug set_bp 0x48f1 {[debug read memory 0x48f1]==0x3E && [debug read memory 0x48f6]==0xCD && [debug read memory 0x48f2]==1} pas
set T [split [string trim $::env(IMAGES)]]; set avant -1
# VU : dernier pas montre
debug set_bp $::env(VBF) {$::debut} { set vu [w 0xEFB6]
 puts $::lg "V $vu [w 0xEFB2] [debug read memory 0xEFD5] [debug read memory 0xEFA5] [debug read memory 0xEFAF] [machine_info time]"
 set t [lindex $::T 0]
 if {$t ne ""} { if {$vu>=$t-40 && $vu<$t} {set ::throttle on}
  if {$vu>=$t && $vu==$::avant} { screenshot -raw $::env(OUT)_$t.png; puts $::lg "C $t $vu"; set ::throttle off; set ::T [lrange $::T 1 end] } }
 set ::avant $vu }
after time 400 fin
