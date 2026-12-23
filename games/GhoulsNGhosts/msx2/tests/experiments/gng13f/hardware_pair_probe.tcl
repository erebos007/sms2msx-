source [file join [file dirname [info script]] .. .. cache_route.tcl]
set hp [open "$::env(LOG).hpair" w]
debug set_bp 0x8381 {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 set h [reg HL]
 set right [reg A]
 set next_y [b $h]
 if {$next_y!=208 && $next_y==[b [expr {$h-3}]] && (([b [expr {$h+1}]]+8)&255)==[b [expr {$h-2}]] && [b [expr {[reg DE]-1}]]>=8} {
  set left [b [expr {$h+2}]]
  set r [expr {8*($right&254)}]
  set l [expr {8*($left&254)}]
  puts $hp [list candidate $t $right $left [b 0xc041] [binary encode hex [debug read_block VRAM [expr {0x3800+$r}] 16]] [binary encode hex [debug read_block VRAM [expr {0x3800+$l}] 16]] [binary encode hex [debug read_block memory [expr {0xef00+$r}] 16]] [binary encode hex [debug read_block memory [expr {0xef00+$l}] 16]]]
 } else {
  puts $hp [list single $t $right]
 }
}
