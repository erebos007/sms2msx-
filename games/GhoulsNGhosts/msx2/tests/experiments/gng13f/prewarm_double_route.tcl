source [file join [file dirname [info script]] prewarm_player_route.tcl]
debug set_bp 0x839e {$t>0 && [b 0xe760] && ([b 0xe707]==32 || [b 0xe707]==33)} {
 puts $player_log [list marker $t [expr {([reg F]&64)!=0}] [b 0xe707]]
}
debug set_bp 0x8192 {$t>0 && [b 0xe760] && ([b 0xe707]==32 || [b 0xe707]==33)} {
 puts $player_log [list upload $t [b 0xe707]]
}
