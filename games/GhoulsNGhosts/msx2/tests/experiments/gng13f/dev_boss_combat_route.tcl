# Actual keyboard menu entry, then start the normal game from its title.
set throttle off
set renderer none
set mute on
set zone $::env(ZONE)
set f [open $::env(LOG) w]
set selected 0
set started 0
proc digit {n} {
 set row [expr {$n<8?0:1}]
 set mask [expr {1<<($n%8)}]
 keymatrixdown $row $mask
 after time 0.15 [list keymatrixup $row $mask]
}
if {[info exists ::env(BASE_ROM)]} {
 set selected 1
 set injected 0
 debug set_bp 0x4414 {!$injected && [debug read memory 0]==195} {
  set injected 1
  debug write memory 0xc06b $zone
 }
} else {
debug set_bp 0x53a0 {!$selected} {
 puts $f menu; flush $f
 set selected 1
 after time 0.5 [list digit [expr {$zone/10}]]
 after time 1.0 [list digit [expr {$zone%10}]]
}
}
debug set_bp 0xb7a9 {$selected && !$started && [debug read memory 0xc049]==90 && [debug read memory 0]==195} {
 puts $f title; flush $f
 set started 1
 keymatrixdown 8 1
 after time 0.4 {keymatrixup 8 1}
}
set t 0
set reach 20
set jump_period 32
if {[info exists ::env(REACH)]} {set reach $::env(REACH)}
if {[info exists ::env(JUMP_PERIOD)]} {set jump_period $::env(JUMP_PERIOD)}
set follow_interludes [dict create 2 17 5 18]
set max_ticks 3600
if {[info exists ::env(MAX_TICKS)]} {set max_ticks $::env(MAX_TICKS)}
set last_actors {}
set keys 0
set jump 0
set targets [dict create 2 {20} 5 {21} 7 {32 51 50} 8 {36} 10 {52} 11 {39} 14 {45} 15 {58}]
proc b {a} {debug read memory $a}
proc w {a} {expr {[b $a]+256*[b [expr {$a+1}]]}}
proc set_keys {row before after} {
 set release [expr {$before&~$after}]
 set press [expr {$after&~$before}]
 if {$release} {keymatrixup $row $release}
 if {$press} {keymatrixdown $row $press}
}
debug set_bp 0x238 {[b 0]==195 && $started} {puts $f [list state $t [reg A] [b 0xc06b]];flush $f}
debug set_bp 0x1984 {$started && [b 0]==195} {
 incr t
 set current [b 0xc06b]
 if {$current!=$zone} {
  puts $f [list transition $t $zone $current];flush $f
  if {[info exists ::env(FOLLOW)] && [dict exists $follow_interludes $zone] && $current==[dict get $follow_interludes $zone]} {
   set zone $current
   dict set targets $current {}
  } else {close $f;exit;return}
 }
 set x [w 0xc306];set y [w 0xc309]
 set tx $x;set ty $y;set best 99999
 for {set addr 0xc340} {$addr<0xc780} {incr addr 64} {
  if {[b $addr] ni [dict get $targets $zone]} {continue}
  set bx [w [expr {$addr+6}]];set by [w [expr {$addr+9}]]
  if {$bx==0 && $by==0} {continue}
  set distance [expr {abs($x-$bx)+abs($y-$by)}]
  if {$distance<$best} {set best $distance;set tx $bx;set ty $by}
 }
 set actors {}
 for {set addr 0xc340} {$addr<0xc780} {incr addr 64} {if {[b $addr] && [b $addr]!=3} {lappend actors [list [format %02x [b $addr]] $addr]}}
 if {$actors ne $last_actors} {puts $f [list actors $t $actors];set last_actors $actors}
 set dx [expr {$tx-$x}];set dy [expr {$ty-$y}]
 set mask 0
 if {$best==99999} {set mask [expr {$zone in {17 18}?128:($t%240)<120?128:16}]} elseif {abs($dx)>$reach} {set mask [expr {$dx>0?128:16}]}
 if {abs($dx)<36 && $dy<-28} {set mask [expr {$mask|32}]}
 if {($t%8)<3} {set mask [expr {$mask|1}]}
 set want_jump [expr {($t%$jump_period)<3?8:0}]
 set_keys 8 $keys $mask
 set_keys 4 $jump $want_jump
 set keys $mask;set jump $want_jump
 if {$t%120==0} {puts $f [list tick $t $current $x $y $tx $ty [b 0xc300] [b 0xc031]];flush $f}
 if {$t>=$max_ticks} {puts $f [list end $t $current];close $f;exit}
}
after time 200 {puts $f [list TIMEOUT $t];close $f;exit}
