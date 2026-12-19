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
debug set_bp 0x53a0 {!$selected} {
 puts $f menu; flush $f
 set selected 1
 after time 0.5 [list digit [expr {$zone/10}]]
 after time 1.0 [list digit [expr {$zone%10}]]
}
debug set_bp 0xb7a9 {$selected && !$started && [debug read memory 0xc049]==90 && [debug read memory 0]==195} {
 puts $f title; flush $f
 set started 1
 keymatrixdown 8 1
 after time 0.4 {keymatrixup 8 1}
}
debug set_bp 0x448d {$started && [debug read memory 0]==195} {
 puts $f [list loaded [debug read memory 0xc06b] [debug read memory 0xe7cf]]
 close $f
 exit
}
debug set_bp 0x4010 {$selected && [debug read memory 0]!=195} {puts $f [list boot [debug read memory 0xe7cf]]; flush $f}
after time 40 {puts $f [list TIMEOUT [format %04x [reg PC]] [debug read memory 0xe7cf] [debug read memory 0xc06b]];close $f;exit}
