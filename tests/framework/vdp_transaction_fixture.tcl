set throttle off
set renderer none
set mute on
set f [open "$::env(OUT).log" w]
set pages [open "$::env(OUT).pages" wb]
set started 0
proc b {addr} {debug read memory $addr}
proc r {n} {debug read {VDP regs} $n}
proc ce {} {expr {[debug read {VDP status regs} 2]&1}}
proc ready {} {
 if {[b 0xc100]!=165} {after time 0.02 ready;return}
 debug write {VDP regs} 9 [expr {$::env(HZ)==50?2:0}]
 # Clean source page and both display pages; two immutable sprite colors and pattern.
 debug write_block VRAM 32768 [string repeat [binary format c 34] 98304]
 debug write_block VRAM 16384 [string repeat [binary format c 255] 32]
 foreach sat {0x1a00 0x1e00} {debug write VRAM $sat 216}
 foreach sct {0x1800 0x1c00} {debug write_block VRAM $sct [string repeat [binary format c 6] 16]}
 # Source atlas: transparent holes (zero) and color 4, including odd pixel edges.
 for {set y 0} {$y<32} {incr y} {
  set row ""
  for {set x 0} {$x<32} {incr x 2} {
   set a [expr {($x+$y)%5==0?0:4}]
   set b [expr {($x+1+$y)%5==0?0:4}]
   append row [binary format c [expr {16*$a+$b}]]
  }
  debug write_block VRAM [expr {24576+128*$y}] $row
 }
 set ::started 1
 debug write memory 0xc101 1
}
debug set_bp $::env(TICK) {$started} {
 puts $f [list tick [expr {[b 0xc103]+1}] [machine_info time] [ce] [b 0xc250] [b 0xc105] [r 2] [r 5] [r 18]]
}
debug set_bp $::env(STAGED) {$started} {
 puts $f [list staged [b 0xc107] [b 0xc104] [b 0xc106] [b 0xc108] [b 0xc202] [r 2] [r 5] [r 18]]
}
debug set_bp $::env(ISSUE) {$started} {
 puts $f [list issue [b 0xc107] [ce] [r 2] [binary encode hex [debug read_block memory [reg HL] 15]]]
}
debug set_bp $::env(COMMIT) {$started} {
 puts $f [list commit [b 0xc103] [b 0xc107] [b 0xc104] [b 0xc251] [b 0xc106] [b 0xc108] [ce] [b 0xc202] [r 2] [r 5] [r 18] [machine_info time]]
}
debug set_bp $::env(STALE) {$started} {
 puts $f [list stale [b 0xc103] [b 0xc107] [b 0xc104] [b 0xc251] [ce] [b 0xc202]]
}
debug set_bp $::env(TICK_DONE) {$started} {
 set front [b 0xc105]
 set sat [expr {$front==2?0x1a00:0x1e00}]
 puts $f [list shown [b 0xc103] [b 0xc109] $front [r 2] [r 5] [r 18] [b 0xc255] [b 0xc256]]
 puts -nonewline $pages [debug read_block VRAM [expr {32768*$front}] 24576]
 puts -nonewline $pages [debug read_block VRAM $sat 5]
}
debug set_bp $::env(HOLD) {$started} {
 puts $f [list done [b 0xc102] [b 0xc103] [b 0xc255] [b 0xc256] [b 0xc250] [b 0xc202] [ce]]
 close $f; close $pages; exit
}
after time 0.02 ready
after time 10 {puts $f TIMEOUT;close $f;close $pages;exit}
