source [file join [file dirname [info script]] .. .. cache_route.tcl]
set timing [open "$::env(LOG).timing" w]
set painting 0
set wait_start 0
set sat_start 0
debug set_bp 0xec48 {$t>0 && [b 0xe760]} {
 set painting 1
 set paint_start [machine_info time]
}
debug set_bp 0xec4b {$painting} {
 puts $timing [list paint $t [expr {[machine_info time]-$paint_start}]]
 set painting 0
}
debug set_bp 0xa406 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 set wait_start [machine_info time]
 set wait_context $painting
}
debug set_bp 0xa41a {$wait_start>0 && [b 0xe707]==33} {
 puts $timing [list wait $t [expr {[machine_info time]-$wait_start}] $wait_context]
 set wait_start 0
}
set sat_entry 0x8400
if {[info exists ::env(GNG_SPRITE_STAGE)] || [info exists ::env(GNG_CELL_SPLIT)] || [info exists ::env(GNG_LANCE_SHARED)] || [info exists ::env(GNG_SPRITE_BURSTS)] || [info exists ::env(GNG_SOURCE_CACHE)]} {set sat_entry 0x8000}
debug set_bp $sat_entry {$t>0 && [b 0xe760] && [b 0xe707]==32} {set sat_start [machine_info time]}
debug set_bp 0xec28 {$sat_start>0 && [b 0xe760]} {
 puts $timing [list sat $t [expr {[machine_info time]-$sat_start}]]
 set sat_start 0
}
debug set_bp 0xa421 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 puts $timing [list command $t $painting [binary encode hex [debug read_block memory 0xe792 15]]]
}
