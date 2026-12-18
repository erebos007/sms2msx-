set throttle off
set renderer none
set mute on
set fd [open "$::env(CASES)" r]
set cases [split [string trim [read $fd]] "\n"]
close $fd
set f [open "$::env(OUT).log" w]
set out [open "$::env(OUT).vram" wb]
set i 0
proc word {a n} {debug write memory $a [expr {$n&255}];debug write memory [expr {$a+1}] [expr {($n>>8)&255}]}
debug set_bp $::env(START) {[debug read memory 0xc100]==165} {
 if {$i==[llength $cases]} {close $f;close $out;exit;return}
 lassign [lindex $cases $i] pg origin camera world y count part cached target
 debug write_block VRAM 0 [string repeat [binary format c 165] 131072]
 debug write memory 0xe761 $pg
 word 0xe762 $origin
 word 0xe764 $target
 debug write memory 0xe769 $part
 debug write memory 0xe778 $cached
 word 0xc05e $camera
 debug write memory 0xc06b 0
 set yy [expr {(($y+224)%224)/8*8}]
 debug write memory 0xc03b [expr {($yy-$y+224)%224}]
 word 0xc801 [expr {0x7800+($yy/8)*64+(($world&255)/8)*2}]
 debug write memory 0xc803 [expr {$count*2}]
 for {set j 0} {$j<$count} {incr j} {
  debug write memory [expr {0xc804+$j*2}] [expr {0x93+$j}]
  debug write memory [expr {0xc805+$j*2}] 1
 }
 set sp [reg SP]
}
debug set_bp $::env(DONE) {[debug read memory 0xc100]==165} {
 puts $f [list $i [debug read {VDP regs} 14] [reg IX] [expr {[reg SP]==$sp}]]
 puts -nonewline $out [debug read_block VRAM 0 131072]
 incr i
}
after time 30 {puts $f TIMEOUT;close $f;close $out;exit}
