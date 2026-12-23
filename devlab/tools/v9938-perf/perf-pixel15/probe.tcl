set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set finished 0
set initial0 ""
set initial1 ""
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc page {p} {debug read_block VRAM [expr {$p*32768}] 27136}
proc state {} {
 return [list [byte 0xc030] [byte 0xc031] [byte 0xc032] [byte 0xc033] [byte 0xc034] [byte 0xc035] [byte 0xc036] [byte 0xc037] [byte 0xc038] [byte 0xc039] [byte 0xc03a] [byte 0xc03b] [byte 0xc03c] [word 0xc03d] [byte 0xc00a] [word 0xc00d] [word 0xc00f] [debug read "VDP regs" 2] [expr {[debug read "VDP status regs" 2]&1}]]
}
proc log_event {event {extra {}}} {
 global fh
 set row [list $event [machine_info time] [word 0xc000] [word 0xc002] [word 0xc004] [word 0xc012] [word 0xc016] [byte 0xc006] [debug read "VDP regs" 19] [debug read "VDP regs" 23] [debug read "VDP regs" 15]]
 puts $fh [join [concat $row [state] [list [word 0xc0a4] [word 0xc0a2] [debug read "VDP regs" 5] [byte 0xc0a8] [byte 0xc0a9] [byte [expr {$::env(RBASE)+0x22a}]] [byte [expr {$::env(RBASE)+0x22b}]] 0 0] $extra] "\t"]
}
set oh [open $::env(ORACLE) rb]
fconfigure $oh -translation binary -encoding binary
set pixels [read $oh]
close $oh
set rh [open $::env(RAW) rb]
fconfigure $rh -translation binary -encoding binary
set raw [read $rh]
close $rh
proc raw_ok {address g} {
 global raw
 set off [expr {27*$g}]
 expr {[debug read_block memory $address 27] eq [string range $raw $off [expr {$off+26}]]}
}
debug set_bp $::env(SIM) {} {
 set g [word 0xc000]
 log_event sim [list [raw_ok 0xd100 $g] [expr {[byte 0xd140]==(7*$g)%256 && [byte 0xd141]==(3*$g)%32}]]
}
proc cov_words {addr} {
 return [list [word $addr] [word [expr {$addr+2}]] [word [expr {$addr+4}]]]
}
proc sat_ok {p gen} {
 set addr [expr {0x10200+0x400*$p}]
 if {$gen==0} {return [expr {[debug read VRAM $addr]==216}]}
 set expected {}
 for {set i 0} {$i<10} {incr i} {
  set y [expr {40+((3*$gen)%32)+($::env(CLUSTERED)?0:12*$i)}]
  lappend expected $y [expr {(7*$gen+19*$i)%256}] 0 0
 }
 lappend expected 216 0 0 0
 expr {[debug read_block VRAM $addr 44] eq [binary format c* $expected]}
}
proc sprite_static_ok {} {
 set col [string repeat [binary format c 15] 160]
 expr {[debug read_block VRAM 0x10000 160] eq $col && [debug read_block VRAM 0x10400 160] eq $col && [debug read_block VRAM 0x12000 8] eq [string repeat [binary format c 255] 8]}
}
proc oracle {pageid gen} {
 global initial0 initial1 pixels
 if {$gen==0} {return [expr {$pageid ? $initial1 : $initial0}]}
 set off [expr {$gen*27136}]
 string range $pixels $off [expr {$off+27135}]
}
proc cell_ok {} {
 set p [byte 0xc031]
 set b [expr {[byte 0xc037]-1}]
 set want [oracle $p [byte 0xc032]]
 if {$::env(NB)==1 || [byte [expr {$::env(RBASE)+0x22a}]]} {return [expr {[page $p] eq $want}]}
 set x [expr {($b%4)*32}]
 set y [expr {($b/4)*53}]
 for {set j $y} {$j<$y+53} {incr j} {
  set off [expr {$j*128+$x}]
  if {[debug read_block VRAM [expr {$p*32768+$off}] 32] ne [string range $want $off [expr {$off+31}]]} {return 0}
 }
 return 1
}
proc front_ok {} {
 set p [byte 0xc030]
 expr {[byte [expr {$::env(RBASE)-1}]]==165 && [byte [expr {$::env(RBASE)+0x263}]]==165 && [byte 0xd1ff]==165 && [byte 0xd246]==165 && [page $p] eq [oracle $p [byte 0xc038]] && [sat_ok $p [byte 0xc038]] && [sprite_static_ok] && [debug read "VDP regs" 5]==7+8*$p && [debug read "VDP regs" 11]==2 && [debug read "VDP regs" 6]==0x24}
}
debug set_bp $::env(INIT) {} {
 set initial0 [page 0]
 set initial1 [page 1]
 log_event init
}
debug set_bp $::env(FRAME) {} {log_event frame [list [front_ok]]}
debug set_bp $::env(ARM) {} {log_event arm}
debug set_bp $::env(FAULT) {} {log_event fault}
debug set_bp $::env(LINE) {} {
 set psg {}
 foreach r {0 2 4 8 9 10} {lappend psg [debug read "PSG regs" $r]}
 log_event line $psg
}
debug set_bp $::env(START) {} {log_event start [list [front_ok]]}
debug set_bp $::env(SUBMIT) {} {log_event submit [list [front_ok]]}
debug set_bp $::env(PREPBEGIN) {} {log_event prepbegin [list [raw_ok 0xd120 [byte 0xc032]]]}
debug set_bp $::env(PREPEND) {} {log_event prepend [concat [list [raw_ok [expr {$::env(RBASE)+0x22e}] [byte 0xc032]]] [cov_words [expr {$::env(RBASE)+0x249}]]]}
debug set_bp $::env(CELL) {} {log_event cell [list [front_ok]]}
# Construct exact physical post-command page before the VDP sees R46.
# The untouched nibble of an odd boundary and all pixels outside stay unchanged.
debug set_bp $::env(BEFORE) {} {
 set x [byte 0xc020]
 set y [byte 0xc022]
 set w [word 0xc024]
 set h [word 0xc026]
 set colour [byte 0xc028]
 set op [byte 0xc02a]
 set p [byte 0xc031]
 set expected_page [page $p]
 if {$op==192} {
  set packed [binary format c $colour]
 } else {
  set packed [binary format c [expr {17*($colour&15)}]]
 }
 for {set j $y} {$j<$y+$h} {incr j} {
  set left $x
  set right [expr {$x+$w}]
  if {$left&1} {
   set at [expr {$j*128+$left/2}]
   binary scan [string index $expected_page $at] c prev
   set expected_page [string replace $expected_page $at $at [binary format c [expr {($prev&240)|($colour&15)}]]]
   incr left
  }
  if {$right&1 && $right>$left} {
   incr right -1
   set at [expr {$j*128+$right/2}]
   binary scan [string index $expected_page $at] c prev
   set expected_page [string replace $expected_page $at $at [binary format c [expr {($prev&15)|(($colour&15)<<4)}]]]
  }
  if {$right>$left} {
   set at [expr {$j*128+$left/2}]
   set n [expr {($right-$left)/2}]
   set expected_page [string replace $expected_page $at [expr {$at+$n-1}] [string repeat $packed $n]]
  }
 }
}
debug set_bp $::env(CMD) {} {
 set x [byte 0xc020]
 set y [byte 0xc022]
 set w [word 0xc024]
 set h [word 0xc026]
 set colour [byte 0xc028]
 set op [byte 0xc02a]
 set p [byte 0xc031]
 set ok [expr {[page $p] eq $expected_page}]
 set final [expr {[byte 0xc0a8]!=0 || [cell_ok]}]
 log_event cmd [list $ok $final [front_ok] $x $y $w $h $colour $op]
}
debug set_bp $::env(HIT) {} {log_event hit [list [cell_ok] [front_ok]]}
debug set_bp $::env(SPRITE) {} {log_event sprite [list [sat_ok [byte 0xc031] [byte 0xc032]] [front_ok]]}
debug set_bp $::env(READY) {} {
 set p [byte 0xc031]
 log_event coverage [cov_words [expr {$::env(RBASE)+0x24f+6*$p}]]
 log_event ready [list [expr {[page $p] eq [oracle $p [byte 0xc032]] && [sat_ok $p [byte 0xc032]]}] [front_ok]]
}
debug set_bp $::env(FLIP) {} {log_event flip [list [front_ok]]}
if {[info exists ::env(EXTERNAL)]} {
 debug set_bp $::env(EXTERNAL) {} {
  set p [byte 0xc031]
  log_event external [list [expr {[debug read VRAM [expr {$p*32768+27135}]]==231}] [front_ok]]
 }
}
debug set_bp $::env(DONE) {!$finished} {
 set finished 1
 log_event done [list [front_ok]]
 close $fh;exit
}
after time 20 {if {!$finished} {set finished 1;log_event timeout;close $fh;exit}}
