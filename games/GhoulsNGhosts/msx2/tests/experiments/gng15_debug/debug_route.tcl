set throttle off
set renderer none
set mute on
set f [open $::env(LOG) w]
set selected 0
set zone $::env(ZONE)
set prev -1
set lastx -1
set lasty -1
set stagnant 0
set reverse_until 0
set recovery_count 0
set writes [open $::env(WRITES) w]
set started 0
set t 0
set god [expr {[info exists ::env(GOD)] && $::env(GOD)==1}]
set bypass 0
set keys 0
set jump 0
proc digit {n} {set row [expr {$n<8?0:1}];set mask [expr {1<<($n%8)}];keymatrixdown $row $mask;after time 0.15 [list keymatrixup $row $mask]}
proc b {a} {debug read memory $a}
proc w {a} {expr {[b $a]+256*[b [expr {$a+1}]]}}
proc set_keys {row before after} {set release [expr {$before&~$after}];set press [expr {$after&~$before}];if {$release} {keymatrixup $row $release};if {$press} {keymatrixdown $row $press}}
debug set_bp 0x53a0 {!$selected} {set selected 1;after time 0.5 [list digit [expr {$zone/10}]];after time 1.0 [list digit [expr {$zone%10}]]}
debug set_bp 0xb7a9 {$selected && !$started && [b 0xc049]==90 && [b 0]==195} {set started 1;keymatrixdown 8 1;after time 0.4 {keymatrixup 8 1}}
debug set_watchpoint write_mem 0xc300 {$started && [b 0]==195} {
  puts $writes [list $t [reg PC] [reg IX] [reg SP] [b 0xc300]];flush $writes
}
proc skip_call {tag} {
    global bypass writes t
    set sp [reg SP]
    set dest [w $sp]
    puts $writes [list bypass $t $tag $dest]
    flush $writes
    incr bypass
    reg SP [expr {($sp+2)&65535}]
    reg PC $dest
}
if {$::env(GOD)>=2} {
    debug set_bp 0x1941 {$started && [b 0]==195} {skip_call hazard}
}
if {$::env(GOD)>=3} {
    debug set_bp 0x15db {$started && [b 0]==195} {skip_call damage}
}
if {$::env(GOD)>=4} {
    debug set_bp 0x15ed {$started && [b 0]==195} {skip_call damage_alt}
    debug set_bp 0x1a96 {$started && [b 0]==195 && [reg IX]==0xc300} {skip_call death_alt}
}
debug set_bp 0x2ea2 {$started && $god && [b 0]==195} {
 set oldprofile [b 0xc318]
 if {$oldprofile!=255} {debug write memory 0xc318 255;incr bypass}
}
debug set_bp 0x1984 {$started && [b 0]==195} {
 incr t
 if {$t%30==0} {puts $writes [list sample $t [b 0xc300] [w 0xc306] [w 0xc309]];flush $writes}
 if {$god && [info exists oldprofile]} {debug write memory 0xc318 $oldprofile;unset oldprofile}
 set z [b 0xc06b];set x [w 0xc306];set y [w 0xc309]
 set targets [dict get {2 {20} 5 {21} 7 {32 50 51} 8 {36} 10 {52} 11 {39} 14 {45} 15 {58}} $zone]
 set actors {};set best 99999;set tx $x
 for {set a 0xc340} {$a<0xc780} {incr a 64} {set id [b $a];if {!$id || $id==3} continue;set bx [w [expr {$a+6}]];set by [w [expr {$a+9}]];lappend actors [list $id $bx $by];if {$id in $targets && $bx && abs($bx-$x)<$best} {set best [expr {abs($bx-$x)}];set tx $bx}}
 if {$z!=$zone || $t%30==0} {puts $f [list $t $z $x $y $actors $bypass];flush $f}
 if {$z!=$zone || $t>=3600} {close $f;exit;return}
 set mask 128
 if {$::env(MODE)>=1 && $best<99999} {set mask [expr {$tx-$x>24?128:$tx-$x< -24?16:0}]}
 if {$::env(MODE)==2} {
  if {$x==$lastx && $y==$lasty} {incr stagnant} else {set stagnant 0}
  set lastx $x;set lasty $y
  if {$stagnant>=120 && $t>=$reverse_until} {
      set reverse_until [expr {$t+90}]
      incr recovery_count
      puts $writes [list recovery $t $x $y $recovery_count]
      flush $writes
  }
  if {$t<$reverse_until} {set mask 16}
 }
 if {$::env(MODE)==3} {set mask 0}
 if {$::env(MODE)==4} {set mask [expr {($t/180)%2?16:128}]}
 if {$t%8<3} {set mask [expr {$mask|1}]}
 set j [expr {$t%$::env(PERIOD)<3?8:0}]
 set_keys 8 $keys $mask;set_keys 4 $jump $j;set keys $mask;set jump $j
}
after time 200 {close $f;exit}
