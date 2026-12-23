set throttle off
set renderer none
set mute on
set f [open $::env(OUT) w]
set t0 0
proc mark {name} {puts $::f [list $name $::wp_last_value [expr {[machine_info time]-$::t0}]]}
proc ready {} {
 if {[debug read memory 0xc100]!=165} {after time 0.02 ready;return}
 debug write {VDP regs} 9 [expr {$::env(HZ)==50?2:0}]
 debug write memory 0xc102 $::env(LOAD)
 debug write memory 0xc103 $::env(HEAVY)
 debug write memory 0xc108 $::env(HZ)
 debug write memory 0xc109 $::env(GAME)
 debug write memory 0xc101 $::env(MODE)
}
debug set_bp $::env(BEGIN) {} {
 set t0 [machine_info time]
 debug set_watchpoint write_io 0x2b {} {mark step}
 debug set_watchpoint write_io 0x2c {} {mark tick}
 debug set_watchpoint write_io 0x2d {} {mark base}
 debug set_watchpoint write_io 0x2e {} {mark heavy}
 debug set_watchpoint write_io 0x2f {} {mark due}
 after time 12 {
  puts $f [list end [debug read memory 0xc203] [expr {[debug read memory 0xc212]+256*[debug read memory 0xc213]}]]
  close $f
  exit
 }
}
ready
