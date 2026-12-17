set throttle off
set renderer none
set mute on
set folder $::env(PLANS)
set f [open $::env(LOG) w]
set fd [open "$folder/jobs.txt" r]
set jobs [split [string trim [read $fd]] "\n"]
close $fd
set i 0
set inited 0
set finished 0
proc readbin {p} {set fd [open $p rb];set data [read $fd];close $fd;return $data}
proc b {a} {debug read memory $a}
proc r {n} {debug read {VDP regs} $n}
proc ce {} {expr {[debug read {VDP status regs} 2]&1}}
proc word {a} {expr {[b $a]+256*[b [expr {$a+1}]]}}
proc fail {message} {global f;puts $f [list FAIL $message];close $f;exit;return -code error $message}
debug set_bp $::env(READY) {!$finished && [b 0xc100]==165 && [b 0x4000]==65 && [b 0x4001]==66} {
 if {$i==[llength $jobs]} {set finished 1;puts $f [list done $i];flush $f;exit;return}
 if {!$inited} {
  set inited 1
  set seed [readbin "$folder/terrain.bin"]
  if {[info exists ::env(NPAGE)] && $::env(NPAGE)==3} {debug write_block VRAM 32768 $seed}
  debug write_block VRAM 65536 $seed
  debug write_block VRAM 98304 $seed
  debug write_block VRAM [expr {960*128}] [readbin "$folder/atlas.bin"]
 }
 lassign [lindex $jobs $i] j t pg old o fine ncmd nrow size chunks
 if {$j!=$i || ($pg==[b 0xc110] && ($ncmd!=0 || $nrow!=0)) || [ce]} {fail "invalid job"}
 set front [b 0xc110]
 set saved [debug read_block VRAM [expr {$front*32768}] 24576]
 debug write_block memory 0xc400 [readbin "$folder/$i.plan"]
 debug write memory 0xc111 $pg
 debug write memory 0xc112 $fine
 set t0 [machine_info time]
 set tick0 [word 0xc116]
 set issued 0
 set rows 0
 set chunk 0
}
debug set_bp $::env(REFILL) {$inited && !$finished} {
 incr chunk
 if {$chunk >= $chunks} {fail "too many refills $i"}
 debug write_block memory 0xc400 [readbin "$folder/$i-$chunk.plan"]
}
debug set_bp $::env(ISSUE) {$inited && !$finished} {
 if {[ce] || [r 2]!=32*$front+31} {fail "issue while CE busy or front changed"}
 incr issued
}
debug set_bp $::env(UPLOAD) {$inited && !$finished && [reg D]==0} {
 if {[ce] || [r 2]!=32*$front+31} {fail "upload while CE busy or front changed"}
 incr rows
}
debug set_bp $::env(DONE) {$inited && !$finished} {
 if {[ce] || [b 0xc110]!=$pg || [r 2]!=32*$pg+31 || [r 18]!=$fine || $issued!=$ncmd || $rows!=$nrow || $chunk!=$chunks-1} {fail "commit mismatch $i $issued $ncmd $rows $nrow"}
 if {[debug read_block VRAM [expr {$front*32768}] 24576] ne $saved} {fail "front changed $i"}
 set got [debug read_block VRAM [expr {$pg*32768}] 24576]
 if {$got ne [readbin "$folder/$i.expected"]} {
  set fd [open "$folder/$i.bad" wb];puts -nonewline $fd $got;close $fd;fail "bitmap mismatch $i"
 }
 puts $f [list ok $i $t $pg $old $o $issued $rows [expr {1000*([machine_info time]-$t0)}] [expr {[word 0xc116]-$tick0}]]
 incr i
}
after time 80 {puts $f TIMEOUT;close $f;exit}
