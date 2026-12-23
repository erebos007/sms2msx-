# Capture actual painter input/output and live backup ownership. No writes
# beyond those in the shared deterministic route.
source [file join [file dirname [info script]] .. .. cache_route.tcl]
set residency [open "$::env(LOG).resident" w]
proc hexmem {adr count} {binary encode hex [debug read_block memory $adr $count]}
debug set_bp 0xec48 {$t>0 && [b 0xe760]} {
 set painter_before [list $t [machine_info time] [b 0xe761] [b 0xe777] [b 0xe790] [b 0xe7a4] [hexmem 0xe7a8 6] [hexmem 0xe7b0 32] [hexmem 0xc200 192]]
}
debug set_bp 0xec4b {$t>0 && [b 0xe760] && [info exists painter_before]} {
 puts $residency [concat $painter_before [list [machine_info time] [b 0xe790] [b 0xe7a7] [hexmem 0xe7a8 6] [hexmem 0xe7b0 32] [hexmem 0xc200 192]]]
 unset painter_before
}
