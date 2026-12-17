set throttle off
set renderer none
set mute on
set t 0
set started 0
set f [open $::env(LOG) w]
set audit [open "$::env(LOG).actors" w]
set frames [open "$::env(LOG).frames" w]
set slots [open "$::env(LOG).slots" w]
set lengths [open "$::env(LOG).lengths" w]
set nlast 0
set lasttick 0
proc frameprobe {} {
 global t frames nlast lasttick
 if {$t>0 && [debug read memory 0xe760]} {
 puts $frames [list $t [machine_info time] $lasttick $nlast [debug read memory 0xe790] [debug read memory 0xe761] [debug read memory 0xe769] [debug read memory 0xe772] [debug read memory 0xe773]]
 }
}
debug set_bp 0xeb4f {$t>0 && [debug read memory 0xe760]} {frameprobe}
set h [open "$::env(LOG).sat" wb]
set last 0
set n 0
set before 0
set inj 0
set zone $::env(ZONE)
set prev 8
set trace [open "$::env(LOG).trace" wb]
set jump {0 50 100 177 227 286 336 377 436 477 536 550 600 677 736 777 827 877 918 968 1000 1059 1127 1150 1209 1277 1327 1377 1409 1459 1500 1577 1600 1650}
debug set_bp 0x4414 {!$inj && [debug read memory 0]==195} {set inj 1; debug write memory 0xc06b $zone}
debug set_bp 0xb7a9 {!$started && [debug read memory 0xc049]==90} {set started 1; keymatrixdown 8 129; after time 0.4 {keymatrixup 8 1}}
debug set_bp 0x1984 {$started && [debug read memory 0]==195} {
 incr t
 if {$t%60==0} {puts $f [list $t [machine_info time] [debug read memory 0xc06b] [debug read memory 0xc306] [debug read memory 0xc307] [debug read memory 0xc309] [debug read memory 0xe772] [debug read memory 0xe773] $n]; flush $f}
 set held 8
 if {($t-1) in $jump} {set held [expr {$held|32}]}
 if {($t-1)>=1609 && ($t-1)<1670 && (($t-1)-1609)%12==0} {set held [expr {$held|16}]}
 debug write memory 0xc12f $held
 debug write memory 0xc130 [expr {$held & ~$prev}]
 set prev $held
 puts -nonewline $trace [debug read_block memory 0xc049 1]
 puts -nonewline $trace [debug read_block memory 0xc300 1152]
 if {$t==1000} {close $lengths;close $slots;close $frames;close $audit;close $f;close $h;close $trace;exit}
}
debug set_bp 0xec48 {$t>0 && [debug read memory 0xe760]} {
 set before [machine_info time]
 set pre [binary encode hex [debug read_block memory 0xc200 192]]
 puts -nonewline $h [binary format i $t]
 puts -nonewline $h [debug read_block memory 0xc06b 1]
 puts -nonewline $h [debug read_block memory 0xc200 192]
}
debug set_bp 0xec4b {$t>0 && [debug read memory 0xe760]} {
 incr n
 set nlast [debug read memory 0xe790]
 set paint_fallback [debug read memory 0xe7a7]
 set paint_pose [debug read memory 0xc317]
 set paint_post [binary encode hex [debug read_block memory 0xc200 192]]
 set lasttick $t
 puts $audit [list $t [debug read memory 0xc06b] [debug read memory 0xe777] [debug read memory 0xe790] $pre [binary encode hex [debug read_block memory 0xc200 192]] [binary encode hex [debug read_block VRAM 0x3800 2048]] [binary encode hex [debug read_block memory 0xc4c0 704]]]
 puts -nonewline $h [debug read_block memory 0xe790 1]
 puts -nonewline $h [binary format d [expr {[machine_info time]-$before}]]
}
debug set_bp 0xec28 {$t>0 && [debug read memory 0xe760]} {
 if {[info exists paint_fallback]} {
 puts $lengths [list $t [debug read memory 0xe736] [debug read memory 0xe78e] [binary encode hex [debug read_block VRAM 0x1e00 128]]]
 puts $slots [list $t $paint_fallback $paint_pose $nlast $pre $paint_post [debug read memory 0xe777] [debug read memory 0xc03b] [binary encode hex [debug read_block VRAM 0x1e00 128]] [binary encode hex [debug read_block VRAM 0x1c00 512]] [binary encode hex [debug read_block VRAM 0x4000 1024]]]
 }
}
after time 115 {close $lengths;close $slots;close $frames;close $audit;close $f;close $h;close $trace;exit}

debug set_bp 0xec29 {$t in {57 65 71 106 235} && [debug read memory 0xe760]} {
 set fd [open "$::env(LOG)-frame-$t.bin" wb]
 puts -nonewline $fd [debug read_block memory 0xe760 160]
 puts -nonewline $fd [debug read_block memory 0xc200 192]
 puts -nonewline $fd [debug read_block {VDP regs} 0 64]
 puts -nonewline $fd [debug read_block VRAM 0 131072]
 close $fd
}
